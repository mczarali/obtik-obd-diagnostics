import 'dart:io';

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
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('Üretim Kodunda Sıfır Demo/Simülatör ve Bluetooth Classic (SPP) Varsayılan Koruması', () {
    test('ObdConnectionType yalnızca gerçek donanım bağlantı türlerini içerir ve ilk varsayılan Bluetooth Classic (SPP) olur', () {
      expect(
        ObdConnectionType.values,
        equals(const [
          ObdConnectionType.bluetoothClassic,
          ObdConnectionType.ble,
          ObdConnectionType.wifi,
          ObdConnectionType.doipEthernet,
        ]),
      );
      expect(ObdConnectionType.values.first, ObdConnectionType.bluetoothClassic);
      expect(
        ObdConnectionType.values.first.labelTurkish,
        'Bluetooth Classic (SPP)',
      );
    });

    test('lib/ üretim klasöründe sanal ELM327, simülatör veya demo arayüz/veri kodu kesinlikle bulunmaz', () {
      expect(Directory('lib/obd/simulator').existsSync(), isFalse);
      expect(File('lib/main_web_preview.dart').existsSync(), isFalse);

      final forbiddenPatterns = <RegExp>[
        RegExp(r'\bVirtualElm327Simulator\b'),
        RegExp(r'\bvirtualSimulator\b'),
        RegExp(r'DEMO\s*/\s*S[İI]M[ÜU]LAT[ÖO]R', caseSensitive: false),
        RegExp(r'Sanal\s+ELM327', caseSensitive: false),
        RegExp(r'Sanal\s+Adapt[öo]r', caseSensitive: false),
        RegExp(r'connectWithSimulator'),
      ];

      final violations = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final content = entity.readAsStringSync();
        for (final pat in forbiddenPatterns) {
          if (pat.hasMatch(content)) {
            violations.add('${entity.path}: matched ${pat.pattern}');
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason: 'Üretim lib/ dosyalarında sanal/simülasyon/demo kodu yasaktır: $violations',
      );
    });

    testWidgets(
      'ObdConnectionSheet açıldığında Bluetooth Classic (SPP) varsayılan seçilidir; sıfır simülatör/demo seçeneği görünür',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = LocalDatabase(
          databaseFactoryOverride: databaseFactoryFfiNoIsolate,
          customPath: inMemoryDatabasePath,
        );
        final logger = DiagnosticLogger();
        final controller = ObtikController(
          database: db,
          secureConfig: SecureConfigService(
            store: InMemorySecureKeyValueStore(),
            environment: const AppEnvironment(),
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
        addTearDown(() async {
          controller.dispose();
          await db.close();
        });

        await tester.pumpWidget(
          ObtikApp(controller: controller, showLaunchDisclaimer: false),
        );
        await tester.pumpAndSettle();

        // Ana ekranda sıfır demo/simülatör metni, Bluetooth Classic yönlendirmesi görünür
        expect(find.textContaining('DEMO'), findsNothing);
        expect(find.textContaining('SİMÜLATÖR'), findsNothing);
        expect(find.textContaining('Bluetooth Classic (SPP)'), findsOneWidget);

        // Bağlantı alt sayfasını aç
        await tester.tap(find.byKey(const Key('home_obd_connect_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('disclaimer_accept_button')));
        await tester.pumpAndSettle();

        // Varsayılan seçili seçenek: Bluetooth Classic (SPP)
        expect(find.text('Bluetooth Classic (SPP)'), findsWidgets);
        expect(find.text('Eşleşmiş Bluetooth Cihazlarını Tara'), findsOneWidget);

        // Açılır listede yalnızca 4 gerçek donanım seçeneği var, Sanal ELM327 YOK!
        await tester.tap(find.byKey(const Key('connection_type_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text('Bluetooth Classic (SPP)'), findsWidgets);
        expect(find.text('Bluetooth Düşük Enerji (BLE)'), findsWidgets);
        expect(find.text('Wi-Fi Adaptör'), findsWidgets);
        expect(find.text('DoIP Ethernet (ISO 13400)'), findsWidgets);
        expect(find.textContaining('Sanal'), findsNothing);
        expect(find.textContaining('Simülatör'), findsNothing);
        expect(find.textContaining('Senaryo'), findsNothing);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
