import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../core/logging/turkish_error_formatter.dart';
import '../../obd/models/adapter_capability_profile.dart';
import 'obd_connection_sheet.dart';

/// Dahili Adaptör Yetenek Testi (v1.0->v2.3 + STN) ve Adaptör Sağlık/Yetkinlik Raporu alt sayfası.
class AdapterCapabilityReportSheet extends StatelessWidget {
  const AdapterCapabilityReportSheet({
    super.key,
    required this.controller,
    this.previewProfile,
  });

  final ObtikController controller;
  final AdapterCapabilityProfile? previewProfile;

  static Future<void> show(
    BuildContext context, {
    required ObtikController controller,
    AdapterCapabilityProfile? previewProfile,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: AdapterCapabilityReportSheet(
          controller: controller,
          previewProfile: previewProfile,
        ),
      ),
    );
  }

  Color _classColor(AdapterHardwareClass hwClass) {
    switch (hwClass) {
      case AdapterHardwareClass.stnGenuine:
        return ObtikTheme.electricCyan;
      case AdapterHardwareClass.pic18FullCommandSet:
        return ObtikTheme.emeraldMint;
      case AdapterHardwareClass.restrictedClone:
        return ObtikTheme.warningAmber;
      case AdapterHardwareClass.unstableOrIncompatible:
        return ObtikTheme.criticalText;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final profile =
            previewProfile ?? controller.activeAdapterCapabilityProfile;
        final running = controller.isRunningAdapterTest;
        final progress = controller.adapterTestProgress;

        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: ObtikTheme.electricCyan,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Adaptör Sağlık ve Yetkinlik Raporu',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('run_adapter_capability_test_btn'),
                            onPressed: running
                                ? null
                                : () async {
                                    if (!controller.isConnected) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Yetenek testi için önce bir OBD adaptörüne bağlanın.',
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    try {
                                      await controller.runAdapterCapabilityTest(
                                        forceFullTest: true,
                                      );
                                    } catch (e) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Adaptör yetenek testi tamamlanamadı: ${TurkishErrorFormatter.format(e)}',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.speed_rounded, size: 18),
                            label: Text(
                              running
                                  ? 'Test Çalışıyor...'
                                  : 'Adaptör Yetenek Testini Çalıştır',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (running) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            key: const Key('cancel_adapter_test_btn'),
                            onPressed: controller.cancelActiveScan,
                            child: const Text('İptal'),
                          ),
                        ],
                      ],
                    ),
                    if (!controller.isConnected) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('adapter_sheet_connect_btn'),
                        onPressed: () {
                          Navigator.of(context).pop();
                          ObdConnectionSheet.openWithLegalGate(
                            context,
                            controller: controller,
                          );
                        },
                        icon: const Icon(Icons.usb_rounded, size: 17),
                        label: const Text('OBD Bağlantısı Kur'),
                      ),
                    ],
                    if (running && progress != null) ...[
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: progress.$2 > 0
                            ? progress.$1 / progress.$2
                            : null,
                        color: ObtikTheme.electricCyan,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Salt-okunur komut matrisi taranıyor (${progress.$1}/${progress.$2}): ${progress.$3}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (profile == null)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Henüz salt-okunur ELM327 v1.0–v2.3 + STN yetenek testi çalıştırılmadı. '
                            'Test adaptör EEPROM ayarlarına kesinlikle dokunmaz.',
                            style: TextStyle(
                              fontSize: 13,
                              color: ObtikTheme.textMuted,
                              height: 1.4,
                            ),
                          ),
                        ),
                      )
                    else ...[
                      _buildSummaryCard(context, profile),
                      const SizedBox(height: 12),
                      if (profile.results.isNotEmpty)
                        _buildVersionMatrix(profile),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    AdapterCapabilityProfile profile,
  ) {
    final accent = _classColor(profile.hardwareClass);
    final criticalOk =
        profile.v14CriticalGatesPassed && profile.v14bCriticalGatesPassed;

    return Card(
      key: const Key('adapter_capability_summary_card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: accent.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  key: const Key('adapter_hw_class_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    profile.hardwareClass.badgeTurkish,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (criticalOk
                            ? ObtikTheme.emeraldMint
                            : ObtikTheme.criticalText)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    criticalOk
                        ? 'v1.4 / v1.4b Kritik Kapı: GEÇTİ'
                        : 'v1.4 / v1.4b Kritik Kapı: EKSİK',
                    style: TextStyle(
                      color: criticalOk
                          ? ObtikTheme.emeraldMint
                          : ObtikTheme.criticalText,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _metricBox('Skor', profile.scoreLabel, accent),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _metricBox(
                    'Ort. Gecikme',
                    '${profile.averageLatencyMs} ms',
                    ObtikTheme.electricCyan,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _metricBox(
                    'Tampon',
                    '${profile.tuning.bufferSizeBytes} B',
                    ObtikTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'ATI: ${profile.atiBanner}${profile.stnBanner != null ? " • ${profile.stnBanner}" : ""}'
              '${profile.loadedFromCache ? " (Önbellekten Hızlı Yüklendi)" : ""}',
              style: const TextStyle(
                fontSize: 11.5,
                color: ObtikTheme.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              profile.explanationTurkish,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('export_adapter_jsonl_btn'),
              onPressed: () async {
                final jsonl = profile.toJsonl();
                await Clipboard.setData(ClipboardData(text: jsonl));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Adaptör test logu JSONL olarak panoya kopyalandı.'),
                  ),
                );
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Ham Test Logunu JSONL Kopyala'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: ObtikTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVersionMatrix(AdapterCapabilityProfile profile) {
    final grouped = profile.resultsByVersionGroup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Sürüm Bazlı Komut Matrisi (v1.0 → v2.3 + STN)',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: ObtikTheme.textMuted,
            ),
          ),
        ),
        ...grouped.entries.map((entry) {
          final items = entry.value;
          final okCount = items.where((r) => r.passed).length;
          final allOk = okCount == items.length;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ExpansionTile(
              key: Key('adapter_group_${entry.key}'),
              title: Text(
                '${entry.key}  ($okCount/${items.length})',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              leading: Icon(
                allOk ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                color: allOk
                    ? ObtikTheme.emeraldMint
                    : ObtikTheme.warningAmber,
                size: 20,
              ),
              children: items.map((r) {
                final color = r.passed
                    ? ObtikTheme.emeraldMint
                    : (r.probe.isCriticalGate
                        ? ObtikTheme.criticalText
                        : ObtikTheme.warningAmber);
                final tag = r.probe.isCriticalGate ? 'Kritik' : 'Bilgi';
                return ListTile(
                  dense: true,
                  leading: Icon(
                    r.passed ? Icons.check_rounded : Icons.close_rounded,
                    color: color,
                    size: 18,
                  ),
                  title: Text(
                    '${r.probe.command}  •  ${r.probe.descriptionTurkish}',
                    style: const TextStyle(fontSize: 12.2),
                  ),
                  subtitle: Text(
                    '$tag • Yanıt: ${r.rawResponse} (${r.latencyMs} ms)',
                    style: const TextStyle(
                      fontSize: 11,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          );
        }),
      ],
    );
  }
}
