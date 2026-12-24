import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/app_update_models.dart';

/// Yerel Android APK güncelleme köprüsü arayüzü (testlerde sahte köprü enjekte edilebilir).
abstract interface class AppUpdatePlatformBridge {
  Future<InstalledAppVersion> getInstalledAppVersion();
  Future<String?> getUpdateCacheDir();
  Future<bool> canRequestPackageInstalls();
  Future<bool> openUnknownSourcesSettings();
  Future<bool> installApk(String filePath);
}

/// Android `AppUpdateBridge.kt` ile haberleşen varsayılan MethodChannel uygulaması.
/// Android dışı ortamlarda (Web/masaüstü/test) çökmeden güvenli yedek döner.
class MethodChannelAppUpdatePlatformBridge implements AppUpdatePlatformBridge {
  const MethodChannelAppUpdatePlatformBridge({
    this.channel = const MethodChannel('com.zaralioglu.obtik/app_update'),
    this.fallbackVersion = const InstalledAppVersion(
      versionName: '1.0.0',
      buildNumber: 1,
    ),
  });

  final MethodChannel channel;
  final InstalledAppVersion fallbackVersion;

  @override
  Future<InstalledAppVersion> getInstalledAppVersion() async {
    if (kIsWeb) return fallbackVersion;
    try {
      final raw = await channel.invokeMapMethod<String, dynamic>(
        'getInstalledAppVersion',
      );
      if (raw == null) return fallbackVersion;
      final name = (raw['versionName'] as String?)?.trim();
      final code = (raw['versionCode'] as num?)?.toInt();
      if (name == null || name.isEmpty || code == null) return fallbackVersion;
      return InstalledAppVersion(versionName: name, buildNumber: code);
    } on MissingPluginException {
      return fallbackVersion;
    } on PlatformException {
      return fallbackVersion;
    }
  }

  @override
  Future<String?> getUpdateCacheDir() async {
    if (kIsWeb) return null;
    try {
      return await channel.invokeMethod<String>('getUpdateCacheDir');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    if (kIsWeb) return false;
    try {
      return (await channel.invokeMethod<bool>('canRequestPackageInstalls')) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> openUnknownSourcesSettings() async {
    if (kIsWeb) return false;
    try {
      return (await channel.invokeMethod<bool>('openUnknownSourcesSettings')) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> installApk(String filePath) async {
    if (kIsWeb) return false;
    final ok = await channel.invokeMethod<bool>(
      'installApk',
      <String, dynamic>{'filePath': filePath},
    );
    return ok ?? false;
  }
}
