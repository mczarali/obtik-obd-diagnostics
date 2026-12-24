import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/obtik_controller.dart';
import '../../fuel/widgets/tl_fuel_cost_card.dart';
import '../models/dashboard_models.dart';

/// Tek bir gösterge kartı (Radyal, Çift Sıcaklık, G-Kuvveti, Eko Çubuğu veya Kalıcı TL Maliyeti).
/// Uzun basma -> X ile kaldırma; dokunma -> Min/Max/Sesli İkaz ayar penceresi.
class GaugeTileWidget extends StatelessWidget {
  const GaugeTileWidget({
    super.key,
    required this.reading,
    required this.controller,
    required this.isOffline,
    required this.showRemoveBadge,
    required this.onTapConfigure,
    required this.onLongPressToggleRemove,
    required this.onRemovePressed,
  });

  final EvaluatedGaugeReading reading;
  final ObtikController controller;
  final bool isOffline;
  final bool showRemoveBadge;
  final VoidCallback onTapConfigure;
  final VoidCallback onLongPressToggleRemove;
  final VoidCallback onRemovePressed;

  static const Color _alertOrange = Color(0xFFF97316);
  static const Color _alertRed = Color(0xFFEF4444);

  Color _accentForLevel(GaugeAlertLevel level) {
    if (isOffline) return ObtikTheme.textMuted;
    return switch (level) {
      GaugeAlertLevel.normal => ObtikTheme.electricCyan,
      GaugeAlertLevel.orange => _alertOrange,
      GaugeAlertLevel.red => _alertRed,
      GaugeAlertLevel.criticalMax => _alertRed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final cfg = reading.config;
    final level = isOffline ? GaugeAlertLevel.normal : reading.alertLevel;
    final accent = _accentForLevel(level);
    final isAlert = level != GaugeAlertLevel.normal;

    Widget content;
    if (cfg.visualKind == GaugeVisualKind.tlFuelCost) {
      content = TlFuelCostCard(controller: controller);
    } else if (cfg.visualKind == GaugeVisualKind.ecoBar) {
      content = _buildEcoBarCard(cfg);
    } else if (cfg.visualKind == GaugeVisualKind.dualTemp) {
      content = _buildDualTempCard(cfg, accent, level);
    } else if (cfg.visualKind == GaugeVisualKind.gForce) {
      content = _buildGForceCard(cfg, accent, level);
    } else {
      content = _buildRadialCard(cfg, accent, level);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          key: Key('gauge_tile_${cfg.id}'),
          onLongPress: isOffline ? null : onLongPressToggleRemove,
          onTap: isOffline
              ? null
              : () {
                  if (showRemoveBadge) {
                    onLongPressToggleRemove();
                  } else if (cfg.supportsThresholds) {
                    onTapConfigure();
                  }
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            decoration: cfg.visualKind == GaugeVisualKind.tlFuelCost
                ? null
                : BoxDecoration(
                    color: level == GaugeAlertLevel.criticalMax
                        ? _alertRed.withValues(alpha: 0.14)
                        : (level == GaugeAlertLevel.orange
                            ? _alertOrange.withValues(alpha: 0.10)
                            : ObtikTheme.surfaceCard),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isAlert ? accent : const Color(0xFF23324D),
                      width: isAlert ? 1.8 : 1.0,
                    ),
                  ),
            child: content,
          ),
        ),
        if (showRemoveBadge && !isOffline)
          Positioned(
            top: -8,
            right: -6,
            child: Material(
              color: ObtikTheme.criticalFill,
              shape: const CircleBorder(),
              elevation: 4,
              child: InkWell(
                key: Key('remove_gauge_${cfg.id}'),
                customBorder: const CircleBorder(),
                onTap: onRemovePressed,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRadialCard(
    GaugeConfig cfg,
    Color accent,
    GaugeAlertLevel level,
  ) {
    final val = isOffline ? null : reading.primaryValue;
    final valText = val == null ? '--' : val.toStringAsFixed(cfg.decimals);
    final span = (cfg.scaleMax - cfg.scaleMin).abs();
    final progress = (val == null || span <= 0)
        ? 0.0
        : ((val - cfg.scaleMin) / span).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  cfg.titleTurkish,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: ObtikTheme.textPrimary,
                  ),
                ),
              ),
              if (cfg.audioAlertEnabled)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.volume_up_rounded,
                    size: 14,
                    color: level == GaugeAlertLevel.criticalMax
                        ? _alertRed
                        : ObtikTheme.electricCyan,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 82,
            child: CustomPaint(
              painter: _RadialArcPainter(
                progress: progress,
                accentColor: accent,
                trackColor: ObtikTheme.surfaceElevated,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        valText,
                        key: Key('gauge_value_${cfg.id}'),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: level == GaugeAlertLevel.normal
                              ? ObtikTheme.textPrimary
                              : accent,
                        ),
                      ),
                      if (cfg.unit.isNotEmpty)
                        Text(
                          cfg.unit,
                          style: const TextStyle(
                            fontSize: 11,
                            color: ObtikTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          _buildFooterLine(cfg, accent, level),
        ],
      ),
    );
  }

  Widget _buildDualTempCard(
    GaugeConfig cfg,
    Color accent,
    GaugeAlertLevel level,
  ) {
    final intake = isOffline ? null : reading.primaryValue;
    final ambient = isOffline ? null : reading.secondaryValue;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.thermostat_rounded,
                size: 16,
                color: ObtikTheme.electricCyan,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  cfg.titleTurkish,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (cfg.audioAlertEnabled)
                Icon(
                  Icons.volume_up_rounded,
                  size: 14,
                  color: level == GaugeAlertLevel.criticalMax
                      ? _alertRed
                      : ObtikTheme.electricCyan,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cfg.secondaryLabelTurkish ?? 'Ortam Havası',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ambient == null
                            ? '-- °C'
                            : '${ambient.toStringAsFixed(0)} °C',
                        key: Key('gauge_dual_ambient_${cfg.id}'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: ObtikTheme.emeraldMint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cfg.primaryLabelTurkish ?? 'Emme Havası',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        intake == null
                            ? '-- °C'
                            : '${intake.toStringAsFixed(0)} °C',
                        key: Key('gauge_dual_intake_${cfg.id}'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: level == GaugeAlertLevel.normal
                              ? ObtikTheme.electricCyan
                              : accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildFooterLine(cfg, accent, level),
        ],
      ),
    );
  }

  Widget _buildGForceCard(
    GaugeConfig cfg,
    Color accent,
    GaugeAlertLevel level,
  ) {
    final g = isOffline ? null : reading.primaryValue;
    final clamped = (g ?? 0.0).clamp(-1.0, 1.0);
    final alignX = clamped; // -1.0 sol (fren), +1.0 sağ (ivme)

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.explore_outlined,
                size: 16,
                color: ObtikTheme.electricCyan,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  cfg.titleTurkish,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                g == null ? '-- G' : '${g >= 0 ? "+" : ""}${g.toStringAsFixed(2)} G',
                key: Key('gauge_value_${cfg.id}'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: level == GaugeAlertLevel.normal
                      ? ObtikTheme.electricCyan
                      : accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 22,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Container(
                  width: 2,
                  height: 14,
                  color: ObtikTheme.textMuted.withValues(alpha: 0.6),
                ),
                AnimatedAlign(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment(alignX, 0),
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Fren (-1 G)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: ObtikTheme.textMuted),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Sabit',
                  style: TextStyle(fontSize: 10, color: ObtikTheme.textMuted),
                ),
              ),
              Flexible(
                child: Text(
                  'İvme (+1 G)',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: ObtikTheme.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _buildFooterLine(cfg, accent, level),
        ],
      ),
    );
  }

  Widget _buildEcoBarCard(GaugeConfig cfg) {
    final pos = isOffline ? 0.2 : reading.ecoNeedlePosition.clamp(0.0, 1.0);
    final alignX = (pos * 2.0) - 1.0; // -1.0 (Yeşil sol) -> +1.0 (Kırmızı sağ)
    final statusLabel = isOffline
        ? 'OBD Bekleniyor'
        : (pos <= 0.35
            ? 'Çok Ekonomik'
            : (pos <= 0.65 ? 'Dengeli Sürüş' : 'Yüksek Tüketim'));
    final statusColor = isOffline
        ? ObtikTheme.textMuted
        : (pos <= 0.35
            ? ObtikTheme.emeraldMint
            : (pos <= 0.65 ? ObtikTheme.warningAmber : _alertRed));

    return Padding(
      key: const Key('eco_driving_bar'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.eco_rounded,
                size: 18,
                color: ObtikTheme.emeraldMint,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Canlı Eko-Sürüş Çubuğu',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF10B981), // Sol: Yeşil (Ekonomik)
                        Color(0xFFF59E0B), // Orta: Sarı
                        Color(0xFFEF4444), // Sağ: Kırmızı (Agresif)
                      ],
                    ),
                  ),
                ),
                AnimatedAlign(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment(alignX, 0),
                  child: Container(
                    width: 18,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: ObtikTheme.obsidianBg,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Ekonomik (Yeşil)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: ObtikTheme.emeraldMint,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Agresif (Kırmızı)',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: _alertRed,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooterLine(
    GaugeConfig cfg,
    Color accent,
    GaugeAlertLevel level,
  ) {
    if (level != GaugeAlertLevel.normal) {
      final badgeKey = switch (level) {
        GaugeAlertLevel.orange => Key('gauge_alert_orange_${cfg.id}'),
        GaugeAlertLevel.red => Key('gauge_alert_red_${cfg.id}'),
        GaugeAlertLevel.criticalMax => Key('gauge_alert_critical_${cfg.id}'),
        GaugeAlertLevel.normal => null,
      };
      return Container(
        key: badgeKey,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          level.labelTurkish,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: accent,
          ),
        ),
      );
    }

    final maxStr = cfg.userMaxThreshold != null
        ? 'Maks: ${cfg.userMaxThreshold!.toStringAsFixed(cfg.decimals)}'
        : 'Dokunarak ayarla';
    return Text(
      maxStr,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 10.5,
        color: ObtikTheme.textMuted,
      ),
    );
  }
}

class _RadialArcPainter extends CustomPainter {
  const _RadialArcPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  final double progress;
  final Color accentColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.72);
    final radius = math.min(size.width * 0.42, size.height * 0.68);
    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = math.pi * 0.85;
    const sweepTotal = math.pi * 1.30;

    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, startAngle, sweepTotal, false, trackPaint);
    if (progress > 0.005) {
      canvas.drawArc(
        rect,
        startAngle,
        sweepTotal * progress.clamp(0.0, 1.0),
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadialArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accentColor != accentColor;
  }
}
