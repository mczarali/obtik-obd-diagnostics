import 'dart:convert';

import '../../features/ai_assistant/models/driving_assistant_models.dart';
import '../../features/dtc/models/odx_import_models.dart';
import '../../obd/models/adapter_capability_profile.dart';
import '../../obd/protocol/adapter_capability_profiler.dart';

/// Kalıcı TL yakıt maliyeti kayıt modeli.
class TlFuelLedgerRecord {
  const TlFuelLedgerRecord({
    required this.vehicleId,
    required this.accumulatedTl,
    required this.accumulatedLiters,
    required this.accumulatedKm,
    required this.lastUnitPrice,
    required this.updatedAt,
    this.lastResetAt,
  });

  final String vehicleId;
  final double accumulatedTl;
  final double accumulatedLiters;
  final double accumulatedKm;
  final double lastUnitPrice;
  final DateTime updatedAt;
  final DateTime? lastResetAt;

  double get averageTlPerKm =>
      accumulatedKm > 0.01 ? accumulatedTl / accumulatedKm : 0.0;
}

/// Araç arıza tarama / silme geçmişi satırı (v4).
class DtcHistoryRecord {
  const DtcHistoryRecord({
    required this.id,
    required this.vehicleId,
    required this.code,
    required this.status,
    required this.detectedAt,
    this.freezeFrameJson,
    this.clearedAt,
    this.ftbHex,
    this.statusByte,
    this.protocolSource = 'OBD-II',
    this.ecuAddress = '7E8',
    this.extendedDataJson,
    this.isSimulated = false,
  });

  final int id;
  final String vehicleId;
  final String code;
  final String status;
  final String? freezeFrameJson;
  final DateTime detectedAt;
  final DateTime? clearedAt;
  final String? ftbHex;
  final int? statusByte;
  final String protocolSource;
  final String ecuAddress;
  final String? extendedDataJson;
  final bool isSimulated;

  String get displayCode =>
      (ftbHex != null && ftbHex!.isNotEmpty) ? '$code-$ftbHex' : code;
}

/// Web önizlemesi için tam bellek içi `LocalDatabase` uygulaması (mobil SQLite v4 API'siyle birebir uyumlu).
class LocalDatabase {
  LocalDatabase({
    Object? databaseFactoryOverride,
    this.customPath,
  });

  static const int schemaVersion = 4;
  static const String defaultDbName = 'obtik_v1.db';

  final String? customPath;

  final List<Map<String, Object?>> _vehicles = <Map<String, Object?>>[];
  final Map<String, Map<String, Object?>> _fuelPrices =
      <String, Map<String, Object?>>{};
  final Map<String, TlFuelLedgerRecord> _ledgers =
      <String, TlFuelLedgerRecord>{};
  final List<DtcHistoryRecord> _dtcHistory = <DtcHistoryRecord>[];
  final Map<String, String> _adapterProfiles = <String, String>{};
  final Map<String, String> _dashboardConfigs = <String, String>{};
  final Map<String, OdxImportBundle> _odxBundles = <String, OdxImportBundle>{};
  final Map<String, DriveSessionRecord> _driveSessions =
      <String, DriveSessionRecord>{};
  int _nextHistoryId = 1;

  Future<void> upsertVehicle({
    required String id,
    required String make,
    required String model,
    required int year,
    required String engineCode,
    required String engineName,
    required String fuelType,
    required bool hasLpg,
    required String selectedEcu,
    String? detectedEcu,
    bool ecuOptimized = true,
    bool isActive = false,
  }) async {
    if (isActive) {
      for (final v in _vehicles) {
        v['is_active'] = 0;
      }
    }
    final idx = _vehicles.indexWhere((v) => v['id'] == id);
    final payload = <String, Object?>{
      'id': id,
      'make': make,
      'model': model,
      'year': year,
      'engine_code': engineCode,
      'engine_name': engineName,
      'fuel_type': fuelType,
      'has_lpg': hasLpg ? 1 : 0,
      'selected_ecu': selectedEcu,
      'detected_ecu': detectedEcu,
      'ecu_optimized': ecuOptimized ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'created_at': idx >= 0
          ? _vehicles[idx]['created_at']
          : DateTime.now().toIso8601String(),
    };
    if (idx >= 0) {
      _vehicles[idx] = payload;
    } else {
      _vehicles.add(payload);
    }
  }

  Future<void> upsertFuelPrice({
    required String fuelType,
    required double pricePerLiter,
    bool isManualOverride = false,
  }) async {
    _fuelPrices[fuelType] = {
      'fuel_type': fuelType,
      'price_per_liter': pricePerLiter,
      'is_manual_override': isManualOverride ? 1 : 0,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  Future<TlFuelLedgerRecord> addIncrementalFuelConsumption({
    required String vehicleId,
    required double deltaLiters,
    required double deltaKm,
    required double currentUnitPriceTl,
  }) async {
    if (deltaLiters < 0 || deltaKm < 0 || currentUnitPriceTl < 0) {
      throw ArgumentError('Tüketim ve fiyat artışları negatif olamaz.');
    }
    final prev = _ledgers[vehicleId];
    final now = DateTime.now();
    final updated = TlFuelLedgerRecord(
      vehicleId: vehicleId,
      accumulatedTl: (prev?.accumulatedTl ?? 0.0) + (deltaLiters * currentUnitPriceTl),
      accumulatedLiters: (prev?.accumulatedLiters ?? 0.0) + deltaLiters,
      accumulatedKm: (prev?.accumulatedKm ?? 0.0) + deltaKm,
      lastUnitPrice: currentUnitPriceTl,
      updatedAt: now,
      lastResetAt: prev?.lastResetAt,
    );
    _ledgers[vehicleId] = updated;
    return updated;
  }

  Future<TlFuelLedgerRecord> resetFuelLedger(String vehicleId) async {
    final now = DateTime.now();
    final reset = TlFuelLedgerRecord(
      vehicleId: vehicleId,
      accumulatedTl: 0.0,
      accumulatedLiters: 0.0,
      accumulatedKm: 0.0,
      lastUnitPrice: 0.0,
      updatedAt: now,
      lastResetAt: now,
    );
    _ledgers[vehicleId] = reset;
    return reset;
  }

  Future<TlFuelLedgerRecord?> getFuelLedger(String vehicleId) async =>
      _ledgers[vehicleId];

  Future<void> deleteVehicleCompletely(String vehicleId) async {
    _vehicles.removeWhere((v) => v['id'] == vehicleId);
    _ledgers.remove(vehicleId);
    _dtcHistory.removeWhere((h) => h.vehicleId == vehicleId);
    _driveSessions.removeWhere((_, s) => s.vehicleId == vehicleId);
    _dashboardConfigs.removeWhere((k, _) => k.startsWith('$vehicleId|'));
  }

  Future<List<Map<String, Object?>>> listVehicles() async =>
      _vehicles.map((e) => Map<String, Object?>.from(e)).toList(growable: false);

  Future<List<Map<String, Object?>>> listFuelPrices() async {
    final list = _fuelPrices.values
        .map((e) => Map<String, Object?>.from(e))
        .toList();
    list.sort(
      (a, b) => (a['fuel_type'] as String).compareTo(b['fuel_type'] as String),
    );
    return list;
  }

  Future<void> recordDtcScanBatch({
    required String vehicleId,
    required List<({String code, String status})> entries,
    String? freezeFrameJson,
    Map<String, String>? ftbHexByCode,
    Map<String, int>? statusByteByCode,
    Map<String, String>? protocolSourceByCode,
    Map<String, String>? ecuAddressByCode,
    Map<String, String>? extendedDataJsonByCode,
    bool isSimulated = false,
  }) async {
    if (entries.isEmpty) return;
    final now = DateTime.now();
    for (final item in entries) {
      final ftb = ftbHexByCode?[item.code];
      final stByte = statusByteByCode?[item.code];
      final proto = protocolSourceByCode?[item.code] ?? 'OBD-II';
      final ecuAddr = ecuAddressByCode?[item.code] ?? '7E8';
      final extJson = extendedDataJsonByCode?[item.code];

      final idx = _dtcHistory.indexWhere(
        (h) =>
            h.vehicleId == vehicleId &&
            h.code == item.code &&
            h.status == item.status &&
            h.isSimulated == isSimulated &&
            h.clearedAt == null,
      );
      if (idx >= 0) {
        final prev = _dtcHistory[idx];
        _dtcHistory[idx] = DtcHistoryRecord(
          id: prev.id,
          vehicleId: vehicleId,
          code: item.code,
          status: item.status,
          freezeFrameJson: freezeFrameJson ?? prev.freezeFrameJson,
          detectedAt: now,
          clearedAt: null,
          ftbHex: ftb ?? prev.ftbHex,
          statusByte: stByte ?? prev.statusByte,
          protocolSource: proto,
          ecuAddress: ecuAddr,
          extendedDataJson: extJson ?? prev.extendedDataJson,
          isSimulated: isSimulated,
        );
      } else {
        _dtcHistory.add(
          DtcHistoryRecord(
            id: _nextHistoryId++,
            vehicleId: vehicleId,
            code: item.code,
            status: item.status,
            freezeFrameJson: freezeFrameJson,
            detectedAt: now,
            clearedAt: null,
            ftbHex: ftb,
            statusByte: stByte,
            protocolSource: proto,
            ecuAddress: ecuAddr,
            extendedDataJson: extJson,
            isSimulated: isSimulated,
          ),
        );
      }
    }
  }

  Future<void> markVehicleDtcsCleared(
    String vehicleId, {
    bool? isSimulated,
  }) async {
    final now = DateTime.now();
    for (var i = 0; i < _dtcHistory.length; i++) {
      final h = _dtcHistory[i];
      if (h.vehicleId == vehicleId &&
          (isSimulated == null || h.isSimulated == isSimulated) &&
          h.clearedAt == null &&
          h.status != 'permanent') {
        _dtcHistory[i] = DtcHistoryRecord(
          id: h.id,
          vehicleId: h.vehicleId,
          code: h.code,
          status: h.status,
          freezeFrameJson: h.freezeFrameJson,
          detectedAt: h.detectedAt,
          clearedAt: now,
          ftbHex: h.ftbHex,
          statusByte: h.statusByte,
          protocolSource: h.protocolSource,
          ecuAddress: h.ecuAddress,
          extendedDataJson: h.extendedDataJson,
          isSimulated: h.isSimulated,
        );
      }
    }
  }

  Future<List<DtcHistoryRecord>> listVehicleDtcHistory(
    String vehicleId, {
    int limit = 60,
    bool? isSimulated,
  }) async {
    final list = _dtcHistory
        .where(
          (h) =>
              h.vehicleId == vehicleId &&
              (isSimulated == null || h.isSimulated == isSimulated),
        )
        .toList()
      ..sort((a, b) {
        final c = b.detectedAt.compareTo(a.detectedAt);
        return c != 0 ? c : b.id.compareTo(a.id);
      });
    return list.take(limit).toList(growable: false);
  }

  Future<void> saveAdapterProfileJson({
    required String adapterKey,
    required String profileJson,
  }) async {
    _adapterProfiles[adapterKey] = profileJson;
  }

  Future<String?> getAdapterProfileJson(String adapterKey) async =>
      _adapterProfiles[adapterKey];

  Future<void> saveDashboardConfig({
    required String vehicleId,
    required String mode,
    required String configJson,
  }) async {
    _dashboardConfigs['$vehicleId|$mode'] = configJson;
  }

  Future<String?> getDashboardConfig({
    required String vehicleId,
    required String mode,
  }) async =>
      _dashboardConfigs['$vehicleId|$mode'];

  Future<void> deleteDashboardConfig({
    required String vehicleId,
    required String mode,
  }) async {
    _dashboardConfigs.remove('$vehicleId|$mode');
  }

  Future<void> saveOdxBundle(OdxImportBundle bundle) async {
    _odxBundles[bundle.sourceFileName] = bundle;
  }

  Future<List<OdxImportBundle>> listOdxBundles() async {
    final list = _odxBundles.values.toList()
      ..sort((a, b) => b.importedAt.compareTo(a.importedAt));
    return list;
  }

  Future<void> deleteOdxBundle(String sourceFile) async {
    _odxBundles.remove(sourceFile);
  }

  Future<void> clearOdxBundles() async {
    _odxBundles.clear();
  }

  Future<void> saveDriveSession(DriveSessionRecord session) async {
    _driveSessions[session.id] = session;
  }

  Future<List<DriveSessionRecord>> listDriveSessions(
    String vehicleId, {
    int limit = 20,
  }) async {
    final list = _driveSessions.values
        .where((s) => s.vehicleId == vehicleId)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return list.take(limit).toList(growable: false);
  }

  Future<void> deleteDriveSession(String sessionId) async {
    _driveSessions.remove(sessionId);
  }

  Future<void> close() async {}
}

/// MAC/SSID bazlı `AdapterCapabilityProfile` önbelleğini bellek içi veritabanında saklayan adaptör.
class SqliteAdapterProfileCache implements AdapterProfileCache {
  SqliteAdapterProfileCache(this._database);

  final LocalDatabase _database;

  @override
  Future<AdapterCapabilityProfile?> get(String adapterKey) async {
    final raw = await _database.getAdapterProfileJson(adapterKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return AdapterCapabilityProfile.fromCacheJson(decoded);
      }
      if (decoded is Map) {
        return AdapterCapabilityProfile.fromCacheJson(
          Map<String, Object?>.from(decoded),
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> put(String adapterKey, AdapterCapabilityProfile profile) async {
    await _database.saveAdapterProfileJson(
      adapterKey: adapterKey,
      profileJson: jsonEncode(profile.toCacheJson()),
    );
  }
}
