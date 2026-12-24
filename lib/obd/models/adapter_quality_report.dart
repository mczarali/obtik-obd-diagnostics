/// Bağlı ELM327 / STN adaptörünün sahte klon riski, komut uyumluluğu ve
/// gecikme kalitesini özetleyen Adaptör Sağlık Raporu modeli.
class AdapterQualityReport {
  const AdapterQualityReport({
    required this.adapterVersion,
    required this.deviceDescription,
    required this.isLikelyClone,
    required this.supportsHeaders,
    required this.unsupportedCommands,
    required this.averageLatencyMs,
    required this.riskScore,
    required this.summaryTurkish,
    this.recommendationsTurkish = const <String>[],
  });

  final String adapterVersion;
  final String deviceDescription;
  final bool isLikelyClone;
  final bool supportsHeaders;
  final List<String> unsupportedCommands;
  final int averageLatencyMs;

  /// 0 (sağlıklı) – 100 (kritik sahte klon / yüksek paket kaybı riski).
  final int riskScore;
  final String summaryTurkish;
  final List<String> recommendationsTurkish;

  bool get isHealthy => !isLikelyClone && riskScore < 35;
}
