import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../obd/protocol/ecu_directory_service.dart';

/// SQLite katalogdan okunan FTB / GM Semptom kaydı.
class FtbCatalogEntry {
  const FtbCatalogEntry({
    required this.ftbHex,
    required this.categoryTurkish,
    required this.descriptionTurkish,
    required this.descriptionEnglish,
    this.isGmSymptomTable = false,
  });

  final String ftbHex;
  final String categoryTurkish;
  final String descriptionTurkish;
  final String descriptionEnglish;
  final bool isGmSymptomTable;
}

/// SQLite katalogdan okunan DTC tanım kaydı.
class DtcCatalogRecord {
  const DtcCatalogRecord({
    required this.code,
    required this.oemBrand,
    required this.titleTurkish,
    required this.titleEnglish,
    required this.systemTurkish,
    required this.severity,
  });

  final String code;
  final String oemBrand;
  final String titleTurkish;
  final String titleEnglish;
  final String systemTurkish;
  final String severity;
}

/// Kullanıcı veritabanından ayrı tutulan salt-okunur paketlenmiş SQLite DTC +
/// SAE J2012-DA FTB + GM/GMLAN semptom kataloğu deposu.
class OfflineDtcCatalogRepository {
  OfflineDtcCatalogRepository({
    DatabaseFactory? databaseFactoryOverride,
    this.overrideFilePath,
    this.assetPath = 'assets/db/dtc_ftb_catalog.sqlite',
  }) : _databaseFactory = databaseFactoryOverride ?? databaseFactory;

  final DatabaseFactory _databaseFactory;
  final String? overrideFilePath;
  final String assetPath;
  Database? _db;

  bool get isOpen => _db != null && _db!.isOpen;

  /// Salt-okunur kataloğu açar; Flutter mobil ortamında ilk açılışta asset'ten
  /// uygulama veritabanı klasörüne kopyalar.
  Future<void> open() async {
    if (isOpen) return;
    final String path;
    if (overrideFilePath != null) {
      path = File(overrideFilePath!).absolute.path;
    } else {
      final dbDir = await _databaseFactory.getDatabasesPath();
      path = p.join(dbDir, 'dtc_ftb_catalog_v2.sqlite');
      final targetFile = File(path);
      if (!targetFile.existsSync()) {
        await targetFile.parent.create(recursive: true);
        final byteData = await rootBundle.load(assetPath);
        await targetFile.writeAsBytes(
          byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          ),
          flush: true,
        );
      }
    }
    _db = await _databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(readOnly: true),
    );
  }

  /// DTC kodunu önce üretici markasıyla (örn. PSA/VAG/GM), yoksa GENERIC ile arar.
  /// Bulunamazsa null döner (sıfır halüsinasyon).
  Future<DtcCatalogRecord?> lookupDtc(
    String rawCode, {
    String? oemBrand,
  }) async {
    if (!isOpen) await open();
    final db = _db!;
    final code = rawCode.trim().toUpperCase();
    final normalizedBrand = EcuDirectoryService.normalizeBrandKey(oemBrand);
    final rawBrand = oemBrand?.trim().toUpperCase();
    final candidateBrands = <String>{
      if (normalizedBrand != null && normalizedBrand.isNotEmpty) normalizedBrand,
      if (rawBrand != null && rawBrand.isNotEmpty) rawBrand,
    };

    for (final brand in candidateBrands) {
      final oemRows = await db.query(
        'dtc_definitions',
        where: 'code = ? AND oem_brand = ?',
        whereArgs: [code, brand],
        limit: 1,
      );
      if (oemRows.isNotEmpty) {
        return _mapDtc(oemRows.first);
      }
    }

    final genRows = await db.query(
      'dtc_definitions',
      where: 'code = ? AND oem_brand = ?',
      whereArgs: [code, 'GENERIC'],
      limit: 1,
    );
    if (genRows.isNotEmpty) {
      return _mapDtc(genRows.first);
    }

    final anyRows = await db.query(
      'dtc_definitions',
      where: 'code = ?',
      whereArgs: [code],
      limit: 1,
    );
    if (anyRows.isNotEmpty) {
      return _mapDtc(anyRows.first);
    }
    return null;
  }

  /// 3. bayt FTB açıklamasını SAE J2012-DA veya (GM platformlarında) GM/GMLAN
  /// semptom tablosundan çözer.
  Future<FtbCatalogEntry?> lookupFtb(
    String rawFtbHex, {
    bool useGmSymptomTable = false,
  }) async {
    if (!isOpen) await open();
    final db = _db!;
    final hex = rawFtbHex.trim().toUpperCase().padLeft(2, '0');

    if (useGmSymptomTable) {
      final gmRows = await db.query(
        'gm_ftb_definitions',
        where: 'symptom_hex = ?',
        whereArgs: [hex],
        limit: 1,
      );
      if (gmRows.isNotEmpty) {
        final r = gmRows.first;
        return FtbCatalogEntry(
          ftbHex: hex,
          categoryTurkish: 'GM / GMLAN Semptom',
          descriptionTurkish: r['description_tr'] as String,
          descriptionEnglish: r['description_en'] as String,
          isGmSymptomTable: true,
        );
      }
    }

    final rows = await db.query(
      'ftb_definitions',
      where: 'ftb_hex = ?',
      whereArgs: [hex],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return FtbCatalogEntry(
      ftbHex: hex,
      categoryTurkish: r['category_tr'] as String,
      descriptionTurkish: r['description_tr'] as String,
      descriptionEnglish: r['description_en'] as String,
      isGmSymptomTable: false,
    );
  }

  DtcCatalogRecord _mapDtc(Map<String, Object?> r) {
    return DtcCatalogRecord(
      code: r['code'] as String,
      oemBrand: r['oem_brand'] as String,
      titleTurkish: r['title_tr'] as String,
      titleEnglish: r['title_en'] as String? ?? '',
      systemTurkish: r['system_tr'] as String,
      severity: r['severity'] as String? ?? 'moderate',
    );
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }
}
