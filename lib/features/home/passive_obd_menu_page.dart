import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../core/widgets/single_shot_toast.dart';
import '../ai_assistant/ai_driving_assistant_view.dart';
import '../dtc/dtc_scan_view.dart';
import '../live_sensors/live_sensors_view.dart';
import '../obd_connect/adapter_capability_report_sheet.dart';
import '../obd_connect/obd_connection_sheet.dart';

/// Ana menü modül kimlikleri.
enum MainModuleId {
  scanDtc('Arıza Kodlarını Tara', true),
  dashboardModes('Gösterge Modları', true),
  aiDrivingAssistant('Sürüş Esnasında Hata Analiz Asistanı', true),
  liveSensors('Canlı Sensör Verilerini İzle', true),
  vehicleSpecs('Aracıma Dair Bilgiler', false);

  const MainModuleId(this.titleTurkish, this.requiresObdConnection);
  final String titleTurkish;
  final bool requiresObdConnection;
}

/// Çevrimdışı (OBD bağlantısız) gezintide menünün açılmasına izin veren,
/// ancak OBD'ye bağlı içerikleri görsel olarak pasif tutan ve menü girişi başına
/// yalnızca 1 kez 2 saniyelik uyarı gösteren modül kabuğu.
class PassiveObdMenuPage extends StatefulWidget {
  const PassiveObdMenuPage({
    super.key,
    required this.module,
    required this.controller,
  });

  final MainModuleId module;
  final ObtikController controller;

  @override
  State<PassiveObdMenuPage> createState() => _PassiveObdMenuPageState();
}

class _PassiveObdMenuPageState extends State<PassiveObdMenuPage> {
  final SingleShotToastController _toastController =
      SingleShotToastController();
  late bool _wasConnected = widget.controller.isConnected;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleConnectionChanged);
  }

  void _handleConnectionChanged() {
    final nowConnected = widget.controller.isConnected;
    if (_wasConnected && !nowConnected) {
      _toastController.resetSession();
    }
    _wasConnected = nowConnected;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleConnectionChanged);
    _toastController.dispose();
    super.dispose();
  }

  void _onPassiveAreaTapped() {
    if (widget.module.requiresObdConnection && !widget.controller.isConnected) {
      _toastController.showOncePerSession(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isPassive =
            widget.module.requiresObdConnection && !widget.controller.isConnected;
        final isMirrored = widget.controller.hudMirrorEnabled &&
            widget.module == MainModuleId.dashboardModes;

        final scaffold = Scaffold(
          appBar: AppBar(
            title: Text(
              widget.module.titleTurkish,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            actions: [
              if (widget.module == MainModuleId.dashboardModes)
                IconButton(
                  tooltip: 'Aynalı Görünüm (HUD)',
                  onPressed: widget.controller.toggleHudMirror,
                  icon: Icon(
                    Icons.flip_rounded,
                    color: widget.controller.hudMirrorEnabled
                        ? ObtikTheme.electricCyan
                        : ObtikTheme.textMuted,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Center(
                  child: _buildConnectionSourceBadge(widget.controller),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (isPassive)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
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
                            style: TextStyle(
                              fontSize: 12.5,
                              color: ObtikTheme.textMuted,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              ObdConnectionSheet.openWithLegalGate(
                            context,
                            controller: widget.controller,
                          ),
                          child: const Text('Bağlan'),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: switch (widget.module) {
                    MainModuleId.scanDtc => DtcScanView(
                      controller: widget.controller,
                      isOfflinePassive: isPassive,
                      onOfflineObdAreaTap: _onPassiveAreaTapped,
                    ),
                    MainModuleId.aiDrivingAssistant => AiDrivingAssistantView(
                      controller: widget.controller,
                      isOfflinePassive: isPassive,
                      onOfflineObdAreaTap: _onPassiveAreaTapped,
                    ),
                    MainModuleId.liveSensors => LiveSensorsView(
                      controller: widget.controller,
                      isOfflinePassive: isPassive,
                      onOfflineObdAreaTap: _onPassiveAreaTapped,
                    ),
                    _ => GestureDetector(
                      key: const Key('passive_menu_tap_area'),
                      behavior: HitTestBehavior.translucent,
                      onTap: _onPassiveAreaTapped,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          IgnorePointer(
                            ignoring: isPassive,
                            child: Opacity(
                              opacity: isPassive ? 0.42 : 1.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: _buildModuleBody(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  },
                ),
              ],
            ),
          ),
        );

        final shouldMirror =
            isMirrored && widget.module == MainModuleId.dashboardModes;
        if (!shouldMirror) return scaffold;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
          child: scaffold,
        );
      },
    );
  }

  Widget _buildConnectionSourceBadge(ObtikController ctrl) {
    final isDemo = ctrl.isSimulatorActive;
    final isReal = ctrl.isRealVehicleConnected;
    final color = isDemo
        ? ObtikTheme.warningAmber
        : (isReal ? ObtikTheme.emeraldMint : ObtikTheme.criticalRed);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {
        if (!ctrl.isConnected) {
          ObdConnectionSheet.openWithLegalGate(
            context,
            controller: ctrl,
          );
        } else {
          AdapterCapabilityReportSheet.show(
            context,
            controller: ctrl,
          );
        }
      },
      child: Container(
        key: const Key('connection_source_badge'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.65)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              ctrl.connectionSourceBadgeLabel,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildModuleBody() {
    switch (widget.module) {
      case MainModuleId.scanDtc:
        // Bu modül DtcScanView ile tam ekran işlenir.
        return const [];
      case MainModuleId.dashboardModes:
        // Bu modül DashboardModesPage ile tam ekran işlenir.
        return const [];
      case MainModuleId.aiDrivingAssistant:
        // Bu modül AiDrivingAssistantView ile tam ekran işlenir.
        return const [];
      case MainModuleId.liveSensors:
        // Bu modül LiveSensorsView ile tam ekran işlenir.
        return const [];
      case MainModuleId.vehicleSpecs:
        final vehicle = widget.controller.activeVehicle;
        return [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle?.displayTitle ?? 'Araç Seçilmedi',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Model Yılı: ${vehicle?.year ?? "-"}'),
                  Text('Motor Kodu: ${vehicle?.engineCode ?? "-"}'),
                  Text(
                    'Yakıt Sistemi: ${vehicle?.effectiveCostFuelType.labelTurkish ?? "-"}',
                  ),
                  Text('Tanımlı ECU: ${vehicle?.selectedEcu ?? "-"}'),
                ],
              ),
            ),
          ),
        ];
    }
  }
}
