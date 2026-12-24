import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../core/widgets/obtik_brand_logo.dart';
import '../../core/storage/local_database.dart';
import '../../obd/models/dtc_code.dart';
import '../../obd/models/dtc_scan_report.dart';
import '../../obd/models/ecu_scan_outcome.dart';
import '../../obd/models/freeze_frame_snapshot.dart';
import '../../obd/models/readiness_status.dart';
import '../../obd/models/uds_dtc_models.dart';
import '../../obd/protocol/ecu_directory_service.dart';
import '../obd_connect/adapter_capability_report_sheet.dart';
import '../obd_connect/diagnostic_console_sheet.dart';
import '../vehicles/vehicle_profile.dart';
import 'widgets/dtc_clear_safety_dialog.dart';
import 'widgets/dtc_detail_card.dart';
import 'widgets/odx_import_sheet.dart';

enum _DtcViewTab {
  liveScan('Canlı Tarama'),
  readiness('Emisyon & Muayene'),
  freezeFrame('Dondurulmuş Kare'),
  dictionary('Kod Sözlüğü'),
  history('Geçmiş');

  const _DtcViewTab(this.labelTurkish);
  final String labelTurkish;
}

/// Faz 4: Mod 03 / Mod 07 / Mod 0A arıza kodu tarama, Mod 0101 emisyon hazırlık
/// monitörleri, Mod 02 Dondurulmuş Kare, Türkçe DTC rehberi ve güvenli Mod 04
/// arıza silme ekranı.
class DtcScanView extends StatefulWidget {
  const DtcScanView({
    super.key,
    required this.controller,
    this.isOfflinePassive = false,
    this.onOfflineObdAreaTap,
  });

  final ObtikController controller;
  final bool isOfflinePassive;
  final VoidCallback? onOfflineObdAreaTap;

  @override
  State<DtcScanView> createState() => _DtcScanViewState();
}

class _DtcScanViewState extends State<DtcScanView> {
  _DtcViewTab _selectedTab = _DtcViewTab.liveScan;
  String _dictionaryQuery = '';
  bool _initialScanRequested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeAutoScan();
    });
  }

  @override
  void didUpdateWidget(covariant DtcScanView oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeAutoScan();
    });
  }

  @override
  void dispose() {
    // Arıza taraması devam ederken ekrandan çıkılırsa komut kuyruğunu ve canlı sensör
    // döngüsünü kilitlememek için devam eden taramayı temizce iptal et.
    if (widget.controller.isScanningDtcs) {
      widget.controller.cancelActiveScan(notify: false);
    }
    super.dispose();
  }

  Future<void> _maybeAutoScan() async {
    if (!mounted) return;
    final ctrl = widget.controller;
    if (!ctrl.isConnected) {
      _initialScanRequested = false;
      return;
    }
    if (ctrl.lastDtcReport == null &&
        !ctrl.isScanningDtcs &&
        !_initialScanRequested) {
      _initialScanRequested = true;
      try {
        await ctrl.scanActiveVehicleDtcs();
      } catch (_) {
        // Hata mesajı controller.lastDtcActionMessage içinde kullanıcıya gösterilir.
      }
    }
  }

  Future<void> _handleScan() async {
    if (widget.controller.isScanningDtcs || widget.controller.isClearingDtcs) {
      return;
    }
    try {
      await widget.controller.scanActiveVehicleDtcs();
    } catch (_) {}
  }

  Future<void> _copyDtcReport(BuildContext context, ObtikController ctrl) async {
    final report = ctrl.lastDtcReport;
    final serviceDtcs = ctrl.allServiceDtcs;
    if (report == null && serviceDtcs.isEmpty && ctrl.lastServiceOutcomes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kopyalanacak tarama raporu yok; önce bir tarama çalıştırın.',
          ),
        ),
      );
      return;
    }

    final buf = StringBuffer()
      ..writeln('${ObtikBrand.fullAppName} — Arıza Tarama Raporu')
      ..writeln('Araç: ${ctrl.activeVehicle?.displayTitle ?? "Genel Profil"}')
      ..writeln('Kaynak: ${ctrl.connectionSourceBadgeLabel}')
      ..writeln('Protokol: ${ctrl.activeProtocolBannerTurkish}');
    if (ctrl.lastServiceOutcomes.isNotEmpty) {
      buf.writeln('\nModül Durumları:');
      for (final o in ctrl.lastServiceOutcomes) {
        buf.writeln(
          '- ${o.target.nameTurkish}: ${o.state.labelTurkish} (${o.messageTurkish})',
        );
      }
    }
    final allCodes = <String>[
      ...?report?.allDtcs.map((d) => '${d.code} (${d.status.labelTurkish}, ECU ${d.ecuAddress})'),
      ...serviceDtcs.map((u) => '${u.fullCode} [${u.protocolSource.badgeLabel}, ECU ${u.ecuAddress}]'),
    ];
    buf.writeln(
      allCodes.isEmpty
          ? '\nArıza Kodları: Temiz (0 DTC)'
          : '\nArıza Kodları:\n${allCodes.map((e) => '- $e').join('\n')}',
    );
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Obtik arıza tarama raporu panoya kopyalandı.'),
      ),
    );
  }

  Future<void> _handleSafeClear() async {
    final ctrl = widget.controller;
    final report = ctrl.lastDtcReport;
    final hasUdsClearable = ctrl.allServiceDtcs.any(
      (u) => u.protocolSource == DiagnosticProtocolSource.uds0x19,
    );
    if ((report == null || !report.hasClearableDtcs) && !hasUdsClearable) {
      return;
    }

    final extraUdsOnly = ctrl.allServiceDtcs
        .where((u) => !(report?.allDtcs.any((d) => d.code == u.code) ?? false))
        .toList(growable: false);
    final activeCount = (report?.activeDtcs.length ?? 0) +
        extraUdsOnly
            .where((u) => u.statusFlags.toLegacyStatus() == DtcStatus.active)
            .length;
    final pendingCount = (report?.pendingDtcs.length ?? 0) +
        extraUdsOnly
            .where((u) => u.statusFlags.toLegacyStatus() == DtcStatus.pending)
            .length;
    final permanentCount = (report?.permanentDtcs.length ?? 0) +
        extraUdsOnly
            .where((u) => u.statusFlags.toLegacyStatus() == DtcStatus.permanent)
            .length;

    final confirmed = await DtcClearSafetyDialog.show(
      context,
      activeCount: activeCount,
      pendingCount: pendingCount,
      permanentCount: permanentCount,
      requireExplicitCheckbox:
          !ctrl.isSimulatorActive || ctrl.requireStrictClearSafetyOnSimulator,
      hasSecurityGatewayLocked: ctrl.hasAnySecurityGatewayLocked,
    );
    if (!confirmed || !mounted) return;

    try {
      await ctrl.clearActiveVehicleDtcs(
        parkedIgnitionOnConfirmed: true,
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final report = ctrl.lastDtcReport;
    final busy = ctrl.isScanningDtcs || ctrl.isClearingDtcs;
    final activeVehicle = ctrl.activeVehicle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ctrl.isSimulatorActive)
          Container(
            key: const Key('demo_mode_warning_banner'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: ObtikTheme.warningAmber.withValues(alpha: 0.18),
            child: const Row(
              children: [
                Icon(
                  Icons.science_outlined,
                  size: 16,
                  color: ObtikTheme.warningAmber,
                ),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'DEMO / SİMÜLATÖR VERİSİ — GERÇEK ARAÇ DEĞİL',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: ObtikTheme.warningAmber,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Container(
          key: const Key('active_protocol_profile_banner'),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: const BoxDecoration(
            color: ObtikTheme.surfaceElevated,
            border: Border(bottom: BorderSide(color: Color(0xFF23324D))),
          ),
          child: Text(
            ctrl.activeProtocolBannerTurkish,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: ObtikTheme.electricCyan,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _DtcViewTab.values.map((tab) {
              return ChoiceChip(
                key: Key('dtc_tab_${tab.name}'),
                visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                label: Text(tab.labelTurkish, style: const TextStyle(fontSize: 11.5)),
                selected: _selectedTab == tab,
                onSelected: (_) => setState(() => _selectedTab = tab),
              );
            }).toList(growable: false),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: [
              if (_selectedTab == _DtcViewTab.liveScan) ...[
                _buildLiveScanToolbar(ctrl, busy),
                const SizedBox(height: 8),
              ],
              GestureDetector(
                key: widget.isOfflinePassive
                    ? const Key('passive_menu_tap_area')
                    : null,
                behavior: HitTestBehavior.opaque,
                onTap: widget.isOfflinePassive ? widget.onOfflineObdAreaTap : null,
                child: IgnorePointer(
                  ignoring: widget.isOfflinePassive,
                  child: Opacity(
                    opacity: widget.isOfflinePassive ? 0.42 : 1.0,
                    child: _buildTopSummaryCard(ctrl, report, busy),
                  ),
                ),
              ),
              if (ctrl.lastDtcActionMessage != null) ...[
                const SizedBox(height: 10),
                _buildActionFeedbackBanner(ctrl.lastDtcActionMessage!),
              ],
              const SizedBox(height: 10),
              if (busy)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 12),
                        Text(
                          ctrl.serviceScanProgress?.statusMessageTurkish.isNotEmpty == true
                              ? ctrl.serviceScanProgress!.statusMessageTurkish
                              : 'Araç ECU hafızası taranıyor (Mod 03 / 07 / 0A / UDS 0x19)...',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: ObtikTheme.textMuted),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const Key('dtc_cancel_scan_button'),
                          onPressed: ctrl.cancelActiveScan,
                          icon: const Icon(Icons.stop_circle_outlined, size: 18),
                          label: const Text('Taramayı İptal Et'),
                        ),
                      ],
                    ),
                  ),
                )
              else ..._buildPassiveAwareTabContent(ctrl, report, activeVehicle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveScanToolbar(ObtikController ctrl, bool busy) {
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              ChoiceChip(
                key: const Key('dtc_scan_mode_quick'),
                visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                label: const Text('Hızlı Tarama', style: TextStyle(fontSize: 11)),
                selected: !ctrl.fullModuleScanSelected,
                onSelected: busy ? null : (_) => ctrl.setFullModuleScanMode(false),
              ),
              ChoiceChip(
                key: const Key('dtc_scan_mode_full'),
                visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                label: const Text('Tam Modül', style: TextStyle(fontSize: 11)),
                selected: ctrl.fullModuleScanSelected,
                onSelected: busy ? null : (_) => ctrl.setFullModuleScanMode(true),
              ),
            ],
          ),
        ),
        IconButton(
          key: const Key('dtc_open_odx_import_icon'),
          tooltip: 'ODX / PDX İçe Aktar',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => OdxImportSheet.show(
            context,
            controller: ctrl,
          ),
          icon: Icon(
            Icons.folder_zip_outlined,
            size: 18,
            color: ctrl.odxOverlay.hasImports
                ? ObtikTheme.emeraldMint
                : null,
          ),
        ),
        IconButton(
          key: const Key('dtc_open_adapter_report_icon'),
          tooltip: 'Adaptör Yetenek Raporu',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => AdapterCapabilityReportSheet.show(
            context,
            controller: ctrl,
          ),
          icon: const Icon(Icons.verified_user_outlined, size: 18),
        ),
        IconButton(
          key: const Key('dtc_open_console_icon'),
          tooltip: 'Canlı TX/RX Konsolu',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => DiagnosticConsoleSheet.show(
            context,
            controller: ctrl,
          ),
          icon: const Icon(Icons.terminal_rounded, size: 18),
        ),
        IconButton(
          key: const Key('dtc_copy_report_icon'),
          tooltip: 'Teşhis Raporunu Kopyala',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => _copyDtcReport(context, ctrl),
          icon: const Icon(Icons.ios_share_rounded, size: 18),
        ),
      ],
    );
  }

  List<Widget> _buildPassiveAwareTabContent(
    ObtikController ctrl,
    DtcScanReport? report,
    VehicleProfile? activeVehicle,
  ) {
    final tabChildren = _buildTabContent(ctrl, report, activeVehicle);
    final isObdDependentTab = _selectedTab != _DtcViewTab.dictionary &&
        _selectedTab != _DtcViewTab.history;
    if (!widget.isOfflinePassive || !isObdDependentTab) {
      return tabChildren;
    }
    return [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onOfflineObdAreaTap,
        child: IgnorePointer(
          ignoring: true,
          child: Opacity(
            opacity: 0.42,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: tabChildren,
            ),
          ),
        ),
      ),
    ];
  }

  Widget _buildTopSummaryCard(
    ObtikController ctrl,
    DtcScanReport? report,
    bool busy,
  ) {
    final milOn = report?.readiness?.milOn ?? (report?.activeDtcs.isNotEmpty ?? false);
    final extraUdsOnly = ctrl.allServiceDtcs
        .where((u) => !(report?.allDtcs.any((d) => d.code == u.code) ?? false))
        .toList(growable: false);
    final activeCount = (report?.activeDtcs.length ?? 0) +
        extraUdsOnly
            .where((u) => u.statusFlags.toLegacyStatus() == DtcStatus.active)
            .length;
    final pendingCount = (report?.pendingDtcs.length ?? 0) +
        extraUdsOnly
            .where((u) => u.statusFlags.toLegacyStatus() == DtcStatus.pending)
            .length;
    final permanentCount = (report?.permanentDtcs.length ?? 0) +
        extraUdsOnly
            .where((u) => u.statusFlags.toLegacyStatus() == DtcStatus.permanent)
            .length;
    final canClear = ctrl.isConnected &&
        !busy &&
        ((report?.hasClearableDtcs ?? false) ||
            ctrl.allServiceDtcs.any(
              (u) => u.protocolSource == DiagnosticProtocolSource.uds0x19,
            ));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.troubleshoot_rounded,
                  color: milOn
                      ? ObtikTheme.criticalText
                      : ObtikTheme.emeraldMint,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OBD-II Arıza ve Emisyon Taraması',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ctrl.activeVehicle?.displayTitle ?? 'Aktif Araç',
                        style: const TextStyle(
                          fontSize: 12,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Tooltip(
                  message: 'Motor Arıza Lambası (MIL) Durumu',
                  child: Container(
                    key: const Key('dtc_mil_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: (report == null
                              ? ObtikTheme.textMuted
                              : (milOn
                                  ? ObtikTheme.criticalRed
                                  : ObtikTheme.emeraldMint))
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      report == null
                          ? 'MIL: Bekliyor'
                          : (milOn ? 'MIL: YANIYOR' : 'MIL: SÖNÜK'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: report == null
                            ? ObtikTheme.textMuted
                            : (milOn
                                ? ObtikTheme.criticalText
                                : ObtikTheme.emeraldMint),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _counterTile(
                    key: const Key('dtc_active_count'),
                    label: 'Aktif',
                    value: '$activeCount',
                    color: ObtikTheme.criticalText,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _counterTile(
                    key: const Key('dtc_pending_count'),
                    label: 'Bekleyen',
                    value: '$pendingCount',
                    color: ObtikTheme.warningAmber,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _counterTile(
                    key: const Key('dtc_permanent_count'),
                    label: 'Kalıcı',
                    value: '$permanentCount',
                    color: const Color(0xFFA78BFA),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.isOfflinePassive ? widget.onOfflineObdAreaTap : null,
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('dtc_rescan_button'),
                      onPressed:
                          (!ctrl.isConnected || busy) ? null : _handleScan,
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                      label: Text(report == null ? 'Tara' : 'Yeniden Tara'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('dtc_clear_button'),
                      onPressed: canClear ? _handleSafeClear : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ObtikTheme.criticalText,
                        side: BorderSide(
                          color: canClear
                              ? ObtikTheme.criticalText
                              : const Color(0xFF2B3E61),
                        ),
                      ),
                      icon: const Icon(Icons.delete_sweep_rounded, size: 19),
                      label: const Text('Arızaları Sil'),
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

  Widget _counterTile({
    required Key key,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: ObtikTheme.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionFeedbackBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ObtikTheme.electricCyan.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ObtikTheme.electricCyan.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: ObtikTheme.electricCyan,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12.5, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTabContent(
    ObtikController ctrl,
    DtcScanReport? report,
    VehicleProfile? activeVehicle,
  ) {
    switch (_selectedTab) {
      case _DtcViewTab.liveScan:
        final liveHeader = <Widget>[
          if (ctrl.lastClearResults.isNotEmpty) ...[
            _buildPhysicalClearResultsCard(ctrl.lastClearResults),
            const SizedBox(height: 6),
          ],
          if (ctrl.lastServiceOutcomes.isNotEmpty) ...[
            _buildEcuOutcomesStrip(ctrl.lastServiceOutcomes),
            const SizedBox(height: 8),
          ],
        ];
        if (report == null) {
          return [
            ...liveHeader,
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Aracınızın motor, şanzıman, şasi ve ağ modüllerindeki arıza kayıtlarını okumak için "Tara" butonuna dokunun.',
                  style: TextStyle(color: ObtikTheme.textMuted, height: 1.4),
                ),
              ),
            ),
          ];
        }
        if (!report.hasAnyDtc && ctrl.allServiceDtcs.isEmpty) {
          return [
            ...liveHeader,
            Card(
              key: const Key('dtc_clean_result_card'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: ObtikTheme.emeraldMint.withValues(alpha: 0.5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: ObtikTheme.emeraldMint,
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Temiz! Kayıtlı Arıza Kodu Bulunamadı',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: ObtikTheme.emeraldMint,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report.readiness?.isInspectionReady == false
                                ? 'Arıza yok ancak bazı emisyon monitörleri henüz sürüş döngüsünü tamamlamamış.'
                                : 'Mod 03 (Aktif), Mod 07 (Bekleyen) ve Mod 0A (Kalıcı) taraması tamamen temiz.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: ObtikTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ];
        }

        final dtcs = report.allDtcs;
        final matchedServiceIndices = <int>{};
        return [
          ...liveHeader,
          ...List.generate(dtcs.length, (i) {
            final dtc = dtcs[i];
            UdsDtcRecord? uds;
            for (var j = 0; j < ctrl.allServiceDtcs.length; j++) {
              if (matchedServiceIndices.contains(j)) continue;
              final cand = ctrl.allServiceDtcs[j];
              if (cand.code == dtc.code) {
                uds = cand;
                matchedServiceIndices.add(j);
                break;
              }
            }
            final detail = ctrl.resolveDtcEntry(
              dtc.code,
              ftbHex: uds?.ftbHex,
            );
            return DtcDetailCard(
              entry: detail,
              status: dtc.status,
              ecuAddress: dtc.ecuAddress,
              vehicle: activeVehicle,
              udsRecord: uds,
              odxOverlay: ctrl.odxOverlay,
              initiallyExpanded: i == 0,
            );
          }),
          // Yalnızca UDS/KWP alt modüllerinde (ABS/BSI/Airbag/DoIP) veya ayrı ECU/FTB ile çıkan kodlar
          for (var j = 0; j < ctrl.allServiceDtcs.length; j++)
            if (!matchedServiceIndices.contains(j))
              DtcDetailCard(
                entry: ctrl.resolveDtcEntry(
                  ctrl.allServiceDtcs[j].code,
                  ftbHex: ctrl.allServiceDtcs[j].ftbHex,
                ),
                status: ctrl.allServiceDtcs[j].statusFlags.toLegacyStatus(),
                ecuAddress: ctrl.allServiceDtcs[j].ecuAddress,
                vehicle: activeVehicle,
                udsRecord: ctrl.allServiceDtcs[j],
                odxOverlay: ctrl.odxOverlay,
                initiallyExpanded: dtcs.isEmpty && j == 0,
              ),
        ];

      case _DtcViewTab.readiness:
        final readiness = report?.readiness;
        if (readiness == null) {
          return [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Mod 0101 emisyon ve muayene hazırlık verisi henüz okunmadı.',
                  style: TextStyle(color: ObtikTheme.textMuted),
                ),
              ),
            ),
          ];
        }
        return [_buildReadinessSection(readiness)];

      case _DtcViewTab.freezeFrame:
        final ff = report?.freezeFrame;
        if (ff == null) {
          return [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'ECU hafızasında aktif arızaya ait Dondurulmuş Kare (Mod 02) kaydı bulunmuyor.',
                  style: TextStyle(color: ObtikTheme.textMuted, height: 1.4),
                ),
              ),
            ),
          ];
        }
        return [_buildFreezeFrameSection(ff)];

      case _DtcViewTab.dictionary:
        final cleanedQ = _dictionaryQuery.trim().toUpperCase();
        final matches = ctrl.dtcKnowledge.searchDictionary(_dictionaryQuery);
        final bool showDirectResolved = cleanedQ.length == 5 &&
            RegExp(r'^[PCBU][0-9A-F]{4}$').hasMatch(cleanedQ) &&
            !matches.any((m) => m.code == cleanedQ);

        return [
          TextField(
            key: const Key('dtc_dictionary_search'),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Arıza kodu veya belirti ara (Örn: P0171, DPF, tekleme)',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _dictionaryQuery = v),
          ),
          const SizedBox(height: 10),
          if (showDirectResolved)
            DtcDetailCard(
              entry: ctrl.dtcKnowledge.resolve(cleanedQ, vehicle: activeVehicle),
              vehicle: activeVehicle,
              initiallyExpanded: true,
            ),
          ...matches.map(
            (e) => DtcDetailCard(
              entry: e,
              vehicle: activeVehicle,
            ),
          ),
        ];

      case _DtcViewTab.history:
        final history = ctrl.dtcHistory;
        if (history.isEmpty) {
          return [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Bu araç için yerel veritabanında henüz kaydedilmiş arıza geçmişi yok.',
                  style: TextStyle(color: ObtikTheme.textMuted),
                ),
              ),
            ),
          ];
        }
        return [
          ...history.map((h) => _buildHistoryCard(h, ctrl, activeVehicle)),
        ];
    }
  }

  Widget _buildEcuOutcomesStrip(List<EcuScanOutcome> outcomes) {
    Color colorFor(EcuScanOutcomeState s) => switch (s) {
          EcuScanOutcomeState.verifiedClean => ObtikTheme.emeraldMint,
          EcuScanOutcomeState.faultsFound => ObtikTheme.criticalText,
          EcuScanOutcomeState.noResponseTimeout => ObtikTheme.textMuted,
          EcuScanOutcomeState.unsupportedNrc => const Color(0xFFA78BFA),
          EcuScanOutcomeState.securityGatewayLocked => ObtikTheme.warningAmber,
          EcuScanOutcomeState.adapterLimitation => ObtikTheme.warningAmber,
          EcuScanOutcomeState.secondaryBusRequired => const Color(0xFF38BDF8),
        };

    return Card(
      key: const Key('ecu_outcomes_summary_card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Modüller:',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
            ...outcomes.map((o) {
              final c = colorFor(o.state);
              final proto = o.protocolSource != null
                  ? ' • ${o.protocolSource!.badgeLabel}'
                  : '';
              final extraHint =
                  o.state == EcuScanOutcomeState.secondaryBusRequired &&
                          o.target.effectiveSecondaryBusHint.isNotEmpty
                      ? ' (${o.target.effectiveSecondaryBusHint})'
                      : '';
              return Tooltip(
                message: o.messageTurkish,
                child: Container(
                  key: Key('ecu_outcome_${o.target.id}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: c.withValues(alpha: 0.45)),
                  ),
                  child: Text(
                    '${o.target.nameTurkish}: ${o.state.labelTurkish}$proto$extraHint',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: c,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPhysicalClearResultsCard(List<EcuClearResult> results) {
    return Card(
      key: const Key('ecu_clear_results_card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ECU Bazlı Arıza Silme Sonuçları (Fiziksel 0x14)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            for (final r in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• ${r.target.nameTurkish} (${r.target.txId}): ${r.statusLabelTurkish} — ${r.detailTurkish}',
                  style: TextStyle(
                    fontSize: 11.8,
                    color: r.cleared
                        ? ObtikTheme.emeraldMint
                        : ObtikTheme.warningAmber,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadinessSection(ImReadinessReport readiness) {
    final readyColor = readiness.isInspectionReady
        ? ObtikTheme.emeraldMint
        : ObtikTheme.warningAmber;
    return Card(
      key: const Key('dtc_readiness_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.eco_rounded, color: readyColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    readiness.isInspectionReady
                        ? 'TÜVTÜRK Emisyon Muayenesine Hazır'
                        : 'Emisyon Monitörleri Henüz Tamamlanmadı',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: readyColor,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${readiness.engineCycleLabelTurkish} • ${readiness.readyCount}/${readiness.supportedMonitors.length} monitör hazır',
              style: const TextStyle(
                fontSize: 12,
                color: ObtikTheme.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 6),
            ...readiness.supportedMonitors.map(
              (m) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      m.completed
                          ? Icons.check_circle_rounded
                          : Icons.hourglass_bottom_rounded,
                      size: 18,
                      color: m.completed
                          ? ObtikTheme.emeraldMint
                          : ObtikTheme.warningAmber,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        m.nameTurkish,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      m.statusLabelTurkish,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: m.completed
                            ? ObtikTheme.emeraldMint
                            : ObtikTheme.warningAmber,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFreezeFrameSection(FreezeFrameSnapshot ff) {
    final rows = ff.toDisplayRows();
    return Card(
      key: const Key('dtc_freeze_frame_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.camera_alt_rounded,
                    color: ObtikTheme.electricCyan),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Arıza Anı Dondurulmuş Kare (${ff.triggerDtcCode ?? "-"})',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'ECU arıza kodunu kaydettiği salisede motorun çalışma koşulları:',
              style: TextStyle(fontSize: 12, color: ObtikTheme.textMuted),
            ),
            const SizedBox(height: 10),
            ...rows.map(
              (r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.label,
                        style: const TextStyle(
                          fontSize: 12.8,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ),
                    Text(
                      r.value,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(
    DtcHistoryRecord h,
    ObtikController ctrl,
    VehicleProfile? activeVehicle,
  ) {
    final detail = ctrl.dtcKnowledge.resolve(h.code, vehicle: activeVehicle);
    final statusLabel = switch (h.status) {
      'active' => DtcStatus.active.labelTurkish,
      'pending' => DtcStatus.pending.labelTurkish,
      'permanent' => DtcStatus.permanent.labelTurkish,
      _ => h.status,
    };
    final isCleared = h.clearedAt != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (isCleared
                  ? ObtikTheme.emeraldMint
                  : ObtikTheme.warningAmber)
              .withValues(alpha: 0.16),
          child: Text(
            h.code.substring(0, h.code.length >= 2 ? 2 : 1),
            style: TextStyle(
              color: isCleared
                  ? ObtikTheme.emeraldMint
                  : ObtikTheme.warningAmber,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
        title: Text(
          '${h.code} • ${detail.titleTurkish}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${h.isSimulated ? "[DEMO] " : ""}${EcuDirectoryService.formatReadableEcuLabel(h.ecuAddress)} • $statusLabel • ${isCleared ? "Temizlendi (${_fmtDate(h.clearedAt!)})" : "Tespit: ${_fmtDate(h.detectedAt)}"}',
          style: const TextStyle(fontSize: 11.5, color: ObtikTheme.textMuted),
        ),
      ),
    );
  }

  String _fmtDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d.$m.${dt.year} $h:$min';
  }
}
