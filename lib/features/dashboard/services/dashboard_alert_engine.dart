import 'package:flutter/services.dart';

import '../models/dashboard_models.dart';

/// Kademeli gösterge renk ve sesli ikaz eşik değerlendiricisi.
///
/// Kural (Bölüm 6.8):
/// - Kullanıcı tanımlı `Max` (ör. 110 °C) için:
///   - `Max - 3` (107 °C) -> **Turuncu**
///   - `Max - 1` (109 °C) -> **Kırmızı**
///   - `>= Max` (110 °C)  -> **Kırmızı + Sesli İkaz** (yalnızca `Sesli İkaz` işaretliyse)
/// - Sıcaklık dışı küçük ölçekli birimlerde (`bar`, `V`, `G`, `L/saat`, `λ`) ofsetler
///   ölçeğe orantılı hesaplanır (`span * 0.08` Turuncu, `span * 0.03` Kırmızı).
class DashboardAlertEngine {
  const DashboardAlertEngine();

  /// Bir gösterge ve ölçek için kademeli turuncu/kırmızı yaklaşım ofsetlerini hesaplar.
  ({double orangeOffset, double redOffset}) resolveOffsets(GaugeConfig config) {
    final unit = config.unit.trim();
    final span = (config.scaleMax - config.scaleMin).abs();
    if (unit == '°C' || unit == '%' || span >= 30.0) {
      return (orangeOffset: 3.0, redOffset: 1.0);
    }
    final safeSpan = span > 0 ? span : 10.0;
    return (
      orangeOffset: double.parse((safeSpan * 0.08).toStringAsFixed(3)),
      redOffset: double.parse((safeSpan * 0.03).toStringAsFixed(3)),
    );
  }

  /// Anlık sensör değerini kullanıcının tanımladığı Min/Max ve Sesli İkaz kurallarıyla değerlendirir.
  ({GaugeAlertLevel level, bool shouldPlayAudio, String hintTurkish}) evaluate({
    required GaugeConfig config,
    required double? value,
  }) {
    if (value == null || !config.supportsThresholds) {
      return (
        level: GaugeAlertLevel.normal,
        shouldPlayAudio: false,
        hintTurkish: '',
      );
    }

    final offsets = resolveOffsets(config);
    final maxLimit = config.userMaxThreshold;
    final minLimit = config.userMinThreshold;

    // Üst sınır kontrolü (öncelikli)
    if (maxLimit != null) {
      if (value >= maxLimit) {
        return (
          level: GaugeAlertLevel.criticalMax,
          shouldPlayAudio: config.audioAlertEnabled,
          hintTurkish:
              'Üst sınır (${maxLimit.toStringAsFixed(config.decimals)} ${config.unit}) aşıldı!',
        );
      }
      if (value >= maxLimit - offsets.redOffset) {
        return (
          level: GaugeAlertLevel.red,
          shouldPlayAudio: false,
          hintTurkish: 'Üst sınıra kritik yakınlıkta.',
        );
      }
      if (value >= maxLimit - offsets.orangeOffset) {
        return (
          level: GaugeAlertLevel.orange,
          shouldPlayAudio: false,
          hintTurkish: 'Üst sınıra yaklaşıyor.',
        );
      }
    }

    // Alt sınır kontrolü
    if (minLimit != null) {
      if (value <= minLimit) {
        return (
          level: GaugeAlertLevel.criticalMax,
          shouldPlayAudio: config.audioAlertEnabled,
          hintTurkish:
              'Alt sınır (${minLimit.toStringAsFixed(config.decimals)} ${config.unit}) altına düştü!',
        );
      }
      if (value <= minLimit + offsets.redOffset) {
        return (
          level: GaugeAlertLevel.red,
          shouldPlayAudio: false,
          hintTurkish: 'Alt sınıra kritik yakınlıkta.',
        );
      }
      if (value <= minLimit + offsets.orangeOffset) {
        return (
          level: GaugeAlertLevel.orange,
          shouldPlayAudio: false,
          hintTurkish: 'Alt sınıra yaklaşıyor.',
        );
      }
    }

    return (
      level: GaugeAlertLevel.normal,
      shouldPlayAudio: false,
      hintTurkish: '',
    );
  }
}

/// Platform sesli ikaz ve titreşim yöneticisi (spam korumalı cooldown).
class DashboardAudioAlertDispatcher {
  DashboardAudioAlertDispatcher({
    this.cooldown = const Duration(seconds: 4),
    this.onPlayAlert,
  });

  final Duration cooldown;
  final Future<void> Function(String gaugeId, String titleTurkish)? onPlayAlert;

  final Map<String, DateTime> _lastTriggeredAt = <String, DateTime>{};
  int _triggeredCount = 0;

  int get triggeredCount => _triggeredCount;

  Future<bool> triggerIfAllowed({
    required GaugeConfig config,
    DateTime? nowOverride,
  }) async {
    if (!config.audioAlertEnabled) return false;
    final now = nowOverride ?? DateTime.now();
    final last = _lastTriggeredAt[config.id];
    if (last != null && now.difference(last) < cooldown) {
      return false;
    }
    _lastTriggeredAt[config.id] = now;
    _triggeredCount++;

    if (onPlayAlert != null) {
      await onPlayAlert!(config.id, config.titleTurkish);
      return true;
    }
    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.heavyImpact();
    } catch (_) {
      // Başsız test ortamlarında platform ses kanalı sessizce geçilir.
    }
    return true;
  }

  void reset() {
    _lastTriggeredAt.clear();
    _triggeredCount = 0;
  }
}
