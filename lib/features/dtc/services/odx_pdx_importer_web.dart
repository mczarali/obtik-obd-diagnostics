import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../../obd/protocol/dtc_decoder.dart';
import '../models/odx_import_models.dart';

/// Güvenlik sınırları (ZIP-bomb, path-traversal ve XXE koruması).
class OdxImportLimits {
  const OdxImportLimits({
    this.maxArchiveBytes = 25 * 1024 * 1024,
    this.maxUncompressedBytes = 100 * 1024 * 1024,
    this.maxEntryCount = 500,
    this.maxCompressionRatio = 100.0,
    this.ratioCheckMinUncompressedBytes = 64 * 1024,
  });

  final int maxArchiveBytes;
  final int maxUncompressedBytes;
  final int maxEntryCount;
  final double maxCompressionRatio;
  final int ratioCheckMinUncompressedBytes;
}

/// Web önizlemesi için saf Dart `.odx` / `.pdx` ayrıştırıcısı (dart:io / dart:isolate gerektirmez).
class OdxPdxImporter {
  const OdxPdxImporter({this.limits = const OdxImportLimits()});

  final OdxImportLimits limits;

  static final RegExp _xxeForbiddenPattern = RegExp(
    r'<!\s*(DOCTYPE|ENTITY)\b',
    caseSensitive: false,
  );
  static final RegExp _windowsDrivePattern = RegExp(r'^[a-zA-Z]:');
  static final RegExp _didSuffixPattern = RegExp(r'(?:^|_)([0-9A-F]{4})$');

  Future<OdxImportBundle> importFile(String filePath) async {
    throw const OdxSecurityException(
      violation: OdxSecurityViolation.invalidFormat,
      messageTurkish:
          'Web önizlemesinde doğrudan yerel dosya yolu okunamaz; lütfen Android/iOS uygulamasını kullanın.',
    );
  }

  Future<OdxImportBundle> importBytes({
    required Uint8List bytes,
    required String sourceFileName,
  }) async {
    return _parseSync(bytes: bytes, sourceFileName: sourceFileName, limits: limits);
  }

  static OdxImportBundle _parseSync({
    required Uint8List bytes,
    required String sourceFileName,
    required OdxImportLimits limits,
  }) {
    if (bytes.isEmpty) {
      throw const OdxSecurityException(
        violation: OdxSecurityViolation.invalidFormat,
        messageTurkish: 'Boş ODX/PDX dosyası içe aktarılamaz.',
      );
    }
    if (bytes.length > limits.maxArchiveBytes) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.zipBomb,
        messageTurkish: 'Dosya boyutu maksimum güvenlik sınırını aşıyor.',
      );
    }

    final isZip = bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07);

    final xmlDocuments = <String>[];
    if (isZip) {
      final archive = ZipDecoder().decodeBytes(bytes, verify: false);
      if (archive.length > limits.maxEntryCount) {
        throw OdxSecurityException(
          violation: OdxSecurityViolation.zipBomb,
          messageTurkish: 'ZIP-bomb koruması: Arşiv içi dosya sayısı sınırı aştı.',
        );
      }
      var totalUncompressed = 0;
      for (final entry in archive) {
        _assertSafeArchivePath(entry.name);
        if (!entry.isFile) continue;
        final declared = entry.size;
        if (declared > limits.maxUncompressedBytes ||
            totalUncompressed + declared > limits.maxUncompressedBytes) {
          throw const OdxSecurityException(
            violation: OdxSecurityViolation.zipBomb,
            messageTurkish: 'ZIP-bomb koruması: Açılmış arşiv boyutu sınırı aşıldı.',
          );
        }
        final lower = entry.name.toLowerCase();
        final isXml = lower.endsWith('.odx') ||
            lower.endsWith('.odx-d') ||
            lower.endsWith('.odx-v') ||
            lower.endsWith('.odx-c') ||
            lower.endsWith('.odx-e') ||
            lower.endsWith('.xml');
        if (!isXml || p.basename(lower) == 'index.xml') {
          totalUncompressed += declared;
          continue;
        }
        final Uint8List rawBytes = entry.content;
        totalUncompressed += rawBytes.length;
        if (totalUncompressed > limits.maxUncompressedBytes) {
          throw const OdxSecurityException(
            violation: OdxSecurityViolation.zipBomb,
            messageTurkish: 'ZIP-bomb koruması: Gerçek açılmış boyut sınırı aşıldı.',
          );
        }
        xmlDocuments.add(_decodeXmlBytes(rawBytes));
      }
    } else {
      xmlDocuments.add(_decodeXmlBytes(bytes));
    }

    if (xmlDocuments.isEmpty) {
      throw const OdxSecurityException(
        violation: OdxSecurityViolation.invalidFormat,
        messageTurkish: 'Dosya içinde geçerli ODX teşhis XML katmanı bulunamadı.',
      );
    }

    final ecuNames = <String>{};
    final dtcByKey = <String, OdxDtcDefinition>{};
    final didByKey = <String, OdxDidDefinition>{};

    for (final xmlStr in xmlDocuments) {
      if (_xxeForbiddenPattern.hasMatch(xmlStr)) {
        throw const OdxSecurityException(
          violation: OdxSecurityViolation.xxeForbidden,
          messageTurkish: 'XXE koruması: DTD/ENTITY içeren ODX reddedildi.',
        );
      }
      final doc = XmlDocument.parse(xmlStr);
      for (final layer in [
        ...doc.findAllElements('BASE-VARIANT'),
        ...doc.findAllElements('ECU-VARIANT'),
      ]) {
        final ecuName = _directChildText(layer, 'SHORT-NAME')?.trim() ?? 'ECU';
        ecuNames.add(ecuName);
        for (final dtcEl in layer.findAllElements('DTC')) {
          final shortName = _directChildText(dtcEl, 'SHORT-NAME')?.trim() ?? '';
          final tcInt = int.tryParse(_directChildText(dtcEl, 'TROUBLE-CODE')?.trim() ?? '');
          if (tcInt == null || tcInt < 0 || tcInt > 0xFFFFFF) continue;
          final b0 = (tcInt >> 16) & 0xFF;
          final b1 = (tcInt >> 8) & 0xFF;
          final ftb = tcInt & 0xFF;
          final code5 = DtcDecoder.decodeTwoBytes(b0, b1);
          final ftbHex = ftb.toRadixString(16).padLeft(2, '0').toUpperCase();
          final tcHex = tcInt.toRadixString(16).padLeft(6, '0').toUpperCase();
          final text = _directChildText(dtcEl, 'TEXT')?.trim() ?? shortName;
          dtcByKey.putIfAbsent(
            '$ecuName|$tcHex',
            () => OdxDtcDefinition(
              ecuName: ecuName,
              shortName: shortName,
              troubleCodeHex: tcHex,
              code: code5,
              ftbHex: ftbHex,
              displayCode: '$code5-$ftbHex',
              text: text,
              sourceFile: sourceFileName,
            ),
          );
        }
        for (final dopEl in layer.findAllElements('DATA-OBJECT-PROP')) {
          final shortName = _directChildText(dopEl, 'SHORT-NAME')?.trim() ?? '';
          if (shortName.isEmpty) continue;
          final longName = _directChildText(dopEl, 'LONG-NAME')?.trim() ?? shortName;
          final dct = _directChild(dopEl, 'DIAG-CODED-TYPE');
          final bitLength =
              int.tryParse(_directChildText(dct, 'BIT-LENGTH')?.trim() ?? '') ?? 0;
          final m = _didSuffixPattern.firstMatch(shortName.toUpperCase());
          didByKey.putIfAbsent(
            '$ecuName|$shortName',
            () => OdxDidDefinition(
              ecuName: ecuName,
              shortName: shortName,
              longName: longName,
              unit: '',
              bitLength: bitLength,
              scale: 1.0,
              offset: 0.0,
              didHex: m?.group(1),
              sourceFile: sourceFileName,
            ),
          );
        }
      }
    }

    return OdxImportBundle(
      sourceFileName: sourceFileName,
      importedAt: DateTime.now(),
      ecuNames: ecuNames.toList()..sort(),
      dtcs: List.unmodifiable(dtcByKey.values),
      dids: List.unmodifiable(didByKey.values),
    );
  }

  static String _decodeXmlBytes(Uint8List rawBytes) {
    try {
      return utf8.decode(rawBytes, allowMalformed: false);
    } on FormatException {
      return latin1.decode(rawBytes);
    }
  }

  static void _assertSafeArchivePath(String rawName) {
    final normalized = rawName.replaceAll('\\', '/').trim();
    if (rawName.contains('\x00') ||
        normalized.startsWith('/') ||
        _windowsDrivePattern.hasMatch(normalized) ||
        normalized.split('/').contains('..')) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.pathTraversal,
        messageTurkish: 'Path-traversal koruması: Geçersiz arşiv yolu ($rawName).',
      );
    }
  }

  static XmlElement? _directChild(XmlElement? parent, String tag) {
    if (parent == null) return null;
    for (final c in parent.childElements) {
      if (c.name.local == tag) return c;
    }
    return null;
  }

  static String? _directChildText(XmlElement? parent, String tag) =>
      _directChild(parent, tag)?.innerText;
}
