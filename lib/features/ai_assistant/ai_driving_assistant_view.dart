import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../core/logging/turkish_error_formatter.dart';
import '../../core/widgets/obtik_brand_logo.dart';
import 'models/driving_assistant_models.dart';

/// Sürüş Esnasında Test (Driving Test) ve Canlı Analiz Asistanı tam işlevsel ekranı.
///
/// - Gerçek zamanlı kronometre, mesafe/hız/devir/hararet/yük/akü/0–60/0–100 metrikleri,
///   Başlat / Duraklat / Devam Et / Bitir ve Kaydet / Sıfırla yaşam döngüsü.
/// - Canlı Analiz Asistanı: Çevrimiçi Gemini API (sıfır-israf kapılı) + API anahtarı yok,
///   ağ hatası veya çevrimdışı durumlarda açık Türkçe durum mesajlı yerel kural tabanlı yedek.
/// - Ekrandan çıkıldığında veya bağlantı koptuğunda tüm zamanlayıcılar sızıntısız durdurulur.
class AiDrivingAssistantView extends StatefulWidget {
  const AiDrivingAssistantView({
    super.key,
    required this.controller,
    this.isOfflinePassive = false,
    this.onOfflineObdAreaTap,
  });

  final ObtikController controller;
  final bool isOfflinePassive;
  final VoidCallback? onOfflineObdAreaTap;

  @override
  State<AiDrivingAssistantView> createState() => _AiDrivingAssistantViewState();
}

class _AiDrivingAssistantViewState extends State<AiDrivingAssistantView> {
  final TextEditingController _questionController = TextEditingController();
  bool _isFinishing = false;

  static const List<String> _quickQuestions = <String>[
    'Motor ısısı ve şarj normal mi?',
    'Yakıt karışımı ve LPG durumu nasıl?',
    'Parça değişimi gerekiyor mu?',
  ];

  @override
  void dispose() {
    // Ekrandan çıkıldığında aktif sürüş testi zamanlayıcısını ve canlı sensör polling'ini
    // sızıntı veya setState-after-dispose hatası olmadan temizce durdur.
    if (widget.controller.drivingTest.isRunning) {
      widget.controller.pauseDrivingTest(
        notify: false,
        reasonTurkish: 'Ekrandan çıkıldığı için sürüş testi duraklatıldı.',
      );
    }
    widget.controller.stopLivePolling(clearSnapshot: false, notify: false);
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _submitQuestion([String? overrideText]) async {
    if (widget.controller.isAssistantBusy) return;
    final text = (overrideText ?? _questionController.text).trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen bir soru yazın veya yukarıdaki hızlı sorulardan birini seçin.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    if (overrideText == null) {
      _questionController.clear();
    }
    await widget.controller.askLiveAssistantQuestion(text);
  }

  Future<void> _finishAndNotify() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    try {
      final record = await widget.controller.finishDrivingTest();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sürüş testi kaydedildi (${record.formattedDuration} • ${record.distanceKm.toStringAsFixed(2)} km).',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sürüş testi kaydedilemedi: ${TurkishErrorFormatter.format(e)}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isFinishing = false);
    }
  }

  Future<void> _copyAssistantReport(ObtikController ctrl) async {
    final buf = StringBuffer()
      ..writeln('${ObtikBrand.fullAppName} — Canlı Analiz ve Sürüş Raporu')
      ..writeln('Araç: ${ctrl.activeVehicle?.displayTitle ?? "Genel Profil"}')
      ..writeln('Sürüş Süresi: ${ctrl.drivingTest.metrics.formattedElapsed}')
      ..writeln(
        'Mesafe: ${ctrl.drivingTest.metrics.distanceKm.toStringAsFixed(2)} km',
      );
    for (final msg in ctrl.assistantMessages) {
      buf.writeln('\n[${msg.isUser ? "Soru" : "Obtik Asistan"}] ${msg.text}');
      for (final rec in msg.recommendationsTurkish) {
        buf.writeln('  • $rec');
      }
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Obtik canlı analiz raporu panoya kopyalandı.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final isOffline = widget.isOfflinePassive || !ctrl.isConnected;
        final metrics = ctrl.drivingTest.metrics;
        final snap = ctrl.liveTelemetrySnapshot;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // === 1. BÖLÜM: SÜRÜŞ ESNASINDA TEST ===
            GestureDetector(
              key: widget.isOfflinePassive
                  ? const Key('passive_menu_tap_area')
                  : null,
              behavior: HitTestBehavior.opaque,
              onTap: widget.isOfflinePassive ? widget.onOfflineObdAreaTap : null,
              child: IgnorePointer(
                ignoring: isOffline,
                child: Opacity(
                  opacity: isOffline ? 0.44 : 1.0,
                  child: _buildDrivingTestCard(ctrl, metrics, snap, isOffline),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // === 2. BÖLÜM: CANLI ANALİZ ASİSTANI (Çevrimiçi + Çevrimdışı Yerel Motor) ===
            _buildAssistantCard(ctrl),
            if (ctrl.driveSessions.isNotEmpty) ...[
              const SizedBox(height: 14),
              _buildSavedSessionsCard(ctrl.driveSessions),
            ],
          ],
        );
      },
    );
  }

  Widget _buildDrivingTestCard(
    ObtikController ctrl,
    DrivingTestMetrics m,
    dynamic snap,
    bool isOffline,
  ) {
    final phaseColor = switch (m.phase) {
      DrivingTestPhase.running => ObtikTheme.emeraldMint,
      DrivingTestPhase.paused => ObtikTheme.warningAmber,
      DrivingTestPhase.completed => ObtikTheme.electricCyan,
      DrivingTestPhase.idle => ObtikTheme.textMuted,
    };

    String fmt(double? v, String unit, {int decimals = 0}) {
      if (v == null) return '--';
      return '${v.toStringAsFixed(decimals)} $unit'.trim();
    }

    return Card(
      key: const Key('driving_test_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.route_rounded,
                  color: ObtikTheme.emeraldMint,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Sürüş Esnasında Test',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                  ),
                ),
                Container(
                  key: const Key('driving_test_phase_badge'),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: phaseColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: phaseColor.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    '${m.phase.labelTurkish} • ${m.formattedElapsed}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: phaseColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Canlı sürüş verilerinizi (devir, hız, hararet, yük, voltaj, ivmelenme) örneklendirir ve sürüş sonunda kalıcı rapor üretir.',
              style: TextStyle(
                fontSize: 12,
                color: ObtikTheme.textMuted,
                height: 1.35,
              ),
            ),
            if (m.statusNoteTurkish != null) ...[
              const SizedBox(height: 10),
              Container(
                key: const Key('driving_test_status_note'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: ObtikTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: phaseColor.withValues(alpha: 0.45)),
                ),
                child: Text(
                  m.statusNoteTurkish!,
                  style: const TextStyle(fontSize: 11.5, height: 1.3),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _metricTile('Devir', fmt(m.latestRpm, 'RPM'), ObtikTheme.electricCyan),
                _metricTile('Hız', fmt(m.latestSpeedKmh, 'km/s'), ObtikTheme.emeraldMint),
                _metricTile('Motor Suyu', fmt(m.latestCoolantTempC, '°C'), ObtikTheme.warningAmber),
                _metricTile('Motor Yükü', fmt(m.latestLoadPct, '%'), const Color(0xFF38BDF8)),
                _metricTile(
                  'Akü / Şarj',
                  fmt(m.latestBatteryVoltage ?? ctrl.obdEngine.ecuIdentity?.batteryVoltage, 'V', decimals: 1),
                  const Color(0xFFA78BFA),
                ),
                _metricTile('Mesafe', '${m.distanceKm.toStringAsFixed(2)} km', ObtikTheme.emeraldMint),
                _metricTile('Maks Hız', '${m.maxSpeedKmh.toStringAsFixed(0)} km/s', ObtikTheme.textPrimary),
                _metricTile('Maks Devir', '${m.maxRpm.toStringAsFixed(0)} RPM', ObtikTheme.textPrimary),
                if (m.zeroTo60Seconds != null)
                  _metricTile(
                    '0–60 km/s',
                    '${m.zeroTo60Seconds!.toStringAsFixed(1)} sn',
                    ObtikTheme.warningAmber,
                  ),
                if (m.zeroTo100Seconds != null)
                  _metricTile(
                    '0–100 km/s',
                    '${m.zeroTo100Seconds!.toStringAsFixed(1)} sn',
                    ObtikTheme.criticalText,
                  ),
                _metricTile('Örnek', '${m.sampleCount}', ObtikTheme.textMuted),
                _metricTile(
                  'Uyarı',
                  '${m.warningCount}',
                  m.warningCount > 0 ? ObtikTheme.warningAmber : ObtikTheme.emeraldMint,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (m.phase == DrivingTestPhase.idle ||
                    m.phase == DrivingTestPhase.completed)
                  FilledButton.icon(
                    key: const Key('driving_test_start_button'),
                    onPressed: isOffline ? null : ctrl.startDrivingTest,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Sürüş Analizini Başlat'),
                  ),
                if (m.phase == DrivingTestPhase.running)
                  OutlinedButton.icon(
                    key: const Key('driving_test_pause_button'),
                    onPressed: isOffline ? null : () => ctrl.pauseDrivingTest(),
                    icon: const Icon(Icons.pause_rounded),
                    label: const Text('Duraklat'),
                  ),
                if (m.phase == DrivingTestPhase.paused)
                  FilledButton.icon(
                    key: const Key('driving_test_resume_button'),
                    onPressed: isOffline ? null : ctrl.resumeDrivingTest,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Devam Et'),
                  ),
                if (m.phase == DrivingTestPhase.running ||
                    m.phase == DrivingTestPhase.paused)
                  FilledButton.icon(
                    key: const Key('driving_test_finish_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: ObtikTheme.emeraldMint,
                      foregroundColor: ObtikTheme.obsidianBg,
                    ),
                    onPressed: _finishAndNotify,
                    icon: const Icon(Icons.flag_rounded),
                    label: const Text('Bitir ve Kaydet'),
                  ),
                if (m.phase != DrivingTestPhase.idle)
                  TextButton.icon(
                    key: const Key('driving_test_reset_button'),
                    onPressed: ctrl.resetDrivingTest,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Sıfırla'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile(String label, String value, Color accent) {
    return Container(
      width: 102,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: ObtikTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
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

  Widget _buildAssistantCard(ObtikController ctrl) {
    final lastResult = ctrl.lastAssistantResult;
    final busy = ctrl.isAssistantBusy;
    final hasApiKey = ctrl.aiConfig?.hasApiKey ?? false;

    return Card(
      key: const Key('live_analysis_assistant_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: ObtikTheme.electricCyan,
                  size: 22,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Canlı Analiz Asistanı',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                  ),
                ),
                Container(
                  key: const Key('assistant_mode_chip'),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (hasApiKey
                            ? ObtikTheme.electricCyan
                            : ObtikTheme.warningAmber)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    hasApiKey ? 'Yapay Zekâ Hazır' : 'Yerel Motor',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: hasApiKey
                          ? ObtikTheme.electricCyan
                          : ObtikTheme.warningAmber,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Canlı sensör, arıza kodu ve sürüş verilerini sıkıştırarak değerlendirir; internet veya API anahtarı yoksa yerel kural tabanlı teşhis yedeğiyle çalışır.',
              style: TextStyle(
                fontSize: 12,
                color: ObtikTheme.textMuted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const Key('assistant_analyze_button'),
                  onPressed: busy ? null : () => ctrl.requestLiveAssistantAnalysis(),
                  icon: busy
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.analytics_outlined, size: 18),
                  label: Text(
                    lastResult == null ? 'Canlı Veriyi Analiz Et' : 'Önerileri Yenile',
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('assistant_summary_button'),
                  onPressed: busy ? null : () => ctrl.requestDriveSummaryAnalysis(),
                  icon: const Icon(Icons.summarize_outlined, size: 18),
                  label: const Text('Sürüş Özeti Çıkar'),
                ),
                if (ctrl.assistantMessages.isNotEmpty) ...[
                  OutlinedButton.icon(
                    key: const Key('assistant_copy_report_button'),
                    onPressed: busy ? null : () => _copyAssistantReport(ctrl),
                    icon: const Icon(Icons.copy_all_rounded, size: 17),
                    label: const Text('Raporu Kopyala'),
                  ),
                  TextButton(
                    key: const Key('assistant_clear_button'),
                    onPressed: busy ? null : ctrl.clearAssistantMessages,
                    child: const Text('Temizle'),
                  ),
                ],
              ],
            ),
            if (lastResult != null) ...[
              const SizedBox(height: 10),
              Container(
                key: const Key('assistant_status_banner'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: (lastResult.source == AssistantAnalysisSource.remoteGemini
                          ? ObtikTheme.emeraldMint
                          : ObtikTheme.warningAmber)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (lastResult.source == AssistantAnalysisSource.remoteGemini
                            ? ObtikTheme.emeraldMint
                            : ObtikTheme.warningAmber)
                        .withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      lastResult.source == AssistantAnalysisSource.remoteGemini
                          ? Icons.cloud_done_outlined
                          : Icons.offline_bolt_outlined,
                      size: 17,
                      color: lastResult.source == AssistantAnalysisSource.remoteGemini
                          ? ObtikTheme.emeraldMint
                          : ObtikTheme.warningAmber,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lastResult.statusBannerTurkish,
                        style: const TextStyle(fontSize: 11.5, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(_quickQuestions.length, (i) {
                return ActionChip(
                  key: Key('assistant_quick_q_$i'),
                  label: Text(
                    _quickQuestions[i],
                    style: const TextStyle(fontSize: 11),
                  ),
                  onPressed: busy ? null : () => _submitQuestion(_quickQuestions[i]),
                );
              }),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('assistant_question_input'),
                    controller: _questionController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitQuestion(),
                    decoration: const InputDecoration(
                      hintText: 'Canlı veriler hakkında soru sor...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const Key('assistant_send_question_button'),
                  tooltip: 'Gönder',
                  onPressed: busy ? null : () => _submitQuestion(),
                  icon: const Icon(Icons.send_rounded, size: 19),
                ),
              ],
            ),
            if (ctrl.assistantMessages.isNotEmpty) ...[
              const SizedBox(height: 12),
              Column(
                key: const Key('assistant_response_list'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: ctrl.assistantMessages.map(_buildChatBubble).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(AssistantChatMessage msg) {
    final isUser = msg.isUser;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: isUser
            ? ObtikTheme.electricCyan.withValues(alpha: 0.14)
            : ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUser
              ? ObtikTheme.electricCyan.withValues(alpha: 0.45)
              : ObtikTheme.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isUser
                ? 'Soru'
                : (msg.source?.labelTurkish ?? 'Canlı Analiz Asistanı'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isUser
                  ? ObtikTheme.electricCyan
                  : ObtikTheme.emeraldMint,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            msg.text,
            style: const TextStyle(fontSize: 12.5, height: 1.4),
          ),
          if (msg.recommendationsTurkish.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Öncelikli Kontrol Adımları:',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: ObtikTheme.warningAmber,
              ),
            ),
            const SizedBox(height: 3),
            for (final rec in msg.recommendationsTurkish)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '• $rec',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: ObtikTheme.textMuted,
                    height: 1.35,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSavedSessionsCard(List<DriveSessionRecord> sessions) {
    return Card(
      key: const Key('driving_test_history_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kaydedilen Sürüş Testleri',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 8),
            for (final s in sessions.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        size: 18,
                        color: ObtikTheme.electricCyan,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${s.formattedDuration} • ${s.distanceKm.toStringAsFixed(2)} km • ${s.fuelCostTl.toStringAsFixed(2)} TL',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (s.ecoScore != null)
                        Text(
                          'Eko ${s.ecoScore}/10',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: ObtikTheme.emeraldMint,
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
}
