import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_environment.dart';

/// Şifreli anahtar-değer deposu soyutlaması (Android Keystore / iOS Keychain / Test).
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Platform yerel güvenli depolama adaptörü.
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Birim ve entegrasyon testleri için bellek içi güvenli depo uyarlaması.
class InMemorySecureKeyValueStore implements SecureKeyValueStore {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> write(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _store.remove(key);
  }
}

/// Yapay zekâ istek kategorileri — sıfır israf API yönetişimi için kullanılır.
enum AiRequestCategory {
  /// Deterministik: canlı sensör dönüştürme, birim çevrimi. (API YASAK)
  staticPidDecoding,

  /// Deterministik: gösterge çizimi ve eşik rengi hesaplama. (API YASAK)
  liveGaugeRendering,

  /// Deterministik: TL yakıt maliyeti biriktirme. (API YASAK)
  fuelCostCalculation,

  /// Deterministik: araç ideal değer aralığı kontrolü. (API YASAK)
  basicThresholdCheck,

  /// Deterministik: araç teknik katalog sorgusu. (API YASAK)
  vehicleSpecLookup,

  /// Akıllı sentez: sürüş sonu sıkıştırılmış telemetri analizi. (API İZİNLİ)
  postDriveSynthesis,

  /// Akıllı sentez: çoklu sensör ve arıza kodu kök neden korelasyonu. (API İZİNLİ)
  multiSensorCorrelation,

  /// Akıllı sentez: araç marka/motor bazlı topluluk çözüm özeti. (API İZİNLİ)
  vehicleCommunityRootCause,
}

/// Yapay zekâ API çağrısı izin sonucu.
class ApiGateDecision {
  const ApiGateDecision({
    required this.allowed,
    required this.reasonTurkish,
  });

  final bool allowed;
  final String reasonTurkish;
}

/// Yapay zekâ proje yapılandırma özeti.
class AiProjectConfig {
  const AiProjectConfig({
    required this.hasApiKey,
    required this.maskedApiKey,
    required this.projectName,
    required this.projectNumber,
    required this.model,
  });

  final bool hasApiKey;
  final String maskedApiKey;
  final String projectName;
  final String projectNumber;
  final String model;
}

/// API anahtarı güvenliği ve sıfır israf API yönetişim katmanı.
class SecureConfigService {
  SecureConfigService({
    required this._store,
    this._environment = const AppEnvironment(),
  });

  static const String _keyApiKey = 'obtik_ai_api_key';
  static const String _keyProjectName = 'obtik_ai_project_name';
  static const String _keyProjectNumber = 'obtik_ai_project_number';
  static const String _keyModel = 'obtik_ai_model';
  static const String _keyUserClearedFlag = 'obtik_ai_user_cleared';

  final SecureKeyValueStore _store;
  final AppEnvironment _environment;

  DateTime? _lastRemoteCallAt;
  final Duration _minCallInterval = const Duration(seconds: 20);

  /// Derleme zamanında sağlanmış anahtar varsa ve kullanıcı tarafından bilinçli
  /// silinmediyse şifreli Keystore/Keychain deposuna güvenli şekilde mühürler.
  Future<void> initializeAndSeedIfPresent() async {
    final clearedFlag = await _store.read(_keyUserClearedFlag);
    final existingKey = await _store.read(_keyApiKey);

    if ((existingKey == null || existingKey.trim().isEmpty) &&
        clearedFlag != 'true' &&
        _environment.hasBuildTimeApiKey) {
      await _store.write(_keyApiKey, _environment.buildTimeApiKey.trim());
    }

    if (_environment.projectName.trim().isNotEmpty) {
      final existingProj = await _store.read(_keyProjectName);
      if (existingProj == null || existingProj.trim().isEmpty) {
        await _store.write(_keyProjectName, _environment.projectName.trim());
      }
    }

    if (_environment.projectNumber.trim().isNotEmpty) {
      final existingNum = await _store.read(_keyProjectNumber);
      if (existingNum == null || existingNum.trim().isNotEmpty == false) {
        await _store.write(
          _keyProjectNumber,
          _environment.projectNumber.trim(),
        );
      }
    }

    final existingModel = await _store.read(_keyModel);
    if (existingModel == null || existingModel.trim().isEmpty) {
      await _store.write(_keyModel, _environment.aiModel.trim());
    }
  }

  /// Saklanan ham API anahtarını yalnızca yetkili istemci katmanına döndürür.
  Future<String?> getApiKey() async {
    final value = await _store.read(_keyApiKey);
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  /// Yeni API anahtarını şifreli depoya yazar.
  Future<void> setApiKey(String rawKey) async {
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('API anahtarı boş olamaz.');
    }
    await _store.delete(_keyUserClearedFlag);
    await _store.write(_keyApiKey, trimmed);
  }

  /// API anahtarını güvenli depodan kalıcı olarak kaldırır.
  Future<void> clearApiKey() async {
    await _store.delete(_keyApiKey);
    await _store.write(_keyUserClearedFlag, 'true');
  }

  Future<bool> hasApiKey() async => (await getApiKey()) != null;

  /// Loglarda ve ayar ekranlarında güvenli gösterim için anahtarı maskeler.
  static String maskSecret(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Tanımlı Değil';
    final value = raw.trim();
    if (value.length <= 8) return '••••••••';
    final prefix = value.substring(0, 4);
    final suffix = value.substring(value.length - 4);
    return '$prefix••••••$suffix';
  }

  Future<AiProjectConfig> getProjectConfig() async {
    final apiKey = await getApiKey();
    final projectName = (await _store.read(_keyProjectName)) ??
        _environment.projectName;
    final projectNumber = (await _store.read(_keyProjectNumber)) ??
        _environment.projectNumber;
    final model = (await _store.read(_keyModel)) ?? _environment.aiModel;

    return AiProjectConfig(
      hasApiKey: apiKey != null,
      maskedApiKey: maskSecret(apiKey),
      projectName: projectName.isEmpty ? 'Tanımlı Değil' : projectName,
      projectNumber: projectNumber.isEmpty ? 'Tanımlı Değil' : projectNumber,
      model: model.isEmpty ? 'gemini-2.5-flash' : model,
    );
  }

  /// Sıfır İsraf API Politikası: Yerel hesaplanabilen işleri kesin olarak reddeder,
  /// yalnızca sıkıştırılmış akıllı sentez çağrılarına izin verir.
  Future<ApiGateDecision> evaluateRemoteAiAccess({
    required AiRequestCategory category,
    int compressedSampleCount = 0,
    bool isCompressedPayload = false,
    DateTime? now,
  }) async {
    switch (category) {
      case AiRequestCategory.staticPidDecoding:
      case AiRequestCategory.liveGaugeRendering:
      case AiRequestCategory.fuelCostCalculation:
      case AiRequestCategory.basicThresholdCheck:
      case AiRequestCategory.vehicleSpecLookup:
        return const ApiGateDecision(
          allowed: false,
          reasonTurkish:
              'Bu işlem yerel deterministik motor tarafından sıfır API maliyetiyle çözülmelidir.',
        );
      case AiRequestCategory.postDriveSynthesis:
      case AiRequestCategory.multiSensorCorrelation:
      case AiRequestCategory.vehicleCommunityRootCause:
        break;
    }

    if (!await hasApiKey()) {
      return const ApiGateDecision(
        allowed: false,
        reasonTurkish:
            'Kayıtlı yapay zekâ API anahtarı bulunamadı; yerel teşhis motoru kullanılacak.',
      );
    }

    if (category == AiRequestCategory.postDriveSynthesis &&
        !isCompressedPayload) {
      return const ApiGateDecision(
        allowed: false,
        reasonTurkish:
            'Ham saniyelik sensör akışı doğrudan API’ye gönderilemez; önce telemetri sıkıştırılmalıdır.',
      );
    }

    if (category == AiRequestCategory.postDriveSynthesis &&
        compressedSampleCount < 5) {
      return const ApiGateDecision(
        allowed: false,
        reasonTurkish:
            'Anlamlı sürüş sentezi için yeterli veri noktası toplanmadı.',
      );
    }

    final current = now ?? DateTime.now();
    if (_lastRemoteCallAt != null &&
        current.difference(_lastRemoteCallAt!) < _minCallInterval) {
      return const ApiGateDecision(
        allowed: false,
        reasonTurkish:
            'Ardışık yapay zekâ çağrısı koruma süresi nedeniyle engellendi.',
      );
    }

    return const ApiGateDecision(
      allowed: true,
      reasonTurkish: 'Sıkıştırılmış yapay zekâ analizi onaylandı.',
    );
  }

  /// Başarılı API çağrısı zaman damgasını kaydeder.
  void markRemoteCallCompleted([DateTime? timestamp]) {
    _lastRemoteCallAt = timestamp ?? DateTime.now();
  }
}
