import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../core/widgets/obtik_brand_logo.dart';
import '../app_update/widgets/app_update_sheet.dart';
import '../dashboard/dashboard_modes_page.dart';
import '../fuel/widgets/fuel_settings_sheet.dart';
import '../fuel/widgets/tl_fuel_cost_card.dart';
import '../legal/legal_disclaimer_dialog.dart';
import '../obd_connect/obd_connection_sheet.dart';
import '../vehicles/vehicle_quick_sheet.dart';
import '../vehicles/vehicle_specs_page.dart';
import '../vehicles/widgets/ecu_mismatch_dialog.dart';
import 'passive_obd_menu_page.dart';
import 'widgets/top_status_bar.dart';

/// Obtik minimalist, sade ve %100 Türkçe Ana Ekranı.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    this.showLaunchDisclaimer = true,
  });

  final ObtikController controller;
  final bool showLaunchDisclaimer;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _launchGateTriggered = false;
  bool _showingEcuMismatch = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerUpdated);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _triggerLaunchDisclaimer();
      if (widget.controller.autoCheckUpdatesOnStartup) {
        widget.controller.checkForUpdates(silent: true);
      }
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdated);
    super.dispose();
  }

  void _onControllerUpdated() {
    if (!mounted || _showingEcuMismatch) return;
    final pending = widget.controller.pendingEcuVerification;
    if (pending != null && pending.hasBetterMatch) {
      _showingEcuMismatch = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          if (!mounted) return;
          final accept = await EcuMismatchDialog.show(
            context,
            verification: pending,
          );
          if (!mounted) return;
          if (accept) {
            await widget.controller.acceptDetectedEcuSwitch();
          } else {
            await widget.controller.declineDetectedEcuSwitch();
          }
        } finally {
          _showingEcuMismatch = false;
        }
      });
    }
  }

  Future<void> _triggerLaunchDisclaimer() async {
    if (!widget.showLaunchDisclaimer || _launchGateTriggered || !mounted) {
      return;
    }
    _launchGateTriggered = true;
    final accepted = await LegalDisclaimerDialog.show(
      context,
      isConnectionGate: false,
    );
    if (!mounted) return;
    widget.controller.setLaunchDisclaimerAccepted(accepted);
  }

  void _openModule(MainModuleId module) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => switch (module) {
          MainModuleId.vehicleSpecs =>
            VehicleSpecsPage(controller: widget.controller),
          MainModuleId.dashboardModes =>
            DashboardModesPage(controller: widget.controller),
          _ => PassiveObdMenuPage(
              module: module,
              controller: widget.controller,
            ),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isConnected = widget.controller.isConnected;
        final isMirrored = widget.controller.hudMirrorEnabled;

        final page = Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TopStatusBar(
                    controller: widget.controller,
                    onOpenFuelSettings: () => FuelSettingsSheet.show(
                      context,
                      controller: widget.controller,
                    ),
                    onOpenVehicleManager: () => VehicleQuickSheet.show(
                      context,
                      controller: widget.controller,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    children: [
                      _buildHeroHeader(isConnected),
                      if (widget.controller.showHomeUpdateBanner) ...[
                        const SizedBox(height: 10),
                        _buildUpdateAvailableCard(),
                      ],
                      if (widget.controller.activeVehicle == null) ...[
                        const SizedBox(height: 10),
                        _buildNoVehiclePromptCard(),
                      ],
                      const SizedBox(height: 12),
                      TlFuelCostCard(controller: widget.controller),
                      const SizedBox(height: 14),
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'Tanı ve Sürüş Modülleri',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ObtikTheme.textMuted,
                          ),
                        ),
                      ),
                      _buildModuleCard(
                        key: const Key('menu_scan_dtc'),
                        icon: Icons.troubleshoot_rounded,
                        accent: ObtikTheme.warningAmber,
                        title: MainModuleId.scanDtc.titleTurkish,
                        subtitle:
                            'Aracınızın beynini tarayın, sade Türkçe açıklamalar ve çözüm adımları alın.',
                        onTap: () => _openModule(MainModuleId.scanDtc),
                      ),
                      const SizedBox(height: 10),
                      _buildModuleCard(
                        key: const Key('menu_dashboard_modes'),
                        icon: Icons.speed_rounded,
                        accent: ObtikTheme.electricCyan,
                        title: MainModuleId.dashboardModes.titleTurkish,
                        subtitle:
                            'Spor, Normal (1–10 Eko Puan) ve Kendim Tasarlayacağım gösterge ekranları.',
                        onTap: () => _openModule(MainModuleId.dashboardModes),
                      ),
                      const SizedBox(height: 10),
                      _buildModuleCard(
                        key: const Key('menu_ai_assistant'),
                        icon: Icons.auto_awesome_rounded,
                        accent: ObtikTheme.emeraldMint,
                        title: MainModuleId.aiDrivingAssistant.titleTurkish,
                        subtitle:
                            'Canlı sürüş verisiyle gereksiz parça değişimini önleyen yapay zekâ raporu.',
                        onTap: () =>
                            _openModule(MainModuleId.aiDrivingAssistant),
                      ),
                      const SizedBox(height: 10),
                      _buildModuleCard(
                        key: const Key('menu_live_sensors'),
                        icon: Icons.sensors_rounded,
                        accent: const Color(0xFF38BDF8),
                        title: MainModuleId.liveSensors.titleTurkish,
                        subtitle:
                            'Anlık sensör verilerini aracınıza özel ideal aralıklarla kıyaslayın.',
                        onTap: () => _openModule(MainModuleId.liveSensors),
                      ),
                      const SizedBox(height: 10),
                      _buildModuleCard(
                        key: const Key('menu_vehicle_specs'),
                        icon: Icons.fact_check_outlined,
                        accent: const Color(0xFFA78BFA),
                        title: MainModuleId.vehicleSpecs.titleTurkish,
                        subtitle:
                            'Depo, akü, yağ, boyutlar ve fabrika teknik referans bilgileri.',
                        onTap: () => _openModule(MainModuleId.vehicleSpecs),
                      ),
                    ],
                  ),
                ),
                _buildBottomControlDock(isConnected, isMirrored),
              ],
            ),
          ),
        );

        // Ana Ekran gezinilebilir kalır; HUD Aynalama yalnızca Gösterge Modlarında uygulanır.
        return page;
      },
    );
  }

  Widget _buildHeroHeader(bool isConnected) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF131D31), Color(0xFF0E1626)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF23324D)),
      ),
      child: Row(
        children: [
          const ObtikBrandLogo(
            key: Key('home_brand_logo'),
            size: 50,
            showBackdrop: true,
            showGlow: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text(
                      ObtikBrand.shortName,
                      style: TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '• ${ObtikBrand.subtitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  isConnected
                      ? '${widget.controller.connectionSourceBadgeLabel} • ${widget.controller.obdStatus.protocolName ?? "Bağlı"}'
                      : 'Çevrimdışı Mod • Menüler önizlenebilir',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: widget.controller.isSimulatorActive
                        ? ObtikTheme.warningAmber
                        : (isConnected
                            ? ObtikTheme.emeraldMint
                            : ObtikTheme.textMuted),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (widget.controller.hasAvailableUpdate &&
                    widget.controller.updateBannerDismissed) ...[
                  const SizedBox(height: 6),
                  InkWell(
                    key: const Key('home_update_compact_badge'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => AppUpdateSheet.show(
                      context,
                      controller: widget.controller,
                      autoStartDownload: false,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: ObtikTheme.emeraldMint.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: ObtikTheme.emeraldMint.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'Güncelleme Hazır (${widget.controller.availableUpdate!.displayVersion}) • İndir',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: ObtikTheme.emeraldMint,
                        ),
                      ),
                    ),
                  ),
                ],
                if (widget.controller.hudMirrorEnabled) ...[
                  const SizedBox(height: 6),
                  Container(
                    key: const Key('home_hud_active_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ObtikTheme.electricCyan.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: ObtikTheme.electricCyan.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Text(
                      'HUD Aynalama Hazır — Gösterge Modlarında Aktif',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: ObtikTheme.electricCyan,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard({
    required Key key,
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      key: key,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: ObtikTheme.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: ObtikTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpdateAvailableCard() {
    final release = widget.controller.availableUpdate;
    if (release == null) return const SizedBox.shrink();
    return Container(
      key: const Key('home_update_banner_card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            ObtikTheme.emeraldMint.withValues(alpha: 0.18),
            ObtikTheme.electricCyan.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: ObtikTheme.emeraldMint.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.system_update_rounded,
                color: ObtikTheme.emeraldMint,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Güncelleme Mevcut (${release.displayVersion})',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: ObtikTheme.textPrimary,
                      ),
                    ),
                    Text(
                      'Uygulama içinden doğrudan indirip kurabilirsiniz (${release.formattedApkSize}).',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ObtikTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('home_update_now_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: ObtikTheme.emeraldMint,
                    foregroundColor: ObtikTheme.obsidianBg,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => AppUpdateSheet.show(
                    context,
                    controller: widget.controller,
                    autoStartDownload: true,
                  ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Güncelle'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                key: const Key('home_update_later_button'),
                onPressed: widget.controller.dismissUpdateBanner,
                child: const Text('Sonra'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoVehiclePromptCard() {
    return Container(
      key: const Key('no_vehicle_prompt_card'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ObtikTheme.electricCyan.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.directions_car_outlined,
            color: ObtikTheme.electricCyan,
            size: 20,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Henüz araç eklenmedi. Kendi aracınızı seçmek için dokunun.',
              style: TextStyle(
                fontSize: 12,
                color: ObtikTheme.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const Key('home_quick_add_vehicle_button'),
            onPressed: () => VehicleQuickSheet.show(
              context,
              controller: widget.controller,
            ),
            child: const Text('Araç Ekle'),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControlDock(bool isConnected, bool isMirrored) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: ObtikTheme.surfaceCard,
        border: Border(top: BorderSide(color: Color(0xFF23324D))),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: FilledButton.icon(
              key: const Key('home_obd_connect_button'),
              onPressed: isConnected
                  ? widget.controller.disconnectObd
                  : () => ObdConnectionSheet.openWithLegalGate(
                        context,
                        controller: widget.controller,
                      ),
              style: FilledButton.styleFrom(
                backgroundColor: isConnected
                    ? ObtikTheme.criticalFill
                    : ObtikTheme.electricCyan,
                foregroundColor: isConnected
                    ? Colors.white
                    : ObtikTheme.obsidianBg,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: Icon(
                isConnected ? Icons.link_off_rounded : Icons.usb_rounded,
                size: 19,
              ),
              label: Text(
                isConnected ? 'Bağlantıyı Kes' : 'OBD Bağlantısı Kur',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // 5. Kontrol Butonu: Seçenekli Aynalama (HUD) Aç/Kapat
          Expanded(
            flex: 2,
            child: OutlinedButton.icon(
              key: const Key('hud_mirror_toggle_button'),
              onPressed: widget.controller.toggleHudMirror,
              style: OutlinedButton.styleFrom(
                foregroundColor: isMirrored
                    ? ObtikTheme.obsidianBg
                    : ObtikTheme.electricCyan,
                backgroundColor: isMirrored
                    ? ObtikTheme.electricCyan
                    : Colors.transparent,
                side: const BorderSide(color: ObtikTheme.electricCyan),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.flip_rounded, size: 18),
              label: Text(
                isMirrored ? 'Ayna: Açık' : 'Aynalama',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
