import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/obtik_controller.dart';

/// Kontak kapansa, bağlantı kopsa veya uygulama yeniden açılsa dahi sıfırlanmayan
/// kalıcı TL yakıt tüketim maliyeti kartı. Yalnızca "Sıfırla" butonuyla sıfırlanır.
class TlFuelCostCard extends StatelessWidget {
  const TlFuelCostCard({
    super.key,
    required this.controller,
  });

  final ObtikController controller;

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ObtikTheme.surfaceElevated,
        title: const Text('Yakıt Sayacını Sıfırla'),
        content: const Text(
          'Birikmiş TL yakıt maliyeti sayacı sıfırlanacaktır. Onaylıyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            key: const Key('confirm_reset_tl_button'),
            style: FilledButton.styleFrom(
              backgroundColor: ObtikTheme.criticalFill,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.resetActiveFuelLedger();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledger = controller.activeFuelLedger;
    final vehicle = controller.activeVehicle;
    final unitPrice = controller.activeFuelUnitPriceTl;
    final fuelLabel = vehicle?.effectiveCostFuelType.labelTurkish;
    final headerText = vehicle == null
        ? 'Toplam Yakıt Maliyeti • Araç Seçilmedi'
        : 'Toplam Yakıt Maliyeti • $fuelLabel (${unitPrice.toStringAsFixed(2)} ₺/L)';

    final totalTl = ledger?.accumulatedTl ?? 0.0;
    final totalKm = ledger?.accumulatedKm ?? 0.0;
    final avgTlPerKm = ledger?.averageTlPerKm ?? 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ObtikTheme.emeraldMint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.payments_outlined,
                color: ObtikTheme.emeraldMint,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      headerText,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ObtikTheme.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${totalTl.toStringAsFixed(2)} TL',
                        key: const Key('tl_cost_total_text'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: ObtikTheme.emeraldMint,
                        ),
                      ),
                      Text(
                        '${avgTlPerKm.toStringAsFixed(2)} TL/km • ${totalKm.toStringAsFixed(1)} km',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              key: const Key('tl_cost_reset_button'),
              onPressed: vehicle == null ? null : () => _confirmReset(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: ObtikTheme.warningAmber,
                side: BorderSide(
                  color: ObtikTheme.warningAmber.withValues(alpha: 0.5),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
              ),
              child: const Text(
                'Sıfırla',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
