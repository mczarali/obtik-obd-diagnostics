import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/obtik_controller.dart';
import 'vehicle_profile.dart';
import 'widgets/vehicle_wizard_sheet.dart';

/// Sağ üstteki '+' ikonundan açılan Araç Ekle / Araç Çıkar yönetim penceresi.
class VehicleQuickSheet extends StatelessWidget {
  const VehicleQuickSheet({
    super.key,
    required this.controller,
  });

  final ObtikController controller;

  static Future<void> show(
    BuildContext context, {
    required ObtikController controller,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ObtikTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VehicleQuickSheet(controller: controller),
    );
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    VehicleProfile vehicle,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ObtikTheme.surfaceElevated,
        title: const Text('Aracı Kaldır'),
        content: const Text(
          'Bu araç kaldırıldığında araca dair tüm veriler silinecektir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            key: const Key('confirm_delete_vehicle_button'),
            style: FilledButton.styleFrom(
              backgroundColor: ObtikTheme.criticalFill,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.removeVehicle(vehicle.id);
    }
  }

  Future<void> _openCatalogWizard(BuildContext context) async {
    final created = await VehicleWizardSheet.show(context);
    if (created != null) {
      await controller.addVehicle(created, makeActive: true);
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final list = controller.vehicles;
        final activeId = controller.activeVehicle?.id;

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.72,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Araç Yönetimi',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        key: const Key('sheet_add_vehicle_button'),
                        onPressed: () => _openCatalogWizard(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Araç Ekle'),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        key: const Key('close_vehicle_sheet_button'),
                        tooltip: 'Kapat',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Kayıtlı araç bulunmuyor. "Araç Ekle" butonundan Türkiye araç kataloğundan aracınızı seçebilirsiniz.',
                        style: TextStyle(color: ObtikTheme.textMuted),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: list.length,
                        itemBuilder: (_, idx) {
                          final v = list[idx];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: ObtikTheme.surfaceElevated,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: v.id == activeId
                                      ? ObtikTheme.electricCyan
                                      : const Color(0xFF23324D),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                onTap: () async {
                                  await controller.selectActiveVehicle(v.id);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                                leading: Icon(
                                  Icons.directions_car_filled_rounded,
                                  color: v.id == activeId
                                      ? ObtikTheme.electricCyan
                                      : ObtikTheme.textMuted,
                                ),
                                title: Text(
                                  v.displayTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${v.effectiveCostFuelType.labelTurkish} • ${v.selectedEcu}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: ObtikTheme.textMuted,
                                  ),
                                ),
                                trailing: IconButton(
                                  key: Key('delete_vehicle_${v.id}'),
                                  tooltip: 'Araç Çıkar',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: ObtikTheme.criticalText,
                                  ),
                                  onPressed: () => _confirmAndDelete(context, v),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
