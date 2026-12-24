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
import 'package:obtik/features/app_update/models/app_update_models.dart';
import 'package:obtik/features/app_update/services/apk_stream_downloader.dart';
import 'package:obtik/features/app_update/services/app_update_platform_bridge.dart';
import 'package:obtik/features/app_update/services/app_update_service.dart';
import 'package:obtik/features/app_update/services/sha256_stream_hasher.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _WidgetFakeUpdateBridge implements AppUpdatePlatformBridge {
  _WidgetFakeUpdateBridge({
    required this.installed,
    required this.cacheDir,
    this.canInstall = true,
  });

  final InstalledAppVersion installed;
  final String cacheDir;
  bool canInstall;
  int openSettingsCount = 0;
  final List<String> installedPaths = <String>[];

  @override
  Future<InstalledAppVersion> getInstalledAppVersion() async => installed;

  @override
  Future<String?> getUpdateCacheDir() async => cacheDir;

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<bool> openUnknownSourcesSettings() async {
    openSettingsCount++;
    return true;
  }

  @override
  Future<bool> installApk(String filePath) async {
    installedPaths.add(filePath);
    return true;
  }
}

/// Widget testlerinde sahte-asenkron bölgesiyle çakışmadan hızlı uygulama içi
/// indirme ve SHA-256 doğrulama akışını simüle eden test indiricisi.
class _InMemoryTestApkDownloader extends ApkStreamDownloader {
  const _InMemoryTestApkDownloader({required this.fakeBytes});

  final Uint8List fakeBytes;

  @override
  Future<DownloadedApkArtifact> downloadApk({
    required Uri downloadUri,
    required String cacheDirPath,
    int? expectedSizeBytes,
    Uri? sha256Uri,
    UpdateCancelToken? cancelToken,
    ApkDownloadProgressCallback? onProgress,
    void Function()? onVerifyingSha256,
  }) async {
    onProgress?.call(fakeBytes.length ~/ 2, fakeBytes.length, 2500000);
    onVerifyingSha256?.call();
    onProgress?.call(fakeBytes.length, fakeBytes.length, 3000000);
    final filePath = '$cacheDirPath${Platform.pathSeparator}obtik-update.apk';
    return DownloadedApkArtifact(
      filePath: filePath,
      fileSizeBytes: fakeBytes.length,
      computedSha256: Sha256StreamHasher.hashBytes(fakeBytes),
      sha256VerifiedAgainstRemote: sha256Uri != null,
    );
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  http.Response jsonUtf8Response(String body) => http.Response.bytes(
        utf8.encode(body),
        200,
        headers: const {'content-type': 'application/json; charset=utf-8'},
      );

  String buildReleaseJson(String tag) => jsonEncode({
        'tag_name': tag,
        'name': 'Obtik $tag',
        'body': '- Yeni 29-bit CAN iyileştirmeleri ve kararlılık düzeltmeleri',
        'draft': false,
        'prerelease': false,
        'assets': [
          {
            'name': 'obtik-$tag.apk',
            'size': 25165824,
            'browser_download_url': 'https://example.invalid/obtik-$tag.apk',
          },
          {
            'name': 'obtik-$tag.apk.sha256',
            'size': 85,
            'browser_download_url':
                'https://example.invalid/obtik-$tag.apk.sha256',
          },
        ],
      });

  Future<(ObtikController, LocalDatabase)> createController({
    required AppUpdateService updateService,
    bool autoCheck = true,
  }) async {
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
      appUpdateService: updateService,
      autoCheckUpdatesOnStartup: autoCheck,
      adapterPostResetDelay: Duration.zero,
      autoStartLivePolling: false,
    );
    await controller.initialize();
    return (controller, db);
  }

  group('Uygulama İçi Güncelleme UI Akışı (Tarayıcısız)', () {
    testWidgets(
      'Yeni sürüm mevcutken ana ekranda Güncelle kartı görünür; tıklandığında uygulama içinde indirip doğrudan kurulumu tetikler',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final bridge = _WidgetFakeUpdateBridge(
          installed: const InstalledAppVersion(versionName: '1.0.0', buildNumber: 1),
          cacheDir: '/tmp/obtik_cache',
          canInstall: true,
        );
        final updateService = AppUpdateService(
          logger: DiagnosticLogger(),
          platformBridge: bridge,
          downloader: _InMemoryTestApkDownloader(
            fakeBytes: Uint8List.fromList(List<int>.filled(4096, 0x5A)),
          ),
          httpClient: MockClient(
            (_) async => jsonUtf8Response(buildReleaseJson('v1.0.1+2')),
          ),
        );

        final (controller, db) = await createController(
          updateService: updateService,
          autoCheck: true,
        );
        addTearDown(() async {
          controller.dispose();
          await db.close();
        });

        await tester.pumpWidget(
          ObtikApp(controller: controller, showLaunchDisclaimer: false),
        );
        await tester.pumpAndSettle();

        // Ana ekranda Güncelleme Mevcut kartı ve Güncelle / Sonra butonları görünmeli
        expect(find.byKey(const Key('home_update_banner_card')), findsOneWidget);
        expect(find.textContaining('Güncelleme Mevcut (v1.0.1+2)'), findsOneWidget);

        // Sonra -> kart kapanır, üst hero alanında küçük güncelleme rozeti aktif kalır
        await tester.tap(find.byKey(const Key('home_update_later_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('home_update_banner_card')), findsNothing);
        expect(find.byKey(const Key('home_update_compact_badge')), findsOneWidget);

        // Kompakt rozete dokun -> uygulama içi güncelleme alt sayfası açılır
        await tester.tap(find.byKey(const Key('home_update_compact_badge')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('update_version_summary')), findsOneWidget);
        expect(find.byKey(const Key('update_release_notes_text')), findsOneWidget);

        // İndir ve Kur -> tarayıcı açmadan uygulama içi indirici + native installApk tetiklenir!
        await tester.tap(find.byKey(const Key('update_start_download_button')));
        await tester.pumpAndSettle();

        expect(bridge.installedPaths, hasLength(1));
        expect(bridge.installedPaths.first, endsWith('obtik-update.apk'));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bilinmeyen kaynak izni yoksa kullanıcıya tek tıkla izin ayarı ve ardından kurulum butonu sunulur',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final bridge = _WidgetFakeUpdateBridge(
          installed: const InstalledAppVersion(versionName: '1.0.0', buildNumber: 1),
          cacheDir: '/tmp/obtik_cache',
          canInstall: false,
        );
        final updateService = AppUpdateService(
          logger: DiagnosticLogger(),
          platformBridge: bridge,
          downloader: _InMemoryTestApkDownloader(
            fakeBytes: Uint8List.fromList(List<int>.filled(4096, 0x42)),
          ),
          httpClient: MockClient(
            (_) async => jsonUtf8Response(buildReleaseJson('v1.0.2+3')),
          ),
        );

        final (controller, db) = await createController(
          updateService: updateService,
          autoCheck: true,
        );
        addTearDown(() async {
          controller.dispose();
          await db.close();
        });

        await tester.pumpWidget(
          ObtikApp(controller: controller, showLaunchDisclaimer: false),
        );
        await tester.pumpAndSettle();

        // Doğrudan Ana Ekrandaki 'Güncelle' butonuna bas -> otomatik indirir ve izin ekranına düşer
        await tester.tap(find.byKey(const Key('home_update_now_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('update_open_permission_button')), findsOneWidget);
        expect(bridge.installedPaths, isEmpty);

        await tester.tap(find.byKey(const Key('update_open_permission_button')));
        await tester.pumpAndSettle();
        expect(bridge.openSettingsCount, 1);

        // Kullanıcı Android ayarlarından izni verdiğinde 'İzni Verdim, Güncellemeyi Kur' kurulumu başlatır
        bridge.canInstall = true;
        await tester.tap(find.byKey(const Key('update_install_button')));
        await tester.pumpAndSettle();
        expect(bridge.installedPaths, hasLength(1));
      },
    );

    testWidgets(
      'Güncelleme yokken ana ekranda Güncelle kartı çıkmaz; Ayarlardan manuel denetim "Uygulamanız güncel" der',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final bridge = _WidgetFakeUpdateBridge(
          installed: const InstalledAppVersion(versionName: '1.0.0', buildNumber: 1),
          cacheDir: '/tmp/obtik_cache',
          canInstall: true,
        );
        final updateService = AppUpdateService(
          logger: DiagnosticLogger(),
          platformBridge: bridge,
          httpClient: MockClient(
            (_) async => jsonUtf8Response(buildReleaseJson('v1.0.0+1')),
          ),
        );

        final (controller, db) = await createController(
          updateService: updateService,
          autoCheck: true,
        );
        addTearDown(() async {
          controller.dispose();
          await db.close();
        });

        await tester.pumpWidget(
          ObtikApp(controller: controller, showLaunchDisclaimer: false),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('home_update_banner_card')), findsNothing);
        expect(find.byKey(const Key('home_update_compact_badge')), findsNothing);

        // Ayarlar / Hakkında -> Güncellemeleri Denetle
        await tester.tap(find.byKey(const Key('top_left_fuel_settings_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('settings_installed_version_text')), findsOneWidget);
        expect(find.textContaining('v1.0.0 (Yapı 1)'), findsOneWidget);

        await Scrollable.ensureVisible(
          tester.element(find.byKey(const Key('settings_check_updates_button'))),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings_check_updates_button')));
        await tester.pumpAndSettle();

        expect(find.textContaining('Uygulamanız güncel'), findsOneWidget);
      },
    );
  });
}
