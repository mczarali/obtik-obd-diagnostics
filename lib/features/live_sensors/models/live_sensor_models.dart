import '../../../obd/models/pid_definition.dart';
import '../../fuel/fuel_cost_engine.dart';

/// Güç aktarma ve yakıt kalibrasyon sınıfı.
enum PowertrainCalibrationClass {
  naGasoline('Benzinli Atmosferik'),
  turboGasoline('Turbo Benzinli'),
  turboDiesel('Turbo Dizel'),
  lpgGasoline('LPG Dönüşümlü Benzinli'),
  electric('Tam Elektrikli');

  const PowertrainCalibrationClass(this.labelTurkish);
  final String labelTurkish;
}

/// Canlı sensör listesi filtreleme kategorileri.
enum SensorCategory {
  engineThermal('Motor & Isı'),
  airFuel('Hava & Yakıt'),
  pressureElectric('Basınç & Elektrik'),
  diagnostic('Teşhis & Sürüş');

  const SensorCategory(this.labelTurkish);
  final String labelTurkish;
}

/// Bir sensörün aracına özel ideal aralığa göre anlık sağlık durumu.
enum SensorHealthState {
  ideal('İdeal'),
  warning('Aralık Dışı'),
  critical('Kritik'),
  coherenceFault('Sensör Hatası'),
  unavailable('Veri Yok');

  const SensorHealthState(this.labelTurkish);
  final String labelTurkish;

  bool get showsWarningIcon =>
      this == warning || this == critical || this == coherenceFault;
}

/// Tek bir PID için araca ve rejime özel referans aralık tanımı.
class SensorRangeSpec {
  const SensorRangeSpec({
    required this.pidHex,
    required this.category,
    required this.applicable,
    required this.minIdeal,
    required this.maxIdeal,
    this.idleMin,
    this.idleMax,
    this.loadMin,
    this.loadMax,
    this.warnLow,
    this.warnHigh,
    this.critLow,
    this.critHigh,
    required this.plausibilityMin,
    required this.plausibilityMax,
    this.isInformational = false,
    this.noteTurkish = '',
  });

  final String pidHex;
  final SensorCategory category;
  final bool applicable;
  final double minIdeal;
  final double maxIdeal;
  final double? idleMin;
  final double? idleMax;
  final double? loadMin;
  final double? loadMax;
  final double? warnLow;
  final double? warnHigh;
  final double? critLow;
  final double? critHigh;
  final double plausibilityMin;
  final double plausibilityMax;
  final bool isInformational;
  final String noteTurkish;

  ({double min, double max, String regimeLabel}) resolveBoundsForRegime({
    required bool isIdle,
    required bool isLoad,
  }) {
    if (isIdle && idleMin != null && idleMax != null) {
      return (min: idleMin!, max: idleMax!, regimeLabel: 'Rölanti');
    }
    if (isLoad && loadMin != null && loadMax != null) {
      return (min: loadMin!, max: loadMax!, regimeLabel: 'Sürüş');
    }
    return (min: minIdeal, max: maxIdeal, regimeLabel: 'Genel');
  }

  String formatRangeText({
    required String unit,
    required int decimals,
    double? overrideMin,
    double? overrideMax,
    String? regimeLabel,
  }) {
    if (!applicable) return 'Bu güç aktarma tipinde uygulanmaz';
    if (isInformational) {
      if (pidHex == '010D') return 'Sürüşe bağlı anlık ölçüm';
      return 'Bilgi amaçlı anlık sensör verisi';
    }
    final minVal = overrideMin ?? minIdeal;
    final maxVal = overrideMax ?? maxIdeal;
    final lo = minVal.toStringAsFixed(decimals);
    final hi = maxVal.toStringAsFixed(decimals);
    final u = unit.isEmpty ? '' : ' $unit';
    if (lo == hi) {
      return 'İdeal Değer: $lo$u';
    }
    final suffix = (regimeLabel != null && regimeLabel != 'Genel')
        ? ' ($regimeLabel)'
        : '';
    return 'İdeal Değer Aralığı: $lo – $hi$u$suffix';
  }
}

/// Değerlendirilmiş tek bir sensör satırının anlık ve tarihsel özeti.
class EvaluatedSensorItem {
  const EvaluatedSensorItem({
    required this.definition,
    required this.range,
    required this.state,
    required this.activeRangeMin,
    required this.activeRangeMax,
    required this.regimeLabelTurkish,
    required this.statusMessageTurkish,
    this.value,
    this.rawBytes = const <int>[],
    this.ecuAddress,
    this.timestamp,
    this.minObserved,
    this.maxObserved,
    this.recentValues = const <double>[],
  });

  final PidDefinition definition;
  final SensorRangeSpec range;
  final SensorHealthState state;
  final double activeRangeMin;
  final double activeRangeMax;
  final String regimeLabelTurkish;
  final String statusMessageTurkish;
  final double? value;
  final List<int> rawBytes;
  final String? ecuAddress;
  final DateTime? timestamp;
  final double? minObserved;
  final double? maxObserved;
  final List<double> recentValues;

  bool get isOutOfRange => state.showsWarningIcon;

  String get formattedValue {
    if (value == null) return '--';
    final numStr = value!.toStringAsFixed(definition.decimals);
    return definition.unit.isEmpty ? numStr : '$numStr ${definition.unit}';
  }

  String get idealRangeLabel => range.formatRangeText(
        unit: definition.unit,
        decimals: definition.decimals,
        overrideMin: activeRangeMin,
        overrideMax: activeRangeMax,
        regimeLabel: regimeLabelTurkish,
      );
}

/// Çapraz sensör, elektrik devresi veya OBD-LPG veri yolu çakışması uyarısı.
class CoherenceAlert {
  const CoherenceAlert({
    required this.code,
    required this.pidHex,
    required this.isCritical,
    required this.titleTurkish,
    required this.detailTurkish,
    this.isLpgBusCollision = false,
  });

  final String code;
  final String pidHex;
  final bool isCritical;
  final String titleTurkish;
  final String detailTurkish;
  final bool isLpgBusCollision;
}

/// Tek bir canlı tarama döngüsünden çıkan tam telemetri anlık görüntüsü.
class LiveTelemetrySnapshot {
  const LiveTelemetrySnapshot({
    required this.timestamp,
    required this.powertrain,
    required this.items,
    required this.alerts,
    required this.instantFuelFlowLph,
    required this.fuelRateSource,
    required this.instantTlPerKm,
    this.instantLitersPer100Km,
    this.lpgBusBackoffActive = false,
    this.interPidDelayMs = 20,
    this.pollCount = 0,
    this.activeRespondingPidCount = 0,
    this.lastPollStatusMessageTurkish,
  });

  final DateTime timestamp;
  final PowertrainCalibrationClass powertrain;
  final List<EvaluatedSensorItem> items;
  final List<CoherenceAlert> alerts;
  final double instantFuelFlowLph;
  final FuelRateSource fuelRateSource;
  final double instantTlPerKm;
  final double? instantLitersPer100Km;
  final bool lpgBusBackoffActive;
  final int interPidDelayMs;
  final int pollCount;
  final int activeRespondingPidCount;
  final String? lastPollStatusMessageTurkish;

  int get warningCount => items.where((i) => i.isOutOfRange).length;
  int get criticalCount =>
      items.where((i) => i.state == SensorHealthState.critical).length;
}
