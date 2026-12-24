/// Çözümlenmiş tekil canlı sensör okuması.
class PidReading {
  const PidReading({
    required this.commandHex,
    required this.nameTurkish,
    required this.value,
    required this.unit,
    required this.rawBytes,
    required this.timestamp,
    this.ecuAddress = '7E8',
  });

  final String commandHex;
  final String nameTurkish;
  final double value;
  final String unit;
  final List<int> rawBytes;
  final DateTime timestamp;
  final String ecuAddress;
}
