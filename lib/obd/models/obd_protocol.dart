/// Standart OBD-II / ELM327 ATSP protokol kodları.
enum ObdProtocol {
  auto('0', 'Otomatik Algılama'),
  saeJ1850Pwm('1', 'SAE J1850 PWM (41.6 kbaud)'),
  saeJ1850Vpw('2', 'SAE J1850 VPW (10.4 kbaud)'),
  iso9141_2('3', 'ISO 9141-2 (5 baud başlangıç)'),
  iso14230Kwp5Baud('4', 'ISO 14230-4 KWP2000 (5 baud)'),
  iso14230KwpFast('5', 'ISO 14230-4 KWP2000 (Hızlı)'),
  iso15765Can11Bit500('6', 'ISO 15765-4 CAN (11 bit, 500 kbaud)'),
  iso15765Can29Bit500('7', 'ISO 15765-4 CAN (29 bit, 500 kbaud)'),
  iso15765Can11Bit250('8', 'ISO 15765-4 CAN (11 bit, 250 kbaud)'),
  iso15765Can29Bit250('9', 'ISO 15765-4 CAN (29 bit, 250 kbaud)');

  const ObdProtocol(this.atspCode, this.labelTurkish);

  final String atspCode;
  final String labelTurkish;

  bool get isCan11Bit =>
      this == ObdProtocol.iso15765Can11Bit500 ||
      this == ObdProtocol.iso15765Can11Bit250;

  bool get isCan29Bit =>
      this == ObdProtocol.iso15765Can29Bit500 ||
      this == ObdProtocol.iso15765Can29Bit250;

  bool get isCan => isCan11Bit || isCan29Bit;

  /// ELM327 "AT DPN" çıktısından protokol çözümlemesi yapar.
  static ObdProtocol fromElmDescribeNumber(String rawResponse) {
    final cleaned = rawResponse.trim().toUpperCase();
    final stripped = cleaned.startsWith('A') && cleaned.length >= 2
        ? cleaned.substring(1, 2)
        : cleaned.isNotEmpty
            ? cleaned.substring(0, 1)
            : '0';
    for (final p in ObdProtocol.values) {
      if (p.atspCode == stripped) return p;
    }
    return ObdProtocol.auto;
  }
}
