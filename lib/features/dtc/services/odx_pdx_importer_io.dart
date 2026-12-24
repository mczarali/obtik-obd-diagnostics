import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../../obd/protocol/dtc_decoder.dart';
import '../models/odx_import_models.dart';

/// Güvenlik sınırları (ZIP-bomb, path-traversal ve XXE koruması).
class OdxImportLimits {
  const OdxImportLimits({
    this.maxArchiveBytes = 25 * 1024 * 1024, // 25 MB
    this.maxUncompressedBytes = 100 * 1024 * 1024, // 100 MB
    this.maxEntryCount = 500,
    this.maxCompressionRatio = 100.0,
    this.ratioCheckMinUncompressedBytes = 64 * 1024, // 64 KB üzeri oran denetimi
  });

  final int maxArchiveBytes;
  final int maxUncompressedBytes;
  final int maxEntryCount;
  final double maxCompressionRatio;
  final int ratioCheckMinUncompressedBytes;
}

/// Saf Dart çevrimdışı `.odx` / `.pdx` içe aktarıcısı.
///
/// - UI donmasını önlemek için tüm açma/XML ayrıştırma işini arka plan `Isolate.run`
///   içinde yürütür.
/// - ZIP-bomb (arşiv boyutu, açılmış toplam boyut, dosya sayısı, sıkıştırma oranı),
///   path-traversal (`../`, kök `/` veya sürücü harfi) ve XXE (`<!DOCTYPE` / `<!ENTITY`)
///   korumalarını ayrıştırma öncesinde zorunlu uygular.
class OdxPdxImporter {
  const OdxPdxImporter({this.limits = const OdxImportLimits()});

  final OdxImportLimits limits;

  static final RegExp _xxeForbiddenPattern = RegExp(
    r'<!\s*(DOCTYPE|ENTITY)\b',
    caseSensitive: false,
  );

  static final RegExp _windowsDrivePattern = RegExp(r'^[a-zA-Z]:');
  static final RegExp _didSuffixPattern = RegExp(r'(?:^|_)([0-9A-F]{4})$');

  /// Yerel dosya yolundan `.odx`, `.odx-d` veya `.pdx` dosyasını arka plan `Isolate`
  /// içinde güvenle ayrıştırır.
  Future<OdxImportBundle> importFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.invalidFormat,
        messageTurkish: 'Seçilen ODX/PDX dosyası bulunamadı: $filePath',
      );
    }
    final length = await file.length();
    if (length > limits.maxArchiveBytes) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.zipBomb,
        messageTurkish:
            'Dosya boyutu güvenlik sınırını (${limits.maxArchiveBytes ~/ (1024 * 1024)} MB) aşıyor.',
      );
    }
    final bytes = await file.readAsBytes();
    final fileName = p.basename(filePath);
    return importBytes(bytes: bytes, sourceFileName: fileName);
  }

  /// Ham bayt dizisini arka plan `Isolate.run` üzerinde güvenle ayrıştırır.
  Future<OdxImportBundle> importBytes({
    required Uint8List bytes,
    required String sourceFileName,
  }) {
    final cfg = limits;
    return Isolate.run(
      () => _parseSyncInIsolate(
        bytes: bytes,
        sourceFileName: sourceFileName,
        limits: cfg,
      ),
    );
  }

  static OdxImportBundle _parseSyncInIsolate({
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
        messageTurkish:
            'Dosya boyutu maksimum güvenlik sınırını (${limits.maxArchiveBytes} B) aşıyor.',
      );
    }

    final xmlDocuments = <String>[];
    final isZipMagic = bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07);

    if (isZipMagic || sourceFileName.toLowerCase().endsWith('.pdx')) {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeBytes(bytes, verify: false);
      } catch (_) {
        throw const OdxSecurityException(
          violation: OdxSecurityViolation.invalidFormat,
          messageTurkish: 'PDX (ZIP) arşivi bozuk veya okunamıyor.',
        );
      }

      if (archive.length > limits.maxEntryCount) {
        throw OdxSecurityException(
          violation: OdxSecurityViolation.zipBomb,
          messageTurkish:
              'ZIP-bomb koruması: Arşiv içi dosya sayısı (${archive.length}) sınırı (${limits.maxEntryCount}) aştı.',
        );
      }

      var totalUncompressed = 0;
      for (final entry in archive) {
        _assertSafeArchivePath(entry.name);
        if (!entry.isFile) continue;

        // Önce başlık beyan edilen boyutu denetle (belleğe açmadan önce)
        final declaredSize = entry.size;
        if (declaredSize > limits.maxUncompressedBytes ||
            totalUncompressed + declaredSize > limits.maxUncompressedBytes) {
          throw OdxSecurityException(
            violation: OdxSecurityViolation.zipBomb,
            messageTurkish:
                'ZIP-bomb koruması: Açılmış toplam arşiv boyutu güvenlik sınırını (${limits.maxUncompressedBytes} B) aşıyor.',
          );
        }

        // Sıkıştırma oranı denetimi (hem başlık hem gerçek açılmış boyutla)
        final compressedSize = entry.rawContent?.length ?? 0;
        if (declaredSize >= limits.ratioCheckMinUncompressedBytes &&
            compressedSize > 0) {
          final ratio = declaredSize / compressedSize;
          if (ratio > limits.maxCompressionRatio) {
            throw OdxSecurityException(
              violation: OdxSecurityViolation.zipBomb,
              messageTurkish:
                  'ZIP-bomb koruması: Şüpheli sıkıştırma oranı (${ratio.toStringAsFixed(1)}x > ${limits.maxCompressionRatio}x) tespit edildi.',
            );
          }
        }

        final lowerName = entry.name.toLowerCase();
        final isOdxXml = lowerName.endsWith('.odx') ||
            lowerName.endsWith('.odx-d') ||
            lowerName.endsWith('.odx-v') ||
            lowerName.endsWith('.odx-c') ||
            lowerName.endsWith('.odx-e') ||
            lowerName.endsWith('.xml');
        if (!isOdxXml || p.basename(lowerName) == 'index.xml') {
          totalUncompressed += declaredSize;
          continue;
        }

        final Uint8List rawBytes = _readEntryBytesBounded(
          entry: entry,
          remainingBudget: limits.maxUncompressedBytes - totalUncompressed,
          compressedSize: compressedSize,
          limits: limits,
        );

        totalUncompressed += rawBytes.length;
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
      _assertNoXxeOrDtd(xmlStr);
      final XmlDocument doc;
      try {
        doc = XmlDocument.parse(xmlStr);
      } catch (e) {
        throw OdxSecurityException(
          violation: OdxSecurityViolation.invalidFormat,
          messageTurkish: 'ODX XML ayrıştırma hatası: $e',
        );
      }

      _extractFromOdxDocument(
        doc: doc,
        sourceFileName: sourceFileName,
        ecuNames: ecuNames,
        dtcByKey: dtcByKey,
        didByKey: didByKey,
      );
    }

    final sortedDtcs = dtcByKey.values.toList()
      ..sort((a, b) {
        final c = a.ecuName.compareTo(b.ecuName);
        return c != 0 ? c : a.troubleCodeHex.compareTo(b.troubleCodeHex);
      });
    final sortedDids = didByKey.values.toList()
      ..sort((a, b) {
        final c = a.ecuName.compareTo(b.ecuName);
        return c != 0 ? c : a.shortName.compareTo(b.shortName);
      });

    return OdxImportBundle(
      sourceFileName: sourceFileName,
      importedAt: DateTime.now(),
      ecuNames: ecuNames.toList()..sort(),
      dtcs: List.unmodifiable(sortedDtcs),
      dids: List.unmodifiable(sortedDids),
    );
  }

  /// Akışlı (streaming) sınırlı açma: başlığı sahte (header-spoofed) bir ZIP-bomb
  /// RAM'e şişmeden önce parça bazında `maxUncompressedBytes` ve `maxCompressionRatio`
  /// sınırlarını anında zorlar.
  static Uint8List _readEntryBytesBounded({
    required ArchiveFile entry,
    required int remainingBudget,
    required int compressedSize,
    required OdxImportLimits limits,
  }) {
    if (remainingBudget <= 0) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.zipBomb,
        messageTurkish:
            'ZIP-bomb koruması: Açılmış toplam arşiv boyutu güvenlik sınırını (${limits.maxUncompressedBytes} B) aşıyor.',
      );
    }

    final rawContent = entry.rawContent;
    if (rawContent == null) {
      return Uint8List(0);
    }

    // Sıkıştırılmamış (STORE) kayıt doğrudan ham akıştan okunur (zaten maxArchiveBytes sınırlı)
    if (!entry.isCompressed) {
      final stored = rawContent.getStream(decompress: false).toUint8List();
      if (stored.length > remainingBudget) {
        throw OdxSecurityException(
          violation: OdxSecurityViolation.zipBomb,
          messageTurkish:
              'ZIP-bomb koruması: Gerçek açılmış boyut sınırı (${limits.maxUncompressedBytes} B) aşıldı.',
        );
      }
      return stored;
    }

    // Yalnızca standart PDX DEFLATE sıkıştırmasını akışlı olarak aç
    if (entry.compression != null &&
        entry.compression != CompressionType.deflate) {
      throw const OdxSecurityException(
        violation: OdxSecurityViolation.zipBomb,
        messageTurkish:
            'ZIP-bomb koruması: Desteklenmeyen PDX sıkıştırma yöntemi reddedildi.',
      );
    }

    final compressedBytes =
        rawContent.getStream(decompress: false).toUint8List();
    final effectiveCompressedLen =
        compressedSize > 0 ? compressedSize : compressedBytes.length;

    final filter = RawZLibFilter.inflateFilter(raw: true);
    final builder = BytesBuilder(copy: false);
    const inputChunkSize = 16 * 1024;

    void drainFilter({required bool flush}) {
      while (true) {
        final out = filter.processed(flush: flush);
        if (out == null || out.isEmpty) break;
        builder.add(out);
        final currentLen = builder.length;
        if (currentLen > remainingBudget) {
          throw OdxSecurityException(
            violation: OdxSecurityViolation.zipBomb,
            messageTurkish:
                'ZIP-bomb koruması: Akışlı açma sırasında boyut sınırı (${limits.maxUncompressedBytes} B) aşıldı.',
          );
        }
        if (currentLen >= limits.ratioCheckMinUncompressedBytes &&
            effectiveCompressedLen > 0) {
          final actualRatio = currentLen / effectiveCompressedLen;
          if (actualRatio > limits.maxCompressionRatio) {
            throw OdxSecurityException(
              violation: OdxSecurityViolation.zipBomb,
              messageTurkish:
                  'ZIP-bomb koruması: Gerçek sıkıştırma oranı (${actualRatio.toStringAsFixed(1)}x) sınırı aştı.',
            );
          }
        }
      }
    }

    try {
      for (var off = 0; off < compressedBytes.length; off += inputChunkSize) {
        final end = (off + inputChunkSize > compressedBytes.length)
            ? compressedBytes.length
            : off + inputChunkSize;
        filter.process(compressedBytes, off, end);
        drainFilter(flush: false);
      }
      drainFilter(flush: true);
    } on OdxSecurityException {
      rethrow;
    } catch (e) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.invalidFormat,
        messageTurkish: 'PDX DEFLATE akışı açılamadı: $e',
      );
    }

    return builder.takeBytes();
  }

  /// Avrupa OEM `.odx` dosyaları sıkça UTF-8 veya ISO-8859-1 (Latin-1) kullanır.
  static String _decodeXmlBytes(Uint8List rawBytes) {
    try {
      return utf8.decode(rawBytes, allowMalformed: false);
    } on FormatException {
      return latin1.decode(rawBytes);
    }
  }

  static void _assertSafeArchivePath(String rawName) {
    if (rawName.contains('\x00')) {
      throw const OdxSecurityException(
        violation: OdxSecurityViolation.pathTraversal,
        messageTurkish: 'Path-traversal koruması: Arşiv yolunda geçersiz null bayt bulundu.',
      );
    }
    final normalized = rawName.replaceAll('\\', '/');
    if (normalized.startsWith('/') ||
        _windowsDrivePattern.hasMatch(normalized)) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.pathTraversal,
        messageTurkish:
            'Path-traversal koruması: Mutlak dosya yolu reddedildi ($rawName).',
      );
    }
    final segments = normalized.split('/');
    if (segments.any((s) => s == '..')) {
      throw OdxSecurityException(
        violation: OdxSecurityViolation.pathTraversal,
        messageTurkish:
            'Path-traversal koruması: Üst dizin kaçışı ("..") içeren arşiv yolu reddedildi ($rawName).',
      );
    }
  }

  static void _assertNoXxeOrDtd(String xmlStr) {
    if (_xxeForbiddenPattern.hasMatch(xmlStr)) {
      throw const OdxSecurityException(
        violation: OdxSecurityViolation.xxeForbidden,
        messageTurkish:
            'XXE/DTD güvenlik koruması: DOCTYPE veya ENTITY tanımı içeren XML dosyası reddedildi.',
      );
    }
  }

  static void _extractFromOdxDocument({
    required XmlDocument doc,
    required String sourceFileName,
    required Set<String> ecuNames,
    required Map<String, OdxDtcDefinition> dtcByKey,
    required Map<String, OdxDidDefinition> didByKey,
  }) {
    final layerTags = const {
      'BASE-VARIANT',
      'ECU-VARIANT',
      'ECU-SHARED-DATA',
      'FUNCTIONAL-GROUP',
      'PROTOCOL',
    };

    final layers = doc.descendants
        .whereType<XmlElement>()
        .where((e) => layerTags.contains(e.name.local));

    for (final layer in layers) {
      final ecuName = _directChildText(layer, 'SHORT-NAME') ?? 'UNKNOWN_ECU';
      final dds = _directChild(layer, 'DIAG-DATA-DICTIONARY-SPEC');
      if (dds == null) continue;
      ecuNames.add(ecuName);

      // Birim sözlüğü (UNIT ID -> DISPLAY-NAME / SHORT-NAME)
      final unitsById = <String, String>{};
      for (final unitEl in dds.findAllElements('UNIT')) {
        final id = unitEl.getAttribute('ID');
        if (id == null || id.isEmpty) continue;
        final display = _directChildText(unitEl, 'DISPLAY-NAME') ??
            _directChildText(unitEl, 'SHORT-NAME') ??
            '';
        unitsById[id] = display;
      }

      // 1. DTC-DOPS / DTCS / DTC
      for (final dtcEl in dds.findAllElements('DTC')) {
        final shortName = _directChildText(dtcEl, 'SHORT-NAME') ?? '';
        final tcRaw = _directChildText(dtcEl, 'TROUBLE-CODE')?.trim();
        if (tcRaw == null || tcRaw.isEmpty) continue;

        final tcInt = _parseTroubleCodeInt(tcRaw);
        if (tcInt == null) continue;
        final tcHex = tcInt.toRadixString(16).toUpperCase().padLeft(6, '0');
        final b0 = (tcInt >> 16) & 0xFF;
        final b1 = (tcInt >> 8) & 0xFF;
        final b2 = tcInt & 0xFF;
        final code5 = DtcDecoder.decodeTwoBytes(b0, b1);
        final ftbHex = b2.toRadixString(16).toUpperCase().padLeft(2, '0');

        final displayCode =
            _directChildText(dtcEl, 'DISPLAY-TROUBLE-CODE')?.trim() ??
                '$code5-$ftbHex';
        final text = _directChildText(dtcEl, 'TEXT')?.trim() ??
            _directChildText(dtcEl, 'LONG-NAME')?.trim() ??
            shortName;

        final key = '$ecuName|$tcHex';
        dtcByKey.putIfAbsent(
          key,
          () => OdxDtcDefinition(
            ecuName: ecuName,
            shortName: shortName,
            troubleCodeHex: tcHex,
            code: code5,
            ftbHex: ftbHex,
            displayCode: displayCode,
            text: text,
            sourceFile: sourceFileName,
          ),
        );
      }

      // 2. DATA-OBJECT-PROPS / DATA-OBJECT-PROP
      for (final dopEl in dds.findAllElements('DATA-OBJECT-PROP')) {
        final shortName = _directChildText(dopEl, 'SHORT-NAME') ?? '';
        if (shortName.isEmpty) continue;
        final longName = _directChildText(dopEl, 'LONG-NAME')?.trim() ?? '';

        final unitRef = _directChild(dopEl, 'UNIT-REF')?.getAttribute('ID-REF');
        final unit = (unitRef != null ? unitsById[unitRef] : null) ?? '';

        final dct = _directChild(dopEl, 'DIAG-CODED-TYPE');
        final bitLength =
            int.tryParse(_directChildText(dct, 'BIT-LENGTH')?.trim() ?? '') ?? 0;
        final baseType = dct?.getAttribute('BASE-DATA-TYPE') ?? '';
        final isSigned = baseType.toUpperCase().contains('A_INT');

        var scale = 1.0;
        var offset = 0.0;
        final cm = _directChild(dopEl, 'COMPU-METHOD');
        final cat = _directChildText(cm, 'CATEGORY')?.trim().toUpperCase();
        // Sıfır halüsinasyon: Yalnızca doğrulanmış IDENTICAL/LINEAR dönüşümlerini ölçekle;
        // TEXTTABLE / TAB-NOINTP gibi tablolu dönüşümleri ham hex olarak bırak.
        if (cat != null && cat != 'IDENTICAL' && cat != 'LINEAR') {
          continue;
        }
        if (cat == 'LINEAR') {
          final coeffs = cm?.findAllElements('COMPU-RATIONAL-COEFFS').firstOrNull;
          if (coeffs != null) {
            final numEl = _directChild(coeffs, 'COMPU-NUMERATOR');
            final denEl = _directChild(coeffs, 'COMPU-DENOMINATOR');
            final nums = numEl
                    ?.findElements('V')
                    .map((v) => double.tryParse(v.innerText.trim()) ?? 0.0)
                    .toList(growable: false) ??
                const <double>[];
            final dens = denEl
                    ?.findElements('V')
                    .map((v) => double.tryParse(v.innerText.trim()) ?? 1.0)
                    .toList(growable: false) ??
                const <double>[1.0];
            final den = dens.isNotEmpty && dens.first != 0 ? dens.first : 1.0;
            if (nums.length >= 2) {
              offset = nums[0] / den;
              scale = nums[1] / den;
            }
          }
        }

        final didHex = _extractDidHex(shortName, dopEl.getAttribute('ID'));
        final key = '$ecuName|$shortName';
        didByKey.putIfAbsent(
          key,
          () => OdxDidDefinition(
            ecuName: ecuName,
            shortName: shortName,
            longName: longName,
            unit: unit,
            bitLength: bitLength,
            scale: scale,
            offset: offset,
            didHex: didHex,
            isSigned: isSigned,
            sourceFile: sourceFileName,
          ),
        );
      }
    }
  }

  static int? _parseTroubleCodeInt(String raw) {
    final s = raw.trim();
    if (s.startsWith('0x') || s.startsWith('0X')) {
      return int.tryParse(s.substring(2), radix: 16);
    }
    return int.tryParse(s);
  }

  static String? _extractDidHex(String shortName, String? idAttr) {
    final upperShort = shortName.toUpperCase();
    final m = _didSuffixPattern.firstMatch(upperShort);
    if (m != null) return m.group(1);
    if (idAttr != null) {
      final idMatch = RegExp(r'DID_([0-9A-F]{4})', caseSensitive: false)
          .firstMatch(idAttr);
      if (idMatch != null) return idMatch.group(1)!.toUpperCase();
    }
    return null;
  }

  static XmlElement? _directChild(XmlElement? parent, String localName) {
    if (parent == null) return null;
    for (final node in parent.children) {
      if (node is XmlElement && node.name.local == localName) {
        return node;
      }
    }
    return null;
  }

  static String? _directChildText(XmlElement? parent, String localName) {
    return _directChild(parent, localName)?.innerText;
  }
}
