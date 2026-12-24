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

/// Web önizlemesi için bellek içi salt-okunur SAE J2012-DA FTB + GM + PSA/OEM DTC kataloğu.
class OfflineDtcCatalogRepository {
  OfflineDtcCatalogRepository({
    Object? databaseFactoryOverride,
    this.overrideFilePath,
    this.assetPath = 'assets/db/dtc_ftb_catalog.sqlite',
  });

  final String? overrideFilePath;
  final String assetPath;
  bool _open = false;

  bool get isOpen => _open;

  static const List<DtcCatalogRecord> _dtcs = [
    DtcCatalogRecord(
      code: 'B1003',
      oemBrand: 'PSA',
      titleTurkish: 'BSI Yapılandırma / Güvenli Besleme Devresi Hatası',
      titleEnglish: 'BSI Configuration / Safe Supply Circuit Fault',
      systemTurkish: 'PSA BSI (Gövde Kontrol Ünitesi)',
      severity: 'moderate',
    ),
    DtcCatalogRecord(
      code: 'U1F00',
      oemBrand: 'PSA',
      titleTurkish: 'BSI Arıza Kaydı Olayı / CAN Ağ İletişim Uyarısı',
      titleEnglish: 'BSI Fault Event Not Recorded / CAN Network Warning',
      systemTurkish: 'PSA CAN-Bus Ağ İletişimi',
      severity: 'advisory',
    ),
    DtcCatalogRecord(
      code: 'P1434',
      oemBrand: 'PSA',
      titleTurkish: 'DPF / FAP Katkı (Eolys) Pompası Çoklu Devre Arızası',
      titleEnglish: 'Multiplexed Additive Pump Fault',
      systemTurkish: 'PSA DPF / FAP Egzoz Arıtma',
      severity: 'critical',
    ),
    DtcCatalogRecord(
      code: 'C1380',
      oemBrand: 'PSA',
      titleTurkish: 'ABS / ESP Geri Dönüş Pompası Devresi Arızası',
      titleEnglish: 'ABS Recirculation Pump Circuit Fault',
      systemTurkish: 'PSA ABS / ESP Fren Sistemi',
      severity: 'critical',
    ),
    DtcCatalogRecord(
      code: 'P1400',
      oemBrand: 'PSA',
      titleTurkish: 'EGR / DPF Fark Basınç Sensörü Devresi Sapması',
      titleEnglish: 'EGR / DPF Differential Pressure Sensor Fault',
      systemTurkish: 'Egzoz Emisyon & DPF Sistemi',
      severity: 'moderate',
    ),
    DtcCatalogRecord(
      code: 'P0401',
      oemBrand: 'GENERIC',
      titleTurkish: 'Egzoz Gazı Devridaim (EGR) Akışı Yetersiz',
      titleEnglish: 'Exhaust Gas Recirculation Flow Insufficient',
      systemTurkish: 'Yardımcı Emisyon (EGR) Sistemi',
      severity: 'moderate',
    ),
    DtcCatalogRecord(
      code: 'P0560',
      oemBrand: 'GENERIC',
      titleTurkish: 'Sistem Voltajı Arızası',
      titleEnglish: 'System Voltage Malfunction',
      systemTurkish: 'Akü ve Şarj Sistemi',
      severity: 'critical',
    ),
    DtcCatalogRecord(
      code: 'P0561',
      oemBrand: 'GENERIC',
      titleTurkish: 'Sistem Voltajı Kararsız',
      titleEnglish: 'System Voltage Unstable',
      systemTurkish: 'Akü ve Şarj Sistemi',
      severity: 'moderate',
    ),
    DtcCatalogRecord(
      code: 'P0562',
      oemBrand: 'GENERIC',
      titleTurkish: 'Sistem Voltajı Düşük',
      titleEnglish: 'System Voltage Low',
      systemTurkish: 'Akü ve Şarj Sistemi',
      severity: 'critical',
    ),
    DtcCatalogRecord(
      code: 'P0563',
      oemBrand: 'GENERIC',
      titleTurkish: 'Sistem Voltajı Yüksek',
      titleEnglish: 'System Voltage High',
      systemTurkish: 'Akü ve Şarj Sistemi',
      severity: 'critical',
    ),
    DtcCatalogRecord(
      code: 'P0730',
      oemBrand: 'GENERIC',
      titleTurkish: 'Hatalı Vites Oranı (Şanzıman Kayması)',
      titleEnglish: 'Incorrect Gear Ratio',
      systemTurkish: 'Otomatik Şanzıman (TCM)',
      severity: 'critical',
    ),
    DtcCatalogRecord(
      code: 'P1351',
      oemBrand: 'PSA',
      titleTurkish: 'Ön Isıtma Rölesi Kontrol / Kızdırma Bujisi Besleme Hatası',
      titleEnglish: 'Preheating Relay Circuit / Glow Plugs Not Supplied',
      systemTurkish: 'PSA Dizel Ön Isıtma Sistemi',
      severity: 'advisory',
    ),
  ];

  static const Map<String, FtbCatalogEntry> _ftbs = {
    '00': FtbCatalogEntry(
      ftbHex: '00',
      categoryTurkish: 'Genel',
      descriptionTurkish: 'Alt tip bilgisi yok (Standart arıza)',
      descriptionEnglish: 'No Sub Type Information',
    ),
    '09': FtbCatalogEntry(
      ftbHex: '09',
      categoryTurkish: 'Bileşen',
      descriptionTurkish: 'Bileşen arızası (Component Failure)',
      descriptionEnglish: 'Component Failure',
    ),
    '11': FtbCatalogEntry(
      ftbHex: '11',
      categoryTurkish: 'Elektrik Devresi',
      descriptionTurkish: 'Devre şaseye (toprağa) kısa devre',
      descriptionEnglish: 'Circuit Short To Ground',
    ),
    '12': FtbCatalogEntry(
      ftbHex: '12',
      categoryTurkish: 'Elektrik Devresi',
      descriptionTurkish: 'Devre akü (+) hattına kısa devre',
      descriptionEnglish: 'Circuit Short To Battery',
    ),
    '13': FtbCatalogEntry(
      ftbHex: '13',
      categoryTurkish: 'Elektrik Devresi',
      descriptionTurkish: 'Devre açık (kablo kopuk / soket çıkık)',
      descriptionEnglish: 'Circuit Open',
    ),
    '62': FtbCatalogEntry(
      ftbHex: '62',
      categoryTurkish: 'Algoritma / Sinyal',
      descriptionTurkish: 'Sinyal karşılaştırma hatası (beklenen değer dışı)',
      descriptionEnglish: 'Signal Compare Failure',
    ),
    '87': FtbCatalogEntry(
      ftbHex: '87',
      categoryTurkish: 'CAN / Veri Yolu',
      descriptionTurkish: 'Eksik ağ mesajı (Missing Message)',
      descriptionEnglish: 'Missing Message',
    ),
  };

  static const Map<String, FtbCatalogEntry> _gmFtbs = {
    '00': FtbCatalogEntry(
      ftbHex: '00',
      categoryTurkish: 'GM / GMLAN Semptom',
      descriptionTurkish: 'GM Semptom 00 — Genel arıza',
      descriptionEnglish: 'GM Symptom 00',
      isGmSymptomTable: true,
    ),
    '01': FtbCatalogEntry(
      ftbHex: '01',
      categoryTurkish: 'GM / GMLAN Semptom',
      descriptionTurkish: 'GM Semptom 01 — Akü (+) kısa devre',
      descriptionEnglish: 'Short to Battery',
      isGmSymptomTable: true,
    ),
    '02': FtbCatalogEntry(
      ftbHex: '02',
      categoryTurkish: 'GM / GMLAN Semptom',
      descriptionTurkish: 'GM Semptom 02 — Şaseye kısa devre',
      descriptionEnglish: 'Short to Ground',
      isGmSymptomTable: true,
    ),
    '04': FtbCatalogEntry(
      ftbHex: '04',
      categoryTurkish: 'GM / GMLAN Semptom',
      descriptionTurkish: 'GM Semptom 04 — Açık devre',
      descriptionEnglish: 'Open Circuit',
      isGmSymptomTable: true,
    ),
  };

  Future<void> open() async {
    _open = true;
  }

  Future<DtcCatalogRecord?> lookupDtc(
    String rawCode, {
    String? oemBrand,
  }) async {
    final code = rawCode.trim().toUpperCase();
    final normBrand = EcuDirectoryService.normalizeBrandKey(oemBrand);
    if (normBrand != null) {
      for (final d in _dtcs) {
        if (d.code == code && d.oemBrand == normBrand) return d;
      }
    }
    for (final d in _dtcs) {
      if (d.code == code && d.oemBrand == 'GENERIC') return d;
    }
    for (final d in _dtcs) {
      if (d.code == code) return d;
    }
    return null;
  }

  Future<FtbCatalogEntry?> lookupFtb(
    String rawFtbHex, {
    bool useGmSymptomTable = false,
  }) async {
    final hex = rawFtbHex.trim().toUpperCase().padLeft(2, '0');
    if (useGmSymptomTable && _gmFtbs.containsKey(hex)) {
      return _gmFtbs[hex];
    }
    return _ftbs[hex];
  }

  Future<void> close() async {
    _open = false;
  }
}
