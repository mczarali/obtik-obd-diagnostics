/// Kurulu uygulama sürümü (`PackageManager` üzerinden okunan gerçek `versionName` + `versionCode`).
class InstalledAppVersion {
  const InstalledAppVersion({
    required this.versionName,
    required this.buildNumber,
  });

  final String versionName;
  final int buildNumber;

  String get displayLabel => 'v$versionName (Yapı $buildNumber)';
  String get shortLabel => 'v$versionName';

  @override
  String toString() => '$versionName+$buildNumber';
}

/// Semantik sürüm (major.minor.patch) + isteğe bağlı yapı numarası (`+build`) ayrıştırıcısı ve karşılaştırıcısı.
class SemanticAppVersion implements Comparable<SemanticAppVersion> {
  const SemanticAppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.buildNumber,
  });

  final int major;
  final int minor;
  final int patch;
  final int? buildNumber;

  static final RegExp _pattern = RegExp(
    r'^[vV]?(\d+)\.(\d+)(?:\.(\d+))?(?:-[0-9A-Za-z.\-]+)?(?:\+(\d+))?$',
  );

  /// `v1.0.1`, `1.0.1+2`, `v2.3.0-beta.1+5` gibi etiketleri güvenle ayrıştırır.
  /// Bozuk veya tanınmayan etiketlerde istisna fırlatmak yerine `null` döner.
  static SemanticAppVersion? tryParse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final match = _pattern.firstMatch(trimmed);
    if (match == null) return null;
    final major = int.tryParse(match.group(1)!);
    final minor = int.tryParse(match.group(2)!);
    final patch = match.group(3) != null ? int.tryParse(match.group(3)!) : 0;
    final build = match.group(4) != null ? int.tryParse(match.group(4)!) : null;
    if (major == null || minor == null || patch == null) return null;
    return SemanticAppVersion(
      major: major,
      minor: minor,
      patch: patch,
      buildNumber: build,
    );
  }

  /// Kurulu [InstalledAppVersion] bilgisinden karşılaştırılabilir sürüm üretir.
  static SemanticAppVersion? fromInstalled(InstalledAppVersion installed) {
    final base = tryParse(installed.versionName);
    if (base == null) return null;
    return SemanticAppVersion(
      major: base.major,
      minor: base.minor,
      patch: base.patch,
      buildNumber: installed.buildNumber,
    );
  }

  String get coreString => '$major.$minor.$patch';

  @override
  int compareTo(SemanticAppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    if (buildNumber != null && other.buildNumber != null) {
      return buildNumber!.compareTo(other.buildNumber!);
    }
    return 0;
  }

  bool isNewerThan(SemanticAppVersion other) => compareTo(other) > 0;
}

/// GitHub Releases API'den çözümlenen APK sürüm kaydı.
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.tagName,
    required this.version,
    required this.releaseTitle,
    required this.releaseNotes,
    required this.apkAssetName,
    required this.apkDownloadUrl,
    required this.apkSizeBytes,
    this.sha256AssetUrl,
    this.publishedAt,
  });

  final String tagName;
  final SemanticAppVersion version;
  final String releaseTitle;
  final String releaseNotes;
  final String apkAssetName;
  final String apkDownloadUrl;
  final int apkSizeBytes;
  final String? sha256AssetUrl;
  final DateTime? publishedAt;

  String get displayVersion =>
      version.buildNumber != null
          ? 'v${version.coreString}+${version.buildNumber}'
          : 'v${version.coreString}';

  String get formattedApkSize {
    if (apkSizeBytes <= 0) return 'Bilinmiyor';
    final mb = apkSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

enum AppUpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  verifyingSha256,
  needsInstallPermission,
  readyToInstall,
  installing,
  cancelled,
  error,
}

/// Uygulama içi indirme ve kurulum akışının anlık ilerleme durumu.
class AppUpdateState {
  const AppUpdateState({
    this.phase = AppUpdatePhase.idle,
    this.release,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.bytesPerSecond = 0,
    this.localApkPath,
    this.verifiedSha256,
    this.messageTurkish,
  });

  final AppUpdatePhase phase;
  final AppReleaseInfo? release;
  final int receivedBytes;
  final int totalBytes;
  final double bytesPerSecond;
  final String? localApkPath;
  final String? verifiedSha256;
  final String? messageTurkish;

  double? get progressFraction {
    if (totalBytes <= 0) return null;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  int get progressPercent {
    final f = progressFraction;
    if (f == null) return 0;
    return (f * 100).round();
  }

  String get formattedDownloaded {
    final recMb = receivedBytes / (1024 * 1024);
    if (totalBytes > 0) {
      final totMb = totalBytes / (1024 * 1024);
      return '${recMb.toStringAsFixed(1)} / ${totMb.toStringAsFixed(1)} MB';
    }
    return '${recMb.toStringAsFixed(1)} MB';
  }

  String get formattedSpeed {
    if (bytesPerSecond <= 0) return '';
    if (bytesPerSecond >= 1024 * 1024) {
      return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/sn';
    }
    return '${(bytesPerSecond / 1024).toStringAsFixed(0)} KB/sn';
  }

  bool get isBusy =>
      phase == AppUpdatePhase.checking ||
      phase == AppUpdatePhase.downloading ||
      phase == AppUpdatePhase.verifyingSha256 ||
      phase == AppUpdatePhase.installing;

  AppUpdateState copyWith({
    AppUpdatePhase? phase,
    AppReleaseInfo? release,
    int? receivedBytes,
    int? totalBytes,
    double? bytesPerSecond,
    String? localApkPath,
    bool clearLocalApkPath = false,
    String? verifiedSha256,
    String? messageTurkish,
    bool clearMessage = false,
  }) {
    return AppUpdateState(
      phase: phase ?? this.phase,
      release: release ?? this.release,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      bytesPerSecond: bytesPerSecond ?? this.bytesPerSecond,
      localApkPath:
          clearLocalApkPath ? null : (localApkPath ?? this.localApkPath),
      verifiedSha256: verifiedSha256 ?? this.verifiedSha256,
      messageTurkish:
          clearMessage ? null : (messageTurkish ?? this.messageTurkish),
    );
  }
}

/// Akışlı indirmeyi anında iptal edebilen hafif iptal belirteci.
class UpdateCancelToken {
  bool _cancelled = false;
  final List<void Function()> _listeners = <void Function()>[];

  bool get isCancelled => _cancelled;

  void addListener(void Function() listener) {
    if (_cancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    for (final cb in List<void Function()>.from(_listeners)) {
      try {
        cb();
      } catch (_) {}
    }
    _listeners.clear();
  }
}

class UpdateCancelledException implements Exception {
  const UpdateCancelledException([this.message = 'İndirme iptal edildi.']);
  final String message;

  @override
  String toString() => message;
}

class UpdateIntegrityException implements Exception {
  const UpdateIntegrityException(this.messageTurkish);
  final String messageTurkish;

  @override
  String toString() => messageTurkish;
}
