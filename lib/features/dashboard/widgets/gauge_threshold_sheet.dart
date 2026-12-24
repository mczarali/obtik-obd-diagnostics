import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../models/dashboard_models.dart';
import '../services/dashboard_alert_engine.dart';

/// Herhangi bir göstergeye dokunulduğunda açılan Min/Max ve Sesli İkaz ayar penceresi.
/// En üstte araca özgü tavsiye edilen sınır notunu gösterir.
class GaugeThresholdSheet extends StatefulWidget {
  const GaugeThresholdSheet({
    super.key,
    required this.config,
    this.alertEngine = const DashboardAlertEngine(),
  });

  final GaugeConfig config;
  final DashboardAlertEngine alertEngine;

  static Future<GaugeConfig?> show(
    BuildContext context, {
    required GaugeConfig config,
  }) {
    return showModalBottomSheet<GaugeConfig>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => GaugeThresholdSheet(config: config),
    );
  }

  @override
  State<GaugeThresholdSheet> createState() => _GaugeThresholdSheetState();
}

class _GaugeThresholdSheetState extends State<GaugeThresholdSheet> {
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;
  late bool _audioEnabled;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final cfg = widget.config;
    _minCtrl = TextEditingController(
      text: cfg.userMinThreshold?.toStringAsFixed(cfg.decimals) ?? '',
    );
    _maxCtrl = TextEditingController(
      text: cfg.userMaxThreshold?.toStringAsFixed(cfg.decimals) ?? '',
    );
    _audioEnabled = cfg.audioAlertEnabled;
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  double? _parseOptional(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  void _submit() {
    final minRaw = _minCtrl.text.trim();
    final maxRaw = _maxCtrl.text.trim();
    final parsedMin = _parseOptional(minRaw);
    final parsedMax = _parseOptional(maxRaw);

    if (minRaw.isNotEmpty && parsedMin == null) {
      setState(() => _errorText = 'Geçerli bir minimum değer girin.');
      return;
    }
    if (maxRaw.isNotEmpty && parsedMax == null) {
      setState(() => _errorText = 'Geçerli bir maksimum değer girin.');
      return;
    }
    if (parsedMin != null && parsedMax != null && parsedMin >= parsedMax) {
      setState(
        () => _errorText = 'Minimum sınır, maksimum sınırdan küçük olmalıdır.',
      );
      return;
    }

    Navigator.of(context).pop(
      widget.config.copyWith(
        userMinThreshold: parsedMin,
        clearUserMin: parsedMin == null,
        userMaxThreshold: parsedMax,
        clearUserMax: parsedMax == null,
        audioAlertEnabled: _audioEnabled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final offsets = widget.alertEngine.resolveOffsets(cfg);
    final unitSuffix = cfg.unit.isEmpty ? '' : ' ${cfg.unit}';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${cfg.titleTurkish} — Eşik Ayarı',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (cfg.recommendedNoteTurkish.isNotEmpty)
                Container(
                  key: const Key('threshold_recommended_note'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ObtikTheme.electricCyan.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: ObtikTheme.electricCyan.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: ObtikTheme.electricCyan,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          cfg.recommendedNoteTurkish,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ObtikTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('threshold_min_input'),
                      controller: _minCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Min Sınır$unitSuffix',
                        hintText: 'İsteğe bağlı',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('threshold_max_input'),
                      controller: _maxCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Max Sınır$unitSuffix',
                        hintText: cfg.recommendedMaxLimit?.toStringAsFixed(
                          cfg.decimals,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Kademeli Uyarı: Üst sınıra ${offsets.orangeOffset.toStringAsFixed(cfg.decimals)}$unitSuffix kala Turuncu, ${offsets.redOffset.toStringAsFixed(cfg.decimals)}$unitSuffix kala Kırmızı olur; sınıra ulaşınca Sesli İkaz seçiliyse uyarı sesi çalar.',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: ObtikTheme.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const Key('threshold_audio_checkbox'),
                contentPadding: EdgeInsets.zero,
                value: _audioEnabled,
                onChanged: (v) => setState(() => _audioEnabled = v ?? false),
                title: const Text(
                  'Sesli İkaz',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Belirlediğiniz üst veya alt sınıra ulaşıldığında sesli uyarı ver.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: ObtikTheme.textMuted,
                  ),
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 4),
                Text(
                  _errorText!,
                  style: const TextStyle(
                    color: ObtikTheme.criticalText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Vazgeç'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('threshold_apply_button'),
                      onPressed: _submit,
                      child: const Text('Uygula'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
