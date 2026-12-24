import '../../fuel/fuel_price_service.dart';
import '../../vehicles/models/vehicle_catalog_models.dart';
import '../../vehicles/services/vehicle_catalog_service.dart';
import '../../vehicles/vehicle_profile.dart';
import '../models/live_sensor_models.dart';

/// Seçili aracın marka, model, motor hacmi, turbo, yakıt ve LPG durumuna göre
/// 30 standart OBD-II PID için %100 yerel deterministik ideal aralık motoru.
class VehicleSensorRangeService {
  const VehicleSensorRangeService();

  static const Set<String> _hotEuroMakes = {'bmw', 'mini'};
  static const Set<String> _ecotecMakes = {'opel', 'chevrolet'};
  static const Set<String> _japaneseLowTempMakes = {
    'honda',
    'toyota',
    'lexus',
    'suzuki',
    'mazda',
    'mitsubishi',
    'subaru',
    'nissan',
  };

  /// Araç profili ve katalog teknik verisinden güç aktarma kalibrasyon sınıfını belirler.
  PowertrainCalibrationClass resolvePowertrain(
    VehicleProfile? profile,
    VehicleTechnicalSpecs? specs,
  ) {
    if (profile == null) return PowertrainCalibrationClass.naGasoline;
    if (profile.fuelType == FuelType.elektrik) {
      return PowertrainCalibrationClass.electric;
    }
    if (profile.fuelType == FuelType.motorin) {
      return PowertrainCalibrationClass.turboDiesel;
    }
    if (profile.hasLpg || profile.fuelType == FuelType.lpg) {
      return PowertrainCalibrationClass.lpgGasoline;
    }
    if (isTurboProfile(profile, specs)) {
      return PowertrainCalibrationClass.turboGasoline;
    }
    return PowertrainCalibrationClass.naGasoline;
  }

  /// Motorun aşırı beslemeli (turbo/kompresör) olup olmadığını belirler.
  bool isTurboProfile(VehicleProfile? profile, VehicleTechnicalSpecs? specs) {
    if (specs?.isTurbocharged == true) return true;
    if (profile == null) return false;
    if (profile.fuelType == FuelType.motorin) return true;
    final name = profile.engineName.toUpperCase();
    return RegExp(
      r'(TSI|TFSI|TCE|T-GDI|ECOBOOST|T-JET|MULTIAIR|TURBO|BOOSTERJET|PURETECH\s*(110|130)|THP|DIG-T|CGI|KOMPRESSOR)',
    ).hasMatch(name);
  }

  /// Seçili araç ve LPG yapılandırmasına göre tüm 30 standart PID aralığını üretir.
  Map<String, SensorRangeSpec> buildRangeMap(
    VehicleProfile? profile,
    VehicleTechnicalSpecs? specs,
  ) {
    final powertrain = resolvePowertrain(profile, specs);
    final isTurbo = isTurboProfile(profile, specs);
    final isDiesel = powertrain == PowertrainCalibrationClass.turboDiesel;
    final isLpg = powertrain == PowertrainCalibrationClass.lpgGasoline;
    final isElectric = powertrain == PowertrainCalibrationClass.electric;

    final dispCc =
        (specs != null && specs.displacementCc > 0) ? specs.displacementCc : 1598;
    final dispL = dispCc / 1000.0;
    final normMake =
        VehicleCatalogService.normalizeTurkish(profile?.make ?? '');

    final (coolMin, coolMax, coolWarnHi, coolCritHi, coolNote) =
        _resolveCoolantThermalProfile(
      normMake: normMake,
      powertrain: powertrain,
      recommendedCatalogC: specs?.recommendedCoolantTempC,
    );

    final (oilMin, oilMax) = _resolveOilThermalProfile(
      normMake: normMake,
      powertrain: powertrain,
    );

    // MAF rölanti ve sürüş aralıkları motor hacmine (L) göre ölçeklenir.
    final mafIdleMin = isDiesel ? dispL * 4.5 : dispL * 1.5;
    final mafIdleMax = isDiesel ? dispL * 10.5 : dispL * 2.9;
    final mafLoadMin = isDiesel ? dispL * 8.0 : dispL * 3.0;
    final mafLoadMax = isDiesel
        ? dispL * 62.0
        : dispL * (isTurbo ? 62.0 : 45.0);

    return <String, SensorRangeSpec>{
      '0103': SensorRangeSpec(
        pidHex: '0103',
        category: SensorCategory.diagnostic,
        applicable: !isDiesel && !isElectric,
        minIdeal: 1,
        maxIdeal: 4,
        warnHigh: 7,
        critHigh: 8,
        plausibilityMin: 0,
        plausibilityMax: 16,
        noteTurkish:
            '2 değeri sıcak motorda kapalı döngü (lambda kontrolü) anlamına gelir; 8 ve üzeri yakıt sistemi arızasıdır.',
      ),
      '0104': SensorRangeSpec(
        pidHex: '0104',
        category: SensorCategory.engineThermal,
        applicable: !isElectric,
        minIdeal: 14,
        maxIdeal: isDiesel ? 92 : 88,
        idleMin: 14,
        idleMax: isDiesel ? 34 : 32,
        loadMin: 20,
        loadMax: 98,
        warnHigh: 99,
        plausibilityMin: 0,
        plausibilityMax: 100,
        noteTurkish: 'Klima açıkken rölanti yükünün %5–8 yükselmesi normaldir.',
      ),
      '0105': SensorRangeSpec(
        pidHex: '0105',
        category: SensorCategory.engineThermal,
        applicable: true,
        minIdeal: coolMin,
        maxIdeal: coolMax,
        warnLow: isElectric ? 5 : 68,
        warnHigh: coolWarnHi,
        critHigh: coolCritHi,
        plausibilityMin: -35,
        plausibilityMax: 138,
        noteTurkish: coolNote,
      ),
      '0106': SensorRangeSpec(
        pidHex: '0106',
        category: SensorCategory.airFuel,
        applicable: !isDiesel && !isElectric,
        minIdeal: isLpg ? -10 : (isTurbo ? -8 : -7),
        maxIdeal: isLpg ? 10 : (isTurbo ? 8 : 7),
        warnLow: isLpg ? -14 : -10,
        warnHigh: isLpg ? 14 : 10,
        critLow: isLpg ? -20 : -15,
        critHigh: isLpg ? 20 : 15,
        plausibilityMin: -50,
        plausibilityMax: 50,
        noteTurkish: isLpg
            ? 'LPG sisteminde ±%10 tolerans normaldir; sürekli +%12 üstü fakir karışım ve egzoz supabı ısınması riskidir.'
            : 'Kısa süreli yakıt düzeltmesi idealde %0 çevresinde salınmalıdır.',
      ),
      '0107': SensorRangeSpec(
        pidHex: '0107',
        category: SensorCategory.airFuel,
        applicable: !isDiesel && !isElectric,
        minIdeal: isLpg ? -10 : (isTurbo ? -8 : -7),
        maxIdeal: isLpg ? 10 : (isTurbo ? 8 : 7),
        warnLow: isLpg ? -15 : -10,
        warnHigh: isLpg ? 15 : 10,
        critLow: isLpg ? -20 : -15,
        critHigh: isLpg ? 20 : 15,
        plausibilityMin: -50,
        plausibilityMax: 50,
        noteTurkish: isLpg
            ? 'LTFT ±%12 dışındaysa LPG enjektör nozulu veya gaz basınç haritası yeniden kalibre edilmelidir.'
            : 'Uzun süreli hafızadaki karışım sapmasını gösterir.',
      ),
      '010A': SensorRangeSpec(
        pidHex: '010A',
        category: SensorCategory.pressureElectric,
        applicable: !isElectric && !isDiesel,
        minIdeal: isTurbo ? 300 : 280,
        maxIdeal: isTurbo ? 600 : 440,
        warnLow: 220,
        warnHigh: 650,
        plausibilityMin: 30,
        plausibilityMax: 760,
        noteTurkish: 'Alçak basınç yakıt hattı besleme basıncıdır.',
      ),
      '010B': SensorRangeSpec(
        pidHex: '010B',
        category: SensorCategory.pressureElectric,
        applicable: !isElectric,
        minIdeal: isDiesel ? 95 : 25,
        maxIdeal: isDiesel ? 250 : (isTurbo ? 230 : 102),
        idleMin: isDiesel ? 94 : 25,
        idleMax: isDiesel ? 110 : 45,
        loadMin: isDiesel ? 115 : (isTurbo ? 95 : 55),
        loadMax: isDiesel ? 250 : (isTurbo ? 235 : 102),
        warnLow: 16,
        warnHigh: isTurbo ? 252 : 108,
        plausibilityMin: 12,
        plausibilityMax: 254,
        noteTurkish: isDiesel
            ? 'Dizel araçta kelebek olmadığı için rölantide atmosfer basıncına (~100 kPa), yükte 250 kPa civarına çıkar.'
            : (isLpg
                ? 'Atmosferik rölantide >45 kPa okunuyorsa LPG T-bağlantıları dahil emme vakum kaçağı aranmalıdır.'
                : 'Emme manifoldu mutlak basıncıdır.'),
      ),
      '010C': SensorRangeSpec(
        pidHex: '010C',
        category: SensorCategory.engineThermal,
        applicable: !isElectric,
        minIdeal: isDiesel ? 680 : 650,
        maxIdeal: isDiesel ? 4000 : 5500,
        idleMin: isDiesel ? 700 : 650,
        idleMax: isDiesel ? 950 : 950,
        loadMin: 1200,
        loadMax: isDiesel ? 4000 : 5800,
        warnHigh: isDiesel ? 4350 : 6200,
        plausibilityMin: 0,
        plausibilityMax: 8500,
        noteTurkish:
            'Soğuk motorda ilk ısınma süresince rölanti devrinin 1100–1300 RPM olması normaldir.',
      ),
      '010D': const SensorRangeSpec(
        pidHex: '010D',
        category: SensorCategory.diagnostic,
        applicable: true,
        minIdeal: 0,
        maxIdeal: 140,
        plausibilityMin: 0,
        plausibilityMax: 254,
        isInformational: true,
        noteTurkish: 'Araç hız sensörü (VSS) veya ABS tekerlek hız verisi.',
      ),
      '010E': SensorRangeSpec(
        pidHex: '010E',
        category: SensorCategory.engineThermal,
        applicable: !isDiesel && !isElectric,
        minIdeal: isTurbo ? -8 : -5,
        maxIdeal: isLpg ? 44 : 42,
        idleMin: 4,
        idleMax: isLpg ? 20 : 18,
        loadMin: 5,
        loadMax: isLpg ? 44 : 40,
        warnLow: -15,
        warnHigh: 50,
        plausibilityMin: -30,
        plausibilityMax: 60,
        noteTurkish: isLpg
            ? 'LPG yakıtının yüksek oktan sayısı nedeniyle ECU avansı benzine göre birkaç derece artırabilir.'
            : 'Vuruntu sensörü geri bildirimine göre ayarlanan ateşleme zamanlaması.',
      ),
      '010F': SensorRangeSpec(
        pidHex: '010F',
        category: SensorCategory.airFuel,
        applicable: !isElectric,
        minIdeal: 5,
        maxIdeal: isTurbo ? 62 : 55,
        warnLow: -20,
        warnHigh: 68,
        critHigh: 85,
        plausibilityMin: -35,
        plausibilityMax: 112,
        noteTurkish: isTurbo
            ? 'Yüksek devirde 70 °C üstü intercooler soğutma yetersizliğine işaret eder.'
            : 'Motor kaputu içi ısı birikiminde rölantide bir miktar yükselmesi normaldir.',
      ),
      '0110': SensorRangeSpec(
        pidHex: '0110',
        category: SensorCategory.airFuel,
        applicable: !isElectric,
        minIdeal: mafIdleMin,
        maxIdeal: mafLoadMax,
        idleMin: mafIdleMin,
        idleMax: mafIdleMax,
        loadMin: mafLoadMin,
        loadMax: mafLoadMax,
        warnLow: 0.9,
        warnHigh: mafLoadMax * 1.15,
        plausibilityMin: 0.2,
        plausibilityMax: 450,
        noteTurkish:
            'Motor hacmine ($dispCc cc) göre rölanti ve yük hava akışı kıyaslanır. Rölantide aşırı düşük veya kapalı kelebekte yüksek okuma kirli MAF sensörü belirtisidir.',
      ),
      '0111': SensorRangeSpec(
        pidHex: '0111',
        category: SensorCategory.airFuel,
        applicable: !isElectric,
        minIdeal: isDiesel ? 40 : 5,
        maxIdeal: 98,
        idleMin: isDiesel ? 70 : 7,
        idleMax: isDiesel ? 100 : 22,
        loadMin: 18,
        loadMax: 98,
        plausibilityMin: 0,
        plausibilityMax: 100,
        noteTurkish: isDiesel
            ? 'Dizel motorlarda kelebek yalnızca EGR ve stop sarsıntısı kontrolü için kısılır; normal sürüşte açıktır.'
            : 'Elektronik gaz kelebeği rölantide %0 değil yaklaşık %10–18 açık kalır.',
      ),
      '0114': SensorRangeSpec(
        pidHex: '0114',
        category: SensorCategory.airFuel,
        applicable: !isDiesel && !isElectric,
        minIdeal: 0.10,
        maxIdeal: 0.90,
        warnLow: 0.05,
        warnHigh: 1.05,
        critHigh: 1.20,
        plausibilityMin: 0.0,
        plausibilityMax: 1.26,
        noteTurkish: isLpg
            ? 'LPG sürüşünde voltaj yük altında sürekli <0.15V kalıyorsa fakir karışım uyarısıdır.'
            : 'Dar bant O2 sensörü sağlıklı çalışırken 0.10V – 0.90V arasında salınır.',
      ),
      '011F': const SensorRangeSpec(
        pidHex: '011F',
        category: SensorCategory.diagnostic,
        applicable: true,
        minIdeal: 0,
        maxIdeal: 65535,
        plausibilityMin: 0,
        plausibilityMax: 65535,
        isInformational: true,
        noteTurkish: 'Motor çalıştırma sonrası toplam çalışma süresi.',
      ),
      '0121': const SensorRangeSpec(
        pidHex: '0121',
        category: SensorCategory.diagnostic,
        applicable: true,
        minIdeal: 0,
        maxIdeal: 0,
        warnHigh: 1,
        plausibilityMin: 0,
        plausibilityMax: 65535,
        noteTurkish: '0 km üzeri değer, arıza lambası yanarken sürüş yapıldığını gösterir.',
      ),
      '0123': SensorRangeSpec(
        pidHex: '0123',
        category: SensorCategory.pressureElectric,
        applicable: isDiesel || isTurbo,
        minIdeal: isDiesel ? 250 : 30,
        maxIdeal: isDiesel ? 1850 : 220,
        idleMin: isDiesel ? 230 : 30,
        idleMax: isDiesel ? 420 : 65,
        loadMin: isDiesel ? 550 : 70,
        loadMax: isDiesel ? 1850 : 220,
        warnLow: isDiesel ? 200 : 22,
        warnHigh: isDiesel ? 2050 : 260,
        critLow: isDiesel ? 150 : 12,
        plausibilityMin: 5,
        plausibilityMax: 2500,
        noteTurkish: isDiesel
            ? 'Common Rail dizel rölantide ~250–380 bar, tam yükte 1600–1850 bar aralığındadır.'
            : 'Direkt enjeksiyon (TSI/GDI) yüksek basınç pompası değeri.',
      ),
      '012C': SensorRangeSpec(
        pidHex: '012C',
        category: SensorCategory.airFuel,
        applicable: !isElectric,
        minIdeal: 0,
        maxIdeal: isDiesel ? 85 : 40,
        idleMin: isDiesel ? 15 : 0,
        idleMax: isDiesel ? 80 : 10,
        loadMin: 0,
        loadMax: isDiesel ? 65 : 40,
        warnHigh: isDiesel ? 95 : 55,
        plausibilityMin: 0,
        plausibilityMax: 100,
        noteTurkish: isDiesel
            ? 'Dizelde EGR rölantide ve sakin sürüşte aktiftir, ani hızlanmada kapanır; sabit %0 veya yüksek kalma kurum birikimi belirtisi olabilir.'
            : 'Benzinli motorda rölantide EGR kapalı (%0–5) olmalıdır.',
      ),
      '012F': SensorRangeSpec(
        pidHex: '012F',
        category: SensorCategory.diagnostic,
        applicable: !isElectric,
        minIdeal: isLpg ? 20 : 12,
        maxIdeal: 100,
        warnLow: isLpg ? 18 : 10,
        plausibilityMin: 0,
        plausibilityMax: 100,
        noteTurkish: isLpg
            ? 'LPG kullanırken benzin seviyesi sürekli %20 altında bırakılırsa benzin pompası soğuyamaz ve erken arızalanabilir.'
            : 'Araç şamandıra verisi.',
      ),
      '0131': const SensorRangeSpec(
        pidHex: '0131',
        category: SensorCategory.diagnostic,
        applicable: true,
        minIdeal: 0,
        maxIdeal: 65535,
        plausibilityMin: 0,
        plausibilityMax: 65535,
        isInformational: true,
        noteTurkish:
            '2. el ekspertiz ön kontrolü: 50 km altı değerler yakın zamanda arıza hafızasının silindiğine işaret eder.',
      ),
      '0133': const SensorRangeSpec(
        pidHex: '0133',
        category: SensorCategory.pressureElectric,
        applicable: true,
        minIdeal: 78,
        maxIdeal: 105,
        warnLow: 70,
        warnHigh: 107,
        plausibilityMin: 65,
        plausibilityMax: 109,
        noteTurkish: 'Deniz seviyesinde ~101 kPa, yüksek rakımda (~2000m) ~79 kPa normaldir.',
      ),
      '013C': SensorRangeSpec(
        pidHex: '013C',
        category: SensorCategory.engineThermal,
        applicable: !isElectric,
        minIdeal: isDiesel ? 180 : (isLpg ? 360 : 340),
        maxIdeal: isDiesel ? 680 : (isLpg ? 830 : 790),
        warnHigh: isDiesel ? 730 : (isLpg ? 870 : 850),
        critHigh: isDiesel ? 800 : 920,
        plausibilityMin: -30,
        plausibilityMax: 1150,
        noteTurkish: isLpg
            ? 'LPG yanması egzozu ~40 °C artırabilir; >870 °C sürekli sıcaklık fakir karışım sebebiyle katalizörü eritebilir.'
            : (isDiesel
                ? 'Dizelde 550–680 °C aktif DPF rejenerasyonu sıcaklığıdır.'
                : 'Katalitik konvertör çalışma sıcaklığı.'),
      ),
      '0142': const SensorRangeSpec(
        pidHex: '0142',
        category: SensorCategory.pressureElectric,
        applicable: true,
        minIdeal: 13.4,
        maxIdeal: 14.8,
        idleMin: 12.1,
        idleMax: 14.8,
        loadMin: 13.3,
        loadMax: 14.8,
        warnLow: 12.9,
        warnHigh: 15.0,
        critLow: 11.8,
        critHigh: 15.2,
        plausibilityMin: 6.0,
        plausibilityMax: 18.0,
        noteTurkish:
            'Motor çalışırken 13.4–14.8 V şarj, kontak açıkken 12.2–12.8 V akü gerilimi beklenir.',
      ),
      '0144': SensorRangeSpec(
        pidHex: '0144',
        category: SensorCategory.airFuel,
        applicable: !isElectric,
        minIdeal: isDiesel ? 1.15 : 0.92,
        maxIdeal: isDiesel ? 2.00 : 1.05,
        idleMin: isDiesel ? 1.50 : 0.97,
        idleMax: isDiesel ? 2.00 : 1.03,
        loadMin: isDiesel ? 1.10 : 0.78,
        loadMax: isDiesel ? 1.70 : 1.04,
        warnLow: isDiesel ? 1.02 : 0.75,
        warnHigh: isDiesel ? 2.05 : 1.08,
        plausibilityMin: 0.50,
        plausibilityMax: 2.05,
        noteTurkish: isLpg
            ? 'ECU 1.00 λ hedefler; LPG gerçek yakıt sapması STFT/LTFT değerlerinden takip edilir.'
            : '1.00 değeri stokiyometrik ideal yanma oranıdır.',
      ),
      '0146': const SensorRangeSpec(
        pidHex: '0146',
        category: SensorCategory.diagnostic,
        applicable: true,
        minIdeal: -15,
        maxIdeal: 48,
        plausibilityMin: -35,
        plausibilityMax: 60,
        isInformational: true,
        noteTurkish: 'Dış ortam sıcaklığı; emme hava sıcaklığı kıyası için taban referanstır.',
      ),
      '0149': const SensorRangeSpec(
        pidHex: '0149',
        category: SensorCategory.diagnostic,
        applicable: true,
        minIdeal: 0,
        maxIdeal: 100,
        plausibilityMin: 0,
        plausibilityMax: 100,
        isInformational: true,
        noteTurkish: 'Gaz pedalı konum sensörü (1. kanal).',
      ),
      '014A': const SensorRangeSpec(
        pidHex: '014A',
        category: SensorCategory.diagnostic,
        applicable: true,
        minIdeal: 0,
        maxIdeal: 100,
        plausibilityMin: 0,
        plausibilityMax: 100,
        isInformational: true,
        noteTurkish: 'Gaz pedalı yedek güvenlik kanalı.',
      ),
      '015C': SensorRangeSpec(
        pidHex: '015C',
        category: SensorCategory.engineThermal,
        applicable: !isElectric,
        minIdeal: oilMin,
        maxIdeal: oilMax,
        warnHigh: oilMax + 8,
        critHigh: oilMax + 14,
        plausibilityMin: -35,
        plausibilityMax: 155,
        noteTurkish: 'Yüksek devirli sürüşte yağ sıcaklığı motor suyundan 10–15 °C fazla olabilir.',
      ),
      '015E': SensorRangeSpec(
        pidHex: '015E',
        category: SensorCategory.airFuel,
        applicable: !isElectric,
        minIdeal: isDiesel ? 0.35 : 0.5,
        maxIdeal: 22.0,
        idleMin: isDiesel ? 0.35 : 0.5,
        idleMax: isDiesel ? 1.15 : 1.5,
        loadMin: 2.0,
        loadMax: 28.0,
        warnHigh: 35.0,
        plausibilityMin: 0.0,
        plausibilityMax: 120.0,
        noteTurkish: isDiesel
            ? 'Dizel rölantide debi aniden 1.5–2.2 L/saat bandına çıkarsa aktif DPF rejenerasyonu çalışıyor olabilir.'
            : (isLpg
                ? 'ECU benzin eşdeğeri debi bildirir; Obtik TL hesabında LPG hacimsel katsayısını (×1.22) uygular.'
                : 'Anlık saatlik yakıt tüketim debisi.'),
      ),
      '0178': SensorRangeSpec(
        pidHex: '0178',
        category: SensorCategory.engineThermal,
        applicable: !isElectric,
        minIdeal: isDiesel ? 160 : 250,
        maxIdeal: isDiesel ? 680 : 850,
        idleMin: isDiesel ? 140 : 240,
        idleMax: isDiesel ? 280 : 460,
        loadMin: isDiesel ? 260 : 420,
        loadMax: isDiesel ? 680 : 860,
        warnHigh: isDiesel ? 730 : 910,
        critHigh: isDiesel ? 800 : 970,
        plausibilityMin: -30,
        plausibilityMax: 1150,
        noteTurkish: isDiesel
            ? 'DPF temizliği (rejenerasyon) sırasında 550–680 °C arası normaldir; 750 °C üstü enjektör/EGT riskidir.'
            : 'Egzoz manifoldu sıcaklık değeri.',
      ),
    };
  }

  /// Tek bir canlı sensör okuması için araç/rejim bağlamında sağlık ve aralık durumu hesaplar.
  ({
    SensorHealthState state,
    double activeMin,
    double activeMax,
    String regimeLabel,
    String statusMessageTurkish,
  }) evaluateReading({
    required SensorRangeSpec spec,
    required double? value,
    double? rpm,
    double? speedKmh,
    double? loadPct,
    double? coolantTempC,
    double? engineRuntimeSec,
    double? ambientTempC,
  }) {
    if (!spec.applicable) {
      return (
        state: SensorHealthState.unavailable,
        activeMin: spec.minIdeal,
        activeMax: spec.maxIdeal,
        regimeLabel: 'Genel',
        statusMessageTurkish: 'Bu araç motor tipinde desteklenmez.',
      );
    }

    final effectiveRpm = rpm ?? 900;
    final effectiveSpeed = speedKmh ?? 0;
    final effectiveLoad = loadPct ?? 20;
    final isIdle = effectiveRpm >= 450 &&
        effectiveRpm <= 1150 &&
        effectiveSpeed < 3 &&
        effectiveLoad <= 35;
    final isLoad =
        effectiveRpm >= 1800 || effectiveSpeed >= 30 || effectiveLoad >= 40;

    var resolved = spec.resolveBoundsForRegime(isIdle: isIdle, isLoad: isLoad);
    var minIdeal = resolved.min;
    var maxIdeal = resolved.max;
    var regimeLabel = resolved.regimeLabel;

    // 010F Emme havası alt sınırını dış ortam sıcaklığıyla kalibre et.
    if (spec.pidHex == '010F' && ambientTempC != null) {
      minIdeal = (ambientTempC - 5).clamp(-35.0, 50.0);
      maxIdeal = (ambientTempC + 36).clamp(35.0, 68.0);
    }

    // 0142 Akü voltajı: motor durgunken (KOEO) farklı ideal aralık kullanır.
    if (spec.pidHex == '0142') {
      if (rpm != null && rpm > 400) {
        minIdeal = 13.4;
        maxIdeal = 14.8;
        regimeLabel = 'Şarj';
      } else {
        minIdeal = 12.1;
        maxIdeal = 12.8;
        regimeLabel = 'Kontak Açık';
      }
    }

    if (value == null) {
      return (
        state: SensorHealthState.unavailable,
        activeMin: minIdeal,
        activeMax: maxIdeal,
        regimeLabel: regimeLabel,
        statusMessageTurkish: 'ECU verisi bekleniyor.',
      );
    }

    // Devre / fiziksel mantık dışılığı (-40 °C kopuk sensör vb.)
    if (value < spec.plausibilityMin || value > spec.plausibilityMax) {
      return (
        state: SensorHealthState.coherenceFault,
        activeMin: minIdeal,
        activeMax: maxIdeal,
        regimeLabel: regimeLabel,
        statusMessageTurkish:
            'Fiziksel sınır dışı değer! Sensör kablosu kopuk veya kısa devre olabilir.',
      );
    }

    if (spec.isInformational) {
      return (
        state: SensorHealthState.ideal,
        activeMin: minIdeal,
        activeMax: maxIdeal,
        regimeLabel: regimeLabel,
        statusMessageTurkish: 'Bilgi amaçlı telemetri verisi.',
      );
    }

    // Soğuk motor ısınma kapısı: yeni çalışmış motorda su/yağ düşük uyarısı verme.
    final isWarmingUp = (engineRuntimeSec != null && engineRuntimeSec < 360) ||
        (coolantTempC != null &&
            coolantTempC >= 5 &&
            coolantTempC < 75 &&
            (engineRuntimeSec == null || engineRuntimeSec < 480));
    if ((spec.pidHex == '0105' || spec.pidHex == '015C') &&
        isWarmingUp &&
        value >= 5 &&
        value < minIdeal) {
      return (
        state: SensorHealthState.ideal,
        activeMin: minIdeal,
        activeMax: maxIdeal,
        regimeLabel: 'Isınma',
        statusMessageTurkish: 'Motor normal çalışma sıcaklığına ısınıyor.',
      );
    }

    // Kritik eşikler
    if ((spec.critHigh != null && value >= spec.critHigh!) ||
        (spec.critLow != null && value <= spec.critLow!)) {
      return (
        state: SensorHealthState.critical,
        activeMin: minIdeal,
        activeMax: maxIdeal,
        regimeLabel: regimeLabel,
        statusMessageTurkish:
            'Kritik seviye! Aracı zorlamadan kontrol etmeniz önerilir.',
      );
    }

    // Motor çalışırken akü <13.0V uyarısı
    if (spec.pidHex == '0142' && rpm != null && rpm > 400 && value < 13.0) {
      return (
        state: value < 11.8
            ? SensorHealthState.critical
            : SensorHealthState.warning,
        activeMin: minIdeal,
        activeMax: maxIdeal,
        regimeLabel: regimeLabel,
        statusMessageTurkish:
            'Motor çalışırken akü şarj voltajı düşük (<13.0V); alternatörü kontrol edin.',
      );
    }

    // İdeal aralık dışı (Sarı ⚠️ uyarısı)
    final effectiveWarnLow =
        (spec.pidHex == '0142' && (rpm == null || rpm <= 400))
            ? 11.9
            : spec.warnLow;
    if (value < minIdeal ||
        value > maxIdeal ||
        (spec.warnHigh != null && value >= spec.warnHigh!) ||
        (effectiveWarnLow != null && value <= effectiveWarnLow)) {
      final dirText = value > maxIdeal ? 'ideal üst sınırın üzerinde' : 'ideal alt sınırın altında';
      return (
        state: SensorHealthState.warning,
        activeMin: minIdeal,
        activeMax: maxIdeal,
        regimeLabel: regimeLabel,
        statusMessageTurkish: 'Değer $dirText seyrediyor.',
      );
    }

    return (
      state: SensorHealthState.ideal,
      activeMin: minIdeal,
      activeMax: maxIdeal,
      regimeLabel: regimeLabel,
      statusMessageTurkish: 'Aracınız için tavsiye edilen aralıkta.',
    );
  }

  (double, double, double, double, String) _resolveCoolantThermalProfile({
    required String normMake,
    required PowertrainCalibrationClass powertrain,
    int? recommendedCatalogC,
  }) {
    if (powertrain == PowertrainCalibrationClass.electric) {
      final rec = (recommendedCatalogC ?? 42).toDouble();
      return (
        15,
        rec + 10,
        rec + 15,
        rec + 22,
        'Batarya ve invertör soğutma devresi hedefi: ${rec.round()} °C.',
      );
    }
    if (powertrain == PowertrainCalibrationClass.turboDiesel) {
      return (
        82,
        96,
        102,
        108,
        'Turbo dizel motor için ideal termostat çalışma bandı: 82–96 °C.',
      );
    }
    if (_hotEuroMakes.contains(normMake)) {
      return (
        95,
        112,
        114,
        118,
        'Harita kontrollü termostat nedeniyle bu markada 95–112 °C arası normaldir.',
      );
    }
    if (_ecotecMakes.contains(normMake)) {
      return (
        94,
        108,
        111,
        115,
        'Elektronik termostatlı benzinli yapıda 94–108 °C çalışma normaldir.',
      );
    }
    if (_japaneseLowTempMakes.contains(normMake)) {
      return (
        84,
        94,
        99,
        105,
        'Düşük açma noktalı termostat nedeniyle ideal su sıcaklığı 84–94 °C aralığındadır.',
      );
    }
    if (recommendedCatalogC != null && recommendedCatalogC >= 70) {
      final rec = recommendedCatalogC.toDouble();
      final upper = powertrain == PowertrainCalibrationClass.lpgGasoline
          ? rec + 9
          : rec + 8;
      return (
        rec - 6,
        upper,
        rec + 13,
        rec + 18,
        'Bu aracın fabrika hedef soğutma suyu sıcaklığı: $recommendedCatalogC °C.',
      );
    }
    final upper =
        powertrain == PowertrainCalibrationClass.lpgGasoline ? 99.0 : 98.0;
    return (
      85,
      upper,
      103,
      108,
      powertrain == PowertrainCalibrationClass.lpgGasoline
          ? 'LPG buharlaştırıcı su devresi sebebiyle termostat ve su seviyesi düzenli izlenmelidir.'
          : 'Standart motor suyu çalışma aralığı: 85–98 °C.',
    );
  }

  (double, double) _resolveOilThermalProfile({
    required String normMake,
    required PowertrainCalibrationClass powertrain,
  }) {
    if (powertrain == PowertrainCalibrationClass.turboDiesel) {
      return (80, 118);
    }
    if (_hotEuroMakes.contains(normMake)) {
      return (95, 122);
    }
    if (_ecotecMakes.contains(normMake)) {
      return (90, 120);
    }
    if (_japaneseLowTempMakes.contains(normMake)) {
      return (80, 110);
    }
    if (powertrain == PowertrainCalibrationClass.turboGasoline) {
      return (85, 118);
    }
    return (80, 115);
  }
}
