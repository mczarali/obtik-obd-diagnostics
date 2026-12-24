import 'dart:convert';

/// Sürüş Esnasında Test yaşam döngüsü aşamaları.
enum DrivingTestPhase {
  idle('Hazır'),
  running('Kayıtta'),
  paused('Duraklatıldı'),
  completed('Tamamlandı');

  const DrivingTestPhase(this.labelTurkish);
  final String labelTurkish;
}

/// Sürüş Esnasında Test oturumunun canlı ve özet telemetri metrikleri.
class DrivingTestMetrics {
  const DrivingTestMetrics({
    this.phase = DrivingTestPhase.idle,
    this.elapsed = Duration.zero,
    this.sampleCount = 0,
    this.distanceKm = 0.0,
    this.averageSpeedKmh = 0.0,
    this.maxSpeedKmh = 0.0,
    this.maxRpm = 0.0,
    this.minCoolantTempC,
    this.maxCoolantTempC,
    this.averageLoadPct = 0.0,
    this.minBatteryVoltage,
    this.maxBatteryVoltage,
    this.zeroTo60Seconds,
    this.zeroTo100Seconds,
    this.fuelCostDeltaTl = 0.0,
    this.warningCount = 0,
    this.ecoScore,
    this.latestRpm,
    this.latestSpeedKmh,
    this.latestCoolantTempC,
    this.latestLoadPct,
    this.latestBatteryVoltage,
    this.latestMafGs,
    this.latestStftPct,
    this.latestLtftPct,
    this.lastSampleAt,
    this.statusNoteTurkish,
  });

  final DrivingTestPhase phase;
  final Duration elapsed;
  final int sampleCount;
  final double distanceKm;
  final double averageSpeedKmh;
  final double maxSpeedKmh;
  final double maxRpm;
  final double? minCoolantTempC;
  final double? maxCoolantTempC;
  final double averageLoadPct;
  final double? minBatteryVoltage;
  final double? maxBatteryVoltage;
  final double? zeroTo60Seconds;
  final double? zeroTo100Seconds;
  final double fuelCostDeltaTl;
  final int warningCount;
  final int? ecoScore;
  final double? latestRpm;
  final double? latestSpeedKmh;
  final double? latestCoolantTempC;
  final double? latestLoadPct;
  final double? latestBatteryVoltage;
  final double? latestMafGs;
  final double? latestStftPct;
  final double? latestLtftPct;
  final DateTime? lastSampleAt;
  final String? statusNoteTurkish;

  String get formattedElapsed {
    final totalSec = elapsed.inSeconds.clamp(0, 359999);
    final mins = (totalSec ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Yapay zekâ sıfır-israf kapısı ve SQLite `drive_sessions` kaydı için sıkıştırılmış özet.
  Map<String, Object?> toCompressedSummaryMap() {
    return <String, Object?>{
      'phase': phase.name,
      'durationSec': elapsed.inSeconds,
      'sampleCount': sampleCount,
      'distanceKm': double.parse(distanceKm.toStringAsFixed(3)),
      'averageSpeedKmh': double.parse(averageSpeedKmh.toStringAsFixed(1)),
      'maxSpeedKmh': double.parse(maxSpeedKmh.toStringAsFixed(1)),
      'maxRpm': maxRpm.round(),
      'minCoolantTempC': minCoolantTempC?.round(),
      'maxCoolantTempC': maxCoolantTempC?.round(),
      'averageLoadPct': double.parse(averageLoadPct.toStringAsFixed(1)),
      'minBatteryVoltage': minBatteryVoltage != null
          ? double.parse(minBatteryVoltage!.toStringAsFixed(2))
          : null,
      'maxBatteryVoltage': maxBatteryVoltage != null
          ? double.parse(maxBatteryVoltage!.toStringAsFixed(2))
          : null,
      'zeroTo60Seconds': zeroTo60Seconds != null
          ? double.parse(zeroTo60Seconds!.toStringAsFixed(2))
          : null,
      'zeroTo100Seconds': zeroTo100Seconds != null
          ? double.parse(zeroTo100Seconds!.toStringAsFixed(2))
          : null,
      'fuelCostDeltaTl': double.parse(fuelCostDeltaTl.toStringAsFixed(2)),
      'warningCount': warningCount,
      'ecoScore': ecoScore,
    };
  }

  String toCompressedSummaryJson() => jsonEncode(toCompressedSummaryMap());
}

/// SQLite `drive_sessions` tablosunda saklanan tamamlanmış sürüş testi kaydı.
class DriveSessionRecord {
  const DriveSessionRecord({
    required this.id,
    required this.vehicleId,
    required this.startedAt,
    this.endedAt,
    required this.durationSec,
    required this.distanceKm,
    required this.fuelCostTl,
    this.ecoScore,
    this.compressedSummaryJson,
    this.aiReportJson,
    this.pdfPath,
  });

  final String id;
  final String vehicleId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSec;
  final double distanceKm;
  final double fuelCostTl;
  final int? ecoScore;
  final String? compressedSummaryJson;
  final String? aiReportJson;
  final String? pdfPath;

  String get formattedDuration {
    final mins = (durationSec ~/ 60).toString().padLeft(2, '0');
    final secs = (durationSec % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}

/// Canlı Analiz Asistanının yanıt üretim kaynağı.
enum AssistantAnalysisSource {
  remoteGemini('Çevrimiçi Yapay Zekâ'),
  localRuleEngineFallback('Yerel Kural Tabanlı Motor (Çevrimdışı)');

  const AssistantAnalysisSource(this.labelTurkish);
  final String labelTurkish;
}

/// Canlı Analiz Asistanı tek bir analiz / özet / soru-cevap sonucu.
class AssistantAnalysisResult {
  const AssistantAnalysisResult({
    required this.source,
    required this.statusBannerTurkish,
    required this.summaryTitleTurkish,
    required this.bodyTurkish,
    required this.recommendationsTurkish,
    required this.generatedAt,
    required this.compressedContextJson,
  });

  final AssistantAnalysisSource source;
  final String statusBannerTurkish;
  final String summaryTitleTurkish;
  final String bodyTurkish;
  final List<String> recommendationsTurkish;
  final DateTime generatedAt;
  final String compressedContextJson;

  Map<String, Object?> toJson() => <String, Object?>{
        'source': source.name,
        'statusBannerTurkish': statusBannerTurkish,
        'summaryTitleTurkish': summaryTitleTurkish,
        'bodyTurkish': bodyTurkish,
        'recommendationsTurkish': recommendationsTurkish,
        'generatedAt': generatedAt.toIso8601String(),
      };
}

/// Asistan sohbet/etkileşim geçmişi mesaj modeli.
class AssistantChatMessage {
  const AssistantChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.source,
    this.statusNoteTurkish,
    this.recommendationsTurkish = const <String>[],
  });

  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final AssistantAnalysisSource? source;
  final String? statusNoteTurkish;
  final List<String> recommendationsTurkish;
}
