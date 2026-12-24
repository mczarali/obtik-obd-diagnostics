/// Tek bir OBD-II emisyon / sistem hazırlık monitörü kaydı (Mod 01 PID 01).
class ReadinessMonitorItem {
  const ReadinessMonitorItem({
    required this.nameTurkish,
    required this.supported,
    required this.completed,
    required this.isContinuous,
  });

  final String nameTurkish;
  final bool supported;
  final bool completed;
  final bool isContinuous;

  String get statusLabelTurkish {
    if (!supported) return 'Desteklenmiyor';
    return completed ? 'Hazır' : 'Hazır Değil';
  }
}

/// Araç ECU'sundan Mod 01 PID 01 ile okunan Arıza Lambası (MIL) ve
/// TÜVTÜRK egzoz emisyon hazırlık monitörü özet raporu.
class ImReadinessReport {
  const ImReadinessReport({
    required this.milOn,
    required this.confirmedDtcCount,
    required this.isCompressionIgnition,
    required this.monitors,
    this.ecuAddress = '7E8',
  });

  final bool milOn;
  final int confirmedDtcCount;
  final bool isCompressionIgnition;
  final List<ReadinessMonitorItem> monitors;
  final String ecuAddress;

  List<ReadinessMonitorItem> get supportedMonitors =>
      monitors.where((m) => m.supported).toList(growable: false);

  int get readyCount => supportedMonitors.where((m) => m.completed).length;

  int get notReadyCount => supportedMonitors.where((m) => !m.completed).length;

  /// Egzoz emisyon muayenesinde sorunsuz kabul için MIL sönük olmalı
  /// ve desteklenen hazırlık monitörleri tamamlanmış olmalıdır.
  bool get isInspectionReady =>
      !milOn && confirmedDtcCount == 0 && notReadyCount == 0;

  String get engineCycleLabelTurkish =>
      isCompressionIgnition ? 'Dizel (Sıkıştırmalı Ateşleme)' : 'Benzin / LPG / Hibrit';
}
