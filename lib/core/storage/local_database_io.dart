import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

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

/// Yerel SQLite üzerinde saklanan araç arıza tarama / silme geçmişi satırı (v4).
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

/// Obtik yerel SQLite veritabanı yöneticisi (v4 şema; v1'den eklemeli göç).
/// Araç bazlı izolasyon ve sıfırlanmayan TL yakıt defteri garantisi sağlar.
class LocalDatabase {
  LocalDatabase({
    DatabaseFactory? databaseFactoryOverride,
    this.customPath,
  }) : _databaseFactory = databaseFactoryOverride ?? databaseFactory;

  static const int schemaVersion = 4;
  static const String defaultDbName = 'obtik_v1.db';

  final DatabaseFactory _databaseFactory;
  final String? customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final dbPath = customPath ??
        p.join(await _databaseFactory.getDatabasesPath(), defaultDbName);
    _db = await _databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return _db!;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _migrateV1ToV2(db);
    }
    if (oldVersion < 3) {
      await _migrateV2ToV3(db);
    }
    if (oldVersion < 4) {
      await _migrateV3ToV4(db);
    }
  }

  Future<void> _migrateV3ToV4(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(dtc_history)');
    final existingNames = cols.map((r) => r['name'] as String).toSet();
    if (!existingNames.contains('is_simulated')) {
      await db.execute(
        'ALTER TABLE dtc_history ADD COLUMN is_simulated INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  Future<void> _migrateV2ToV3(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS odx_imported_bundles (
        source_file TEXT PRIMARY KEY,
        bundle_json TEXT NOT NULL,
        imported_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _migrateV1ToV2(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(dtc_history)');
    final existingNames = cols.map((r) => r['name'] as String).toSet();
    if (!existingNames.contains('ftb_hex')) {
      await db.execute('ALTER TABLE dtc_history ADD COLUMN ftb_hex TEXT');
    }
    if (!existingNames.contains('status_byte')) {
      await db.execute('ALTER TABLE dtc_history ADD COLUMN status_byte INTEGER');
    }
    if (!existingNames.contains('protocol_source')) {
      await db.execute(
        "ALTER TABLE dtc_history ADD COLUMN protocol_source TEXT NOT NULL DEFAULT 'OBD-II'",
      );
    }
    if (!existingNames.contains('ecu_address')) {
      await db.execute(
        "ALTER TABLE dtc_history ADD COLUMN ecu_address TEXT NOT NULL DEFAULT '7E8'",
      );
    }
    if (!existingNames.contains('extended_data_json')) {
      await db.execute(
        'ALTER TABLE dtc_history ADD COLUMN extended_data_json TEXT',
      );
    }
    await db.execute('''
      CREATE TABLE IF NOT EXISTS adapter_profiles (
        adapter_key TEXT PRIMARY KEY,
        profile_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE vehicles (
        id TEXT PRIMARY KEY,
        make TEXT NOT NULL,
        model TEXT NOT NULL,
        year INTEGER NOT NULL,
        engine_code TEXT NOT NULL,
        engine_name TEXT NOT NULL,
        fuel_type TEXT NOT NULL,
        has_lpg INTEGER NOT NULL DEFAULT 0,
        selected_ecu TEXT NOT NULL,
        detected_ecu TEXT,
        ecu_optimized INTEGER NOT NULL DEFAULT 1,
        is_active INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE fuel_prices (
        fuel_type TEXT PRIMARY KEY,
        price_per_liter REAL NOT NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tl_fuel_ledger (
        vehicle_id TEXT PRIMARY KEY,
        accumulated_tl REAL NOT NULL DEFAULT 0.0,
        accumulated_liters REAL NOT NULL DEFAULT 0.0,
        accumulated_km REAL NOT NULL DEFAULT 0.0,
        last_unit_price REAL NOT NULL DEFAULT 0.0,
        last_reset_at TEXT,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE dtc_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id TEXT NOT NULL,
        code TEXT NOT NULL,
        status TEXT NOT NULL,
        freeze_frame_json TEXT,
        detected_at TEXT NOT NULL,
        cleared_at TEXT,
        ftb_hex TEXT,
        status_byte INTEGER,
        protocol_source TEXT NOT NULL DEFAULT 'OBD-II',
        ecu_address TEXT NOT NULL DEFAULT '7E8',
        extended_data_json TEXT,
        is_simulated INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE adapter_profiles (
        adapter_key TEXT PRIMARY KEY,
        profile_json TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE drive_sessions (
        id TEXT PRIMARY KEY,
        vehicle_id TEXT NOT NULL,
        started_at TEXT NOT NULL,
        ended_at TEXT,
        duration_sec INTEGER NOT NULL DEFAULT 0,
        distance_km REAL NOT NULL DEFAULT 0.0,
        fuel_cost_tl REAL NOT NULL DEFAULT 0.0,
        eco_score INTEGER,
        compressed_summary_json TEXT,
        ai_report_json TEXT,
        pdf_path TEXT,
        FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE dashboard_configs (
        vehicle_id TEXT NOT NULL,
        mode TEXT NOT NULL,
        is_permanent INTEGER NOT NULL DEFAULT 1,
        config_json TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (vehicle_id, mode),
        FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE odx_imported_bundles (
        source_file TEXT PRIMARY KEY,
        bundle_json TEXT NOT NULL,
        imported_at TEXT NOT NULL
      )
    ''');
  }

  /// Varsayılan bir araç ekler veya günceller.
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
    final db = await database;
    await db.transaction((txn) async {
      if (isActive) {
        await txn.update('vehicles', {'is_active': 0});
      }
      final existing = await txn.query(
        'vehicles',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final payload = <String, Object?>{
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
      };
      if (existing.isNotEmpty) {
        // INSERT OR REPLACE silip yeniden eklediği için ON DELETE CASCADE alt tabloları siler;
        // bu nedenle mevcut kayıt mutlaka UPDATE ile güncellenmelidir.
        await txn.update(
          'vehicles',
          payload,
          where: 'id = ?',
          whereArgs: [id],
        );
      } else {
        await txn.insert('vehicles', {
          'id': id,
          ...payload,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  /// Birim yakıt fiyatını günceller (global ayar, araç silinmesinden etkilenmez).
  Future<void> upsertFuelPrice({
    required String fuelType,
    required double pricePerLiter,
    bool isManualOverride = false,
  }) async {
    final db = await database;
    await db.insert(
      'fuel_prices',
      {
        'fuel_type': fuelType,
        'price_per_liter': pricePerLiter,
        'is_manual_override': isManualOverride ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Sıfırlanmayan TL yakıt sayacına artımlı tüketim ekler.
  /// Fiyat değiştiğinde önceki birikim korunur, yeni tüketim güncel fiyattan eklenir.
  Future<TlFuelLedgerRecord> addIncrementalFuelConsumption({
    required String vehicleId,
    required double deltaLiters,
    required double deltaKm,
    required double currentUnitPriceTl,
  }) async {
    if (deltaLiters < 0 || deltaKm < 0 || currentUnitPriceTl < 0) {
      throw ArgumentError('Tüketim ve fiyat artışları negatif olamaz.');
    }
    final db = await database;
    final now = DateTime.now();

    return db.transaction((txn) async {
      final rows = await txn.query(
        'tl_fuel_ledger',
        where: 'vehicle_id = ?',
        whereArgs: [vehicleId],
        limit: 1,
      );

      final prevTl = rows.isEmpty
          ? 0.0
          : (rows.first['accumulated_tl'] as num).toDouble();
      final prevLiters = rows.isEmpty
          ? 0.0
          : (rows.first['accumulated_liters'] as num).toDouble();
      final prevKm = rows.isEmpty
          ? 0.0
          : (rows.first['accumulated_km'] as num).toDouble();
      final prevResetStr =
          rows.isEmpty ? null : rows.first['last_reset_at'] as String?;

      final newTl = prevTl + (deltaLiters * currentUnitPriceTl);
      final newLiters = prevLiters + deltaLiters;
      final newKm = prevKm + deltaKm;

      await txn.insert(
        'tl_fuel_ledger',
        {
          'vehicle_id': vehicleId,
          'accumulated_tl': newTl,
          'accumulated_liters': newLiters,
          'accumulated_km': newKm,
          'last_unit_price': currentUnitPriceTl,
          'last_reset_at': prevResetStr,
          'updated_at': now.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      return TlFuelLedgerRecord(
        vehicleId: vehicleId,
        accumulatedTl: newTl,
        accumulatedLiters: newLiters,
        accumulatedKm: newKm,
        lastUnitPrice: currentUnitPriceTl,
        updatedAt: now,
        lastResetAt:
            prevResetStr != null ? DateTime.tryParse(prevResetStr) : null,
      );
    });
  }

  /// Kullanıcının açıkça "Sıfırla" butonuna basması durumunda sayacı sıfırlar.
  Future<TlFuelLedgerRecord> resetFuelLedger(String vehicleId) async {
    final db = await database;
    final now = DateTime.now();
    await db.insert(
      'tl_fuel_ledger',
      {
        'vehicle_id': vehicleId,
        'accumulated_tl': 0.0,
        'accumulated_liters': 0.0,
        'accumulated_km': 0.0,
        'last_unit_price': 0.0,
        'last_reset_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return TlFuelLedgerRecord(
      vehicleId: vehicleId,
      accumulatedTl: 0.0,
      accumulatedLiters: 0.0,
      accumulatedKm: 0.0,
      lastUnitPrice: 0.0,
      updatedAt: now,
      lastResetAt: now,
    );
  }

  Future<TlFuelLedgerRecord?> getFuelLedger(String vehicleId) async {
    final db = await database;
    final rows = await db.query(
      'tl_fuel_ledger',
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final resetStr = row['last_reset_at'] as String?;
    return TlFuelLedgerRecord(
      vehicleId: vehicleId,
      accumulatedTl: (row['accumulated_tl'] as num).toDouble(),
      accumulatedLiters: (row['accumulated_liters'] as num).toDouble(),
      accumulatedKm: (row['accumulated_km'] as num).toDouble(),
      lastUnitPrice: (row['last_unit_price'] as num).toDouble(),
      updatedAt: DateTime.parse(row['updated_at'] as String),
      lastResetAt: resetStr != null ? DateTime.tryParse(resetStr) : null,
    );
  }

  /// Seçili aracı ve yalnızca o araca ait tüm kayıtları atomik biçimde siler.
  /// Diğer kayıtlı araçlara ve genel akaryakıt fiyatlarına kesinlikle dokunmaz.
  Future<void> deleteVehicleCompletely(String vehicleId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'dashboard_configs',
        where: 'vehicle_id = ?',
        whereArgs: [vehicleId],
      );
      await txn.delete(
        'drive_sessions',
        where: 'vehicle_id = ?',
        whereArgs: [vehicleId],
      );
      await txn.delete(
        'dtc_history',
        where: 'vehicle_id = ?',
        whereArgs: [vehicleId],
      );
      await txn.delete(
        'tl_fuel_ledger',
        where: 'vehicle_id = ?',
        whereArgs: [vehicleId],
      );
      await txn.delete(
        'vehicles',
        where: 'id = ?',
        whereArgs: [vehicleId],
      );
    });
  }

  Future<List<Map<String, Object?>>> listVehicles() async {
    final db = await database;
    return db.query('vehicles', orderBy: 'created_at ASC');
  }

  Future<List<Map<String, Object?>>> listFuelPrices() async {
    final db = await database;
    return db.query('fuel_prices', orderBy: 'fuel_type ASC');
  }

  /// Araca ait taranan arıza kodlarını yerel geçmişe kaydeder.
  /// Aynı araçta aynı kod + durum zaten açık (temizlenmemiş) durumdaysa
  /// gereksiz mükerrer satır üretmek yerine tespit zamanını ve kare verisini günceller.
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
    final db = await database;
    final nowIso = DateTime.now().toIso8601String();
    final simFlag = isSimulated ? 1 : 0;
    await db.transaction((txn) async {
      for (final item in entries) {
        final ftb = ftbHexByCode?[item.code];
        final stByte = statusByteByCode?[item.code];
        final proto = protocolSourceByCode?[item.code] ?? 'OBD-II';
        final ecuAddr = ecuAddressByCode?[item.code] ?? '7E8';
        final extJson = extendedDataJsonByCode?[item.code];

        final existing = await txn.query(
          'dtc_history',
          where:
              'vehicle_id = ? AND code = ? AND status = ? AND is_simulated = ? AND cleared_at IS NULL',
          whereArgs: [vehicleId, item.code, item.status, simFlag],
          limit: 1,
        );
        if (existing.isNotEmpty) {
          await txn.update(
            'dtc_history',
            {
              'detected_at': nowIso,
              'freeze_frame_json': ?freezeFrameJson,
              'ftb_hex': ?ftb,
              'status_byte': ?stByte,
              'protocol_source': proto,
              'ecu_address': ecuAddr,
              'extended_data_json': ?extJson,
              'is_simulated': simFlag,
            },
            where: 'id = ?',
            whereArgs: [existing.first['id']],
          );
        } else {
          await txn.insert('dtc_history', {
            'vehicle_id': vehicleId,
            'code': item.code,
            'status': item.status,
            'freeze_frame_json': freezeFrameJson,
            'detected_at': nowIso,
            'cleared_at': null,
            'ftb_hex': ftb,
            'status_byte': stByte,
            'protocol_source': proto,
            'ecu_address': ecuAddr,
            'extended_data_json': extJson,
            'is_simulated': simFlag,
          });
        }
      }
    });
  }

  /// Mod 04 temizleme sonrası aktif ve bekleyen açık geçmiş kayıtlarını temizlendi olarak işaretler.
  /// Kalıcı (permanent) kodlar araç sürüş döngüsünü tamamlayana dek açık kalır.
  Future<void> markVehicleDtcsCleared(
    String vehicleId, {
    bool? isSimulated,
  }) async {
    final db = await database;
    final nowIso = DateTime.now().toIso8601String();
    final where = isSimulated == null
        ? "vehicle_id = ? AND cleared_at IS NULL AND status != 'permanent'"
        : "vehicle_id = ? AND is_simulated = ? AND cleared_at IS NULL AND status != 'permanent'";
    final whereArgs = isSimulated == null
        ? <Object?>[vehicleId]
        : <Object?>[vehicleId, isSimulated ? 1 : 0];
    await db.update(
      'dtc_history',
      {'cleared_at': nowIso},
      where: where,
      whereArgs: whereArgs,
    );
  }

  Future<List<DtcHistoryRecord>> listVehicleDtcHistory(
    String vehicleId, {
    int limit = 60,
    bool? isSimulated,
  }) async {
    final db = await database;
    final where = isSimulated == null
        ? 'vehicle_id = ?'
        : 'vehicle_id = ? AND is_simulated = ?';
    final whereArgs = isSimulated == null
        ? <Object?>[vehicleId]
        : <Object?>[vehicleId, isSimulated ? 1 : 0];
    final rows = await db.query(
      'dtc_history',
      where: where,
      whereArgs: whereArgs,
      orderBy: 'detected_at DESC, id DESC',
      limit: limit,
    );
    return rows.map((row) {
      final clearedStr = row['cleared_at'] as String?;
      return DtcHistoryRecord(
        id: (row['id'] as num).toInt(),
        vehicleId: row['vehicle_id'] as String,
        code: row['code'] as String,
        status: row['status'] as String,
        freezeFrameJson: row['freeze_frame_json'] as String?,
        detectedAt: DateTime.parse(row['detected_at'] as String),
        clearedAt: clearedStr != null ? DateTime.tryParse(clearedStr) : null,
        ftbHex: row['ftb_hex'] as String?,
        statusByte: (row['status_byte'] as num?)?.toInt(),
        protocolSource: row['protocol_source'] as String? ?? 'OBD-II',
        ecuAddress: row['ecu_address'] as String? ?? '7E8',
        extendedDataJson: row['extended_data_json'] as String?,
        isSimulated: ((row['is_simulated'] as num?)?.toInt() ?? 0) == 1,
      );
    }).toList(growable: false);
  }

  /// Adaptör MAC/SSID bazlı yetenek profilini kalıcı önbelleğe yazar.
  Future<void> saveAdapterProfileJson({
    required String adapterKey,
    required String profileJson,
  }) async {
    final db = await database;
    await db.insert(
      'adapter_profiles',
      {
        'adapter_key': adapterKey,
        'profile_json': profileJson,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Önbelleğe alınmış adaptör yetenek profilini JSON olarak okur.
  Future<String?> getAdapterProfileJson(String adapterKey) async {
    final db = await database;
    final rows = await db.query(
      'adapter_profiles',
      columns: ['profile_json'],
      where: 'adapter_key = ?',
      whereArgs: [adapterKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['profile_json'] as String?;
  }

  /// Bir araç ve gösterge modu için kalıcı ("Sürekli") düzeni kaydeder.
  Future<void> saveDashboardConfig({
    required String vehicleId,
    required String mode,
    required String configJson,
  }) async {
    final db = await database;
    await db.insert(
      'dashboard_configs',
      {
        'vehicle_id': vehicleId,
        'mode': mode,
        'is_permanent': 1,
        'config_json': configJson,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Bir araç ve gösterge modu için kalıcı kayıtlı JSON yapılandırmasını okur.
  Future<String?> getDashboardConfig({
    required String vehicleId,
    required String mode,
  }) async {
    final db = await database;
    final rows = await db.query(
      'dashboard_configs',
      columns: ['config_json'],
      where: 'vehicle_id = ? AND mode = ? AND is_permanent = 1',
      whereArgs: [vehicleId, mode],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['config_json'] as String?;
  }

  /// Bir araç ve modun kalıcı gösterge kaydını siler (varsayılana döndürür).
  Future<void> deleteDashboardConfig({
    required String vehicleId,
    required String mode,
  }) async {
    final db = await database;
    await db.delete(
      'dashboard_configs',
      where: 'vehicle_id = ? AND mode = ?',
      whereArgs: [vehicleId, mode],
    );
  }

  Future<void> saveOdxBundle(OdxImportBundle bundle) async {
    final db = await database;
    await db.insert(
      'odx_imported_bundles',
      {
        'source_file': bundle.sourceFileName,
        'bundle_json': jsonEncode(bundle.toJson()),
        'imported_at': bundle.importedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<OdxImportBundle>> listOdxBundles() async {
    final db = await database;
    final rows = await db.query(
      'odx_imported_bundles',
      orderBy: 'imported_at DESC',
    );
    final result = <OdxImportBundle>[];
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row['bundle_json'] as String);
        if (decoded is Map) {
          result.add(OdxImportBundle.fromJson(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {}
    }
    return result;
  }

  Future<void> deleteOdxBundle(String sourceFile) async {
    final db = await database;
    await db.delete(
      'odx_imported_bundles',
      where: 'source_file = ?',
      whereArgs: [sourceFile],
    );
  }

  Future<void> clearOdxBundles() async {
    final db = await database;
    await db.delete('odx_imported_bundles');
  }

  /// Sürüş Esnasında Test oturumunu mevcut `drive_sessions` tablosuna kaydeder.
  Future<void> saveDriveSession(DriveSessionRecord session) async {
    final db = await database;
    await db.insert(
      'drive_sessions',
      <String, Object?>{
        'id': session.id,
        'vehicle_id': session.vehicleId,
        'started_at': session.startedAt.toIso8601String(),
        'ended_at': session.endedAt?.toIso8601String(),
        'duration_sec': session.durationSec,
        'distance_km': session.distanceKm,
        'fuel_cost_tl': session.fuelCostTl,
        'eco_score': session.ecoScore,
        'compressed_summary_json': session.compressedSummaryJson,
        'ai_report_json': session.aiReportJson,
        'pdf_path': session.pdfPath,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Seçili araca ait tamamlanmış sürüş testi oturumlarını yeniden eskiye listeler.
  Future<List<DriveSessionRecord>> listDriveSessions(
    String vehicleId, {
    int limit = 20,
  }) async {
    final db = await database;
    final rows = await db.query(
      'drive_sessions',
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'started_at DESC',
      limit: limit,
    );
    return rows.map((row) {
      final endedStr = row['ended_at'] as String?;
      return DriveSessionRecord(
        id: row['id'] as String,
        vehicleId: row['vehicle_id'] as String,
        startedAt: DateTime.parse(row['started_at'] as String),
        endedAt: endedStr != null ? DateTime.tryParse(endedStr) : null,
        durationSec: (row['duration_sec'] as num?)?.toInt() ?? 0,
        distanceKm: (row['distance_km'] as num?)?.toDouble() ?? 0.0,
        fuelCostTl: (row['fuel_cost_tl'] as num?)?.toDouble() ?? 0.0,
        ecoScore: (row['eco_score'] as num?)?.toInt(),
        compressedSummaryJson: row['compressed_summary_json'] as String?,
        aiReportJson: row['ai_report_json'] as String?,
        pdfPath: row['pdf_path'] as String?,
      );
    }).toList(growable: false);
  }

  Future<void> deleteDriveSession(String sessionId) async {
    final db = await database;
    await db.delete(
      'drive_sessions',
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }
}

/// MAC/SSID bazlı `AdapterCapabilityProfile` önbelleğini SQLite'da saklayan adaptör.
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
