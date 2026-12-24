import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../core/widgets/single_shot_toast.dart';
import '../obd_connect/obd_connection_sheet.dart';
import 'models/dashboard_models.dart';
import 'widgets/eco_score_dialog.dart';
import 'widgets/gauge_threshold_sheet.dart';
import 'widgets/gauge_tile_widget.dart';
import 'widgets/sensor_assign_drawer.dart';

/// Faz 6: Uyarlanabilir 3 Modlu Gösterge Paneli (`Spor`, `Normal`, `Kendim Tasarlayacağım`),
/// sağdan açılan Türkçe sensör çekmecesi, uzun bas X kaldırma, dokunarak Min/Max/Sesli İkaz,
/// `Yalnızca Bu Kez` / `Sürekli` kayıt, sıfırlanmayan TL yakıt göstergesi ve Ön Cam HUD Aynalama.
class DashboardModesPage extends StatefulWidget {
  const DashboardModesPage({
    super.key,
    required this.controller,
  });

  final ObtikController controller;

  @override
  State<DashboardModesPage> createState() => _DashboardModesPageState();
}

class _DashboardModesPageState extends State<DashboardModesPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final SingleShotToastController _toastController =
      SingleShotToastController();

  final Set<String> _removeModeGaugeIds = <String>{};
  late bool _wasConnected = widget.controller.isConnected;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.controller.isConnected &&
          widget.controller.autoStartLivePolling) {
        widget.controller.startLivePolling();
      }
    });
  }

  void _onControllerChanged() {
    final nowConnected = widget.controller.isConnected;
    if (_wasConnected && !nowConnected) {
      _toastController.resetSession();
      _removeModeGaugeIds.clear();
    } else if (!_wasConnected &&
        nowConnected &&
        widget.controller.autoStartLivePolling &&
        !widget.controller.isLivePolling) {
      widget.controller.startLivePolling();
    }
    _wasConnected = nowConnected;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    widget.controller.stopLivePolling(clearSnapshot: false, notify: false);
    _toastController.dispose();
    super.dispose();
  }

  void _onPassiveAreaTapped() {
    if (!widget.controller.isConnected) {
      _toastController.showOncePerSession(context);
    }
  }

  void _openAssignDrawer() {
    if (!widget.controller.isConnected) {
      _onPassiveAreaTapped();
      return;
    }
    _scaffoldKey.currentState?.openEndDrawer();
  }

  Future<void> _openThresholdSheet(GaugeConfig config) async {
    final updated = await GaugeThresholdSheet.show(
      context,
      config: config,
    );
    if (updated != null && mounted) {
      widget.controller.updateDashboardGaugeConfig(updated);
    }
  }

  Future<void> _openSaveScopeDialog() async {
    final activeVehicle = widget.controller.activeVehicle;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ObtikTheme.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Gösterge Düzenini Kaydet',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Text(
          activeVehicle == null
              ? 'Henüz kayıtlı bir araç seçilmediği için düzen bu oturum için saklanacaktır. Kalıcı kayıt için araç ekleyin.'
              : 'Yaptığınız eşik ve gösterge düzeni değişiklikleri nasıl kaydedilsin?',
          style: const TextStyle(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          OutlinedButton(
            key: const Key('save_scope_once_button'),
            onPressed: () => Navigator.of(ctx).pop('once'),
            child: const Text('Yalnızca Bu Kez'),
          ),
          FilledButton(
            key: const Key('save_scope_permanent_button'),
            onPressed: activeVehicle == null
                ? null
                : () => Navigator.of(ctx).pop('permanent'),
            child: const Text('Sürekli'),
          ),
        ],
      ),
    );

    if (!mounted || choice == null) return;
    if (choice == 'permanent') {
      await widget.controller.saveActiveDashboardLayout(permanent: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gösterge düzeni bu araç için kalıcı olarak kaydedildi.'),
          duration: Duration(seconds: 2),
        ),
      );
    } else if (choice == 'once') {
      await widget.controller.saveActiveDashboardLayout(permanent: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Düzen yalnızca bu sürüş oturumu için kaydedildi; kontak kapanınca varsayılana döner.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _scoreEcoDriving() async {
    final evaluation = widget.controller.evaluateEcoDrivingScore();
    await EcoScoreDialog.show(context, evaluation: evaluation);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final isOffline = !ctrl.isConnected;
        final isMirrored = ctrl.hudMirrorEnabled;
        final mode = ctrl.activeDashboardMode;
        final layout = ctrl.activeDashboardLayout;
        final readings = ctrl.evaluateActiveDashboardGauges(triggerAudio: false);
        final assignable = ctrl.listAssignableDashboardGauges();
        final alreadyMetrics =
            layout.gauges.map((g) => g.metricKey).toSet();

        final scaffold = Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            titleSpacing: 4,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Gösterge Modları',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Builder(
                  builder: (_) {
                    final isDemo = ctrl.isSimulatorActive;
                    final isReal = ctrl.isRealVehicleConnected;
                    final color = isDemo
                        ? ObtikTheme.warningAmber
                        : (isReal
                            ? ObtikTheme.emeraldMint
                            : ObtikTheme.criticalRed);
                    return Container(
                      key: const Key('connection_source_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: color.withValues(alpha: 0.65)),
                      ),
                      child: Text(
                        ctrl.connectionSourceBadgeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            actions: [
              TextButton.icon(
                key: const Key('dashboard_save_button'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                ),
                onPressed: (!isOffline && layout.hasUnsavedChanges)
                    ? _openSaveScopeDialog
                    : null,
                icon: const Icon(Icons.save_rounded, size: 17),
                label: const Text(
                  'Kaydet',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                key: const Key('dashboard_add_gauge_button'),
                tooltip: 'Gösterge Ekle (+)',
                visualDensity: VisualDensity.compact,
                onPressed: isOffline ? _onPassiveAreaTapped : _openAssignDrawer,
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: ObtikTheme.electricCyan,
                ),
              ),
              IconButton(
                key: const Key('dashboard_hud_toggle_button'),
                tooltip: 'Ön Cam HUD Aynalama',
                visualDensity: VisualDensity.compact,
                onPressed: ctrl.toggleHudMirror,
                icon: Icon(
                  Icons.flip_rounded,
                  color: isMirrored
                      ? ObtikTheme.electricCyan
                      : ObtikTheme.textMuted,
                ),
              ),
            ],
          ),
          endDrawer: SensorAssignDrawer(
            options: assignable,
            alreadyAddedMetrics: alreadyMetrics,
            onAddSelected: (configs) {
              ctrl.addDashboardGauges(configs);
            },
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (isOffline) _buildOfflineBanner(ctrl),
                if (isMirrored)
                  Container(
                    key: const Key('dashboard_hud_active_banner'),
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ObtikTheme.electricCyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: ObtikTheme.electricCyan.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Text(
                      'Ön Cam HUD Aynalama Modu Aktif',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: ObtikTheme.electricCyan,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: _buildModeSelector(ctrl, mode),
                ),
                Expanded(
                  child: GestureDetector(
                    key: isOffline ? const Key('passive_menu_tap_area') : null,
                    behavior: HitTestBehavior.translucent,
                    onTap: isOffline
                        ? _onPassiveAreaTapped
                        : () {
                            if (_removeModeGaugeIds.isNotEmpty) {
                              setState(() => _removeModeGaugeIds.clear());
                            }
                          },
                    child: IgnorePointer(
                      ignoring: isOffline,
                      child: Opacity(
                        opacity: isOffline ? 0.44 : 1.0,
                        child: _buildModeBody(
                          ctrl: ctrl,
                          mode: mode,
                          layout: layout,
                          readings: readings,
                          isOffline: isOffline,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        if (!isMirrored) return scaffold;
        return Transform(
          key: const Key('dashboard_hud_mirror_transform'),
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
          child: scaffold,
        );
      },
    );
  }

  Widget _buildOfflineBanner(ObtikController ctrl) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ObtikTheme.warningAmber.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.usb_off_rounded,
            color: ObtikTheme.warningAmber,
            size: 20,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Çevrimdışı Önizleme • İçerikler OBD bağlantısı bekliyor.',
              style: TextStyle(fontSize: 12.5, color: ObtikTheme.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => ObdConnectionSheet.openWithLegalGate(
              context,
              controller: ctrl,
            ),
            child: const Text('Bağlan'),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector(ObtikController ctrl, DashboardMode activeMode) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: DashboardMode.values.map((m) {
          final selected = m == activeMode;
          return ChoiceChip(
            key: Key('dash_mode_${m.storageKey}'),
            visualDensity: VisualDensity.compact,
            selected: selected,
            label: Text(
              m.labelTurkish,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            onSelected: (_) {
              setState(() => _removeModeGaugeIds.clear());
              ctrl.selectDashboardMode(m);
            },
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _buildModeBody({
    required ObtikController ctrl,
    required DashboardMode mode,
    required DashboardModeLayout layout,
    required List<EvaluatedGaugeReading> readings,
    required bool isOffline,
  }) {
    final wideReadings = readings.where((r) {
      final k = r.config.visualKind;
      return k == GaugeVisualKind.tlFuelCost ||
          k == GaugeVisualKind.ecoBar ||
          k == GaugeVisualKind.dualTemp ||
          k == GaugeVisualKind.gForce;
    }).toList(growable: false);

    final gridReadings = readings.where((r) {
      final k = r.config.visualKind;
      return k == GaugeVisualKind.radial;
    }).toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossCount = constraints.maxWidth >= 600 ? 3 : 2;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
          children: [
            _buildModeHeaderStrip(ctrl, mode, layout, isOffline),
            const SizedBox(height: 10),
            if (mode == DashboardMode.sport) ...[
              _buildPowertrainTemplateStrip(ctrl, layout),
              const SizedBox(height: 10),
            ],
            if (mode == DashboardMode.normal) ...[
              FilledButton.icon(
                key: const Key('score_eco_driving_button'),
                onPressed: isOffline ? null : _scoreEcoDriving,
                style: FilledButton.styleFrom(
                  backgroundColor: ObtikTheme.emeraldMint,
                  foregroundColor: ObtikTheme.obsidianBg,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.emoji_events_rounded),
                label: const Text(
                  'Sürüş Ekonomisini Puanla',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (mode == DashboardMode.custom) ...[
              FilledButton.icon(
                key: const Key('assign_gauge_button'),
                onPressed: isOffline ? null : _openAssignDrawer,
                style: FilledButton.styleFrom(
                  backgroundColor: ObtikTheme.electricCyan,
                  foregroundColor: ObtikTheme.obsidianBg,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.playlist_add_rounded),
                label: const Text(
                  'Gösterge Ata',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (readings.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.speed_rounded,
                        size: 36,
                        color: ObtikTheme.textMuted,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Bu panelde henüz gösterge yok.',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Sağ üstteki + ikonundan veya Gösterge Ata butonundan sensör ekleyebilirsiniz.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              if (gridReadings.isNotEmpty) ...[
                _buildGaugeGrid(
                  readings: gridReadings,
                  crossCount: crossCount,
                  ctrl: ctrl,
                  isOffline: isOffline,
                ),
                const SizedBox(height: 10),
              ],
              for (final r in wideReadings) ...[
                GaugeTileWidget(
                  reading: r,
                  controller: ctrl,
                  isOffline: isOffline,
                  showRemoveBadge: _removeModeGaugeIds.contains(r.config.id),
                  onTapConfigure: () => _openThresholdSheet(r.config),
                  onLongPressToggleRemove: () => _toggleRemoveBadge(r.config.id),
                  onRemovePressed: () {
                    setState(() => _removeModeGaugeIds.remove(r.config.id));
                    ctrl.removeDashboardGauge(r.config.id);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: 4),
            const Text(
              'İpucu: Eşik/ses ayarı için göstergeye dokunun • Kaldırmak için göstergeye uzun basın • Eklemek için + ikonunu kullanın.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: ObtikTheme.textMuted),
            ),
          ],
        );
      },
    );
  }

  Widget _buildModeHeaderStrip(
    ObtikController ctrl,
    DashboardMode mode,
    DashboardModeLayout layout,
    bool isOffline,
  ) {
    final statusBadge = layout.hasUnsavedChanges
        ? 'Kaydedilmemiş Değişiklik'
        : (layout.isSessionOnlyOverride
            ? 'Yalnızca Bu Kez Aktif'
            : (layout.isSavedPermanently ? 'Kalıcı Kayıtlı' : 'Araç Varsayılanı'));
    return Row(
      children: [
        Expanded(
          child: Text(
            '${mode.labelTurkish} • ${ctrl.activeVehicle?.displayTitle ?? "Genel Profil"}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: ObtikTheme.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          key: const Key('dashboard_save_status_badge'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: layout.hasUnsavedChanges
                ? ObtikTheme.warningAmber.withValues(alpha: 0.18)
                : ObtikTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            isOffline ? 'Önizleme' : statusBadge,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: layout.hasUnsavedChanges
                  ? ObtikTheme.warningAmber
                  : ObtikTheme.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPowertrainTemplateStrip(
    ObtikController ctrl,
    DashboardModeLayout layout,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: DashboardPowertrainTemplate.values.map((t) {
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              key: Key('dash_template_${t.storageKey}'),
              visualDensity: VisualDensity.compact,
              selected: layout.template == t,
              label: Text(
                t.labelTurkish,
                style: const TextStyle(fontSize: 11),
              ),
              onSelected: (_) => ctrl.applyDashboardTemplate(t),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _buildGaugeGrid({
    required List<EvaluatedGaugeReading> readings,
    required int crossCount,
    required ObtikController ctrl,
    required bool isOffline,
  }) {
    final rows = <Widget>[];
    for (var i = 0; i < readings.length; i += crossCount) {
      final slice = readings.sublist(
        i,
        (i + crossCount).clamp(0, readings.length),
      );
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = 0; j < crossCount; j++) ...[
              if (j > 0) const SizedBox(width: 10),
              Expanded(
                child: j < slice.length
                    ? GaugeTileWidget(
                        reading: slice[j],
                        controller: ctrl,
                        isOffline: isOffline,
                        showRemoveBadge:
                            _removeModeGaugeIds.contains(slice[j].config.id),
                        onTapConfigure: () =>
                            _openThresholdSheet(slice[j].config),
                        onLongPressToggleRemove: () =>
                            _toggleRemoveBadge(slice[j].config.id),
                        onRemovePressed: () {
                          setState(
                            () =>
                                _removeModeGaugeIds.remove(slice[j].config.id),
                          );
                          ctrl.removeDashboardGauge(slice[j].config.id);
                        },
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
      if (i + crossCount < readings.length) {
        rows.add(const SizedBox(height: 10));
      }
    }
    return Column(children: rows);
  }

  void _toggleRemoveBadge(String gaugeId) {
    setState(() {
      if (_removeModeGaugeIds.contains(gaugeId)) {
        _removeModeGaugeIds.remove(gaugeId);
      } else {
        _removeModeGaugeIds.add(gaugeId);
      }
    });
  }
}
