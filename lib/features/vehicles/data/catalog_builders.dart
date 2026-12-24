import '../../fuel/fuel_price_service.dart';
import '../models/vehicle_catalog_models.dart';

/// Türkiye vasıta kataloğu için tekil ve kompakt fabrika teknik veri oluşturucuları.
class CatalogBuilders {
  static CatalogModelEntry model(
    String id,
    String make,
    String model,
    String vehicleClassTurkish,
    List<CatalogEngineVariant> variants,
  ) {
    return CatalogModelEntry(
      id: id,
      make: make,
      model: model,
      vehicleClassTurkish: vehicleClassTurkish,
      variants: variants,
    );
  }

  static CatalogEngineVariant benzin(
    String name,
    String code,
    int minY,
    int maxY,
    int cc,
    int hp,
    int nm,
    double tank,
    int len,
    int wid,
    int hgt,
    int clr,
    int kg,
    int ah,
    int cca,
    String oilVisc,
    double oilL,
    int coolC,
    String tire,
    double fBar,
    double rBar,
    List<EcuOption> ecus, {
    bool turbo = false,
    String? idSuffix,
  }) {
    final baseId =
        '${code.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '')}-$minY';
    return CatalogEngineVariant(
      id: idSuffix == null ? baseId : '$baseId-$idSuffix',
      engineName: name,
      engineCode: code,
      minYear: minY,
      maxYear: maxY,
      fuelType: FuelType.benzin,
      specs: VehicleTechnicalSpecs(
        fuelTankLiters: tank,
        lengthMm: len,
        widthMm: wid,
        heightMm: hgt,
        groundClearanceMm: clr,
        curbWeightKg: kg,
        displacementCc: cc,
        horsepowerHp: hp,
        torkNm: nm,
        batteryCapacityAh: ah,
        batteryCca: cca,
        oilViscosity: oilVisc,
        oilCapacityLiters: oilL,
        recommendedCoolantTempC: coolC,
        tireDimension: tire,
        frontTirePressureBar: fBar,
        rearTirePressureBar: rBar,
        fuelSystemDescription: turbo
            ? 'Turbo Beslemeli Doğrudan / Çok Noktalı Benzinli (LPG Uyumluluğu Seçenekli)'
            : 'Atmosferik Çok Noktalı Enjeksiyonlu Benzinli (LPG Uyumlu)',
        isTurbocharged: turbo,
      ),
      compatibleEcus: ecus,
    );
  }

  static CatalogEngineVariant dizel(
    String name,
    String code,
    int minY,
    int maxY,
    int cc,
    int hp,
    int nm,
    double tank,
    int len,
    int wid,
    int hgt,
    int clr,
    int kg,
    int ah,
    int cca,
    String oilVisc,
    double oilL,
    int coolC,
    String tire,
    double fBar,
    double rBar,
    List<EcuOption> ecus, {
    String? idSuffix,
  }) {
    final baseId =
        '${code.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '')}-$minY';
    return CatalogEngineVariant(
      id: idSuffix == null ? baseId : '$baseId-$idSuffix',
      engineName: name,
      engineCode: code,
      minYear: minY,
      maxYear: maxY,
      fuelType: FuelType.motorin,
      specs: VehicleTechnicalSpecs(
        fuelTankLiters: tank,
        lengthMm: len,
        widthMm: wid,
        heightMm: hgt,
        groundClearanceMm: clr,
        curbWeightKg: kg,
        displacementCc: cc,
        horsepowerHp: hp,
        torkNm: nm,
        batteryCapacityAh: ah,
        batteryCca: cca,
        oilViscosity: oilVisc,
        oilCapacityLiters: oilL,
        recommendedCoolantTempC: coolC,
        tireDimension: tire,
        frontTirePressureBar: fBar,
        rearTirePressureBar: rBar,
        fuelSystemDescription:
            'Common Rail Yüksek Basınçlı Turbo Dizel (DPF / EGR Kontrollü)',
        isTurbocharged: true,
      ),
      compatibleEcus: ecus,
    );
  }

  static CatalogEngineVariant hibrit(
    String name,
    String code,
    int minY,
    int maxY,
    int cc,
    int hp,
    int nm,
    double tank,
    int len,
    int wid,
    int hgt,
    int clr,
    int kg,
    int ah,
    int cca,
    String oilVisc,
    double oilL,
    int coolC,
    String tire,
    double fBar,
    double rBar,
    List<EcuOption> ecus,
  ) {
    return CatalogEngineVariant(
      id: '${code.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '')}-$minY',
      engineName: name,
      engineCode: code,
      minYear: minY,
      maxYear: maxY,
      fuelType: FuelType.hibrit,
      specs: VehicleTechnicalSpecs(
        fuelTankLiters: tank,
        lengthMm: len,
        widthMm: wid,
        heightMm: hgt,
        groundClearanceMm: clr,
        curbWeightKg: kg,
        displacementCc: cc,
        horsepowerHp: hp,
        torkNm: nm,
        batteryCapacityAh: ah,
        batteryCca: cca,
        oilViscosity: oilVisc,
        oilCapacityLiters: oilL,
        recommendedCoolantTempC: coolC,
        tireDimension: tire,
        frontTirePressureBar: fBar,
        rearTirePressureBar: rBar,
        fuelSystemDescription: 'Benzin + Elektrik Destekli Tam/Şarjlı Hibrit Sistem',
      ),
      compatibleEcus: ecus,
    );
  }

  static CatalogEngineVariant elektrik(
    String name,
    String code,
    int minY,
    int maxY,
    int hp,
    int nm,
    int len,
    int wid,
    int hgt,
    int clr,
    int kg,
    int coolC,
    String tire,
    double fBar,
    double rBar,
    List<EcuOption> ecus,
  ) {
    return CatalogEngineVariant(
      id: '${code.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]'), '')}-$minY',
      engineName: name,
      engineCode: code,
      minYear: minY,
      maxYear: maxY,
      fuelType: FuelType.elektrik,
      specs: VehicleTechnicalSpecs(
        fuelTankLiters: 0,
        lengthMm: len,
        widthMm: wid,
        heightMm: hgt,
        groundClearanceMm: clr,
        curbWeightKg: kg,
        displacementCc: 0,
        horsepowerHp: hp,
        torkNm: nm,
        batteryCapacityAh: 50,
        batteryCca: 420,
        oilViscosity: 'Yok (Elektrikli)',
        oilCapacityLiters: 0.0,
        recommendedCoolantTempC: coolC,
        tireDimension: tire,
        frontTirePressureBar: fBar,
        rearTirePressureBar: rBar,
        fuelSystemDescription: 'Tam Elektrikli Yüksek Voltajlı Çekiş Sistemi',
      ),
      compatibleEcus: ecus,
    );
  }

  /// Kurumsal ortak motorları model özelindeki gerçek üretim yılı aralığına uyarlar.
  static CatalogEngineVariant withYears(
    CatalogEngineVariant base,
    int minY,
    int maxY, {
    String? tag,
  }) {
    final suffix = tag == null ? '' : '-$tag';
    return CatalogEngineVariant(
      id: '${base.id}-$minY$suffix',
      engineName: base.engineName,
      engineCode: base.engineCode,
      minYear: minY,
      maxYear: maxY,
      fuelType: base.fuelType,
      specs: base.specs,
      compatibleEcus: base.compatibleEcus,
    );
  }

  /// Ortak platformdaki modelleri tekil liste öğelerine ayırarak gerçek yıl aralıklarıyla üretir.
  static List<CatalogModelEntry> splitGroup(
    String make,
    List<({String id, String model, String cls, int minY, int maxY})> models,
    List<CatalogEngineVariant> sharedVariants,
  ) {
    return models.map((m) {
      final variants = <CatalogEngineVariant>[];
      for (final v in sharedVariants) {
        final lo = v.minYear > m.minY ? v.minYear : m.minY;
        final hi = v.maxYear < m.maxY ? v.maxYear : m.maxY;
        if (lo <= hi) {
          variants.add(withYears(v, lo, hi, tag: m.id));
        }
      }
      return CatalogModelEntry(
        id: m.id,
        make: make,
        model: m.model,
        vehicleClassTurkish: m.cls,
        variants: variants.isEmpty ? sharedVariants : variants,
      );
    }).toList();
  }
}
