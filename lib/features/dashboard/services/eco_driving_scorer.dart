import '../models/dashboard_models.dart';

/// Tek bir canlı sürüş örneği (Eko çubuğu ve 1–10 puanlama için).
class EcoDriveSample {
  const EcoDriveSample({
    required this.timestamp,
    required this.throttlePct,
    required this.rpm,
    required this.speedKmh,
    required this.loadPct,
    required this.gForce,
    required this.instantLitersPer100Km,
  });

  final DateTime timestamp;
  final double throttlePct;
  final double rpm;
  final double speedKmh;
  final double loadPct;
  final double gForce;
  final double? instantLitersPer100Km;
}

/// Normal Mod canlı Eko-Sürüş Çubuğu ve 1–10 Sürüş Ekonomisi Puanlayıcısı (%100 yerel).
class EcoDrivingScorer {
  EcoDrivingScorer({this.maxSamples = 600});

  final int maxSamples;
  final List<EcoDriveSample> _samples = <EcoDriveSample>[];
  double? _lastSpeedKmh;
  DateTime? _lastSampleAt;
  double _lastGForce = 0.0;
  double _smoothedEcoNeedle = 0.22;

  List<EcoDriveSample> get samples => List.unmodifiable(_samples);
  double get latestGForce => _lastGForce;

  /// 0.0 (en sol — Yeşil / Ekonomik) ile 1.0 (en sağ — Kırmızı / Agresif) arası yumuşatılmış konum.
  double get ecoNeedlePosition => _smoothedEcoNeedle;

  void reset() {
    _samples.clear();
    _lastSpeedKmh = null;
    _lastSampleAt = null;
    _lastGForce = 0.0;
    _smoothedEcoNeedle = 0.22;
  }

  /// Canlı telemetri turundan ivme (G-kuvveti) ve Eko-Sürüş ibresi konumunu günceller.
  ({double gForce, double ecoNeedle}) recordTelemetry({
    required double? throttlePct,
    required double? rpm,
    required double? speedKmh,
    required double? loadPct,
    required double? instantLitersPer100Km,
    required bool isDiesel,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final speed = speedKmh ?? 0.0;
    final thr = (throttlePct ?? 14.0).clamp(0.0, 100.0);
    final curRpm = (rpm ?? 800.0).clamp(0.0, 8000.0);
    final load = (loadPct ?? 22.0).clamp(0.0, 100.0);

    // G-Kuvveti hesabı: Hız türevi (Δv / Δt / 9.81) + durgun/sabit hızda hafif gaz yük ivme kestirimi
    double gForce = 0.0;
    if (_lastSpeedKmh != null && _lastSampleAt != null) {
      final dtSec = now.difference(_lastSampleAt!).inMilliseconds / 1000.0;
      if (dtSec >= 0.15 && dtSec <= 10.0) {
        final dvMs = (speed - _lastSpeedKmh!) / 3.6;
        gForce = (dvMs / dtSec) / 9.80665;
      }
    }
    // Sabit/simülasyon sürüşünde yüksek gaz ve yük ivme göstergesine hafif yansıtılır.
    if (gForce.abs() < 0.02 && speed > 5.0 && thr > 30.0) {
      gForce = ((thr - 25.0) / 100.0) * 0.42;
    }
    gForce = gForce.clamp(-1.20, 1.20);
    _lastSpeedKmh = speed;
    _lastSampleAt = now;
    _lastGForce = gForce;

    final rawNeedle = computeInstantAggression(
      throttlePct: thr,
      rpm: curRpm,
      loadPct: load,
      absGForce: gForce.abs(),
      isDiesel: isDiesel,
    );
    // Yumuşak geçiş (EMA)
    _smoothedEcoNeedle =
        (_smoothedEcoNeedle * 0.55 + rawNeedle * 0.45).clamp(0.0, 1.0);

    _samples.add(
      EcoDriveSample(
        timestamp: now,
        throttlePct: thr,
        rpm: curRpm,
        speedKmh: speed,
        loadPct: load,
        gForce: gForce,
        instantLitersPer100Km: instantLitersPer100Km,
      ),
    );
    if (_samples.length > maxSamples) {
      _samples.removeAt(0);
    }

    return (gForce: _lastGForce, ecoNeedle: _smoothedEcoNeedle);
  }

  /// Anlık sürüş agresifliğini 0.0 (ekonomik yeşil) – 1.0 (agresif kırmızı) arasında hesaplar.
  static double computeInstantAggression({
    required double throttlePct,
    required double rpm,
    required double loadPct,
    required double absGForce,
    required bool isDiesel,
  }) {
    final rpmLimit = isDiesel ? 3200.0 : 4200.0;
    final rpmIdle = isDiesel ? 750.0 : 850.0;
    final rpmFactor = ((rpm - rpmIdle) / (rpmLimit - rpmIdle)).clamp(0.0, 1.0);
    final throttleFactor = ((throttlePct - 10.0) / 70.0).clamp(0.0, 1.0);
    final loadFactor = ((loadPct - 18.0) / 72.0).clamp(0.0, 1.0);
    final gFactor = (absGForce / 0.55).clamp(0.0, 1.0);

    return (throttleFactor * 0.40 +
            rpmFactor * 0.28 +
            loadFactor * 0.17 +
            gFactor * 0.15)
        .clamp(0.0, 1.0);
  }

  /// Toplanan sürüş örneklerine göre 1–10 arası Sürüş Ekonomisi Puanını ve
  /// her kademeye özel Türkçe değerlendirme mesajını üretir.
  EcoScoreEvaluation evaluateDrive({required bool isDiesel}) {
    if (_samples.isEmpty) {
      final score = _scoreFromAggression(_smoothedEcoNeedle);
      return EcoScoreEvaluation(
        score: score,
        badgeTitleTurkish: badgeTitleFor(score),
        messageTurkish: messageForScore(score),
        sampleCount: 0,
        avgThrottlePct: 16.0,
        avgRpm: isDiesel ? 1400.0 : 1700.0,
        hardAccelEvents: 0,
        smoothDrivingPct: 80.0,
      );
    }

    double sumThr = 0;
    double sumRpm = 0;
    double sumAggression = 0;
    int hardAccel = 0;
    int smoothCount = 0;

    for (final s in _samples) {
      sumThr += s.throttlePct;
      sumRpm += s.rpm;
      final aggr = computeInstantAggression(
        throttlePct: s.throttlePct,
        rpm: s.rpm,
        loadPct: s.loadPct,
        absGForce: s.gForce.abs(),
        isDiesel: isDiesel,
      );
      sumAggression += aggr;
      if (s.gForce.abs() >= 0.35 || s.throttlePct >= 72.0) {
        hardAccel++;
      }
      if (aggr <= 0.45) {
        smoothCount++;
      }
    }

    final n = _samples.length;
    final avgAggr = sumAggression / n;
    final hardPenalty = (hardAccel / n) * 0.25;
    final score = _scoreFromAggression((avgAggr + hardPenalty).clamp(0.0, 1.0));

    return EcoScoreEvaluation(
      score: score,
      badgeTitleTurkish: badgeTitleFor(score),
      messageTurkish: messageForScore(score),
      sampleCount: n,
      avgThrottlePct: sumThr / n,
      avgRpm: sumRpm / n,
      hardAccelEvents: hardAccel,
      smoothDrivingPct: (smoothCount / n) * 100.0,
    );
  }

  static int _scoreFromAggression(double aggression) {
    final raw = (10.5 - aggression * 9.5).round();
    return raw.clamp(1, 10);
  }

  /// 1/10'dan 10/10'a her puan kademesi için kısa başlık.
  static String badgeTitleFor(int score) {
    return switch (score.clamp(1, 10)) {
      10 => 'Eko Ustası',
      9 => 'Üstün Tasarruf',
      8 => 'Dengeli ve Ekonomik',
      7 => 'Başarılı Ekonomi',
      6 => 'Orta Üstü Verimlilik',
      5 => 'Dengelenebilir Sürüş',
      4 => 'Yüksek Tüketim Eğilimi',
      3 => 'Agresif Gaz Kullanımı',
      2 => 'Aşırı Tüketim Uyarısı',
      _ => 'En Yüksek Tüketim',
    };
  }

  /// 1/10'dan 10/10'a kadar HER BİR puan kademesi için özel Türkçe değerlendirme mesajı.
  static String messageForScore(int score) {
    return switch (score.clamp(1, 10)) {
      1 =>
        '10 üzerinden 1 puan aldınız. Ani tam gaz kalkışlar ve çok yüksek devirler yakıt tüketimini ciddi ölçüde artırıyor; gaz pedalına çok daha yumuşak basarak hemen tasarruf sağlayabilirsiniz.',
      2 =>
        '10 üzerinden 2 puan aldınız, yakıt tasarrufu için gaz pedalını daha hassas kullanmanızı öneririm.',
      3 =>
        '10 üzerinden 3 puan aldınız. Sert hızlanmalar ve geç vites geçişleri tüketimi yükseltiyor; önünüzdeki trafiği erken okuyup gazı sabit tutmaya çalışın.',
      4 =>
        '10 üzerinden 4 puan aldınız. Zaman zaman yüksek devir ve ani ivmelenmeler görülüyor; hızlanmaları daha kademeli yaparak tüketimi belirgin biçimde düşürebilirsiniz.',
      5 =>
        '10 üzerinden 5 puan aldınız. Ortalama bir sürüş verimliliği yakaladınız; yokuş ve kalkışlarda gaz pedalını biraz daha sakin kullanmak puanınızı hızla yükseltecektir.',
      6 =>
        '10 üzerinden 6 puan aldınız. Genel olarak kontrollü bir sürüş gerçekleştirdiniz; sabit hız koruması ve motor freni kullanımıyla daha fazla yakıt tasarrufu elde edebilirsiniz.',
      7 =>
        '10 üzerinden 7 puan aldınız, güzel bir performans! Gaz tepkileriniz çoğunlukla dengeli; birkaç ani hızlanmayı yumuşatarak üst seviye ekonomiye ulaşabilirsiniz.',
      8 =>
        '10 üzerinden 8 puan aldınız, tebrikler! Dengeli ve ekonomik bir sürüş gerçekleştirdiniz.',
      9 =>
        '10 üzerinden 9 puan aldınız, harika! Gaz pedalı hakimiyetiniz, devir yönetiminiz ve akıcı hızlanmanız sayesinde yakıtı son derece verimli kullandınız.',
      _ =>
        '10 üzerinden 10 puan aldınız, kusursuz bir eko sürüş! Motoru zorlamadan, akıcı ve en yüksek yakıt tasarrufuyla örnek bir sürüş gerçekleştirdiniz.',
    };
  }
}
