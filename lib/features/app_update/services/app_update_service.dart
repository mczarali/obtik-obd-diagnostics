import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/logging/diagnostic_logger.dart';
import '../models/app_update_models.dart';
import 'apk_stream_downloader.dart';
import 'app_update_platform_bridge.dart';

/// Sürüm kontrol sonucu.
class UpdateCheckResult {
  const UpdateCheckResult({
    required this.installedVersion,
    this.availableRelease,
    this.reachable = true,
    this.statusMessageTurkish = '',
  });

  final InstalledAppVersion installedVersion;
  final AppReleaseInfo? availableRelease;
  final bool reachable;
  final String statusMessageTurkish;

  bool get hasUpdate => availableRelease != null;
}

/// Herkese açık GitHub Releases API üzerinden yeni APK sürümü denetleyen,
/// tarayıcıya veya Android DownloadManager'a yönlendirmeden uygulama içinde
/// akışla indirip SHA-256 doğrulamalı yerel kurulumu yöneten güncelleme servisi.
class AppUpdateService {
  AppUpdateService({
    required this.logger,
    AppUpdatePlatformBridge? platformBridge,
    ApkStreamDownloader? downloader,
    http.Client? httpClient,
    Uri? latestReleaseUri,
    this.apiTimeout = const Duration(seconds: 6),
  })  : _platform =
            platformBridge ?? const MethodChannelAppUpdatePlatformBridge(),
        _downloader = downloader ?? const ApkStreamDownloader(),
        _httpClient = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        latestReleaseUri = latestReleaseUri ?? defaultLatestReleaseUri;

  static const String defaultOwner = 'mczarali';
  static const String defaultRepo = 'obtik-obd-diagnostics';
  static final Uri defaultLatestReleaseUri = Uri.parse(
    'https://api.github.com/repos/$defaultOwner/$defaultRepo/releases/latest',
  );

  final DiagnosticLogger logger;
  final AppUpdatePlatformBridge _platform;
  final ApkStreamDownloader _downloader;
  final http.Client _httpClient;
  final bool _ownsClient;
  final Uri latestReleaseUri;
  final Duration apiTimeout;

  Future<InstalledAppVersion> readInstalledVersion() =>
      _platform.getInstalledAppVersion();

  /// Açılışta önceki kurulumlardan kalan eski önbellek APK artıklarını temizler.
  Future<int> cleanupStaleCacheApks() async {
    try {
      final dir = await _platform.getUpdateCacheDir();
      if (dir == null || dir.isEmpty) return 0;
      return await _downloader.cleanupStaleApks(dir);
    } catch (_) {
      return 0;
    }
  }

  /// GitHub Releases API (`releases/latest`) üzerinden yeni APK sürümü kontrol eder.
  ///
  /// İnternet yokluğu, zaman aşımı veya HTTP 403/404/429 durumlarında asla çökmez;
  /// `reachable: false` döner (sessiz başlangıç kontrolünde kullanıcıyı bölmez).
  Future<UpdateCheckResult> checkForUpdate() async {
    final installed = await _platform.getInstalledAppVersion();
    final installedSemver = SemanticAppVersion.fromInstalled(installed);
    if (installedSemver == null) {
      return UpdateCheckResult(
        installedVersion: installed,
        reachable: false,
        statusMessageTurkish: 'Kurulu sürüm bilgisi okunamadı.',
      );
    }

    try {
      final response = await _httpClient.get(
        latestReleaseUri,
        headers: const <String, String>{
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'Obtik-Android-Updater/1.0',
        },
      ).timeout(apiTimeout);

      if (response.statusCode == 404) {
        return UpdateCheckResult(
          installedVersion: installed,
          reachable: true,
          statusMessageTurkish:
              'Uygulamanız güncel (${installed.displayLabel}).',
        );
      }

      if (response.statusCode == 403 || response.statusCode == 429) {
        logger.warn(
          'Güncelleme',
          'GitHub API hız sınırı / erişim uyarısı (HTTP ${response.statusCode}).',
        );
        return UpdateCheckResult(
          installedVersion: installed,
          reachable: false,
          statusMessageTurkish:
              'Güncelleme sunucusu geçici olarak meşgul (HTTP ${response.statusCode}). Lütfen biraz sonra tekrar deneyin.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return UpdateCheckResult(
          installedVersion: installed,
          reachable: false,
          statusMessageTurkish:
              'Güncelleme kontrol edilemedi (HTTP ${response.statusCode}).',
        );
      }

      final decodedBody = utf8.decode(response.bodyBytes, allowMalformed: true);
      final release = parseGitHubReleaseJson(decodedBody);
      if (release == null) {
        return UpdateCheckResult(
          installedVersion: installed,
          reachable: true,
          statusMessageTurkish:
              'Uygulamanız güncel (${installed.displayLabel}).',
        );
      }

      if (release.version.isNewerThan(installedSemver)) {
        return UpdateCheckResult(
          installedVersion: installed,
          availableRelease: release,
          reachable: true,
          statusMessageTurkish:
              'Yeni sürüm mevcut: ${release.displayVersion} (${release.formattedApkSize}).',
        );
      }

      return UpdateCheckResult(
        installedVersion: installed,
        reachable: true,
        statusMessageTurkish:
            'Uygulamanız güncel (${installed.displayLabel}).',
      );
    } on TimeoutException {
      logger.warn('Güncelleme', 'Sürüm kontrolü zaman aşımına uğradı.');
      return UpdateCheckResult(
        installedVersion: installed,
        reachable: false,
        statusMessageTurkish:
            'Güncelleme sunucusuna ulaşılamadı (zaman aşımı). İnternet bağlantınızı kontrol edin.',
      );
    } catch (e) {
      logger.warn('Güncelleme', 'Sürüm kontrolü atlandı: $e');
      return UpdateCheckResult(
        installedVersion: installed,
        reachable: false,
        statusMessageTurkish:
            'Güncelleme sunucusuna şu an ulaşılamıyor. İnternet bağlantınızı kontrol edin.',
      );
    }
  }

  /// GitHub Releases JSON yanıtından yalnızca `.apk` varlığını ve eşleşen `.sha256`
  /// dosyasını ayrıştırır (draft veya prerelease kayıtlarını atlar).
  static AppReleaseInfo? parseGitHubReleaseJson(String rawBody) {
    final decoded = jsonDecode(rawBody);
    if (decoded is! Map<String, dynamic>) return null;
    if (decoded['draft'] == true || decoded['prerelease'] == true) {
      return null;
    }
    final tagName = (decoded['tag_name'] as String?)?.trim() ?? '';
    final parsedVer = SemanticAppVersion.tryParse(tagName);
    if (parsedVer == null) return null;

    final rawAssets = decoded['assets'];
    if (rawAssets is! List) return null;

    Map<String, dynamic>? apkAsset;
    final shaAssets = <String, String>{};

    for (final item in rawAssets) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final name = (map['name'] as String?)?.trim() ?? '';
      final url = (map['browser_download_url'] as String?)?.trim() ?? '';
      if (name.isEmpty || url.isEmpty) continue;
      final lower = name.toLowerCase();
      if (lower.endsWith('.apk') && apkAsset == null) {
        apkAsset = map;
      } else if (lower.endsWith('.sha256')) {
        shaAssets[lower] = url;
      }
    }

    if (apkAsset == null) return null;

    final apkName = (apkAsset['name'] as String).trim();
    final apkUrl = (apkAsset['browser_download_url'] as String).trim();
    final apkSize = (apkAsset['size'] as num?)?.toInt() ?? 0;

    final exactShaKey = '${apkName.toLowerCase()}.sha256';
    final shaUrl = shaAssets[exactShaKey] ??
        (shaAssets.isNotEmpty ? shaAssets.values.first : null);

    final releaseTitle = ((decoded['name'] as String?)?.trim().isNotEmpty == true)
        ? (decoded['name'] as String).trim()
        : tagName;
    final releaseNotes = ((decoded['body'] as String?)?.trim() ?? '');
    final publishedAt = DateTime.tryParse(
      (decoded['published_at'] as String?) ?? '',
    );

    return AppReleaseInfo(
      tagName: tagName,
      version: parsedVer,
      releaseTitle: releaseTitle,
      releaseNotes: releaseNotes,
      apkAssetName: apkName,
      apkDownloadUrl: apkUrl,
      apkSizeBytes: apkSize,
      sha256AssetUrl: shaUrl,
      publishedAt: publishedAt,
    );
  }

  /// APK'yı doğrudan uygulama içi özel önbellek dizinine (`cacheDir/updates`) akışla indirir
  /// ve varsa `.sha256` özetini doğrular.
  Future<DownloadedApkArtifact> downloadReleaseApk({
    required AppReleaseInfo release,
    UpdateCancelToken? cancelToken,
    ApkDownloadProgressCallback? onProgress,
    void Function()? onVerifyingSha256,
  }) async {
    final cacheDir = await _platform.getUpdateCacheDir();
    if (cacheDir == null || cacheDir.isEmpty) {
      throw StateError(
        'Uygulama içi güncelleme dizini yalnızca Android cihazlarda kullanılabilir.',
      );
    }
    return _downloader.downloadApk(
      downloadUri: Uri.parse(release.apkDownloadUrl),
      cacheDirPath: cacheDir,
      expectedSizeBytes: release.apkSizeBytes,
      sha256Uri: release.sha256AssetUrl != null
          ? Uri.parse(release.sha256AssetUrl!)
          : null,
      cancelToken: cancelToken,
      onProgress: onProgress,
      onVerifyingSha256: onVerifyingSha256,
    );
  }

  Future<bool> canRequestPackageInstalls() =>
      _platform.canRequestPackageInstalls();

  Future<bool> openUnknownSourcesSettings() =>
      _platform.openUnknownSourcesSettings();

  Future<bool> installApk(String localApkPath) =>
      _platform.installApk(localApkPath);

  void dispose() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }
}
