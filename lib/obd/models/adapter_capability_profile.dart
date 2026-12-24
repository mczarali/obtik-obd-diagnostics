import 'dart:convert';

/// Adaptör donanım yeterlilik sınıfı (yalnızca ATI metnine değil gerçek komut setine göre).
enum AdapterHardwareClass {
  stnGenuine('STN / OBDLink Profesyonel'),
  pic18FullCommandSet('Gerçek PIC18F25K80 / Tam v1.4b–v2.2 Uyumlu'),
  restrictedClone('Kısıtlı / Sahte ELM327 Klonu'),
  unstableOrIncompatible('Kararsız veya Uyumsuz Adaptör');

  const AdapterHardwareClass(this.badgeTurkish);
  final String badgeTurkish;
}

/// Tek bir salt-okunur AT/ST yetenek yoklama komutu tanımı.
class AdapterProbeCommand {
  const AdapterProbeCommand({
    required this.command,
    required this.versionGroup,
    required this.descriptionTurkish,
    this.isCriticalGate = false,
    this.isV14Gate = false,
    this.isV14bGate = false,
    this.isStnProbe = false,
  });

  final String command;
  final String versionGroup;
  final String descriptionTurkish;
  final bool isCriticalGate;
  final bool isV14Gate;
  final bool isV14bGate;
  final bool isStnProbe;
}

/// Tek bir komutun gerçek adaptör üzerindeki test sonucu.
class AdapterProbeResult {
  const AdapterProbeResult({
    required this.probe,
    required this.passed,
    required this.rawResponse,
    required this.latencyMs,
    this.timedOut = false,
  });

  final AdapterProbeCommand probe;
  final bool passed;
  final String rawResponse;
  final int latencyMs;
  final bool timedOut;

  Map<String, Object?> toJson() => {
        'command': probe.command,
        'versionGroup': probe.versionGroup,
        'criticalGate': probe.isCriticalGate,
        'passed': passed,
        'rawResponse': rawResponse,
        'latencyMs': latencyMs,
        'timedOut': timedOut,
      };
}

/// Adaptör sınıfına göre taşıma katmanını otomatik optimize eden parametreler.
class AdapterTransportTuning {
  const AdapterTransportTuning({
    required this.interCommandDelayMs,
    required this.bufferSizeBytes,
    required this.supportsManualAtfc,
    required this.supportsStpx,
    required this.psaSubModulesReady,
    required this.discoveryAtstHex,
    required this.detailAtstHex,
  });

  final int interCommandDelayMs;
  final int bufferSizeBytes;
  final bool supportsManualAtfc;
  final bool supportsStpx;
  final bool psaSubModulesReady;
  final String discoveryAtstHex;
  final String detailAtstHex;

  static AdapterTransportTuning forClass(AdapterHardwareClass hwClass) {
    switch (hwClass) {
      case AdapterHardwareClass.stnGenuine:
        return const AdapterTransportTuning(
          interCommandDelayMs: 0,
          bufferSizeBytes: 4096,
          supportsManualAtfc: true,
          supportsStpx: true,
          psaSubModulesReady: true,
          discoveryAtstHex: '32',
          detailAtstHex: '7D',
        );
      case AdapterHardwareClass.pic18FullCommandSet:
        return const AdapterTransportTuning(
          interCommandDelayMs: 10,
          bufferSizeBytes: 512,
          supportsManualAtfc: true,
          supportsStpx: false,
          psaSubModulesReady: true,
          discoveryAtstHex: '38',
          detailAtstHex: '7D',
        );
      case AdapterHardwareClass.restrictedClone:
        return const AdapterTransportTuning(
          interCommandDelayMs: 75,
          bufferSizeBytes: 128,
          supportsManualAtfc: false,
          supportsStpx: false,
          psaSubModulesReady: false,
          discoveryAtstHex: '4B',
          detailAtstHex: '64',
        );
      case AdapterHardwareClass.unstableOrIncompatible:
        return const AdapterTransportTuning(
          interCommandDelayMs: 100,
          bufferSizeBytes: 64,
          supportsManualAtfc: false,
          supportsStpx: false,
          psaSubModulesReady: false,
          discoveryAtstHex: '4B',
          detailAtstHex: '64',
        );
    }
  }
}

/// Tam adaptör sağlık ve yetkinlik raporu (MAC/SSID bazlı önbelleklenebilir).
class AdapterCapabilityProfile {
  const AdapterCapabilityProfile({
    required this.adapterKey,
    required this.atiBanner,
    this.stnBanner,
    required this.hardwareClass,
    required this.tuning,
    required this.results,
    required this.passedCount,
    required this.totalCount,
    required this.averageLatencyMs,
    required this.v14CriticalGatesPassed,
    required this.v14bCriticalGatesPassed,
    required this.nonCriticalFailureCount,
    required this.summaryTurkish,
    required this.explanationTurkish,
    required this.testedAt,
    this.loadedFromCache = false,
  });

  final String adapterKey;
  final String atiBanner;
  final String? stnBanner;
  final AdapterHardwareClass hardwareClass;
  final AdapterTransportTuning tuning;
  final List<AdapterProbeResult> results;
  final int passedCount;
  final int totalCount;
  final int averageLatencyMs;
  final bool v14CriticalGatesPassed;
  final bool v14bCriticalGatesPassed;
  final int nonCriticalFailureCount;
  final String summaryTurkish;
  final String explanationTurkish;
  final DateTime testedAt;
  final bool loadedFromCache;

  String get scoreLabel => '$passedCount/$totalCount';

  Map<String, List<AdapterProbeResult>> get resultsByVersionGroup {
    final grouped = <String, List<AdapterProbeResult>>{};
    for (final r in results) {
      grouped.putIfAbsent(r.probe.versionGroup, () => <AdapterProbeResult>[]).add(r);
    }
    return grouped;
  }

  /// Record & Replay uyumlu JSONL dışa aktarma formatı.
  String toJsonl() {
    final buf = StringBuffer();
    final baseMs = testedAt.millisecondsSinceEpoch;
    for (var i = 0; i < results.length; i++) {
      final r = results[i];
      buf.writeln(jsonEncode({
        'ts_ms': baseMs + (i * 5),
        'dir': 'PROBE',
        'adapterKey': adapterKey,
        'versionGroup': r.probe.versionGroup,
        'cmd': r.probe.command,
        'criticalGate': r.probe.isCriticalGate,
        'passed': r.passed,
        'raw': r.rawResponse,
        'latencyMs': r.latencyMs,
      }));
    }
    return buf.toString();
  }

  Map<String, Object?> toCacheJson() => {
        'adapterKey': adapterKey,
        'atiBanner': atiBanner,
        'stnBanner': stnBanner,
        'hardwareClass': hardwareClass.name,
        'passedCount': passedCount,
        'totalCount': totalCount,
        'averageLatencyMs': averageLatencyMs,
        'v14CriticalGatesPassed': v14CriticalGatesPassed,
        'v14bCriticalGatesPassed': v14bCriticalGatesPassed,
        'nonCriticalFailureCount': nonCriticalFailureCount,
        'summaryTurkish': summaryTurkish,
        'explanationTurkish': explanationTurkish,
        'testedAt': testedAt.toIso8601String(),
      };

  static AdapterCapabilityProfile? fromCacheJson(Map<String, Object?> map) {
    final clsName = map['hardwareClass'] as String?;
    if (clsName == null) return null;
    final hwClass = AdapterHardwareClass.values.firstWhere(
      (c) => c.name == clsName,
      orElse: () => AdapterHardwareClass.restrictedClone,
    );
    return AdapterCapabilityProfile(
      adapterKey: map['adapterKey'] as String? ?? 'unknown',
      atiBanner: map['atiBanner'] as String? ?? 'ELM327',
      stnBanner: map['stnBanner'] as String?,
      hardwareClass: hwClass,
      tuning: AdapterTransportTuning.forClass(hwClass),
      results: const [],
      passedCount: (map['passedCount'] as num?)?.toInt() ?? 0,
      totalCount: (map['totalCount'] as num?)?.toInt() ?? 0,
      averageLatencyMs: (map['averageLatencyMs'] as num?)?.toInt() ?? 0,
      v14CriticalGatesPassed: map['v14CriticalGatesPassed'] as bool? ?? false,
      v14bCriticalGatesPassed: map['v14bCriticalGatesPassed'] as bool? ?? false,
      nonCriticalFailureCount:
          (map['nonCriticalFailureCount'] as num?)?.toInt() ?? 0,
      summaryTurkish: map['summaryTurkish'] as String? ?? hwClass.badgeTurkish,
      explanationTurkish: map['explanationTurkish'] as String? ?? '',
      testedAt: DateTime.tryParse(map['testedAt'] as String? ?? '') ??
          DateTime.now(),
      loadedFromCache: true,
    );
  }

  /// Birim testleri ve hızlı sentetik profil oluşturma yardımcısı.
  factory AdapterCapabilityProfile.syntheticForClass(
    AdapterHardwareClass hwClass, {
    String adapterKey = 'synthetic',
  }) {
    final tuning = AdapterTransportTuning.forClass(hwClass);
    final v14Ok = hwClass == AdapterHardwareClass.stnGenuine ||
        hwClass == AdapterHardwareClass.pic18FullCommandSet;
    return AdapterCapabilityProfile(
      adapterKey: adapterKey,
      atiBanner: hwClass == AdapterHardwareClass.restrictedClone
          ? 'ELM327 v2.1'
          : 'ELM327 v1.5',
      stnBanner: hwClass == AdapterHardwareClass.stnGenuine
          ? 'STN2120 v5.6.5'
          : null,
      hardwareClass: hwClass,
      tuning: tuning,
      results: const [],
      passedCount: v14Ok ? 103 : 62,
      totalCount: 114,
      averageLatencyMs: hwClass == AdapterHardwareClass.stnGenuine ? 12 : 28,
      v14CriticalGatesPassed: v14Ok,
      v14bCriticalGatesPassed: v14Ok,
      nonCriticalFailureCount: hwClass == AdapterHardwareClass.pic18FullCommandSet ? 11 : 0,
      summaryTurkish: hwClass.badgeTurkish,
      explanationTurkish: v14Ok
          ? 'PSA (Citroën/Peugeot) Motor, Şanzıman, DPF ve ABS alt modülleri dahil tüm servis teşhis protokolleri için donanımınız yeterlidir.'
          : 'Adaptör ELM327 v1.4 manuel akış kontrolünü desteklemiyor; yalnızca temel OBD-II motor okuma için uygundur.',
      testedAt: DateTime.now(),
    );
  }
}
