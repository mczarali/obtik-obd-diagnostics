import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/obtik_controller.dart';

/// Ana ekran üst durum çubuğu:
/// Sol Üst: Ayarlar + güncel Türkiye akaryakıt fiyatları özeti.
/// Sağ Üst: Aktif araç adı, bağlantı LED'i (Yeşil/Kırmızı), '+' araç yönetim ikonu
/// ve gerekirse sarı "ECU Optimize Et (Doğru Seçeneğe Bağlan)" açılır uyarısı.
class TopStatusBar extends StatefulWidget {
  const TopStatusBar({
    super.key,
    required this.controller,
    required this.onOpenFuelSettings,
    required this.onOpenVehicleManager,
  });

  final ObtikController controller;
  final VoidCallback onOpenFuelSettings;
  final VoidCallback onOpenVehicleManager;

  @override
  State<TopStatusBar> createState() => _TopStatusBarState();
}

class _TopStatusBarState extends State<TopStatusBar> {
  bool _vehicleMenuExpanded = false;

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.controller.activeVehicle;
    final prices = widget.controller.fuelPrices;
    final isConnected = widget.controller.isConnected;
    final showOptimizeBanner = vehicle != null && !vehicle.ecuOptimized;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Sol Üst: Ayarlar ve Türkiye Yakıt Fiyatları
            Flexible(
              flex: 5,
              child: InkWell(
                key: const Key('top_left_fuel_settings_button'),
                onTap: widget.onOpenFuelSettings,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF23324D)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.tune_rounded,
                        size: 17,
                        color: ObtikTheme.electricCyan,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Ayarlar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: ObtikTheme.textPrimary,
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'B:${prices.benzinTl.toStringAsFixed(2)} • M:${prices.motorinTl.toStringAsFixed(2)} • L:${prices.lpgTl.toStringAsFixed(2)} ₺',
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 9.8,
                                  color: ObtikTheme.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Sağ Üst: Aktif Araç + LED + '+' İkonu
            Flexible(
              flex: 6,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: ObtikTheme.surfaceCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: showOptimizeBanner
                          ? ObtikTheme.warningAmber.withValues(alpha: 0.7)
                          : const Color(0xFF23324D),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        key: const Key('obd_status_led'),
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: isConnected
                              ? ObtikTheme.emeraldMint
                              : ObtikTheme.criticalRed,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (isConnected
                                      ? ObtikTheme.emeraldMint
                                      : ObtikTheme.criticalRed)
                                  .withValues(alpha: 0.65),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: InkWell(
                          key: const Key('top_right_vehicle_name_button'),
                          onTap: () {
                            if (vehicle == null) {
                              widget.onOpenVehicleManager();
                              return;
                            }
                            setState(() {
                              _vehicleMenuExpanded = !_vehicleMenuExpanded;
                            });
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    vehicle?.displayTitle ?? 'Araç Seçilmedi',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: ObtikTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _vehicleMenuExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: ObtikTheme.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        key: const Key('top_right_add_vehicle_button'),
                        onTap: widget.onOpenVehicleManager,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: ObtikTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 17,
                            color: ObtikTheme.electricCyan,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_vehicleMenuExpanded && vehicle != null) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ObtikTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF2B3E61)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Seçili Araç: ${vehicle.displayTitle} (${vehicle.year}) • ${vehicle.effectiveCostFuelType.labelTurkish}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aktif ECU: ${vehicle.selectedEcu}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: ObtikTheme.textMuted,
                  ),
                ),
                if (showOptimizeBanner) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    key: const Key('ecu_optimize_yellow_banner'),
                    onTap: () async {
                      await widget.controller.optimizeActiveVehicleEcu();
                      if (!mounted) return;
                      setState(() => _vehicleMenuExpanded = false);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: ObtikTheme.warningAmber,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: ObtikTheme.obsidianBg,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'ECU Optimize Et (Doğru Seçeneğe Bağlan)',
                              style: TextStyle(
                                color: ObtikTheme.obsidianBg,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: ObtikTheme.obsidianBg,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
