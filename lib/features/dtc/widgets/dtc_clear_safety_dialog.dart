import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';

/// Mod 04 / fiziksel UDS 0x14 Arıza Silme işlemi öncesi kullanıcıya riskleri ve
/// koşulları açıklayan, fiziksel güvenlik onay kutulu çift aşamalı onay penceresi.
class DtcClearSafetyDialog extends StatefulWidget {
  const DtcClearSafetyDialog({
    super.key,
    required this.activeCount,
    required this.pendingCount,
    required this.permanentCount,
    this.requireExplicitCheckbox = true,
    this.hasSecurityGatewayLocked = false,
  });

  final int activeCount;
  final int pendingCount;
  final int permanentCount;
  final bool requireExplicitCheckbox;
  final bool hasSecurityGatewayLocked;

  static Future<bool> show(
    BuildContext context, {
    required int activeCount,
    required int pendingCount,
    required int permanentCount,
    bool requireExplicitCheckbox = true,
    bool hasSecurityGatewayLocked = false,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DtcClearSafetyDialog(
        activeCount: activeCount,
        pendingCount: pendingCount,
        permanentCount: permanentCount,
        requireExplicitCheckbox: requireExplicitCheckbox,
        hasSecurityGatewayLocked: hasSecurityGatewayLocked,
      ),
    );
    return res ?? false;
  }

  @override
  State<DtcClearSafetyDialog> createState() => _DtcClearSafetyDialogState();
}

class _DtcClearSafetyDialogState extends State<DtcClearSafetyDialog> {
  late bool _parkedIgnitionConfirmed = !widget.requireExplicitCheckbox;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        key: const Key('dtc_clear_confirm_dialog'),
        backgroundColor: ObtikTheme.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: ObtikTheme.criticalRed.withValues(alpha: 0.55),
          ),
        ),
        title: const Row(
          children: [
            Icon(Icons.delete_sweep_rounded, color: ObtikTheme.criticalText),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Arıza Hafızasını Temizle',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Silinecek kayıt: ${widget.activeCount} Aktif, ${widget.pendingCount} Bekleyen kod.',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ObtikTheme.warningAmber,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 12),
              _ruleItem(
                icon: Icons.build_circle_outlined,
                color: ObtikTheme.electricCyan,
                text:
                    'Arıza silme komutu (Mod 04 / UDS 0x14) arızalı parçayı fiziksel olarak tamir etmez; sorun devam ediyorsa arıza lambası tekrar yanacaktır.',
              ),
              const SizedBox(height: 8),
              _ruleItem(
                icon: Icons.fact_check_outlined,
                color: ObtikTheme.warningAmber,
                text:
                    'Dondurulmuş Kare ve TÜVTÜRK emisyon hazırlık monitörleri sıfırlanır. Muayene öncesi tüm testlerin tamamlanması için sürüş döngüsü gerekir.',
              ),
              if (widget.permanentCount > 0) ...[
                const SizedBox(height: 8),
                _ruleItem(
                  icon: Icons.lock_clock_outlined,
                  color: ObtikTheme.criticalText,
                  text:
                      'Mevcut ${widget.permanentCount} adet Kalıcı (Mod 0A) arıza kodu kullanıcı tarafından silinemez; ancak sorun giderilip sürüş döngüsü tamamlanınca ECU siler.',
                ),
              ],
              if (widget.hasSecurityGatewayLocked) ...[
                const SizedBox(height: 8),
                _ruleItem(
                  icon: Icons.shield_outlined,
                  color: ObtikTheme.warningAmber,
                  text:
                      'Güvenlik Geçidi (SGW/SFD) tespit edilen modüller silme komutunu reddedebilir; her ECU sonucu ayrı raporlanacaktır.',
                ),
              ],
              const SizedBox(height: 10),
              CheckboxListTile(
                key: const Key('dtc_clear_parked_checkbox'),
                value: _parkedIgnitionConfirmed,
                onChanged: (v) =>
                    setState(() => _parkedIgnitionConfirmed = v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Araç park halinde, motor kapalı, kontak açık',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('dtc_clear_cancel_button'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton.icon(
            key: const Key('dtc_clear_confirm_button'),
            style: FilledButton.styleFrom(
              backgroundColor: ObtikTheme.criticalFill,
              foregroundColor: Colors.white,
            ),
            onPressed: _parkedIgnitionConfirmed
                ? () => Navigator.of(context).pop(true)
                : null,
            icon: const Icon(Icons.cleaning_services_rounded, size: 18),
            label: const Text('Evet, Hafızayı Temizle'),
          ),
        ],
      ),
    );
  }

  Widget _ruleItem({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12.2, height: 1.38),
            ),
          ),
        ],
      ),
    );
  }
}
