/// OBD-II bağlantı durum makinesi evreleri.
enum ObdConnectionPhase {
  disconnected('Bağlantı Yok'),
  scanning('Cihazlar Aranıyor'),
  connecting('Adaptöre Bağlanılıyor'),
  initializing('ELM327 / ECU Başlatılıyor'),
  connected('Bağlı'),
  reconnecting('Yeniden Bağlanılıyor'),
  error('Bağlantı Hatası');

  const ObdConnectionPhase(this.labelTurkish);
  final String labelTurkish;
}

/// Anlık bağlantı durum bildirimi.
class ObdStatusSnapshot {
  const ObdStatusSnapshot({
    required this.phase,
    this.messageTurkish = '',
    this.deviceName,
    this.protocolName,
    this.isLedGreen = false,
  });

  final ObdConnectionPhase phase;
  final String messageTurkish;
  final String? deviceName;
  final String? protocolName;
  final bool isLedGreen;

  static const ObdStatusSnapshot initial = ObdStatusSnapshot(
    phase: ObdConnectionPhase.disconnected,
    messageTurkish: 'OBD-II adaptörüne bağlı değil.',
    isLedGreen: false,
  );
}
