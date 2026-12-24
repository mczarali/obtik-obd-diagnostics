/// ISO 15765-2 (ISO-TP) zamanlayıcı ve STmin yapılandırması.
class IsoTpTimingConfig {
  const IsoTpTimingConfig({
    this.nAsMs = 1000,
    this.nBsMs = 1000,
    this.nCrMs = 1000,
    this.defaultStMinByte = 0x00,
    this.defaultBlockSize = 0x00,
  });

  final int nAsMs;
  final int nBsMs;
  final int nCrMs;
  final int defaultStMinByte;
  final int defaultBlockSize;

  /// ISO 15765-2 STmin baytını mikrosaniyeye (µs) çevirir:
  /// - 0x00..0x7F -> 0..127 ms
  /// - 0xF1..0xF9 -> 100..900 µs
  /// - Ayrılmış değerler -> güvenli varsayılan 127 ms
  static int decodeStMinMicros(int stMinByte) {
    final b = stMinByte & 0xFF;
    if (b <= 0x7F) {
      return b * 1000;
    }
    if (b >= 0xF1 && b <= 0xF9) {
      return (b - 0xF0) * 100;
    }
    return 127000;
  }
}
