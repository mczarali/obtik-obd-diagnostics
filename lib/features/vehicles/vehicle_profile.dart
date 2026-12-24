import '../fuel/fuel_price_service.dart';

/// Uygulamada aktif veya kayıtlı bir araç profili.
class VehicleProfile {
  const VehicleProfile({
    required this.id,
    required this.make,
    required this.model,
    required this.year,
    required this.engineCode,
    required this.engineName,
    required this.fuelType,
    required this.hasLpg,
    required this.selectedEcu,
    this.detectedEcu,
    this.ecuOptimized = true,
    this.isActive = false,
  });

  final String id;
  final String make;
  final String model;
  final int year;
  final String engineCode;
  final String engineName;
  final FuelType fuelType;
  final bool hasLpg;
  final String selectedEcu;
  final String? detectedEcu;
  final bool ecuOptimized;
  final bool isActive;

  /// Sağ üst başlıkta gösterilen kısa araç adı (ör. Citroën C4 1.6 HDi).
  String get displayTitle => '$make $model $engineName';

  /// Aktif yakıt maliyeti hesabında kullanılacak yakıt türü.
  /// Benzinli araçta LPG işaretliyse otomatik olarak LPG fiyatını baz alır.
  FuelType get effectiveCostFuelType =>
      (fuelType == FuelType.benzin && hasLpg) ? FuelType.lpg : fuelType;

  VehicleProfile copyWith({
    String? id,
    String? make,
    String? model,
    int? year,
    String? engineCode,
    String? engineName,
    FuelType? fuelType,
    bool? hasLpg,
    String? selectedEcu,
    String? detectedEcu,
    bool? ecuOptimized,
    bool? isActive,
  }) {
    return VehicleProfile(
      id: id ?? this.id,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      engineCode: engineCode ?? this.engineCode,
      engineName: engineName ?? this.engineName,
      fuelType: fuelType ?? this.fuelType,
      hasLpg: hasLpg ?? this.hasLpg,
      selectedEcu: selectedEcu ?? this.selectedEcu,
      detectedEcu: detectedEcu ?? this.detectedEcu,
      ecuOptimized: ecuOptimized ?? this.ecuOptimized,
      isActive: isActive ?? this.isActive,
    );
  }

  factory VehicleProfile.fromRow(Map<String, Object?> row) {
    return VehicleProfile(
      id: row['id'] as String,
      make: row['make'] as String,
      model: row['model'] as String,
      year: (row['year'] as num).toInt(),
      engineCode: row['engine_code'] as String,
      engineName: row['engine_name'] as String,
      fuelType: FuelType.fromLabel(row['fuel_type'] as String? ?? 'Benzin'),
      hasLpg: ((row['has_lpg'] as int?) ?? 0) == 1,
      selectedEcu: row['selected_ecu'] as String,
      detectedEcu: row['detected_ecu'] as String?,
      ecuOptimized: ((row['ecu_optimized'] as int?) ?? 1) == 1,
      isActive: ((row['is_active'] as int?) ?? 0) == 1,
    );
  }
}
