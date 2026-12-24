import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../services/ecu_verification_service.dart';

/// OBD-II bağlantısı kurulduğunda araç üzerinde daha doğru bir ECU donanımı
/// tespit edildiğinde kullanıcıya sunulan otomatik geçiş onay penceresi.
class EcuMismatchDialog extends StatelessWidget {
  const EcuMismatchDialog({
    super.key,
    required this.verification,
  });

  final EcuVerificationResult verification;

  static Future<bool> show(
    BuildContext context, {
    required EcuVerificationResult verification,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EcuMismatchDialog(verification: verification),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final detected = verification.detectedEcu;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: ObtikTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: ObtikTheme.electricCyan.withValues(alpha: 0.45),
        ),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ObtikTheme.electricCyan.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.memory_rounded,
              color: ObtikTheme.electricCyan,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'ECU Doğrulaması',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aracınıza takılı olan ECU\'yu tespit ettim. Aracınızın doğru ECU\'suna bağlanacağım.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          if (detected != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ObtikTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2B3E61)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detected.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ObtikTheme.electricCyan,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    verification.reasonTurkish,
                    style: const TextStyle(
                      fontSize: 12,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        OutlinedButton(
          key: const Key('ecu_mismatch_reject_button'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Reddet'),
        ),
        FilledButton(
          key: const Key('ecu_mismatch_accept_button'),
          style: FilledButton.styleFrom(
            backgroundColor: ObtikTheme.emeraldMint,
            foregroundColor: ObtikTheme.obsidianBg,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(
            'Kabul Et',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
      ),
    );
  }
}
