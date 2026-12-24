import 'dart:convert';

/// Gösterge Paneli 3 ana modu.
enum DashboardMode {
  sport('sport', 'Spor', 'Pist & Performans'),
  normal('normal', 'Normal', 'Ekonomi & Günlük'),
  custom('custom', 'Kendim Tasarlayacağım', 'Özel Tasarım');

  const DashboardMode(this.storageKey, this.labelTurkish, this.subtitleTurkish);

  final String storageKey;
  final String labelTurkish;
  final String subtitleTurkish;

  static DashboardMode fromStorageKey(String key) {
    for (final mode in DashboardMode.values) {
      if (mode.storageKey == key) return mode;
    }
    return DashboardMode.sport;
  }
}

/// Güç aktarma tipine göre tek dokunuş hazır gösterge şablonları.
enum DashboardPowertrainTemplate {
  auto('auto', 'Otomatik (Sensöre Duyarlı)'),
  petrolNa('petrol_na', 'Benzinli Atmosferik'),
  lpg('lpg', 'LPG Dönüşümlü'),
  turboDieselDpf('turbo_diesel_dpf', 'Dizel / Turbo & DPF'),
  hybridEv('hybrid_ev', 'Hibrit / Elektrikli');

  const DashboardPowertrainTemplate(this.storageKey, this.labelTurkish);

  final String storageKey;
  final String labelTurkish;

  static DashboardPowertrainTemplate fromStorageKey(String? key) {
    for (final t in DashboardPowertrainTemplate.values) {
      if (t.storageKey == key) return t;
    }
    return DashboardPowertrainTemplate.auto;
  }
}

/// Gösterge kademeli uyarı seviyesi.
enum GaugeAlertLevel {
  normal('Normal'),
  orange('Yaklaşan Eşik'),
  red('Kritik Eşik'),
  criticalMax('Sınır Aşıldı');

  const GaugeAlertLevel(this.labelTurkish);
  final String labelTurkish;

  bool get isWarningOrAbove => this != GaugeAlertLevel.normal;
}

/// Gösterge kartının görsel tipi.
enum GaugeVisualKind {
  radial('radial'),
  dualTemp('dual_temp'),
  ecoBar('eco_bar'),
  gForce('g_force'),
  tlFuelCost('tl_fuel_cost');

  const GaugeVisualKind(this.storageKey);
  final String storageKey;

  static GaugeVisualKind fromStorageKey(String? key) {
    for (final k in GaugeVisualKind.values) {
      if (k.storageKey == key) return k;
    }
    return GaugeVisualKind.radial;
  }
}

/// Tek bir gösterge kartının yapılandırması ve kullanıcı eşikleri.
class GaugeConfig {
  const GaugeConfig({
    required this.id,
    required this.metricKey,
    required this.titleTurkish,
    required this.unit,
    required this.scaleMin,
    required this.scaleMax,
    required this.visualKind,
    this.userMinThreshold,
    this.userMaxThreshold,
    this.recommendedMaxLimit,
    this.recommendedNoteTurkish = '',
    this.audioAlertEnabled = false,
    this.decimals = 1,
    this.secondaryMetricKey,
    this.secondaryLabelTurkish,
    this.primaryLabelTurkish,
  });

  final String id;

  /// Standart PID için '0105' gibi hex kod; türetilmiş göstergeler için:
  /// 'derived:turbo_boost_bar', 'derived:estimated_hp',
  /// 'derived:dual_ambient_intake_temp', 'derived:g_force',
  /// 'derived:instant_fuel_l100', 'derived:eco_bar', 'derived:tl_fuel_cost'.
  final String metricKey;
  final String titleTurkish;
  final String unit;
  final double scaleMin;
  final double scaleMax;
  final GaugeVisualKind visualKind;
  final double? userMinThreshold;
  final double? userMaxThreshold;
  final double? recommendedMaxLimit;
  final String recommendedNoteTurkish;
  final bool audioAlertEnabled;
  final int decimals;
  final String? secondaryMetricKey;
  final String? primaryLabelTurkish;
  final String? secondaryLabelTurkish;

  bool get supportsThresholds =>
      visualKind != GaugeVisualKind.tlFuelCost &&
      visualKind != GaugeVisualKind.ecoBar;

  GaugeConfig copyWith({
    String? id,
    String? metricKey,
    String? titleTurkish,
    String? unit,
    double? scaleMin,
    double? scaleMax,
    GaugeVisualKind? visualKind,
    double? userMinThreshold,
    bool clearUserMin = false,
    double? userMaxThreshold,
    bool clearUserMax = false,
    double? recommendedMaxLimit,
    String? recommendedNoteTurkish,
    bool? audioAlertEnabled,
    int? decimals,
    String? secondaryMetricKey,
    String? primaryLabelTurkish,
    String? secondaryLabelTurkish,
  }) {
    return GaugeConfig(
      id: id ?? this.id,
      metricKey: metricKey ?? this.metricKey,
      titleTurkish: titleTurkish ?? this.titleTurkish,
      unit: unit ?? this.unit,
      scaleMin: scaleMin ?? this.scaleMin,
      scaleMax: scaleMax ?? this.scaleMax,
      visualKind: visualKind ?? this.visualKind,
      userMinThreshold:
          clearUserMin ? null : (userMinThreshold ?? this.userMinThreshold),
      userMaxThreshold:
          clearUserMax ? null : (userMaxThreshold ?? this.userMaxThreshold),
      recommendedMaxLimit: recommendedMaxLimit ?? this.recommendedMaxLimit,
      recommendedNoteTurkish:
          recommendedNoteTurkish ?? this.recommendedNoteTurkish,
      audioAlertEnabled: audioAlertEnabled ?? this.audioAlertEnabled,
      decimals: decimals ?? this.decimals,
      secondaryMetricKey: secondaryMetricKey ?? this.secondaryMetricKey,
      primaryLabelTurkish: primaryLabelTurkish ?? this.primaryLabelTurkish,
      secondaryLabelTurkish:
          secondaryLabelTurkish ?? this.secondaryLabelTurkish,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'metricKey': metricKey,
        'titleTurkish': titleTurkish,
        'unit': unit,
        'scaleMin': scaleMin,
        'scaleMax': scaleMax,
        'visualKind': visualKind.storageKey,
        'userMinThreshold': userMinThreshold,
        'userMaxThreshold': userMaxThreshold,
        'recommendedMaxLimit': recommendedMaxLimit,
        'recommendedNoteTurkish': recommendedNoteTurkish,
        'audioAlertEnabled': audioAlertEnabled,
        'decimals': decimals,
        'secondaryMetricKey': secondaryMetricKey,
        'primaryLabelTurkish': primaryLabelTurkish,
        'secondaryLabelTurkish': secondaryLabelTurkish,
      };

  factory GaugeConfig.fromJson(Map<String, Object?> json) {
    return GaugeConfig(
      id: (json['id'] as String?) ?? '',
      metricKey: (json['metricKey'] as String?) ?? '0105',
      titleTurkish: (json['titleTurkish'] as String?) ?? 'Gösterge',
      unit: (json['unit'] as String?) ?? '',
      scaleMin: (json['scaleMin'] as num?)?.toDouble() ?? 0,
      scaleMax: (json['scaleMax'] as num?)?.toDouble() ?? 100,
      visualKind: GaugeVisualKind.fromStorageKey(json['visualKind'] as String?),
      userMinThreshold: (json['userMinThreshold'] as num?)?.toDouble(),
      userMaxThreshold: (json['userMaxThreshold'] as num?)?.toDouble(),
      recommendedMaxLimit: (json['recommendedMaxLimit'] as num?)?.toDouble(),
      recommendedNoteTurkish: (json['recommendedNoteTurkish'] as String?) ?? '',
      audioAlertEnabled: (json['audioAlertEnabled'] as bool?) ?? false,
      decimals: (json['decimals'] as num?)?.toInt() ?? 1,
      secondaryMetricKey: json['secondaryMetricKey'] as String?,
      primaryLabelTurkish: json['primaryLabelTurkish'] as String?,
      secondaryLabelTurkish: json['secondaryLabelTurkish'] as String?,
    );
  }
}

/// Bir gösterge modunun anlık düzen ve kalıcılık durumu.
class DashboardModeLayout {
  const DashboardModeLayout({
    required this.mode,
    required this.template,
    required this.gauges,
    this.hasUnsavedChanges = false,
    this.isSavedPermanently = false,
    this.isSessionOnlyOverride = false,
  });

  final DashboardMode mode;
  final DashboardPowertrainTemplate template;
  final List<GaugeConfig> gauges;
  final bool hasUnsavedChanges;
  final bool isSavedPermanently;
  final bool isSessionOnlyOverride;

  DashboardModeLayout copyWith({
    DashboardMode? mode,
    DashboardPowertrainTemplate? template,
    List<GaugeConfig>? gauges,
    bool? hasUnsavedChanges,
    bool? isSavedPermanently,
    bool? isSessionOnlyOverride,
  }) {
    return DashboardModeLayout(
      mode: mode ?? this.mode,
      template: template ?? this.template,
      gauges: gauges ?? this.gauges,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
      isSavedPermanently: isSavedPermanently ?? this.isSavedPermanently,
      isSessionOnlyOverride:
          isSessionOnlyOverride ?? this.isSessionOnlyOverride,
    );
  }

  String encodeJson() => jsonEncode(<String, Object?>{
        'mode': mode.storageKey,
        'template': template.storageKey,
        'gauges': gauges.map((g) => g.toJson()).toList(growable: false),
      });

  factory DashboardModeLayout.decodeJson(
    String rawJson, {
    required DashboardMode fallbackMode,
    bool isPermanent = true,
  }) {
    final decoded = jsonDecode(rawJson) as Map<String, Object?>;
    final rawList = (decoded['gauges'] as List<Object?>?) ?? const <Object?>[];
    return DashboardModeLayout(
      mode: DashboardMode.fromStorageKey(
        (decoded['mode'] as String?) ?? fallbackMode.storageKey,
      ),
      template: DashboardPowertrainTemplate.fromStorageKey(
        decoded['template'] as String?,
      ),
      gauges: rawList
          .whereType<Map<String, Object?>>()
          .map(GaugeConfig.fromJson)
          .toList(growable: false),
      hasUnsavedChanges: false,
      isSavedPermanently: isPermanent,
      isSessionOnlyOverride: !isPermanent,
    );
  }
}

/// Sağ çekmecede kullanıcıya sunulan seçilebilir gösterge seçeneği.
class AssignableGaugeOption {
  const AssignableGaugeOption({
    required this.metricKey,
    required this.titleTurkish,
    required this.categoryTurkish,
    required this.unit,
    required this.supportedByVehicle,
    required this.defaultConfig,
  });

  final String metricKey;
  final String titleTurkish;
  final String categoryTurkish;
  final String unit;
  final bool supportedByVehicle;
  final GaugeConfig defaultConfig;
}

/// Tek bir gösterge için değerlendirilmiş canlı okuma + kademeli uyarı sonucu.
class EvaluatedGaugeReading {
  const EvaluatedGaugeReading({
    required this.config,
    required this.primaryValue,
    required this.alertLevel,
    required this.shouldTriggerAudio,
    this.secondaryValue,
    this.ecoNeedlePosition = 0.25,
    this.statusHintTurkish = '',
  });

  final GaugeConfig config;
  final double? primaryValue;
  final double? secondaryValue;
  final GaugeAlertLevel alertLevel;
  final bool shouldTriggerAudio;

  /// Normal mod Eko çubuğu ibresi: 0.0 (en sol / Yeşil) -> 1.0 (en sağ / Kırmızı).
  final double ecoNeedlePosition;
  final String statusHintTurkish;
}

/// Normal Mod 1–10 Sürüş Ekonomisi Puanlama çıktısı.
class EcoScoreEvaluation {
  const EcoScoreEvaluation({
    required this.score,
    required this.badgeTitleTurkish,
    required this.messageTurkish,
    required this.sampleCount,
    required this.avgThrottlePct,
    required this.avgRpm,
    required this.hardAccelEvents,
    required this.smoothDrivingPct,
  });

  final int score;
  final String badgeTitleTurkish;
  final String messageTurkish;
  final int sampleCount;
  final double avgThrottlePct;
  final double avgRpm;
  final int hardAccelEvents;
  final double smoothDrivingPct;
}
