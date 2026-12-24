import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import '../../obd/transport/session_recorder.dart';

/// Geliştirici / teşhis amaçlı açılıp kapatılabilen canlı ham AT/Hex TX-RX konsolu
/// ve JSONL oturum kayıt/dışa aktarma penceresi.
class DiagnosticConsoleSheet extends StatefulWidget {
  const DiagnosticConsoleSheet({
    super.key,
    required this.controller,
  });

  final ObtikController controller;

  static Future<void> show(
    BuildContext context, {
    required ObtikController controller,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.82,
        child: DiagnosticConsoleSheet(controller: controller),
      ),
    );
  }

  @override
  State<DiagnosticConsoleSheet> createState() => _DiagnosticConsoleSheetState();
}

class _DiagnosticConsoleSheetState extends State<DiagnosticConsoleSheet> {
  SessionLogDirection? _filter;
  StreamSubscription<SessionLogEntry>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.controller.activeSessionRecorder?.entryStream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final recorder = widget.controller.activeSessionRecorder;
        final all = recorder?.entries ?? const <SessionLogEntry>[];
        final filtered = _filter == null
            ? all
            : all.where((e) => e.direction == _filter).toList(growable: false);

        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.terminal_rounded,
                      color: ObtikTheme.electricCyan,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Canlı TX/RX Teşhis Konsolu (JSONL)',
                        style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      key: const Key('console_pause_toggle_btn'),
                      tooltip: recorder?.isPaused == true ? 'Devam Et' : 'Duraklat',
                      onPressed: () {
                        if (recorder == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Aktif oturum kaydı yok; önce bir adaptöre bağlanın.',
                              ),
                            ),
                          );
                          return;
                        }
                        recorder.setPaused(!recorder.isPaused);
                        setState(() {});
                      },
                      icon: Icon(
                        recorder?.isPaused == true
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                      ),
                    ),
                    IconButton(
                      tooltip: 'JSONL Kopyala',
                      key: const Key('console_export_jsonl_btn'),
                      onPressed: () async {
                        if (recorder == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Kopyalanacak oturum kaydı yok; önce bir adaptöre bağlanın.',
                              ),
                            ),
                          );
                          return;
                        }
                        await Clipboard.setData(
                          ClipboardData(text: recorder.exportJsonl()),
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Obtik oturum JSONL kaydı panoya kopyalandı (Replay Fixture uyumlu).',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_all_rounded),
                    ),
                    IconButton(
                      key: const Key('console_close_btn'),
                      tooltip: 'Kapat',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      label: Text('Tümü (${all.length})'),
                      selected: _filter == null,
                      onSelected: (_) => setState(() => _filter = null),
                    ),
                    ChoiceChip(
                      label: const Text('TX'),
                      selected: _filter == SessionLogDirection.tx,
                      onSelected: (_) =>
                          setState(() => _filter = SessionLogDirection.tx),
                    ),
                    ChoiceChip(
                      label: const Text('RX'),
                      selected: _filter == SessionLogDirection.rx,
                      onSelected: (_) =>
                          setState(() => _filter = SessionLogDirection.rx),
                    ),
                    ChoiceChip(
                      label: const Text('Olay'),
                      selected: _filter == SessionLogDirection.event,
                      onSelected: (_) =>
                          setState(() => _filter = SessionLogDirection.event),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'Henüz ham TX/RX kaydı yok. Bir adaptöre bağlanıp tarama yapın.',
                          style: TextStyle(color: ObtikTheme.textMuted),
                        ),
                      )
                    : ListView.builder(
                        key: const Key('diagnostic_console_list'),
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final e = filtered[filtered.length - 1 - idx];
                          final color = switch (e.direction) {
                            SessionLogDirection.tx => ObtikTheme.electricCyan,
                            SessionLogDirection.rx => ObtikTheme.emeraldMint,
                            SessionLogDirection.event => ObtikTheme.warningAmber,
                          };
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '[${e.direction.name.toUpperCase()}] ${e.raw.replaceAll('\r', ' ↵ ')}',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11.5,
                                color: color,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
