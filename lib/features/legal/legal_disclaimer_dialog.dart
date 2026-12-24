import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// Açılışta ve her OBD-II bağlantı girişiminde gösterilen zorunlu yasal uyarı penceresi.
/// Geri tuşu veya boşluğa dokunma ile kapatılamaz; yalnızca Kabul Et veya Reddet ile yanıtlanır.
class LegalDisclaimerDialog extends StatelessWidget {
  const LegalDisclaimerDialog({
    super.key,
    required this.isConnectionGate,
  });

  final bool isConnectionGate;

  /// Zorunlu Sorumluluk Reddi onay penceresini açar.
  /// Kabul Et -> true, Reddet -> false döner.
  static Future<bool> show(
    BuildContext context, {
    bool isConnectionGate = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => LegalDisclaimerDialog(
        isConnectionGate: isConnectionGate,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: ObtikTheme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF2B3E61)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ObtikTheme.warningAmber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: ObtikTheme.warningAmber,
                size: 24,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Sorumluluk Reddi ve Güvenlik Uyarısı',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: ObtikTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isConnectionGate)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ObtikTheme.electricCyan.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: ObtikTheme.electricCyan.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Text(
                    'OBD-II bağlantısı başlatmadan önce güvenlik ve teşhis şartlarını onaylamanız gerekir.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: ObtikTheme.electricCyan,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              _buildPillar(
                icon: Icons.traffic_outlined,
                accent: ObtikTheme.criticalRed,
                title: '1. Trafik ve Can Güvenliği',
                body:
                    'Bu uygulamayı araç sürerken kullanmak ve ekrana bakmak ciddi trafik kazalarına yol açabilir. Uygulamayı yalnızca trafiğe kapalı güvenli alanlarda veya cihazı yan koltuktaki bir yolcunun kontrol etmesi koşuluyla kullanın. Trafik kurallarını, kendi can güvenliğinizi ve diğer insanların hayatını asla tehlikeye atmayın.',
              ),
              const SizedBox(height: 12),
              _buildPillar(
                icon: Icons.build_circle_outlined,
                accent: ObtikTheme.warningAmber,
                title: '2. Teşhis ve Yetkili Servis Sorumluluğu',
                body:
                    'Uygulama tarafından sunulan tüm sensör verileri, gösterge değerleri, arıza tahminleri, yapay zekâ analizleri ve bakım tavsiyeleri yalnızca bilgilendirme amaçlı varsayımlardır. Kesin arıza tespiti, güvenlik doğrulaması ve onarım işlemleri için mutlaka bir yetkili servise başvurulmalıdır.',
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('disclaimer_reject_button'),
                  onPressed: () => Navigator.of(context).pop(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ObtikTheme.criticalRed,
                    side: const BorderSide(color: ObtikTheme.criticalRed),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text(
                    'Reddet',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const Key('disclaimer_accept_button'),
                  onPressed: () => Navigator.of(context).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: ObtikTheme.emeraldMint,
                    foregroundColor: ObtikTheme.obsidianBg,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text(
                    'Kabul Et',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPillar({
    required IconData icon,
    required Color accent,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ObtikTheme.obsidianBg.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: ObtikTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
