import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/dtc/services/dtc_knowledge_service.dart';
import 'package:obtik/features/dtc/services/offline_dtc_catalog_repository.dart';
import 'package:obtik/obd/models/adapter_capability_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('OfflineDtcCatalogRepository — Salt-Okunur SQLite DTC + FTB + GM İstisnası', () {
    test('assets/db/dtc_ftb_catalog.sqlite SAE J2012-DA FTB, GM semptom ve OEM DTC sorgularını döner', () async {
      final catalogFile = File('assets/db/dtc_ftb_catalog.sqlite');
      expect(catalogFile.existsSync(), isTrue, reason: 'Katalog SQLite dosyası üretilmiş olmalı');

      final repo = OfflineDtcCatalogRepository(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        overrideFilePath: catalogFile.path,
      );
      await repo.open();

      final ftb62 = await repo.lookupFtb('62');
      expect(ftb62, isNotNull);
      expect(ftb62!.descriptionTurkish, contains('Karşılaştırma'));

      final gm01 = await repo.lookupFtb('01', useGmSymptomTable: true);
      expect(gm01, isNotNull);
      expect(gm01!.descriptionTurkish, contains('GM'));
      expect(gm01.isGmSymptomTable, isTrue);

      final psaDtc = await repo.lookupDtc('B1003', oemBrand: 'PSA');
      expect(psaDtc, isNotNull);
      expect(psaDtc!.titleTurkish, isNotEmpty);

      // Bilinmeyen kod için null döner (halüsinasyon yok)
      final unknown = await repo.lookupDtc('P3999');
      expect(unknown, isNull);

      // DtcKnowledgeService katmanlı çözümleme
      final knowledge = DtcKnowledgeService(catalogRepository: repo);
      final resolved = await knowledge.resolveAsync(
        'P0401',
        ftbHex: '62',
        oemBrand: 'PSA',
      );
      expect(resolved.code, 'P0401');
      expect(resolved.ftbDescriptionTurkish, contains('Karşılaştırma'));

      await repo.close();
    });
  });

  group('LocalDatabase v1 -> v2 Eklemeli Göç ve Adaptör Profili Önbelleği', () {
    test('v1 kullanıcı verilerini (araçlar, TL defteri, eski dtc_history) bozmadan v2 ye geçirir', () async {
      final tempDir = await Directory.systemTemp.createTemp('obtik_mig_');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbPath = '${tempDir.path}/legacy_v1.db';

      // 1. Ham v1 şemasıyla veritabanı oluştur ve veri ekle
      final rawV1 = await databaseFactoryFfiNoIsolate.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE vehicles (
                id TEXT PRIMARY KEY, make TEXT NOT NULL, model TEXT NOT NULL,
                year INTEGER NOT NULL, engine_code TEXT NOT NULL, engine_name TEXT NOT NULL,
                fuel_type TEXT NOT NULL, has_lpg INTEGER NOT NULL DEFAULT 0,
                selected_ecu TEXT NOT NULL, detected_ecu TEXT,
                ecu_optimized INTEGER NOT NULL DEFAULT 1, is_active INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE fuel_prices (
                fuel_type TEXT PRIMARY KEY, price_per_liter REAL NOT NULL,
                is_manual_override INTEGER NOT NULL DEFAULT 0, updated_at TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE tl_fuel_ledger (
                vehicle_id TEXT PRIMARY KEY, accumulated_tl REAL NOT NULL DEFAULT 0.0,
                accumulated_liters REAL NOT NULL DEFAULT 0.0, accumulated_km REAL NOT NULL DEFAULT 0.0,
                last_unit_price REAL NOT NULL DEFAULT 0.0, last_reset_at TEXT, updated_at TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE dtc_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT, vehicle_id TEXT NOT NULL,
                code TEXT NOT NULL, status TEXT NOT NULL, freeze_frame_json TEXT,
                detected_at TEXT NOT NULL, cleared_at TEXT
              )
            ''');
            await db.execute('''
              CREATE TABLE drive_sessions (
                id TEXT PRIMARY KEY, vehicle_id TEXT NOT NULL, started_at TEXT NOT NULL,
                ended_at TEXT, duration_sec INTEGER NOT NULL DEFAULT 0, distance_km REAL NOT NULL DEFAULT 0.0,
                fuel_cost_tl REAL NOT NULL DEFAULT 0.0, eco_score INTEGER,
                compressed_summary_json TEXT, ai_report_json TEXT, pdf_path TEXT
              )
            ''');
            await db.execute('''
              CREATE TABLE dashboard_configs (
                vehicle_id TEXT NOT NULL, mode TEXT NOT NULL, is_permanent INTEGER NOT NULL DEFAULT 1,
                config_json TEXT NOT NULL, updated_at TEXT NOT NULL, PRIMARY KEY (vehicle_id, mode)
              )
            ''');
          },
        ),
      );
      await rawV1.insert('vehicles', {
        'id': 'v1-c4',
        'make': 'Citroën',
        'model': 'C4',
        'year': 2016,
        'engine_code': 'DV6FD',
        'engine_name': '1.6 HDi',
        'fuel_type': 'Motorin',
        'has_lpg': 0,
        'selected_ecu': 'Bosch EDC17C60',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
      await rawV1.insert('tl_fuel_ledger', {
        'vehicle_id': 'v1-c4',
        'accumulated_tl': 1425.50,
        'accumulated_liters': 31.2,
        'accumulated_km': 520.0,
        'last_unit_price': 45.69,
        'updated_at': DateTime.now().toIso8601String(),
      });
      await rawV1.insert('dtc_history', {
        'vehicle_id': 'v1-c4',
        'code': 'P0401',
        'status': 'active',
        'detected_at': DateTime.now().toIso8601String(),
      });
      await rawV1.close();

      // 2. LocalDatabase (v2) ile aç -> v1 verileri %100 korunmalı + v2 alanları çalışmalı
      final migrated = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: dbPath,
      );
      final vehicles = await migrated.listVehicles();
      expect(vehicles.length, 1);
      expect(vehicles.first['id'], 'v1-c4');

      final ledger = await migrated.getFuelLedger('v1-c4');
      expect(ledger?.accumulatedTl, closeTo(1425.50, 0.01));

      final oldHistory = await migrated.listVehicleDtcHistory('v1-c4');
      expect(oldHistory.length, 1);
      expect(oldHistory.first.code, 'P0401');
      expect(oldHistory.first.protocolSource, 'OBD-II');

      // Yeni v2 UDS 3B + FTB kaydı ekle
      await migrated.recordDtcScanBatch(
        vehicleId: 'v1-c4',
        entries: const [(code: 'B1003', status: 'active')],
        ftbHexByCode: const {'B1003': '11'},
        statusByteByCode: const {'B1003': 0x2F},
        protocolSourceByCode: const {'B1003': 'UDS 0x19'},
        ecuAddressByCode: const {'B1003': '652'},
        extendedDataJsonByCode: const {'B1003': '{"rec":1,"hex":"05 02"}'},
      );
      final updatedHistory = await migrated.listVehicleDtcHistory('v1-c4');
      final b1003 = updatedHistory.firstWhere((e) => e.code == 'B1003');
      expect(b1003.ftbHex, '11');
      expect(b1003.statusByte, 0x2F);
      expect(b1003.protocolSource, 'UDS 0x19');
      expect(b1003.ecuAddress, '652');

      // MAC/SSID adaptör profili önbelleği kalıcılığı
      final cache = SqliteAdapterProfileCache(migrated);
      final sample = AdapterCapabilityProfile.syntheticForClass(
        AdapterHardwareClass.pic18FullCommandSet,
        adapterKey: 'AA:BB:CC:11:22:33',
      );
      await cache.put('AA:BB:CC:11:22:33', sample);
      final loaded = await cache.get('AA:BB:CC:11:22:33');
      expect(loaded, isNotNull);
      expect(loaded!.hardwareClass, AdapterHardwareClass.pic18FullCommandSet);
      expect(loaded.loadedFromCache, isTrue);

      await migrated.close();
    });
  });
}
