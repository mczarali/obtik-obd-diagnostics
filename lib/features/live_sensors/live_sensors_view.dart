import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../obd/simulator/virtual_elm327_simulator.dart';
import '../fuel/widgets/tl_fuel_cost_card.dart';
import '../home/passive_obd_menu_page.dart';
import 'models/live_sensor_models.dart';

/// Faz 5: Araca ve LPG durumuna özel ideal değer aralığı kıyaslamalı,
/// sarı ünlem (⚠️) sapma uyarılı ve canlı TL maliyet beslemeli sensör ekranı.
class LiveSensorsView extends StatefulWidget {
  const LiveSensorsView({
    super.key,
    required this.controller,
    this.isOfflinePassive = false,
    this.onOfflineObdAreaTap,
  });

  final ObtikController controller;
  final bool isOfflinePassive;
  final VoidCallback? onOfflineObdAreaTap;

  @override
  State<LiveSensorsView> createState() => _LiveSensorsViewState();
}

class _LiveSensorsViewState extends State<LiveSensorsView> {
  String _searchQuery = '';
  bool _onlyWarnings = false;
  SensorCategory? _selectedCategory;
  final Set<String> _expandedPids = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.controller.isConnected &&
          widget.controller.autoStartLivePolling) {
        widget.controller.startLivePolling();
      }
    });
  }

  @override
  void didUpdateWidget(covariant LiveSensorsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isOfflinePassive &&
        widget.controller.isConnected &&
        widget.controller.autoStartLivePolling &&
        !widget.controller.isLivePolling) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.controller.isConnected) {
          widget.controller.startLivePolling();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.controller.stopLivePolling(clearSnapshot: false, notify: false);
    super.dispose();
  }

  List<EvaluatedSensorItem> _filterItems(List<EvaluatedSensorItem> items) {
    final q = _searchQuery.trim().toLowerCase();
    return items.where((item) {
      if (_onlyWarnings && !item.isOutOfRange) return false;
      if (_selectedCategory != null &&
          item.range.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay =
          '${item.definition.nameTurkish} ${item.definition.commandHex} ${item.definition.unit}'
              .toLowerCase();
      return hay.contains(q);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final snap = ctrl.liveTelemetrySnapshot;
        final isOffline = widget.isOfflinePassive || !ctrl.isConnected;
        final filtered = _filterItems(snap.items);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GestureDetector(
              key: widget.isOfflinePassive
                  ? const Key('passive_menu_tap_area')
                  : null,
              behavior: HitTestBehavior.opaque,
              onTap: widget.isOfflinePassive ? widget.onOfflineObdAreaTap : null,
              child: IgnorePointer(
                ignoring: isOffline,
                child: Opacity(
                  opacity: isOffline ? 0.42 : 1.0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildLiveSummaryCard(ctrl, snap, isOffline),
                      const SizedBox(height: 10),
                      TlFuelCostCard(controller: ctrl),
                    ],
                  ),
                ),
              ),
            ),
            if (!isOffline && (ctrl.isScanningDtcs || ctrl.isRunningAdapterTest)) ...[
              const SizedBox(height: 10),
              Card(
                key: const Key('live_poll_paused_banner'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: ObtikTheme.electricCyan.withValues(alpha: 0.6),
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Arka plandaki teşhis/tarama işlemi tamamlanıyor; biter bitmez canlı veri akışı devam edecek.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (!isOffline && snap.lastPollStatusMessageTurkish != null) ...[
              const SizedBox(height: 10),
              Card(
                key: const Key('live_poll_error_banner'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: ObtikTheme.warningAmber.withValues(alpha: 0.7),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: ObtikTheme.warningAmber,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          snap.lastPollStatusMessageTurkish!,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (!isOffline && snap.alerts.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...snap.alerts.map(_buildCoherenceAlertCard),
            ],
            if (!isOffline && ctrl.isSimulatorActive) ...[
              const SizedBox(height: 10),
              _buildSimulatorAnomalyStrip(ctrl),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const Key('live_sensor_search_input'),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Sensör veya birim ara (Örn: MAF, sıcaklık, bar)...',
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  key: const Key('sensor_filter_all'),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text('Tümü (${snap.items.length})'),
                  selected: !_onlyWarnings && _selectedCategory == null,
                  onSelected: (_) => setState(() {
                    _onlyWarnings = false;
                    _selectedCategory = null;
                  }),
                ),
                ChoiceChip(
                  key: const Key('sensor_filter_warnings'),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  label: Text('Uyarılar ⚠️ (${snap.warningCount})'),
                  selected: _onlyWarnings,
                  onSelected: (_) => setState(() {
                    _onlyWarnings = !_onlyWarnings;
                    if (_onlyWarnings) _selectedCategory = null;
                  }),
                ),
                for (final cat in SensorCategory.values)
                  ChoiceChip(
                    key: Key('sensor_filter_${cat.name}'),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    label: Text(cat.labelTurkish),
                    selected: !_onlyWarnings && _selectedCategory == cat,
                    onSelected: (_) => setState(() {
                      _onlyWarnings = false;
                      _selectedCategory =
                          _selectedCategory == cat ? null : cat;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    _onlyWarnings
                        ? 'Harika! Şu anda ideal aralık dışında sensör bulunmuyor.'
                        : 'Arama ölçütünüze uygun sensör bulunamadı.',
                    style: const TextStyle(color: ObtikTheme.textMuted),
                  ),
                ),
              )
            else
              ...filtered.map(
                (item) => _buildSensorCard(
                  item: item,
                  isOffline: isOffline,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildLiveSummaryCard(
    ObtikController ctrl,
    LiveTelemetrySnapshot snap,
    bool isOffline,
  ) {
    final isPolling = ctrl.isLivePolling;
    final vehicle = ctrl.activeVehicle;
    final lphText = isOffline
        ? '-- L/saat'
        : '${snap.instantFuelFlowLph.toStringAsFixed(2)} L/saat';
    final tlPerKmText = isOffline
        ? '-- TL/km'
        : '${snap.instantTlPerKm.toStringAsFixed(2)} TL/km';
    final l100Text = (!isOffline && snap.instantLitersPer100Km != null)
        ? '${snap.instantLitersPer100Km!.toStringAsFixed(1)} L/100km'
        : '-- L/100km';

    return Card(
      key: const Key('live_sensors_summary_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isPolling ? Icons.sensors_rounded : Icons.pause_circle_outline,
                  color: isPolling
                      ? ObtikTheme.emeraldMint
                      : ObtikTheme.electricCyan,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle?.displayTitle ?? 'Canlı Sensör İzleme',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${snap.powertrain.labelTurkish} • ${isPolling ? "Canlı Akış Aktif" : "Beklemede"}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  key: const Key('live_poll_toggle_button'),
                  onPressed: isOffline
                      ? null
                      : () {
                          if (isPolling) {
                            ctrl.stopLivePolling();
                          } else {
                            ctrl.startLivePolling();
                          }
                        },
                  icon: Icon(
                    isPolling ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 18,
                  ),
                  label: Text(isPolling ? 'Duraklat' : 'Başlat'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _metricPill(
                    label: 'Anlık Yakıt',
                    value: lphText,
                    accent: ObtikTheme.electricCyan,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _metricPill(
                    label: 'Tüketim',
                    value: l100Text,
                    accent: ObtikTheme.emeraldMint,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _metricPill(
                    label: 'Anlık Maliyet',
                    value: tlPerKmText,
                    accent: ObtikTheme.warningAmber,
                  ),
                ),
              ],
            ),
            if (!isOffline) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'Hesaplama Kaynağı: ${snap.fuelRateSource.labelTurkish} • Tur #${snap.pollCount}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
                  TextButton.icon(
                    key: const Key('live_open_assistant_button'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PassiveObdMenuPage(
                            module: MainModuleId.aiDrivingAssistant,
                            controller: ctrl,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                    label: const Text(
                      'Canlı Analiz Asistanı',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metricPill({
    required String label,
    required String value,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ObtikTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: ObtikTheme.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoherenceAlertCard(CoherenceAlert alert) {
    final borderColor = alert.isCritical
        ? ObtikTheme.criticalText
        : ObtikTheme.warningAmber;
    return Card(
      key: Key('coherence_alert_${alert.code}'),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              alert.isCritical
                  ? Icons.error_outline_rounded
                  : Icons.warning_amber_rounded,
              color: borderColor,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.titleTurkish,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: borderColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    alert.detailTurkish,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ObtikTheme.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimulatorAnomalyStrip(ObtikController ctrl) {
    final activeMode = ctrl.simulatorAnomalyMode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Simülatör Sensör Test Senaryosu (⚠️ Doğrulama)',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: ObtikTheme.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: SimAnomalyMode.values.map((mode) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: Key('sim_anomaly_${mode.name}'),
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        mode.labelTurkish,
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: activeMode == mode,
                      onSelected: (_) => ctrl.setSimulatorAnomalyMode(mode),
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorCard({
    required EvaluatedSensorItem item,
    required bool isOffline,
  }) {
    final pid = item.definition.commandHex;
    final expanded = _expandedPids.contains(pid);
    final showWarn = !isOffline && item.isOutOfRange;
    final isCritical = !isOffline &&
        (item.state == SensorHealthState.critical ||
            item.state == SensorHealthState.coherenceFault);

    final Color valueColor;
    if (isOffline || item.value == null) {
      valueColor = ObtikTheme.textMuted;
    } else if (isCritical) {
      valueColor = ObtikTheme.criticalText;
    } else if (showWarn) {
      valueColor = ObtikTheme.warningAmber;
    } else {
      valueColor = ObtikTheme.emeraldMint;
    }

    return Card(
      key: Key('live_sensor_card_$pid'),
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: showWarn
              ? (isCritical
                  ? ObtikTheme.criticalText
                  : ObtikTheme.warningAmber)
              : ObtikTheme.borderSubtle,
          width: showWarn ? 1.4 : 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isOffline
            ? widget.onOfflineObdAreaTap
            : () => setState(() {
                  if (expanded) {
                    _expandedPids.remove(pid);
                  } else {
                    _expandedPids.add(pid);
                  }
                }),
        child: Opacity(
          opacity: isOffline ? 0.48 : 1.0,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.definition.nameTurkish,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.idealRangeLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: ObtikTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (showWarn) ...[
                      Tooltip(
                        message: item.statusMessageTurkish,
                        child: Container(
                          key: Key('sensor_warning_$pid'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: ObtikTheme.warningAmber
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: ObtikTheme.warningAmber
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                          child: const Text(
                            '⚠️',
                            style: TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      isOffline ? '-- ${item.definition.unit}'.trim() : item.formattedValue,
                      key: Key('sensor_value_$pid'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: valueColor,
                      ),
                    ),
                  ],
                ),
                if (expanded && !isOffline) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: ObtikTheme.borderSubtle),
                  const SizedBox(height: 8),
                  Text(
                    item.statusMessageTurkish,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: showWarn
                          ? ObtikTheme.warningAmber
                          : ObtikTheme.emeraldMint,
                    ),
                  ),
                  if (item.range.noteTurkish.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.range.noteTurkish,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ObtikTheme.textMuted,
                        height: 1.38,
                      ),
                    ),
                  ],
                  if (item.minObserved != null && item.maxObserved != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Oturum Min: ${item.minObserved!.toStringAsFixed(item.definition.decimals)} • Maks: ${item.maxObserved!.toStringAsFixed(item.definition.decimals)} ${item.definition.unit}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: ObtikTheme.textMuted,
                      ),
                    ),
                  ],
                  if (item.recentValues.length >= 2) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 28,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _SensorSparklinePainter(
                          values: item.recentValues,
                          color: valueColor,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SensorSparklinePainter extends CustomPainter {
  const _SensorSparklinePainter({
    required this.values,
    required this.color,
  });

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final span = (maxV - minV).abs() < 0.0001 ? 1.0 : (maxV - minV);

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minV) / span;
      final y = size.height - (norm * (size.height - 4)) - 2;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SensorSparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
