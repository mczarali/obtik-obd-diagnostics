import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/app_update_models.dart';
import 'sha256_stream_hasher.dart';

typedef ApkDownloadProgressCallback = void Function(
  int receivedBytes,
  int totalBytes,
  double bytesPerSecond,
);

/// İndirilip doğrulanan APK çıktısı.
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

/// Android `DownloadManager` veya harici tarayıcı KULLANMADAN,
/// doğrudan Dart `HttpClient` üzerinden akışlı (streaming) APK indirici ve SHA-256 doğrulayıcı.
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

  /// GitHub Release `.apk` varlığını 302 yönlendirmelerini dahili takip ederek
  /// `cacheDir/obtik-update.apk` yoluna akışla indirir ve isteğe bağlı `.sha256` özetini doğrular.
  Future<DownloadedApkArtifact> downloadApk({
    required Uri downloadUri,
    required String cacheDirPath,
    int? expectedSizeBytes,
    Uri? sha256Uri,
    UpdateCancelToken? cancelToken,
    ApkDownloadProgressCallback? onProgress,
    void Function()? onVerifyingSha256,
  }) async {
    if (cancelToken?.isCancelled == true) {
      throw const UpdateCancelledException();
    }

    final dir = Directory(cacheDirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final partFile = File('${dir.path}${Platform.pathSeparator}$targetFileName.part');
    final finalFile = File('${dir.path}${Platform.pathSeparator}$targetFileName');
    if (await partFile.exists()) {
      await partFile.delete();
    }

    final client = HttpClient()..connectionTimeout = connectionTimeout;
    StreamSubscription<List<int>>? sub;
    IOSink? sink;
    Completer<void>? activeCompleter;

    void abortClient() {
      final c = activeCompleter;
      if (c != null && !c.isCompleted) {
        c.completeError(const UpdateCancelledException());
      }
      try {
        sub?.cancel();
      } catch (_) {}
      try {
        client.close(force: true);
      } catch (_) {}
    }

    cancelToken?.addListener(abortClient);

    try {
      final request = await client.getUrl(downloadUri);
      request.followRedirects = true;
      request.maxRedirects = 8;
      request.headers.set(HttpHeaders.userAgentHeader, userAgent);
      request.headers.set(HttpHeaders.acceptHeader, 'application/octet-stream');

      final response = await request.close().timeout(connectionTimeout);
      if (cancelToken?.isCancelled == true) {
        throw const UpdateCancelledException();
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'APK indirilemedi (HTTP ${response.statusCode}).',
          uri: downloadUri,
        );
      }

      final totalBytes = response.contentLength > 0
          ? response.contentLength
          : (expectedSizeBytes ?? 0);

      sink = partFile.openWrite();
      final hasher = Sha256StreamHasher();
      var receivedBytes = 0;
      final watch = Stopwatch()..start();
      var lastEmitMs = -1000;

      final completer = Completer<void>();
      activeCompleter = completer;
      sub = response.timeout(chunkIdleTimeout).listen(
        (chunk) {
          if (cancelToken?.isCancelled == true) {
            if (!completer.isCompleted) {
              completer.completeError(const UpdateCancelledException());
            }
            return;
          }
          sink!.add(chunk);
          hasher.add(chunk);
          receivedBytes += chunk.length;

          final nowMs = watch.elapsedMilliseconds;
          if (nowMs - lastEmitMs >= 80 ||
              (totalBytes > 0 && receivedBytes >= totalBytes)) {
            lastEmitMs = nowMs;
            final secs = nowMs / 1000.0;
            final bps = secs > 0.05 ? (receivedBytes / secs) : 0.0;
            onProgress?.call(receivedBytes, totalBytes, bps);
          }
        },
        onError: (Object err, StackTrace st) {
          if (!completer.isCompleted) {
            if (cancelToken?.isCancelled == true) {
              completer.completeError(const UpdateCancelledException());
            } else {
              completer.completeError(err, st);
            }
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            if (cancelToken?.isCancelled == true) {
              completer.completeError(const UpdateCancelledException());
            } else {
              completer.complete();
            }
          }
        },
        cancelOnError: true,
      );

      await completer.future;
      await sink.flush();
      await sink.close();
      sink = null;

      if (receivedBytes <= 0) {
        throw const UpdateIntegrityException(
          'İndirilen APK dosyası boş; indirme tamamlanamadı.',
        );
      }

      final secs = watch.elapsedMilliseconds / 1000.0;
      final finalBps = secs > 0.05 ? (receivedBytes / secs) : 0.0;
      onProgress?.call(receivedBytes, totalBytes > 0 ? totalBytes : receivedBytes, finalBps);

      final computedSha = hasher.digestHex().toLowerCase();
      var verifiedAgainstRemote = false;

      if (sha256Uri != null) {
        onVerifyingSha256?.call();
        final expectedSha = await _fetchExpectedSha256(client, sha256Uri);
        if (cancelToken?.isCancelled == true) {
          throw const UpdateCancelledException();
        }
        if (expectedSha == null) {
          throw const UpdateIntegrityException(
            'Sunucudaki SHA-256 doğrulama dosyası geçersiz formatta.',
          );
        }
        if (computedSha != expectedSha) {
          throw UpdateIntegrityException(
            'APK bütünlük doğrulaması (SHA-256) başarısız oldu! '
            'Bozuk dosya güvenlik nedeniyle silindi.',
          );
        }
        verifiedAgainstRemote = true;
      }

      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(finalFile.path);

      return DownloadedApkArtifact(
        filePath: finalFile.path,
        fileSizeBytes: receivedBytes,
        computedSha256: computedSha,
        sha256VerifiedAgainstRemote: verifiedAgainstRemote,
      );
    } catch (_) {
      try {
        await sink?.close();
      } catch (_) {}
      try {
        if (await partFile.exists()) {
          await partFile.delete();
        }
      } catch (_) {}
      rethrow;
    } finally {
      try {
        await sub?.cancel();
      } catch (_) {}
      try {
        client.close();
      } catch (_) {}
    }
  }

  Future<String?> _fetchExpectedSha256(HttpClient client, Uri sha256Uri) async {
    final req = await client.getUrl(sha256Uri);
    req.followRedirects = true;
    req.maxRedirects = 8;
    req.headers.set(HttpHeaders.userAgentHeader, userAgent);
    final resp = await req.close().timeout(connectionTimeout);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw HttpException(
        'SHA-256 doğrulama dosyası indirilemedi (HTTP ${resp.statusCode}).',
        uri: sha256Uri,
      );
    }
    final bytes = <int>[];
    await for (final chunk in resp.timeout(connectionTimeout)) {
      bytes.addAll(chunk);
      if (bytes.length > 4096) break;
    }
    final text = utf8.decode(bytes, allowMalformed: true).trim();
    final match = RegExp(r'\b([0-9a-fA-F]{64})\b').firstMatch(text);
    return match?.group(1)?.toLowerCase();
  }

  /// Eski veya yarım kalmış APK artıklarını `cacheDir/updates` altından temizler.
  Future<int> cleanupStaleApks(String cacheDirPath) async {
    final dir = Directory(cacheDirPath);
    if (!await dir.exists()) return 0;
    var removed = 0;
    await for (final entity in dir.list()) {
      if (entity is File) {
        final lower = entity.path.toLowerCase();
        if (lower.endsWith('.apk') || lower.endsWith('.part')) {
          try {
            await entity.delete();
            removed++;
          } catch (_) {}
        }
      }
    }
    return removed;
  }
}
