import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/features/app_update/models/app_update_models.dart';
import 'package:obtik/features/app_update/services/apk_stream_downloader.dart';
import 'package:obtik/features/app_update/services/app_update_platform_bridge.dart';
import 'package:obtik/features/app_update/services/app_update_service.dart';
import 'package:obtik/features/app_update/services/sha256_stream_hasher.dart';

class _FakeUpdateBridge implements AppUpdatePlatformBridge {
  _FakeUpdateBridge({
    required this.installed,
    required this.cacheDir,
  });

  InstalledAppVersion installed;
  final String cacheDir;
  bool canInstall = true;
  final List<String> installedApkPaths = <String>[];
  int openSettingsCalls = 0;

  @override
  Future<InstalledAppVersion> getInstalledAppVersion() async => installed;

  @override
  Future<String?> getUpdateCacheDir() async => cacheDir;

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<bool> openUnknownSourcesSettings() async {
    openSettingsCalls++;
    return true;
  }

  @override
  Future<bool> installApk(String filePath) async {
    installedApkPaths.add(filePath);
    return true;
  }
}

void main() {
  group('Semantik sürüm ve versionCode karşılaştırması', () {
    test('1.0.0+1 < 1.0.1+2, 1.0.0+1 < 1.0.0+2, eşit ve eski sürümler doğru ayrışır', () {
      const installed = InstalledAppVersion(versionName: '1.0.0', buildNumber: 1);
      final base = SemanticAppVersion.fromInstalled(installed)!;

      expect(SemanticAppVersion.tryParse('v1.0.1+2')!.isNewerThan(base), isTrue);
      expect(SemanticAppVersion.tryParse('v1.0.1')!.isNewerThan(base), isTrue);
      expect(SemanticAppVersion.tryParse('1.0.0+2')!.isNewerThan(base), isTrue);
      expect(SemanticAppVersion.tryParse('v2.0.0')!.isNewerThan(base), isTrue);

      // Eşit sürüm -> güncelleme yok
      expect(SemanticAppVersion.tryParse('v1.0.0+1')!.isNewerThan(base), isFalse);
      expect(SemanticAppVersion.tryParse('v1.0.0')!.isNewerThan(base), isFalse);

      // Eski sürüm -> güncelleme yok
      expect(SemanticAppVersion.tryParse('v0.9.9+99')!.isNewerThan(base), isFalse);
      expect(SemanticAppVersion.tryParse('1.0.0+0')!.isNewerThan(base), isFalse);

      // Bozuk / geçersiz etiketler çökmeden null döner
      expect(SemanticAppVersion.tryParse(''), isNull);
      expect(SemanticAppVersion.tryParse('invalid-tag'), isNull);
      expect(SemanticAppVersion.tryParse('v1'), isNull);
    });

    test('Sha256StreamHasher standart NIST vektörlerini ve çoklu parça akışını birebir doğrular', () {
      expect(
        Sha256StreamHasher.hashBytes(const []),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        Sha256StreamHasher.hashBytes(utf8.encode('abc')),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );

      // Çok parçalı akış == tek seferlik özet
      final payload = Uint8List.fromList(List<int>.generate(200000, (i) => (i * 37) & 0xFF));
      final streamHasher = Sha256StreamHasher();
      for (var off = 0; off < payload.length; off += 4093) {
        final end = (off + 4093).clamp(0, payload.length);
        streamHasher.add(payload.sublist(off, end));
      }
      expect(streamHasher.digestHex(), Sha256StreamHasher.hashBytes(payload));
    });

    test('parseGitHubReleaseJson yalnızca .apk ve eşleşen .sha256 varlığını seçer; draft/prerelease atlar', () {
      final raw = jsonEncode({
        'tag_name': 'v1.0.1+2',
        'name': 'Obtik v1.0.1',
        'body': '- Performans iyileştirmeleri',
        'draft': false,
        'prerelease': false,
        'assets': [
          {
            'name': 'source-bundle.zip',
            'size': 50000,
            'browser_download_url': 'https://example.invalid/source.zip',
          },
          {
            'name': 'obtik-v1.0.1.apk',
            'size': 12345678,
            'browser_download_url': 'https://example.invalid/obtik-v1.0.1.apk',
          },
          {
            'name': 'obtik-v1.0.1.apk.sha256',
            'size': 90,
            'browser_download_url': 'https://example.invalid/obtik-v1.0.1.apk.sha256',
          },
        ],
      });
      final info = AppUpdateService.parseGitHubReleaseJson(raw);
      expect(info, isNotNull);
      expect(info!.apkAssetName, 'obtik-v1.0.1.apk');
      expect(info.sha256AssetUrl, endsWith('.sha256'));
      expect(info.version.coreString, '1.0.1');
      expect(info.version.buildNumber, 2);

      final draftJson = jsonEncode({
        'tag_name': 'v1.0.2',
        'draft': true,
        'assets': [
          {
            'name': 'obtik-v1.0.2.apk',
            'size': 1000,
            'browser_download_url': 'https://example.invalid/obtik.apk',
          },
        ],
      });
      expect(AppUpdateService.parseGitHubReleaseJson(draftJson), isNull);
    });
  });

  group('Yerel Mock HttpServer ile Uçtan Uca İndirme, 302 Yönlendirme, SHA-256 ve İptal', () {
    late HttpServer server;
    late Directory tempDir;
    late Uint8List fakeApkBytes;
    late String validSha256;
    bool serveWrongSha = false;
    bool slowStreamForCancel = false;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('obtik_update_test_');
      fakeApkBytes = Uint8List.fromList(
        List<int>.generate(262144, (i) => (i * 19 + 7) & 0xFF),
      );
      validSha256 = Sha256StreamHasher.hashBytes(fakeApkBytes);
      serveWrongSha = false;
      slowStreamForCancel = false;

      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((HttpRequest req) async {
        final baseUrl = 'http://${server.address.address}:${server.port}';
        final path = req.uri.path;

        if (path == '/releases/latest') {
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(
              jsonEncode({
                'tag_name': 'v1.0.1+2',
                'name': 'Obtik v1.0.1',
                'body': 'Yeni sürüm notları',
                'draft': false,
                'prerelease': false,
                'assets': [
                  {
                    'name': 'obtik-v1.0.1.apk',
                    'size': fakeApkBytes.length,
                    'browser_download_url': '$baseUrl/redirect/obtik-v1.0.1.apk',
                  },
                  {
                    'name': 'obtik-v1.0.1.apk.sha256',
                    'size': 85,
                    'browser_download_url': '$baseUrl/cdn/obtik-v1.0.1.apk.sha256',
                  },
                ],
              }),
            );
          await req.response.close();
          return;
        }

        if (path == '/redirect/obtik-v1.0.1.apk') {
          req.response.statusCode = HttpStatus.found;
          req.response.headers.set(
            HttpHeaders.locationHeader,
            '$baseUrl/cdn/obtik-v1.0.1.apk',
          );
          await req.response.close();
          return;
        }

        if (path == '/cdn/obtik-v1.0.1.apk') {
          req.response.statusCode = HttpStatus.ok;
          req.response.headers.contentLength = fakeApkBytes.length;
          req.response.headers.contentType = ContentType.binary;
          const chunkSize = 16384;
          for (var off = 0; off < fakeApkBytes.length; off += chunkSize) {
            if (slowStreamForCancel) {
              await Future<void>.delayed(const Duration(milliseconds: 60));
            }
            try {
              req.response.add(
                fakeApkBytes.sublist(
                  off,
                  (off + chunkSize).clamp(0, fakeApkBytes.length),
                ),
              );
              await req.response.flush();
            } catch (_) {
              break;
            }
          }
          try {
            await req.response.close();
          } catch (_) {}
          return;
        }

        if (path == '/cdn/obtik-v1.0.1.apk.sha256') {
          final hashOut = serveWrongSha ? ('0' * 64) : validSha256;
          req.response
            ..statusCode = HttpStatus.ok
            ..write('$hashOut  obtik-v1.0.1.apk\n');
          await req.response.close();
          return;
        }

        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('302 yönlendirmeli akışlı APK indirme, canlı ilerleme, SHA-256 doğrulama ve önbellek temizliği', () async {
      final baseUrl = 'http://${server.address.address}:${server.port}';
      final bridge = _FakeUpdateBridge(
        installed: const InstalledAppVersion(versionName: '1.0.0', buildNumber: 1),
        cacheDir: tempDir.path,
      );
      final service = AppUpdateService(
        logger: DiagnosticLogger(),
        platformBridge: bridge,
        downloader: const ApkStreamDownloader(),
        latestReleaseUri: Uri.parse('$baseUrl/releases/latest'),
      );
      addTearDown(service.dispose);

      final check = await service.checkForUpdate();
      expect(check.hasUpdate, isTrue);
      expect(check.availableRelease!.displayVersion, 'v1.0.1+2');

      final progressEvents = <int>[];
      var verifyCalled = false;
      final artifact = await service.downloadReleaseApk(
        release: check.availableRelease!,
        onProgress: (rec, tot, bps) => progressEvents.add(rec),
        onVerifyingSha256: () => verifyCalled = true,
      );

      expect(verifyCalled, isTrue);
      expect(artifact.sha256VerifiedAgainstRemote, isTrue);
      expect(artifact.computedSha256, validSha256);
      expect(artifact.fileSizeBytes, fakeApkBytes.length);
      expect(File(artifact.filePath).existsSync(), isTrue);
      expect(progressEvents.last, fakeApkBytes.length);

      // Eski önbellek APK temizliği
      final removed = await service.cleanupStaleCacheApks();
      expect(removed, 1);
      expect(File(artifact.filePath).existsSync(), isFalse);
    });

    test('SHA-256 uyuşmazlığında kurulum engellenir ve bozuk dosya diskten silinir', () async {
      serveWrongSha = true;
      final baseUrl = 'http://${server.address.address}:${server.port}';
      final bridge = _FakeUpdateBridge(
        installed: const InstalledAppVersion(versionName: '1.0.0', buildNumber: 1),
        cacheDir: tempDir.path,
      );
      final service = AppUpdateService(
        logger: DiagnosticLogger(),
        platformBridge: bridge,
        latestReleaseUri: Uri.parse('$baseUrl/releases/latest'),
      );
      addTearDown(service.dispose);

      final check = await service.checkForUpdate();
      await expectLater(
        () => service.downloadReleaseApk(release: check.availableRelease!),
        throwsA(isA<UpdateIntegrityException>()),
      );

      final remaining = tempDir.listSync();
      expect(remaining, isEmpty, reason: 'Bozuk APK/part dosyası diskten temizlenmelidir.');
    });

    test('İndirme ortasında CancelToken ile iptal edildiğinde yarım dosya temizlenir', () async {
      slowStreamForCancel = true;
      final baseUrl = 'http://${server.address.address}:${server.port}';
      final bridge = _FakeUpdateBridge(
        installed: const InstalledAppVersion(versionName: '1.0.0', buildNumber: 1),
        cacheDir: tempDir.path,
      );
      final service = AppUpdateService(
        logger: DiagnosticLogger(),
        platformBridge: bridge,
        latestReleaseUri: Uri.parse('$baseUrl/releases/latest'),
      );
      addTearDown(service.dispose);

      final check = await service.checkForUpdate();
      final cancelToken = UpdateCancelToken();

      await expectLater(
        () => service.downloadReleaseApk(
          release: check.availableRelease!,
          cancelToken: cancelToken,
          onProgress: (rec, tot, bps) {
            if (rec > 0) cancelToken.cancel();
          },
        ),
        throwsA(isA<UpdateCancelledException>()),
      );

      final remaining = tempDir.listSync();
      expect(remaining, isEmpty, reason: 'İptal edilen .part dosyası silinmelidir.');
    });

    test('Çevrimdışı / HTTP 403 hız sınırı / zaman aşımında çökmeden sessiz geçiş yapar', () async {
      final bridge = _FakeUpdateBridge(
        installed: const InstalledAppVersion(versionName: '1.0.0', buildNumber: 1),
        cacheDir: tempDir.path,
      );

      final rateLimited = AppUpdateService(
        logger: DiagnosticLogger(),
        platformBridge: bridge,
        httpClient: MockClient((_) async => http.Response('rate limit', 403)),
      );
      final r1 = await rateLimited.checkForUpdate();
      expect(r1.hasUpdate, isFalse);
      expect(r1.reachable, isFalse);

      final timedOut = AppUpdateService(
        logger: DiagnosticLogger(),
        platformBridge: bridge,
        apiTimeout: const Duration(milliseconds: 50),
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return http.Response('{}', 200);
        }),
      );
      final r2 = await timedOut.checkForUpdate();
      expect(r2.hasUpdate, isFalse);
      expect(r2.reachable, isFalse);
    });
  });
}
