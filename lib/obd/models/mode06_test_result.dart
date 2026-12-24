/// Mod 06 (Bileşen Öz-İzleme Test Sonuçları — Misfire, Katalizör, EVAP, O2) kaydı.
class Mode06TestResult {
  const Mode06TestResult({
    required this.ecuAddress,
    required this.monitorIdHex,
    required this.testIdHex,
    required this.nameTurkish,
    required this.value,
    required this.minLimit,
    required this.maxLimit,
    required this.unit,
    required this.passed,
  });

  final String ecuAddress;
  final String monitorIdHex;
  final String testIdHex;
  final String nameTurkish;
  final double value;
  final double minLimit;
  final double maxLimit;
  final String unit;
  final bool passed;

  /// Testin geçip sınıra çok yaklaşıp yaklaşmadığını (erken yıpranma uyarısı) belirtir.
  bool get isMarginal {
    if (!passed) return false;
    final span = (maxLimit - minLimit).abs();
    if (span <= 0) return false;
    final distToMin = (value - minLimit).abs();
    final distToMax = (maxLimit - value).abs();
    final minDist = distToMin < distToMax ? distToMin : distToMax;
    return (minDist / span) < 0.12;
  }
}
