import '../../../obd/protocol/pid_decoder.dart';
import '../../fuel/fuel_cost_engine.dart';
import '../../live_sensors/models/live_sensor_models.dart';
import '../../live_sensors/services/vehicle_sensor_range_service.dart';
import '../../vehicles/models/vehicle_catalog_models.dart';
import '../../vehicles/vehicle_profile.dart';
import '../models/dashboard_models.dart';

/// Aktif aracın desteklediği sensörlere, turbo/atmosferik yapısına ve güç tipine göre
/// Spor / Normal / Kendim Tasarlayacağım gösterge düzenlerini ve
/// sağ çekmece sensör listesini üreten %100 yerel servis.
class DashboardLayoutService {
  const DashboardLayoutService({
    this.rangeService = const VehicleSensorRangeService(),
  });

  final VehicleSensorRangeService rangeService;

  /// Seçili mod, araç profili, desteklenen PID kümesi ve isteğe bağlı hazır şablona göre
  /// varsayılan gösterge düzenini üretir.
  DashboardModeLayout buildDefaultLayout({
    required DashboardMode mode,
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
    Set<String> supportedPids = const <String>{},
    DashboardPowertrainTemplate template = DashboardPowertrainTemplate.auto,
  }) {
    final rangeMap = rangeService.buildRangeMap(vehicle, specs);
    final powertrain = rangeService.resolvePowertrain(vehicle, specs);
    final isTurbo = rangeService.isTurboProfile(vehicle, specs);

    switch (mode) {
      case DashboardMode.sport:
        return DashboardModeLayout(
          mode: DashboardMode.sport,
          template: template,
          gauges: _buildSportGauges(
            vehicle: vehicle,
            specs: specs,
            rangeMap: rangeMap,
            powertrain: powertrain,
            isTurbo: isTurbo,
            supportedPids: supportedPids,
            template: template,
          ),
        );
      case DashboardMode.normal:
        return DashboardModeLayout(
          mode: DashboardMode.normal,
          template: template,
          gauges: _buildNormalGauges(
            vehicle: vehicle,
            specs: specs,
            rangeMap: rangeMap,
          ),
        );
      case DashboardMode.custom:
        return DashboardModeLayout(
          mode: DashboardMode.custom,
          template: template,
          gauges: <GaugeConfig>[
            buildGaugeForMetric(
              metricKey: 'derived:tl_fuel_cost',
              vehicle: vehicle,
              specs: specs,
              rangeMap: rangeMap,
            ),
          ],
        );
    }
  }

  List<GaugeConfig> _buildSportGauges({
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
    required Map<String, SensorRangeSpec> rangeMap,
    required PowertrainCalibrationClass powertrain,
    required bool isTurbo,
    required Set<String> supportedPids,
    required DashboardPowertrainTemplate template,
  }) {
    // 1. Kullanıcı açık bir hazır şablon seçtiyse ona öncelik ver.
    if (template == DashboardPowertrainTemplate.lpg) {
      return <GaugeConfig>[
        buildGaugeForMetric(metricKey: '0105', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0106', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0107', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '013C', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0142', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: 'derived:tl_fuel_cost', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      ];
    }
    if (template == DashboardPowertrainTemplate.turboDieselDpf) {
      return <GaugeConfig>[
        buildGaugeForMetric(metricKey: 'derived:turbo_boost_bar', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0178', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '015C', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0105', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0123', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '010F', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: 'derived:tl_fuel_cost', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      ];
    }
    if (template == DashboardPowertrainTemplate.hybridEv) {
      return <GaugeConfig>[
        buildGaugeForMetric(metricKey: '0142', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0105', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '010D', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0104', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: 'derived:tl_fuel_cost', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      ];
    }
    if (template == DashboardPowertrainTemplate.petrolNa) {
      return _buildAtmosphericSportGauges(vehicle, specs, rangeMap);
    }

    // 2. Otomatik (Sensöre Duyarlı) Düzen (Bölüm 6.8):
    final hasRichTurboSensors = supportedPids.isNotEmpty
        ? (supportedPids.contains('010B') &&
            (supportedPids.contains('0178') ||
                supportedPids.contains('015C') ||
                supportedPids.contains('0123')))
        : isTurbo;

    if (powertrain == PowertrainCalibrationClass.electric) {
      return <GaugeConfig>[
        buildGaugeForMetric(metricKey: '0142', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0105', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '010D', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: 'derived:tl_fuel_cost', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      ];
    }

    if (hasRichTurboSensors || isTurbo) {
      // Modern / Turbo Araç: Emme havası, EGT, Yağ & Su sıcaklığı, Turbo basıncı (bar), Devir + TL Maliyet
      final list = <GaugeConfig>[
        buildGaugeForMetric(metricKey: 'derived:turbo_boost_bar', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '0105', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
        buildGaugeForMetric(metricKey: '010F', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      ];
      if (supportedPids.isEmpty || supportedPids.contains('015C')) {
        list.add(buildGaugeForMetric(metricKey: '015C', vehicle: vehicle, specs: specs, rangeMap: rangeMap));
      }
      if (supportedPids.isEmpty || supportedPids.contains('0178')) {
        list.add(buildGaugeForMetric(metricKey: '0178', vehicle: vehicle, specs: specs, rangeMap: rangeMap));
      } else if (supportedPids.contains('013C')) {
        list.add(buildGaugeForMetric(metricKey: '013C', vehicle: vehicle, specs: specs, rangeMap: rangeMap));
      }
      list.add(buildGaugeForMetric(metricKey: '010C', vehicle: vehicle, specs: specs, rangeMap: rangeMap));
      list.add(buildGaugeForMetric(metricKey: 'derived:tl_fuel_cost', vehicle: vehicle, specs: specs, rangeMap: rangeMap));
      return list;
    }

    // Eski / Atmosferik Araç (turbo yok, daha az sensör):
    return _buildAtmosphericSportGauges(vehicle, specs, rangeMap);
  }

  List<GaugeConfig> _buildAtmosphericSportGauges(
    VehicleProfile? vehicle,
    VehicleTechnicalSpecs? specs,
    Map<String, SensorRangeSpec> rangeMap,
  ) {
    return <GaugeConfig>[
      buildGaugeForMetric(metricKey: '0105', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      buildGaugeForMetric(metricKey: '0111', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      buildGaugeForMetric(metricKey: 'derived:estimated_hp', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      buildGaugeForMetric(
        metricKey: 'derived:dual_ambient_intake_temp',
        vehicle: vehicle,
        specs: specs,
        rangeMap: rangeMap,
      ),
      buildGaugeForMetric(metricKey: 'derived:tl_fuel_cost', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
    ];
  }

  List<GaugeConfig> _buildNormalGauges({
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
    required Map<String, SensorRangeSpec> rangeMap,
  }) {
    return <GaugeConfig>[
      buildGaugeForMetric(metricKey: 'derived:eco_bar', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      buildGaugeForMetric(metricKey: 'derived:g_force', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      buildGaugeForMetric(metricKey: 'derived:instant_fuel_l100', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
      buildGaugeForMetric(metricKey: 'derived:tl_fuel_cost', vehicle: vehicle, specs: specs, rangeMap: rangeMap),
    ];
  }

  /// Sağ çekmecede aktif aracın desteklediği tüm sensörleri ve özel göstergeleri %100 Türkçe listeler.
  List<AssignableGaugeOption> listAssignableGauges({
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
    Set<String> supportedPids = const <String>{},
  }) {
    final rangeMap = rangeService.buildRangeMap(vehicle, specs);
    final isTurbo = rangeService.isTurboProfile(vehicle, specs);
    final options = <AssignableGaugeOption>[];

    void addDerived(
      String key,
      String category,
      bool supported,
    ) {
      final cfg = buildGaugeForMetric(
        metricKey: key,
        vehicle: vehicle,
        specs: specs,
        rangeMap: rangeMap,
      );
      options.add(
        AssignableGaugeOption(
          metricKey: key,
          titleTurkish: cfg.titleTurkish,
          categoryTurkish: category,
          unit: cfg.unit,
          supportedByVehicle: supported,
          defaultConfig: cfg,
        ),
      );
    }

    // Özel / Türetilmiş göstergeler
    addDerived('derived:tl_fuel_cost', 'Ekonomi & Maliyet', true);
    addDerived('derived:instant_fuel_l100', 'Ekonomi & Maliyet', true);
    addDerived('derived:eco_bar', 'Ekonomi & Maliyet', true);
    addDerived('derived:g_force', 'Sürüş Dinamiği', true);
    addDerived('derived:estimated_hp', 'Performans', true);
    addDerived(
      'derived:turbo_boost_bar',
      'Performans',
      isTurbo || supportedPids.contains('010B'),
    );
    addDerived(
      'derived:dual_ambient_intake_temp',
      'Motor & Isı',
      supportedPids.isEmpty ||
          supportedPids.contains('010F') ||
          supportedPids.contains('0146'),
    );

    // Standart 30 OBD-II PID (araca uyumlu ve desteklenenler)
    for (final entry in PidDecoder.standardPids.entries) {
      final pidHex = entry.key;
      final spec = rangeMap[pidHex];
      if (spec == null || !spec.applicable) continue;
      final supported =
          supportedPids.isEmpty || supportedPids.contains(pidHex);
      if (!supported) continue;

      final cfg = buildGaugeForMetric(
        metricKey: pidHex,
        vehicle: vehicle,
        specs: specs,
        rangeMap: rangeMap,
      );
      options.add(
        AssignableGaugeOption(
          metricKey: pidHex,
          titleTurkish: cfg.titleTurkish,
          categoryTurkish: spec.category.labelTurkish,
          unit: cfg.unit,
          supportedByVehicle: true,
          defaultConfig: cfg,
        ),
      );
    }

    return options;
  }

  /// Tek bir metrik anahtarı için araca özgü tavsiye edilen sınır notu ve eşiklerle GaugeConfig üretir.
  GaugeConfig buildGaugeForMetric({
    required String metricKey,
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
    Map<String, SensorRangeSpec>? rangeMap,
  }) {
    final ranges = rangeMap ?? rangeService.buildRangeMap(vehicle, specs);
    final vehicleLabel = vehicle?.displayTitle ?? 'Bu araç';

    switch (metricKey) {
      case 'derived:turbo_boost_bar':
        final isDiesel = vehicle?.fuelType.name == 'motorin';
        final recMax = isDiesel ? 1.6 : 1.4;
        return GaugeConfig(
          id: 'gauge_turbo_boost_bar',
          metricKey: metricKey,
          titleTurkish: 'Turbo Basıncı',
          unit: 'bar',
          scaleMin: -0.5,
          scaleMax: 2.4,
          visualKind: GaugeVisualKind.radial,
          userMinThreshold: null,
          userMaxThreshold: recMax + 0.2,
          recommendedMaxLimit: recMax,
          recommendedNoteTurkish:
              '$vehicleLabel için tavsiye edilen maksimum turbo basıncı: ${recMax.toStringAsFixed(1)} bar',
          decimals: 2,
        );
      case 'derived:estimated_hp':
        final maxHp = (specs?.horsepowerHp ?? 120).toDouble();
        return GaugeConfig(
          id: 'gauge_estimated_hp',
          metricKey: metricKey,
          titleTurkish: 'Tahmini Anlık Güç',
          unit: 'BG',
          scaleMin: 0,
          scaleMax: (maxHp * 1.25).clamp(120, 500),
          visualKind: GaugeVisualKind.radial,
          userMaxThreshold: maxHp,
          recommendedMaxLimit: maxHp,
          recommendedNoteTurkish:
              '$vehicleLabel için fabrika tepe gücü referansı: ${maxHp.round()} BG',
          decimals: 0,
        );
      case 'derived:dual_ambient_intake_temp':
        return GaugeConfig(
          id: 'gauge_dual_ambient_intake',
          metricKey: metricKey,
          secondaryMetricKey: '0146',
          primaryLabelTurkish: 'Emme Havası',
          secondaryLabelTurkish: 'Ortam Havası',
          titleTurkish: 'Ortam & Emme Sıcaklığı',
          unit: '°C',
          scaleMin: -20,
          scaleMax: 90,
          visualKind: GaugeVisualKind.dualTemp,
          userMaxThreshold: 60,
          recommendedMaxLimit: 55,
          recommendedNoteTurkish:
              '$vehicleLabel için tavsiye edilen maksimum emme havası sıcaklığı: 55 °C',
          decimals: 0,
        );
      case 'derived:g_force':
        return GaugeConfig(
          id: 'gauge_g_force',
          metricKey: metricKey,
          titleTurkish: 'İvmeölçer (G-Kuvveti)',
          unit: 'G',
          scaleMin: -1.0,
          scaleMax: 1.0,
          visualKind: GaugeVisualKind.gForce,
          userMaxThreshold: 0.45,
          recommendedMaxLimit: 0.35,
          recommendedNoteTurkish:
              'Ekonomik ve konforlu sürüş için önerilen maksimum ivme: 0.35 G',
          decimals: 2,
        );
      case 'derived:instant_fuel_l100':
        final isDiesel = vehicle?.fuelType.name == 'motorin';
        final recMax = isDiesel ? 8.5 : 11.5;
        return GaugeConfig(
          id: 'gauge_instant_fuel',
          metricKey: metricKey,
          titleTurkish: 'Anlık Yakıt Tüketimi',
          unit: 'L/100km',
          scaleMin: 0,
          scaleMax: 25,
          visualKind: GaugeVisualKind.radial,
          userMaxThreshold: recMax + 3.0,
          recommendedMaxLimit: recMax,
          recommendedNoteTurkish:
              '$vehicleLabel için ekonomik sürüş hedef üst sınırı: ${recMax.toStringAsFixed(1)} L/100km',
          decimals: 1,
        );
      case 'derived:eco_bar':
        return const GaugeConfig(
          id: 'gauge_eco_bar',
          metricKey: 'derived:eco_bar',
          titleTurkish: 'Canlı Eko-Sürüş Çubuğu',
          unit: '',
          scaleMin: 0,
          scaleMax: 100,
          visualKind: GaugeVisualKind.ecoBar,
          recommendedNoteTurkish:
              'İbre solda (yeşil) kaldıkça sürüşünüz daha ekonomik olur.',
          decimals: 0,
        );
      case 'derived:tl_fuel_cost':
        return const GaugeConfig(
          id: 'gauge_tl_fuel_cost',
          metricKey: 'derived:tl_fuel_cost',
          titleTurkish: 'Kalıcı TL Yakıt Maliyeti',
          unit: 'TL',
          scaleMin: 0,
          scaleMax: 1000,
          visualKind: GaugeVisualKind.tlFuelCost,
          recommendedNoteTurkish:
              'Kontak kapansa veya bağlantı kopsa bile sıfırlanmaz; yalnızca Sıfırla butonuyla sıfırlanır.',
          decimals: 2,
        );
      default:
        final def = PidDecoder.standardPids[metricKey];
        final spec = ranges[metricKey];
        if (def == null) {
          return GaugeConfig(
            id: 'gauge_$metricKey',
            metricKey: metricKey,
            titleTurkish: 'Sensör ($metricKey)',
            unit: '',
            scaleMin: 0,
            scaleMax: 100,
            visualKind: GaugeVisualKind.radial,
          );
        }
        final recMax = _recommendedMaxForPid(metricKey, spec, specs);
        final defaultMax = spec?.warnHigh ?? spec?.maxIdeal ?? def.maxRange;
        final note = _recommendedNoteForPid(
          pidHex: metricKey,
          title: def.nameTurkish,
          unit: def.unit,
          decimals: def.decimals,
          recMax: recMax,
          vehicleLabel: vehicleLabel,
          spec: spec,
        );
        return GaugeConfig(
          id: 'gauge_$metricKey',
          metricKey: metricKey,
          titleTurkish: def.nameTurkish,
          unit: def.unit,
          scaleMin: def.minRange,
          scaleMax: def.maxRange,
          visualKind: GaugeVisualKind.radial,
          userMinThreshold: metricKey == '0142' ? 13.0 : null,
          userMaxThreshold: defaultMax,
          recommendedMaxLimit: recMax,
          recommendedNoteTurkish: note,
          decimals: def.decimals,
        );
    }
  }

  double _recommendedMaxForPid(
    String pidHex,
    SensorRangeSpec? spec,
    VehicleTechnicalSpecs? specs,
  ) {
    if (pidHex == '0105' && specs != null && specs.recommendedCoolantTempC > 0) {
      return specs.recommendedCoolantTempC.toDouble();
    }
    return spec?.maxIdeal ?? PidDecoder.standardPids[pidHex]?.maxRange ?? 100;
  }

  String _recommendedNoteForPid({
    required String pidHex,
    required String title,
    required String unit,
    required int decimals,
    required double recMax,
    required String vehicleLabel,
    required SensorRangeSpec? spec,
  }) {
    final valStr = '${recMax.toStringAsFixed(decimals)}${unit.isEmpty ? "" : " $unit"}';
    if (pidHex == '0105') {
      return '$vehicleLabel için tavsiye edilen maksimum motor suyu sıcaklığı: $valStr';
    }
    if (pidHex == '015C') {
      return '$vehicleLabel için tavsiye edilen maksimum motor yağı sıcaklığı: $valStr';
    }
    if (pidHex == '0178') {
      return '$vehicleLabel için tavsiye edilen maksimum egzoz gazı sıcaklığı: $valStr';
    }
    if (pidHex == '0142') {
      return '$vehicleLabel için ideal alternatör şarj aralığı: 13.4 V – 14.8 V';
    }
    if (spec != null && spec.noteTurkish.isNotEmpty) {
      return '$vehicleLabel için tavsiye edilen üst sınır ($title): $valStr • ${spec.noteTurkish}';
    }
    return '$vehicleLabel için tavsiye edilen maksimum $title değeri: $valStr';
  }

  /// Canlı telemetri snapshot'ından herhangi bir gösterge metriğinin anlık sayısal değerini çözer.
  ({double? primary, double? secondary}) resolveLiveMetricValues({
    required GaugeConfig config,
    required LiveTelemetrySnapshot snapshot,
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
    required double latestGForce,
    required double ecoNeedle,
    required double accumulatedTl,
  }) {
    final map = <String, double>{};
    for (final item in snapshot.items) {
      if (item.value != null) {
        map[item.definition.commandHex] = item.value!;
      }
    }

    switch (config.metricKey) {
      case 'derived:turbo_boost_bar':
        final mapKpa = map['010B'];
        if (mapKpa == null) return (primary: null, secondary: null);
        final baroKpa = map['0133'] ?? 101.0;
        final boostBar = (mapKpa - baroKpa) / 100.0;
        return (primary: boostBar, secondary: null);
      case 'derived:estimated_hp':
        final maf = map['0110'];
        final rpm = map['010C'];
        double? effMaf = maf;
        if (effMaf == null && map['010B'] != null && rpm != null && rpm > 300) {
          effMaf = FuelCostEngine.estimateMafFromSpeedDensity(
            mapKpa: map['010B']!,
            iatC: map['010F'] ?? 30.0,
            rpm: rpm,
            displacementCc: specs?.displacementCc ?? 1598,
            powertrain: snapshot.powertrain,
            egrPct: map['012C'],
          );
        }
        if (effMaf == null) return (primary: null, secondary: null);
        // Deterministik anlık güç tahmini (MAF g/s üzerinden motor tipine göre ölçekli)
        final factor =
            snapshot.powertrain == PowertrainCalibrationClass.turboDiesel
                ? 0.92
                : 1.24;
        final maxCap = ((specs?.horsepowerHp ?? 150) * 1.15).toDouble();
        final hp = (effMaf * factor).clamp(0.0, maxCap);
        return (primary: hp, secondary: null);
      case 'derived:dual_ambient_intake_temp':
        return (primary: map['010F'], secondary: map['0146']);
      case 'derived:g_force':
        return (primary: latestGForce, secondary: null);
      case 'derived:instant_fuel_l100':
        final l100 = snapshot.instantLitersPer100Km;
        if (l100 != null) return (primary: l100, secondary: null);
        return (primary: snapshot.instantFuelFlowLph, secondary: null);
      case 'derived:eco_bar':
        return (primary: ecoNeedle * 100.0, secondary: null);
      case 'derived:tl_fuel_cost':
        return (primary: accumulatedTl, secondary: null);
      default:
        return (primary: map[config.metricKey], secondary: null);
    }
  }
}
