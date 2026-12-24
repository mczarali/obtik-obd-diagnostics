import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/core/widgets/obtik_brand_logo.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/splash/obtik_splash_gate.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// PNG dosya başlığını (89 50 4E 47 0D 0A 1A 0A) ve IHDR (genişlik, yükseklik, renk tipi)
/// alanlarını harici bağımlılık olmadan bayt düzeyinde doğrular.
({int width, int height, int colorType}) parsePngHeader(File file) {
  expect(file.existsSync(), isTrue, reason: 'Dosya mevcut değil: ${file.path}');
  final bytes = file.readAsBytesSync();
  expect(bytes.length, greaterThan(26), reason: 'Geçersiz PNG boyutu: ${file.path}');
  const sig = <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  for (var i = 0; i < 8; i++) {
    expect(bytes[i], sig[i], reason: 'PNG imzası bozuk: ${file.path}');
  }
  final bd = ByteData.sublistView(bytes);
  final width = bd.getUint32(16, Endian.big);
  final height = bd.getUint32(20, Endian.big);
  final colorType = bytes[25]; // 2 = Truecolor RGB (alfa yok), 6 = RGBA
  return (width: width, height: height, colorType: colorType);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<(ObtikController, LocalDatabase)> createController() async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    final logger = DiagnosticLogger();
    final controller = ObtikController(
      database: db,
      secureConfig: SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(projectNumber: '330798354405'),
      ),
      logger: logger,
      fuelPriceService: FuelPriceService(
        database: db,
        logger: logger,
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      ),
      adapterPostResetDelay: Duration.zero,
      autoStartLivePolling: false,
    );
    await controller.initialize();
    return (controller, db);
  }

  group('Obtik Splash Ekranı ve Marka Doğrulaması', () {
    testWidgets(
      'Açılış ekranı Obtik logosunu, resmi başlığı ve by Zaralıoğlu imzasını gösterir; ~2 sn sonra kendiliğinden ana ekrana geçer',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final (controller, db) = await createController();
        addTearDown(() async {
          controller.dispose();
          await db.close();
        });

        await tester.pumpWidget(
          ObtikApp(
            controller: controller,
            showLaunchDisclaimer: false,
            enableSplash: true,
            splashDuration: const Duration(milliseconds: 2000),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        // MaterialApp.title resmi mağaza adına eşit olmalı
        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.title, 'Obtik: OBD & Araç Arıza Teşhis');

        // Splash ekranı öğeleri görünür olmalı
        expect(find.byKey(const Key('obtik_splash_screen')), findsOneWidget);
        expect(find.byKey(const Key('obtik_splash_logo')), findsOneWidget);
        expect(find.byType(ObtikBrandLogo), findsOneWidget);
        expect(find.text('Obtik: OBD & Araç Arıza Teşhis'), findsOneWidget);
        expect(find.text('by Zaralıoğlu'), findsOneWidget);

        // 1500 ms'de hâlâ splash görünür olmalı
        await tester.pump(const Duration(milliseconds: 1200));
        expect(find.byKey(const Key('obtik_splash_screen')), findsOneWidget);

        // 2000 ms dolunca kullanıcı dokunmadan yumuşak geçişle ana ekrana dönmeli
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('obtik_splash_screen')), findsNothing);
        expect(find.byKey(const Key('home_brand_logo')), findsOneWidget);
        expect(find.text('Obtik'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ObtikSplashGate 2 saniye dolmadan dispose edildiğinde zamanlayıcı sızdırmaz ve hata fırlatmaz',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: ObtikSplashGate(
              duration: Duration(milliseconds: 2000),
              child: Scaffold(body: Center(child: Text('Ana'))),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byKey(const Key('obtik_splash_screen')), findsOneWidget);

        // Süre dolmadan widget ağacından kaldır
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Obtik Marka Varlıkları, Android Mipmap/Adaptive ve iOS AppIcon Doğrulaması', () {
    test('assets/branding master SVG ve 4 yüksek çözünürlüklü PNG geçerli ve doğru boyuttadır', () {
      final svgFile = File('assets/branding/obtik_logo.svg');
      expect(svgFile.existsSync(), isTrue);
      final svgText = svgFile.readAsStringSync();
      expect(svgText, contains('<svg'));
      expect(svgText, contains('#00E5A0'));

      final icon1024 = parsePngHeader(File('assets/branding/obtik_icon_1024.png'));
      expect(icon1024.width, 1024);
      expect(icon1024.height, 1024);
      expect(icon1024.colorType, 2, reason: 'Ana ikon düz opak RGB olmalı');

      for (final name in const [
        'obtik_adaptive_foreground.png',
        'obtik_adaptive_background.png',
        'obtik_monochrome.png',
      ]) {
        final hdr = parsePngHeader(File('assets/branding/$name'));
        expect(hdr.width, 1024, reason: name);
        expect(hdr.height, 1024, reason: name);
      }
    });

    test('Android tüm mipmap yoğunlukları, Adaptive/Monochrome XML ve Android 12+ splash kaynakları eksiksizdir', () {
      const legacySizes = <String, int>{
        'mdpi': 48,
        'hdpi': 72,
        'xhdpi': 96,
        'xxhdpi': 144,
        'xxxhdpi': 192,
      };
      const adaptiveSizes = <String, int>{
        'mdpi': 108,
        'hdpi': 162,
        'xhdpi': 216,
        'xxhdpi': 324,
        'xxxhdpi': 432,
      };

      for (final e in legacySizes.entries) {
        final sq = parsePngHeader(
          File('android/app/src/main/res/mipmap-${e.key}/ic_launcher.png'),
        );
        expect(sq.width, e.value);
        expect(sq.height, e.value);

        final rnd = parsePngHeader(
          File('android/app/src/main/res/mipmap-${e.key}/ic_launcher_round.png'),
        );
        expect(rnd.width, e.value);
        expect(rnd.height, e.value);
      }

      for (final e in adaptiveSizes.entries) {
        for (final layer in const [
          'ic_launcher_foreground.png',
          'ic_launcher_background.png',
          'ic_launcher_monochrome.png',
          'splash_icon_v31.png',
        ]) {
          final hdr = parsePngHeader(
            File('android/app/src/main/res/drawable-${e.key}/$layer'),
          );
          expect(hdr.width, e.value, reason: '${e.key}/$layer');
          expect(hdr.height, e.value, reason: '${e.key}/$layer');
        }
      }

      final anydpi = File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      ).readAsStringSync();
      expect(anydpi, contains('ic_launcher_foreground'));
      expect(anydpi, contains('ic_launcher_background'));
      expect(anydpi, contains('ic_launcher_monochrome'));

      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android:label="Obtik: OBD &amp; Araç Arıza Teşhis"'));
      expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));

      final v31Styles = File(
        'android/app/src/main/res/values-v31/styles.xml',
      ).readAsStringSync();
      expect(v31Styles, contains('windowSplashScreenBackground'));
      expect(v31Styles, contains('windowSplashScreenAnimatedIcon'));

      // Dahili applicationId korunmuş olmalı
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('applicationId = "com.zaralioglu.obtik"'));
    });

    test('iOS AppIcon.appiconset tüm boyutları mevcuttur ve App Store kuralına uygun alfa kanalsız RGB biçimindedir', () {
      final contentsFile = File(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json',
      );
      final parsed = jsonDecode(contentsFile.readAsStringSync()) as Map<String, dynamic>;
      final images = (parsed['images'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(images, isNotEmpty);

      for (final entry in images) {
        final filename = entry['filename'] as String;
        final base = double.parse((entry['size'] as String).split('x').first);
        final scale = int.parse((entry['scale'] as String).replaceAll('x', ''));
        final expectedPx = (base * scale).round();

        final hdr = parsePngHeader(
          File('ios/Runner/Assets.xcassets/AppIcon.appiconset/$filename'),
        );
        expect(hdr.width, expectedPx, reason: filename);
        expect(hdr.height, expectedPx, reason: filename);
        expect(
          hdr.colorType,
          2,
          reason: 'iOS AppIcon ($filename) alfa kanalsız opak RGB (colorType=2) olmalıdır.',
        );
      }

      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('Obtik: OBD &amp; Araç Arıza Teşhis'));

      final storyboard = File(
        'ios/Runner/Base.lproj/LaunchScreen.storyboard',
      ).readAsStringSync();
      expect(storyboard, contains('0.043137'));
    });
  });
}
