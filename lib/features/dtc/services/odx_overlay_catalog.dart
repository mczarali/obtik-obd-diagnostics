import '../../../obd/protocol/uds_dtc_decoder.dart';
import '../models/odx_import_models.dart';

/// İçe aktarılan `.odx` / `.pdx` tanımlarını bellekte (ve isteğe bağlı yerel SQLite
/// kalıcılığıyla) en yüksek öncelikli çözümleme katmanı olarak sunan depo.
///
/// Çözümleme öncelik sırası (DECISIONS.md D10):
/// 1. İçe Aktarılan ODX/PDX (`OdxOverlayCatalog`)
/// 2. Çevrimdışı SQLite Katalog / Kürasyonlu TR sözlük
/// 3. Şeffaf Ham Hex / SAE J2012 yapısal yedek (sıfır halüsinasyon)
class OdxOverlayCatalog {
  final List<OdxImportBundle> _bundles = <OdxImportBundle>[];
  final Map<String, OdxDtcDefinition> _dtcByFullCode = <String, OdxDtcDefinition>{};
  final Map<String, OdxDtcDefinition> _dtcByCode5 = <String, OdxDtcDefinition>{};
  final Map<String, OdxDidDefinition> _didByHex = <String, OdxDidDefinition>{};

  List<OdxImportBundle> get bundles => List.unmodifiable(_bundles);
  bool get hasImports => _bundles.isNotEmpty;
  int get totalDtcCount => _dtcByFullCode.length;
  int get totalDidCount => _didByHex.length;

  void addBundle(OdxImportBundle bundle) {
    _bundles.removeWhere((b) => b.sourceFileName == bundle.sourceFileName);
    _bundles.add(bundle);
    _rebuildIndices();
  }

  void loadBundles(List<OdxImportBundle> bundles) {
    _bundles
      ..clear()
      ..addAll(bundles);
    _rebuildIndices();
  }

  void removeBundle(String sourceFileName) {
    _bundles.removeWhere((b) => b.sourceFileName == sourceFileName);
    _rebuildIndices();
  }

  void clear() {
    _bundles.clear();
    _rebuildIndices();
  }

  /// Önce tam 3-baytlık `CODE-FTB` (örn. `P0401-62`), yoksa 5 karakterlik ana kodla arar.
  OdxDtcDefinition? lookupDtc(String code5, {String? ftbHex}) {
    final normCode = code5.trim().toUpperCase();
    if (ftbHex != null && ftbHex.trim().isNotEmpty) {
      final normFtb = ftbHex.trim().toUpperCase().padLeft(2, '0');
      final exact = _dtcByFullCode['$normCode-$normFtb'];
      if (exact != null) return exact;
    }
    return _dtcByCode5[normCode];
  }

  /// 4 haneli DID hex koduyla (örn. `D401`, `F40C`) doğrulanmış ODX DID tanımını döner.
  /// Tanımlı değilse null döner (sıfır halüsinasyon).
  OdxDidDefinition? lookupDid(String didHex) {
    final norm = didHex.trim().toUpperCase().padLeft(4, '0');
    return _didByHex[norm];
  }

  /// İçe aktarılan ODX DID tanımlarını `UdsDtcDecoder.decodeSnapshotByDtc` için
  /// bayt uzunluklarıyla birlikte `VerifiedDidSpec` haritasına çevirir.
  Map<String, VerifiedDidSpec> toVerifiedDidSpecs() {
    final specs = <String, VerifiedDidSpec>{};
    for (final entry in _didByHex.entries) {
      final def = entry.value;
      final byteLen = def.bitLength > 0 ? (def.bitLength + 7) ~/ 8 : 0;
      if (byteLen <= 0 || byteLen > 4) continue;
      specs[entry.key] = VerifiedDidSpec(
        didHex: entry.key,
        labelTurkish: '${def.displayLabel} (ODX)',
        byteLength: byteLen,
        formatter: (rawBytes) =>
            def.formatRawBytes(rawBytes) ??
            rawBytes
                .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
                .join(' '),
      );
    }
    return specs;
  }

  void _rebuildIndices() {
    _dtcByFullCode.clear();
    _dtcByCode5.clear();
    _didByHex.clear();
    for (final bundle in _bundles) {
      for (final dtc in bundle.dtcs) {
        _dtcByFullCode[dtc.fullKey] = dtc;
        _dtcByCode5.putIfAbsent(dtc.code, () => dtc);
      }
      for (final did in bundle.dids) {
        if (did.didHex != null && did.didHex!.isNotEmpty) {
          _didByHex[did.didHex!.toUpperCase()] = did;
        }
      }
    }
  }
}
