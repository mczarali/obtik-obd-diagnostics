import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../models/dashboard_models.dart';

/// Normal Mod — "Sürüş Ekonomisini Puanla" 1–10 sonuç penceresi.
class EcoScoreDialog extends StatelessWidget {
  const EcoScoreDialog({
    super.key,
    required this.evaluation,
  });

  final EcoScoreEvaluation evaluation;

  static Future<void> show(
    BuildContext context, {
    required EcoScoreEvaluation evaluation,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => EcoScoreDialog(evaluation: evaluation),
    );
  }

  @override
  Widget build(BuildContext context) {
    final score = evaluation.score;
    final accent = score >= 7
        ? ObtikTheme.emeraldMint
        : (score >= 4 ? ObtikTheme.warningAmber : const Color(0xFFEF4444));

    return AlertDialog(
      backgroundColor: ObtikTheme.surfaceElevated,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Row(
        children: [
          Icon(Icons.eco_rounded, color: ObtikTheme.emeraldMint),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sürüş Ekonomisi Puanı',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.16),
                border: Border.all(color: accent, width: 3),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$score / 10',
                      key: const Key('eco_score_value_text'),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              evaluation.badgeTitleTurkish,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              evaluation.messageTurkish,
              key: const Key('eco_score_message_text'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: ObtikTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ObtikTheme.surfaceCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 8,
                alignment: WrapAlignment.spaceEvenly,
                children: [
                  _stat('Ort. Gaz', '%${evaluation.avgThrottlePct.toStringAsFixed(0)}'),
                  _stat('Ort. Devir', evaluation.avgRpm.toStringAsFixed(0)),
                  _stat('Akıcı Sürüş', '%${evaluation.smoothDrivingPct.toStringAsFixed(0)}'),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          key: const Key('eco_score_close_button'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tamam'),
        ),
      ],
    );
  }

  Widget _stat(String label, String val) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: ObtikTheme.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
