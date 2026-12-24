import '../models/app_update_models.dart';

typedef ApkDownloadProgressCallback = void Function(
  int receivedBytes,
  int totalBytes,
  double bytesPerSecond,
);

class DownloadedApkArtifact {
  const DownloadedApkArtifact({
    required this.filePath,
    required this.fileSizeBytes,
    required this.computedSha256,
    required this.sha256VerifiedAgainstRemote,
  });

  final String filePath;
  final int fileSizeBytes;
  final String computedSha256;
  final bool sha256VerifiedAgainstRemote;
}

/// Web önizleme ortamında derleme uyumluluğu sağlayan güvenli stub.
class ApkStreamDownloader {
  const ApkStreamDownloader({
    this.connectionTimeout = const Duration(seconds: 12),
    this.chunkIdleTimeout = const Duration(seconds: 25),
    this.userAgent = 'Obtik-Android-Updater/1.0',
  });

  final Duration connectionTimeout;
  final Duration chunkIdleTimeout;
  final String userAgent;

  static const String targetFileName = 'obtik-update.apk';

  Future<DownloadedApkArtifact> downloadApk({
    required Uri downloadUri,
    required String cacheDirPath,
    int? expectedSizeBytes,
    Uri? sha256Uri,
    UpdateCancelToken? cancelToken,
    ApkDownloadProgressCallback? onProgress,
    void Function()? onVerifyingSha256,
  }) async {
    throw UnsupportedError(
      'Uygulama içi APK kurulumu yalnızca Android cihazlarda desteklenir.',
    );
  }

  Future<int> cleanupStaleApks(String cacheDirPath) async => 0;
}
