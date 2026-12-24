import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../app/obtik_controller.dart';
import 'models/vehicle_catalog_models.dart';
import 'services/vehicle_catalog_service.dart';
import 'vehicle_quick_sheet.dart';

/// "Aracıma Dair Bilgiler" ekranı — seçili aracın yakıt deposu, boyutları,
/// ağırlık, motor kodu, OEM akü, yağ, önerilen motor suyu sıcaklığı ve lastik
/// basınç değerlerini yapılandırılmış kartlarda sunar (çevrimdışı tam erişim).
class VehicleSpecsPage extends StatelessWidget {
  const VehicleSpecsPage({
    super.key,
    required this.controller,
    this.catalogService = const VehicleCatalogService(),
  });

  final ObtikController controller;
  final VehicleCatalogService catalogService;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final vehicle = controller.activeVehicle;
        if (vehicle == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Aracıma Dair Bilgiler')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.directions_car_outlined,
                      size: 42,
                      color: ObtikTheme.electricCyan,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Teknik bilgileri görmek için bir araç seçin veya ekleyin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ObtikTheme.textMuted),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const Key('vehicle_specs_add_vehicle_button'),
                      onPressed: () => VehicleQuickSheet.show(
                        context,
                        controller: controller,
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Araç Ekle'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final matched = catalogService.findTechnicalSpecsForProfile(vehicle);
        final VehicleTechnicalSpecs? specs = matched?.variant.specs;
        final vehicleClass =
            matched?.model.vehicleClassTurkish ?? 'Binek Otomobil';

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Aracıma Dair Bilgiler',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeaderBanner(
                  vehicle.displayTitle,
                  vehicle.year,
                  vehicleClass,
                  vehicle.effectiveCostFuelType.labelTurkish,
                  vehicle.selectedEcu,
                ),
                const SizedBox(height: 14),
                if (specs == null)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Bu araç özel profil olarak eklendiği için katalog teknik föyü sınırlıdır.',
                        style: TextStyle(color: ObtikTheme.textMuted),
                      ),
                    ),
                  )
                else ...[
                  _buildSpecSection(
                    title: 'Motor ve Yakıt Sistemi',
                    icon: Icons.engineering_rounded,
                    accent: ObtikTheme.electricCyan,
                    rows: [
                      ('Motor Kodu', vehicle.engineCode),
                      (
                        'Silindir Hacmi',
                        specs.displacementCc > 0
                            ? '${specs.displacementCc} cc'
                            : 'Elektrikli Tahrik',
                      ),
                      (
                        'Motor Gücü / Tork',
                        '${specs.horsepowerHp} BG / ${specs.torkNm} Nm',
                      ),
                      ('Yakıt Sistemi', specs.fuelSystemDescription),
                      (
                        'Tavsiye Edilen Motor Suyu Sıcaklığı',
                        '${specs.recommendedCoolantTempC} °C',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildSpecSection(
                    title: 'Boyutlar, Ağırlık ve Depo',
                    icon: Icons.straighten_rounded,
                    accent: ObtikTheme.emeraldMint,
                    rows: [
                      (
                        'Yakıt Deposu Kapasitesi',
                        specs.fuelTankLiters > 0
                            ? '${specs.fuelTankLiters.toStringAsFixed(0)} Litre'
                            : 'Batarya Paketi',
                      ),
                      (
                        'Uzunluk',
                        '${(specs.lengthMm / 1000).toStringAsFixed(2)} m (${specs.lengthMm} mm)',
                      ),
                      (
                        'Genişlik',
                        '${(specs.widthMm / 1000).toStringAsFixed(2)} m (${specs.widthMm} mm)',
                      ),
                      (
                        'Yükseklik',
                        '${(specs.heightMm / 1000).toStringAsFixed(2)} m (${specs.heightMm} mm)',
                      ),
                      ('Yerden Yükseklik', '${specs.groundClearanceMm} mm'),
                      ('Boş Ağırlık', '${specs.curbWeightKg} kg'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildSpecSection(
                    title: 'Akü (OEM), Yağ ve Lastik Değerleri',
                    icon: Icons.battery_charging_full_rounded,
                    accent: ObtikTheme.warningAmber,
                    rows: [
                      (
                        'Fabrika Çıkışı (OEM) Akü',
                        '${specs.batteryCapacityAh} Ah • ${specs.batteryCca} CCA',
                      ),
                      ('Motor Yağı Viskozitesi', specs.oilViscosity),
                      (
                        'Motor Yağı Kapasitesi',
                        specs.oilCapacityLiters > 0
                            ? '${specs.oilCapacityLiters.toStringAsFixed(1)} Litre'
                            : 'Uygulanmaz',
                      ),
                      ('Önerilen Lastik Ölçüsü', specs.tireDimension),
                      (
                        'Ön / Arka Lastik Basıncı',
                        'Ön ${specs.frontTirePressureBar.toStringAsFixed(1)} bar • Arka ${specs.rearTirePressureBar.toStringAsFixed(1)} bar',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeaderBanner(
    String title,
    int year,
    String vehicleClass,
    String fuelLabel,
    String ecuName,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF152238), Color(0xFF0E1626)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2B3E61)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _chip('$year Model'),
              _chip(vehicleClass),
              _chip(fuelLabel),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Aktif ECU: $ecuName',
            style: const TextStyle(
              fontSize: 12,
              color: ObtikTheme.electricCyan,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ObtikTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFF2B3E61)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildSpecSection({
    required String title,
    required IconData icon,
    required Color accent,
    required List<(String, String)> rows,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(color: Color(0xFF23324D), height: 1),
            const SizedBox(height: 8),
            ...rows.map(
              (pair) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        pair.$1,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: ObtikTheme.textMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 6,
                      child: Text(
                        pair.$2,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
