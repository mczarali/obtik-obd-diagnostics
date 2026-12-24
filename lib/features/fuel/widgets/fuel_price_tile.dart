import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../fuel_price_service.dart';

/// Tekil yakıt türü fiyat satırı; dokunulduğunda manuel fiyat düzenlemeyi açar.
class FuelPriceTile extends StatelessWidget {
  const FuelPriceTile({
    super.key,
    required this.fuelType,
    required this.priceTl,
    required this.isManual,
    required this.accentColor,
    required this.onTap,
  });

  final FuelType fuelType;
  final double priceTl;
  final bool isManual;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: ObtikTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.local_gas_station_rounded,
                color: accentColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fuelType.labelTurkish,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    isManual
                        ? 'Elle girilen pompa fiyatı'
                        : 'Otomatik güncel fiyat',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: ObtikTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${priceTl.toStringAsFixed(2)} TL/L',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.edit_outlined,
              size: 16,
              color: ObtikTheme.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
