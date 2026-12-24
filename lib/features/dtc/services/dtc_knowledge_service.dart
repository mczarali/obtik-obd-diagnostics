import '../../vehicles/services/vehicle_catalog_service.dart';
import '../../vehicles/vehicle_profile.dart';
import '../data/tr_dtc_dictionary_emission_chassis.dart';
import '../data/tr_dtc_dictionary_fuel_ignition.dart';
import '../models/dtc_detail.dart';
import '../models/odx_import_models.dart';
import 'odx_overlay_catalog.dart';
import 'offline_dtc_catalog_repository.dart';

/// Yerel Türkçe arıza kodu kütüphanesini, içe aktarılan ODX/PDX paketlerini ve
/// salt-okunur SQLite DTC/FTB kataloğunu katmanlı sorgular:
/// Öncelik: İçe Aktarılan ODX/PDX -> Çevrimdışı SQLite Katalog / Kürasyonlu TR -> Şeffaf Ham Hex / J2012.
class DtcKnowledgeService {
  const DtcKnowledgeService({
    this.catalogRepository,
    this.odxOverlay,
  });

  final OfflineDtcCatalogRepository? catalogRepository;
  final OdxOverlayCatalog? odxOverlay;

  static final Map<String, DtcKnowledgeEntry> _mergedDictionary = {
    ...TrDtcDictionaryFuelIgnition.entries,
    ...TrDtcDictionaryEmissionChassis.entries,
  };

  /// Sözlükteki tüm kayıtlı kodların toplam sayısı.
  int get dictionarySize => _mergedDictionary.length;

  /// Verilen arıza kodu için öncelikli ODX/PDX -> Kürasyonlu TR -> J2012 yedeği döner.
  DtcKnowledgeEntry resolve(
    String rawCode, {
    String? ftbHex,
    VehicleProfile? vehicle,
  }) {
    final code = rawCode.trim().toUpperCase();
    final odxMatch = odxOverlay?.lookupDtc(code, ftbHex: ftbHex);
    if (odxMatch != null) {
      return _entryFromOdx(odxMatch, base: _mergedDictionary[code], vehicle: vehicle);
    }
    final exact = _mergedDictionary[code];
    if (exact != null) {
      return exact;
    }
    return _buildStructuredFallback(code, vehicle: vehicle);
  }

  /// Katmanlı asenkron çözümleme (DECISIONS.md D10):
  /// 1. İçe Aktarılan ODX/PDX (`odxOverlay`)
  /// 2. Çevrimdışı SQLite Katalog / Kürasyonlu 91 Türkçe kayıt
  /// 3. Deterministik SAE J2012 yapısal yedek (sıfır halüsinasyon)
  Future<DtcKnowledgeEntry> resolveAsync(
    String rawCode, {
    String? ftbHex,
    String? oemBrand,
    bool useGmSymptomTable = false,
    VehicleProfile? vehicle,
  }) async {
    final code = rawCode.trim().toUpperCase();
    final odxMatch = odxOverlay?.lookupDtc(code, ftbHex: ftbHex);
    DtcKnowledgeEntry? entry = odxMatch != null
        ? _entryFromOdx(odxMatch, base: _mergedDictionary[code], vehicle: vehicle)
        : _mergedDictionary[code];

    final repo = catalogRepository;
    if (entry == null && repo != null) {
      final dbRec = await repo.lookupDtc(code, oemBrand: oemBrand ?? vehicle?.make);
      if (dbRec != null) {
        final sev = switch (dbRec.severity) {
          'critical' => DtcSeverity.critical,
          'advisory' => DtcSeverity.advisory,
          _ => DtcSeverity.moderate,
        };
        entry = DtcKnowledgeEntry(
          code: code,
          titleTurkish: dbRec.titleTurkish,
          plainSummaryTurkish:
              '${dbRec.titleTurkish} (${dbRec.oemBrand} çevrimdışı katalog kaydı).',
          systemTurkish: dbRec.systemTurkish,
          severity: sev,
          canDriveSafely: sev != DtcSeverity.critical,
          drivingAdviceTurkish: sev == DtcSeverity.critical
              ? 'Kritik sistem uyarısı: Aracı zorlamadan yetkili servise kontrol ettirin.'
              : 'Belirgin performans/hararet sorunu yoksa düşük yükte servise baktırabilirsiniz.',
          commonCausesTurkish: const [
            'İlgili sensör, aktüatör veya devre bağlantısında eşik dışı ölçüm',
            'Soket oksitlenmesi, kablo temassızlığı veya modül besleme düşümü',
          ],
          recommendedChecksTurkish: const [
            'Arıza anı Snapshot (19 04) ve canlı sensör verilerini inceleyin.',
          ],
          isExactDatabaseMatch: true,
        );
      }
    }

    entry ??= _buildStructuredFallback(code, vehicle: vehicle);

    if (ftbHex != null && ftbHex.trim().isNotEmpty && repo != null) {
      final ftb = await repo.lookupFtb(
        ftbHex,
        useGmSymptomTable: useGmSymptomTable,
      );
      if (ftb != null) {
        entry = entry.copyWith(
          ftbHex: ftb.ftbHex,
          ftbDescriptionTurkish: ftb.descriptionTurkish,
          isGmSymptomTable: ftb.isGmSymptomTable,
        );
      }
    }
    return entry;
  }

  DtcKnowledgeEntry _entryFromOdx(
    OdxDtcDefinition odx, {
    DtcKnowledgeEntry? base,
    VehicleProfile? vehicle,
  }) {
    final fallback = base ?? _buildStructuredFallback(odx.code, vehicle: vehicle);
    return DtcKnowledgeEntry(
      code: odx.code,
      titleTurkish: odx.text.isNotEmpty ? odx.text : fallback.titleTurkish,
      plainSummaryTurkish:
          '${odx.text} (Kaynak: İçe Aktarılan ODX/PDX • ${odx.ecuName} / ${odx.sourceFile}).',
      systemTurkish: base?.systemTurkish ?? '${odx.ecuName} (ODX/PDX)',
      severity: fallback.severity,
      canDriveSafely: fallback.canDriveSafely,
      drivingAdviceTurkish: fallback.drivingAdviceTurkish,
      commonCausesTurkish: fallback.commonCausesTurkish,
      recommendedChecksTurkish: fallback.recommendedChecksTurkish,
      isExactDatabaseMatch: true,
      ftbHex: odx.ftbHex,
      ftbDescriptionTurkish: fallback.ftbDescriptionTurkish,
      isGmSymptomTable: fallback.isGmSymptomTable,
    );
  }

  /// Sözlük içerisinde kod veya Türkçe anahtar kelime ile hızlı arama yapar.
  List<DtcKnowledgeEntry> searchDictionary(
    String query, {
    int limit = 30,
  }) {
    final normQ = VehicleCatalogService.normalizeTurkish(query);
    if (normQ.isEmpty) {
      return _mergedDictionary.values.take(limit).toList(growable: false);
    }

    final results = <DtcKnowledgeEntry>[];
    for (final entry in _mergedDictionary.values) {
      final hay = VehicleCatalogService.normalizeTurkish(
        '${entry.code} ${entry.titleTurkish} ${entry.plainSummaryTurkish} ${entry.systemTurkish}',
      );
      if (hay.contains(normQ)) {
        results.add(entry);
        if (results.length >= limit) break;
      }
    }
    return results;
  }

  DtcKnowledgeEntry _buildStructuredFallback(
    String code, {
    VehicleProfile? vehicle,
  }) {
    final prefix = code.isNotEmpty ? code[0] : 'P';
    final scopeDigit = code.length > 1 ? code[1] : '0';
    final subSystemDigit = code.length > 2 ? code[2] : '0';
    final isManufacturerSpecific = scopeDigit == '1' || scopeDigit == '3';
    final makeHint = vehicle != null ? vehicle.make : '';

    final originLabel = isManufacturerSpecific
        ? (makeHint.isNotEmpty
            ? '$makeHint üreticiye özel'
            : 'üreticiye özel')
        : 'standart OBD-II';

    final (systemName, titlePrefix, causes, checks) =
        _describeSubsystem(prefix, subSystemDigit, isManufacturerSpecific);

    final isEngineCombustionSubsystem = prefix == 'P' &&
        (subSystemDigit == '0' ||
            subSystemDigit == '1' ||
            subSystemDigit == '2' ||
            subSystemDigit == '3' ||
            subSystemDigit == '4');

    final lpgNote = (vehicle?.hasLpg ?? false) && isEngineCombustionSubsystem
        ? 'Aracınız LPG donanımlı olduğu için yakıt karışımı veya ateşleme ile ilgili bu kodda sorun benzinde de oluşuyor mu mutlaka test edilmelidir.'
        : null;

    final dieselNote = vehicle?.fuelType.labelTurkish == 'Motorin' &&
            isEngineCombustionSubsystem
        ? 'Dizel aracınızda EGR, turbo basınç hortumu, kızdırma veya DPF sensör soketleri ön kontrolde önceliklendirilmelidir.'
        : null;

    return DtcKnowledgeEntry(
      code: code.isEmpty ? 'P0000' : code,
      titleTurkish: '$code • $titlePrefix',
      plainSummaryTurkish:
          '$code kodu, $originLabel kapsamda $systemName içerisinde eşik dışı bir değer veya devre uyumsuzluğu saptandığını bildirir.',
      systemTurkish: systemName,
      severity: (prefix == 'U' || prefix == 'B' || subSystemDigit == '3')
          ? DtcSeverity.critical
          : DtcSeverity.moderate,
      canDriveSafely: prefix != 'B',
      drivingAdviceTurkish:
          'Araçta titreme, çekiş kaybı veya hararet yükselmesi yoksa düşük yükte yetkili servise kontrol ettirilebilir; belirgin performans sorunu varsa aracı zorlamayın.',
      commonCausesTurkish: causes,
      recommendedChecksTurkish: checks,
      lpgContextNoteTurkish: lpgNote,
      dieselContextNoteTurkish: dieselNote,
      isExactDatabaseMatch: false,
    );
  }

  (String, String, List<String>, List<String>) _describeSubsystem(
    String prefix,
    String subDigit,
    bool isOemSpecific,
  ) {
    switch (prefix) {
      case 'P':
        switch (subDigit) {
          case '1':
          case '2':
            return (
              'Yakıt ve Hava Ölçüm Sistemi',
              isOemSpecific
                  ? 'Üreticiye Özel Yakıt / Hava Kontrol Devresi'
                  : 'Yakıt ve Hava Karışım Sistemi Arızası',
              const [
                'Hava akış/basınç sensörlerinde (MAF/MAP) sapma veya emme hava kaçağı',
                'Yakıt basınç regülatörü, filtre veya enjektör debi düzensizliği',
                'Sensör soketi temassızlığı veya kablo hasarı',
              ],
              const [
                'Canlı veriden MAF, MAP, yakıt rayı basıncı ve STFT/LTFT değerlerini kontrol edin.',
                'Hava emiş hortumlarında kaçak ve sensör fişlerinde oksitlenme arayın.',
              ],
            );
          case '3':
            return (
              'Ateşleme ve Silindir Yanma Sistemi',
              'Ateşleme veya Zamanlama Devresi Arızası',
              const [
                'Buji, ateşleme bobini veya kızdırma bujisi arızası',
                'Krank/eksantrik konum sensörü sinyal kesintisi',
              ],
              const [
                'Motor sarsıntısı varsa tekleme ve canlı devir sinyallerini kontrol edin.',
              ],
            );
          case '4':
            return (
              'Yardımcı Emisyon (EGR / Katalizör / DPF) Sistemi',
              'Emisyon ve Egzoz Arıtma Kontrol Arızası',
              const [
                'EGR, DPF fark basınç veya katalizör verimlilik sapması',
                'Egzoz sıcaklık veya EVAP kanister sensör arızası',
              ],
              const [
                'Egzoz ve fark basınç hortumlarında fiziki yırtık/kurum kontrolü yaptırın.',
              ],
            );
          case '5':
            return (
              'Araç Hızı, Rölanti ve Şarj Kontrolü',
              'Rölanti, Hız veya Yardımcı Giriş Arızası',
              const [
                'Gaz kelebeği kirlenmesi, hız sensörü veya sistem voltaj dalgalanması',
              ],
              const [
                'Akü şarj voltajını (13.5–14.5V) ve rölanti devir dengesini kontrol edin.',
              ],
            );
          case '6':
            return (
              'ECU İç Devre ve Çıkış Sürücüleri',
              'Kontrol Modülü veya Yardımcı Çıkış Arızası',
              const [
                'Düşük akü voltajı kaynaklı geçici ECU işlem hatası',
                'Sensör 5V referans hattında kısa devre',
              ],
              const [
                'Akü sağlığını ölçtürüp arıza kodunun silme sonrası geri dönüp dönmediğini doğrulayın.',
              ],
            );
          case '7':
          case '8':
          case '9':
            return (
              'Şanzıman ve Aktarma Organları',
              'Şanzıman / Vites Kontrol Sistemi Arızası',
              const [
                'Şanzıman hız sensörü, basınç selenoidi veya kavrama aktüatör hatası',
                'Şanzıman yağı eksikliği veya ısınması',
              ],
              const [
                'Vites geçişlerinde vuruntu varsa zorlamadan yetkili şanzıman servisine başvurun.',
              ],
            );
          default:
            return (
              'Motor ve Güç Aktarma Sistemi',
              'Güç Aktarma ve Sensör Devresi Arızası',
              const ['İlgili sensör veya aktüatör soketinde bağlantı sorunu'],
              const ['Yetkili serviste donanım/tesisat kontrolü yaptırın.'],
            );
        }
      case 'C':
        return (
          'Şasi ve Fren (ABS/ESP) Sistemi',
          'ABS / ESP / Direksiyon Şasi Sistemi Arızası',
          const [
            'Tekerlek hız sensörü veya direksiyon açı sensörü kalibrasyon hatası',
            'Fren hidrolik basınç veya elektriksel valf devresi uyarısı',
          ],
          const [
            'ABS/ESP uyarı lambalarıyla birlikte seyrediyorsa fren mesafesine dikkat edip servise baktırın.',
          ],
        );
      case 'B':
        return (
          'Gövde ve Güvenlik (Hava Yastığı / Konfor) Sistemi',
          'Gövde Elektronik veya Güvenlik Sistemi Uyarısı',
          const [
            'Hava yastığı, emniyet kemeri gergisi veya kapı/aydınlatma modülü devresi',
            'Koltuk altı veya direksiyon soket temassızlığı',
          ],
          const [
            'Güvenlik sistemleri söz konusu olduğundan yetkili serviste profesyonel kontrol alın.',
          ],
        );
      case 'U':
      default:
        return (
          'Ağ ve CAN-Bus Haberleşme Sistemi',
          'Araç Modülleri Arası CAN-Bus İletişim Hatası',
          const [
            'Araç modülleri arasında veri paketi gecikmesi veya akü voltaj düşümü',
            'CAN hattı soket oksitlenmesi veya ek donanım paraziti',
          ],
          const [
            'Akü ve alternatör voltajını kontrol edin; birden fazla U kodu varsa tek bir gevşek şase/CAN bağlantısı sebep olabilir.',
          ],
        );
    }
  }
}
