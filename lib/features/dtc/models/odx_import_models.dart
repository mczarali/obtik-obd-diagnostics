/// ODX/PDX güvenlik ihlali türleri.
enum OdxSecurityViolation {
  zipBomb,
  pathTraversal,
  xxeForbidden,
  invalidFormat,
}

/// Zararlı veya bozuk `.odx` / `.pdx` dosyalarını reddeden güvenlik istisnası.
class OdxSecurityException implements Exception {
  const OdxSecurityException({
    required this.violation,
    required this.messageTurkish,
  });

  final OdxSecurityViolation violation;
  final String messageTurkish;

  @override
  String toString() => 'OdxSecurityException(${violation.name}): $messageTurkish';
}

/// İçe aktarılan `.odx` / `.pdx` dosyasından çözümlenen 3-baytlık DTC + FTB tanımı.
class OdxDtcDefinition {
  const OdxDtcDefinition({
    required this.ecuName,
    required this.shortName,
    required this.troubleCodeHex,
    required this.code,
    required this.ftbHex,
    required this.displayCode,
    required this.text,
    required this.sourceFile,
  });

  final String ecuName;
  final String shortName;
  final String troubleCodeHex; // 6 haneli 24-bit hex (örn. 040162)
  final String code; // 5 karakterlik SAE J2012 (örn. P0401)
  final String ftbHex; // 2 haneli FTB hex (örn. 62)
  final String displayCode; // Örn. P0401-62
  final String text;
  final String sourceFile;

  String get fullKey => '$code-$ftbHex';

  Map<String, dynamic> toJson() => {
        'ecu': ecuName,
        'shortName': shortName,
        'troubleCodeHex': troubleCodeHex,
        'code': code,
        'ftbHex': ftbHex,
        'displayCode': displayCode,
        'text': text,
        'sourceFile': sourceFile,
      };

  factory OdxDtcDefinition.fromJson(Map<String, dynamic> m) => OdxDtcDefinition(
        ecuName: m['ecu'] as String? ?? '',
        shortName: m['shortName'] as String? ?? '',
        troubleCodeHex: m['troubleCodeHex'] as String? ?? '',
        code: m['code'] as String? ?? '',
        ftbHex: m['ftbHex'] as String? ?? '00',
        displayCode: m['displayCode'] as String? ?? '',
        text: m['text'] as String? ?? '',
        sourceFile: m['sourceFile'] as String? ?? '',
      );
}

/// İçe aktarılan `.odx` / `.pdx` dosyasından çözümlenen DID / Data Object Property tanımı.
class OdxDidDefinition {
  const OdxDidDefinition({
    required this.ecuName,
    required this.shortName,
    required this.longName,
    required this.unit,
    required this.bitLength,
    required this.scale,
    required this.offset,
    this.didHex,
    this.isSigned = false,
    required this.sourceFile,
  });

  final String ecuName;
  final String shortName;
  final String longName;
  final String unit;
  final int bitLength;
  final double scale;
  final double offset;
  final String? didHex; // 4 haneli DID hex (örn. F40C, D401)
  final bool isSigned;
  final String sourceFile;

  String get displayLabel => longName.isNotEmpty ? longName : shortName;

  /// Ham baytları doğrulanan ODX doğrusal formülüyle (`raw * scale + offset`) biçimlendirir.
  String? formatRawBytes(List<int> rawBytes) {
    if (rawBytes.isEmpty) return null;
    final expectedBytes = bitLength > 0 ? (bitLength + 7) ~/ 8 : rawBytes.length;
    if (rawBytes.length < expectedBytes || expectedBytes > 4) return null;

    var rawInt = 0;
    for (var i = 0; i < expectedBytes; i++) {
      rawInt = (rawInt << 8) | (rawBytes[i] & 0xFF);
    }
    if (isSigned && bitLength > 0 && bitLength <= 32) {
      final signBit = 1 << (bitLength - 1);
      if ((rawInt & signBit) != 0) {
        rawInt -= (1 << bitLength);
      }
    }
    final phys = rawInt * scale + offset;
    final numStr = (phys - phys.roundToDouble()).abs() < 0.001
        ? phys.round().toString()
        : phys.toStringAsFixed(1);
    return unit.isNotEmpty ? '$numStr $unit' : numStr;
  }

  Map<String, dynamic> toJson() => {
        'ecu': ecuName,
        'shortName': shortName,
        'longName': longName,
        'unit': unit,
        'bitLength': bitLength,
        'scale': scale,
        'offset': offset,
        'didHex': didHex,
        'isSigned': isSigned,
        'sourceFile': sourceFile,
      };

  factory OdxDidDefinition.fromJson(Map<String, dynamic> m) => OdxDidDefinition(
        ecuName: m['ecu'] as String? ?? '',
        shortName: m['shortName'] as String? ?? '',
        longName: m['longName'] as String? ?? '',
        unit: m['unit'] as String? ?? '',
        bitLength: (m['bitLength'] as num?)?.toInt() ?? 0,
        scale: (m['scale'] as num?)?.toDouble() ?? 1.0,
        offset: (m['offset'] as num?)?.toDouble() ?? 0.0,
        didHex: m['didHex'] as String?,
        isSigned: m['isSigned'] as bool? ?? false,
        sourceFile: m['sourceFile'] as String? ?? '',
      );
}

/// Başarıyla ayrıştırılan bir `.odx` veya `.pdx` dosyasının özet ve veri paketi.
class OdxImportBundle {
  const OdxImportBundle({
    required this.sourceFileName,
    required this.importedAt,
    required this.ecuNames,
    required this.dtcs,
    required this.dids,
  });

  final String sourceFileName;
  final DateTime importedAt;
  final List<String> ecuNames;
  final List<OdxDtcDefinition> dtcs;
  final List<OdxDidDefinition> dids;

  Map<String, dynamic> toJson() => {
        'sourceFile': sourceFileName,
        'importedAt': importedAt.toIso8601String(),
        'ecuNames': ecuNames,
        'dtcCount': dtcs.length,
        'didCount': dids.length,
        'dtcs': dtcs.map((d) => d.toJson()).toList(growable: false),
        'dids': dids.map((d) => d.toJson()).toList(growable: false),
      };

  factory OdxImportBundle.fromJson(Map<String, dynamic> m) => OdxImportBundle(
        sourceFileName: m['sourceFile'] as String? ?? '',
        importedAt: DateTime.tryParse(m['importedAt'] as String? ?? '') ??
            DateTime.now(),
        ecuNames: (m['ecuNames'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        dtcs: (m['dtcs'] as List? ?? const [])
            .map((e) => OdxDtcDefinition.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(growable: false),
        dids: (m['dids'] as List? ?? const [])
            .map((e) => OdxDidDefinition.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(growable: false),
      );
}
