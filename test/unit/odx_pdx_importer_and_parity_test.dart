import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/features/dtc/models/odx_import_models.dart';
import 'package:obtik/features/dtc/services/dtc_knowledge_service.dart';
import 'package:obtik/features/dtc/services/odx_overlay_catalog.dart';
import 'package:obtik/features/dtc/services/odx_pdx_importer.dart';
import 'package:obtik/features/dtc/services/offline_dtc_catalog_repository.dart';
import 'package:obtik/obd/models/uds_dtc_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Uint8List _buildZipBytes(Map<String, List<int>> files) {
  final archive = Archive();
  for (final entry in files.entries) {
    archive.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('Saf Dart ODX/PDX Isolate İçe Aktarıcı & Python odxtools Golden Parite', () {
    test('psa_edc17_sample.pdx ve .odx-d çıktısı odxtools golden JSON ile 1:1 birebir eşleşir', () async {
      final goldenFile = File('test/fixtures/odx/psa_edc17_golden.json');
      expect(goldenFile.existsSync(), isTrue);
      final golden = jsonDecode(await goldenFile.readAsString()) as Map<String, dynamic>;

      const importer = OdxPdxImporter();

      for (final path in const [
        'test/fixtures/odx/psa_edc17_sample.pdx',
        'test/fixtures/odx/psa_edc17_sample.odx-d',
      ]) {
        final bundle = await importer.importFile(path);

        expect(bundle.dtcs.length, golden['dtcCount'], reason: 'DTC sayısı ($path)');
        expect(bundle.dids.length, golden['didCount'], reason: 'DID/DOP sayısı ($path)');

        final goldenDtcs = (golden['dtcs'] as List).cast<Map<String, dynamic>>();
        for (var i = 0; i < goldenDtcs.length; i++) {
          final g = goldenDtcs[i];
          final d = bundle.dtcs[i];
          expect(d.ecuName, g['ecu']);
          expect(d.shortName, g['shortName']);
          expect(d.troubleCodeHex, g['troubleCodeHex']);
          expect(d.displayCode, g['displayCode']);
          expect(d.text, g['text']);
        }

        final goldenDids = (golden['dids'] as List).cast<Map<String, dynamic>>();
        for (var i = 0; i < goldenDids.length; i++) {
          final g = goldenDids[i];
          final d = bundle.dids[i];
          expect(d.ecuName, g['ecu']);
          expect(d.shortName, g['shortName']);
          expect(d.longName, g['longName']);
          expect(d.unit, g['unit']);
          expect(d.bitLength, g['bitLength']);
          expect(d.scale, closeTo((g['scale'] as num).toDouble(), 1e-6));
          expect(d.offset, closeTo((g['offset'] as num).toDouble(), 1e-6));
        }

        // OEM DID D401 fiziksel ölçekleme doğrulaması (250 * 0.1 = 25 g)
        final d401 = bundle.dids.firstWhere((d) => d.didHex == 'D401');
        expect(d401.formatRawBytes(const [0x00, 0xFA]), '25 g');
        expect(d401.formatRawBytes(const [0x00, 0xFB]), '25.1 g');
      }
    });
  });

  group('ODX/PDX Güvenlik Savunmaları (ZIP-bomb, Path-Traversal, XXE)', () {
    test('XXE / DOCTYPE / ENTITY içeren XML kesinlikle reddedilir', () async {
      const xxeXml = '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE foo [<!ENTITY xxe SYSTEM "file:///etc/passwd">]>
<ODX MODEL-VERSION="2.2.0"><SHORT-NAME>&xxe;</SHORT-NAME></ODX>''';

      const importer = OdxPdxImporter();
      await expectLater(
        () => importer.importBytes(
          bytes: Uint8List.fromList(utf8.encode(xxeXml)),
          sourceFileName: 'evil_xxe.odx',
        ),
        throwsA(
          isA<OdxSecurityException>().having(
            (e) => e.violation,
            'violation',
            OdxSecurityViolation.xxeForbidden,
          ),
        ),
      );
    });

    test('Path-traversal (../, mutlak yol, Windows sürücü harfi) içeren PDX kesinlikle reddedilir', () async {
      const importer = OdxPdxImporter();
      for (final evilPath in const [
        '../../etc/passwd.odx',
        '/etc/shadow.odx',
        r'C:\Windows\win.odx',
      ]) {
        final zipBytes = _buildZipBytes({
          evilPath: utf8.encode('<ODX MODEL-VERSION="2.2.0"/>'),
        });
        await expectLater(
          () => importer.importBytes(
            bytes: zipBytes,
            sourceFileName: 'evil_traversal.pdx',
          ),
          throwsA(
            isA<OdxSecurityException>().having(
              (e) => e.violation,
              'violation',
              OdxSecurityViolation.pathTraversal,
            ),
          ),
        );
      }
    });

    test('ZIP-bomb (yüksek sıkıştırma oranı, fazla dosya sayısı, aşırı açılmış boyut) reddedilir', () async {
      // 1. Yüksek sıkıştırma oranı: 256 KB tekrarlı sıfır/boşluk -> ~300B ZIP (>800x oran!)
      final repetitive = List<int>.filled(256 * 1024, 0x20);
      final highRatioZip = _buildZipBytes({'bomb.odx': repetitive});
      const importer = OdxPdxImporter();
      await expectLater(
        () => importer.importBytes(
          bytes: highRatioZip,
          sourceFileName: 'ratio_bomb.pdx',
        ),
        throwsA(
          isA<OdxSecurityException>().having(
            (e) => e.violation,
            'violation',
            OdxSecurityViolation.zipBomb,
          ),
        ),
      );

      // 2. Dosya sayısı sınırı aşımı
      const strictCountImporter = OdxPdxImporter(
        limits: OdxImportLimits(maxEntryCount: 3),
      );
      final manyFilesZip = _buildZipBytes({
        'a.odx': utf8.encode('<ODX/>'),
        'b.odx': utf8.encode('<ODX/>'),
        'c.odx': utf8.encode('<ODX/>'),
        'd.odx': utf8.encode('<ODX/>'),
      });
      await expectLater(
        () => strictCountImporter.importBytes(
          bytes: manyFilesZip,
          sourceFileName: 'many_files.pdx',
        ),
        throwsA(
          isA<OdxSecurityException>().having(
            (e) => e.violation,
            'violation',
            OdxSecurityViolation.zipBomb,
          ),
        ),
      );

      // 3. Açılmış boyut sınırı aşımı
      const strictSizeImporter = OdxPdxImporter(
        limits: OdxImportLimits(
          maxUncompressedBytes: 1024,
          maxCompressionRatio: 10000,
        ),
      );
      final oversizeZip = _buildZipBytes({
        'big.odx': List<int>.generate(2048, (i) => 65 + (i % 26)),
      });
      await expectLater(
        () => strictSizeImporter.importBytes(
          bytes: oversizeZip,
          sourceFileName: 'oversize.pdx',
        ),
        throwsA(
          isA<OdxSecurityException>().having(
            (e) => e.violation,
            'violation',
            OdxSecurityViolation.zipBomb,
          ),
        ),
      );
    });
  });

  group('Çözümleme Öncelik Zinciri: İçe Aktarılan ODX/PDX -> SQLite Katalog -> Şeffaf Ham Hex', () {
    test('ODX/PDX içe aktarıldığında DTC ve OEM Snapshot DID öncelikli çözülür; bilinmeyen DID ham hex kalır', () async {
      final repo = OfflineDtcCatalogRepository(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        overrideFilePath: File('assets/db/dtc_ftb_catalog.sqlite').path,
      );
      await repo.open();
      addTearDown(repo.close);

      final overlay = OdxOverlayCatalog();
      final knowledge = DtcKnowledgeService(
        catalogRepository: repo,
        odxOverlay: overlay,
      );

      // İçe aktarma öncesi -> SQLite + kürasyonlu sözlük
      final before = await knowledge.resolveAsync('P0401', ftbHex: '62');
      expect(before.titleTurkish, isNot(contains('(ODX)')));

      // PDX içe aktar -> artık 1. öncelik ODX/PDX!
      const importer = OdxPdxImporter();
      final bundle = await importer.importFile('test/fixtures/odx/psa_edc17_sample.pdx');
      overlay.addBundle(bundle);

      final after = await knowledge.resolveAsync('P0401', ftbHex: '62');
      expect(after.titleTurkish, contains('(ODX)'));
      expect(after.ftbHex, '62');

      // Snapshot DID zenginleştirmesi: 0xD401 ODX'te tanımlı -> ölçeklenir; 0xD999 tanımsız -> ham hex!
      final d401 = overlay.lookupDid('D401');
      expect(d401, isNotNull);
      expect(d401!.displayLabel, contains('DPF Kurum Kütlesi'));
      expect(d401.formatRawBytes(const [0x00, 0xFA]), '25 g');
      expect(overlay.lookupDid('D999'), isNull);

      const rawSnap = UdsDidReading(
        didHex: 'D401',
        rawBytes: [0x00, 0xFA],
      );
      expect(rawSnap.isVerifiedKnown, isFalse);

      // Marka normalizasyonu: 'Citroën' -> 'PSA' SQLite araması çalışmalı
      final citroenDtc = await repo.lookupDtc('B1003', oemBrand: 'Citroën');
      expect(citroenDtc, isNotNull);
      expect(citroenDtc!.oemBrand, 'PSA');
    });

    test('Başlığı sahte (header-spoofed) ZIP-bomb akışlı açmada RAM taşmadan reddedilir', () async {
      // Gerçek boyutu 200 KB olan sıkıştırılabilir bir XML girdisi üret, sonra
      // ZIP local & central header'ındaki uncompressed size alanını sahte olarak 64B yaz!
      final payload = utf8.encode('<ODX>${'A' * (200 * 1024)}</ODX>');
      final legitZip = _buildZipBytes({'spoof.odx': payload});
      final spoofed = Uint8List.fromList(legitZip);
      final realLen = payload.length;
      final b0 = realLen & 0xFF;
      final b1 = (realLen >> 8) & 0xFF;
      final b2 = (realLen >> 16) & 0xFF;
      final b3 = (realLen >> 24) & 0xFF;
      var patched = 0;
      for (var i = 0; i + 3 < spoofed.length; i++) {
        if (spoofed[i] == b0 &&
            spoofed[i + 1] == b1 &&
            spoofed[i + 2] == b2 &&
            spoofed[i + 3] == b3) {
          spoofed[i] = 64;
          spoofed[i + 1] = 0;
          spoofed[i + 2] = 0;
          spoofed[i + 3] = 0;
          patched++;
        }
      }
      expect(patched, greaterThanOrEqualTo(2));

      const strictImporter = OdxPdxImporter(
        limits: OdxImportLimits(
          maxUncompressedBytes: 32 * 1024,
          maxCompressionRatio: 10000,
        ),
      );
      await expectLater(
        () => strictImporter.importBytes(
          bytes: spoofed,
          sourceFileName: 'spoofed_bomb.pdx',
        ),
        throwsA(
          isA<OdxSecurityException>().having(
            (e) => e.violation,
            'violation',
            OdxSecurityViolation.zipBomb,
          ),
        ),
      );
    });
  });
}
