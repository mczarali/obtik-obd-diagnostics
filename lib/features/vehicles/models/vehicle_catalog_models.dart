import '../../../obd/models/obd_protocol.dart';
import '../../fuel/fuel_price_service.dart';

/// Bir motor seçeneği için uyumlu ECU donanım/protokol tanımı.
class EcuOption {
  const EcuOption({
    required this.id,
    required this.name,
    required this.manufacturer,
    required this.protocol,
    required this.calIdPrefixes,
    this.ecuAddress = '7E8',
    this.marketProbabilityWeight = 1.0,
    this.notesTurkish = '',
  });

  final String id;
  final String name;
  final String manufacturer;
  final ObdProtocol protocol;
  final List<String> calIdPrefixes;
  final String ecuAddress;
  final double marketProbabilityWeight;
  final String notesTurkish;
}

/// Seçili aracın fabrika çıkışı teknik özellik kartı (Aracıma Dair Bilgiler).
class VehicleTechnicalSpecs {
  const VehicleTechnicalSpecs({
    required this.fuelTankLiters,
    required this.lengthMm,
    required this.widthMm,
    required this.heightMm,
    required this.groundClearanceMm,
    required this.curbWeightKg,
    required this.displacementCc,
    required this.horsepowerHp,
    required this.torkNm,
    required this.batteryCapacityAh,
    required this.batteryCca,
    required this.oilViscosity,
    required this.oilCapacityLiters,
    required this.recommendedCoolantTempC,
    required this.tireDimension,
    required this.frontTirePressureBar,
    required this.rearTirePressureBar,
    required this.fuelSystemDescription,
    this.isTurbocharged = false,
  });

  final double fuelTankLiters;
  final int lengthMm;
  final int widthMm;
  final int heightMm;
  final int groundClearanceMm;
  final int curbWeightKg;
  final int displacementCc;
  final int horsepowerHp;
  final int torkNm;
  final int batteryCapacityAh;
  final int batteryCca;
  final String oilViscosity;
  final double oilCapacityLiters;
  final int recommendedCoolantTempC;
  final String tireDimension;
  final double frontTirePressureBar;
  final double rearTirePressureBar;
  final String fuelSystemDescription;
  final bool isTurbocharged;
}

/// Katalogdaki tek bir motor + yıl aralığı + teknik veri + ECU grubu.
class CatalogEngineVariant {
  const CatalogEngineVariant({
    required this.id,
    required this.engineName,
    required this.engineCode,
    required this.minYear,
    required this.maxYear,
    required this.fuelType,
    required this.specs,
    required this.compatibleEcus,
  });

  final String id;
  final String engineName;
  final String engineCode;
  final int minYear;
  final int maxYear;
  final FuelType fuelType;
  final VehicleTechnicalSpecs specs;
  final List<EcuOption> compatibleEcus;

  bool supportsYear(int year) => year >= minYear && year <= maxYear;

  /// "Bilmiyorum" seçildiğinde Türkiye pazarında istatistiksel olarak en yaygın ECU'yu döner.
  EcuOption get mostProbableTurkishEcu {
    if (compatibleEcus.isEmpty) {
      return const EcuOption(
        id: 'generic-obd2',
        name: 'Standart OBD-II Otomatik ECU',
        manufacturer: 'Genel',
        protocol: ObdProtocol.auto,
        calIdPrefixes: [],
      );
    }
    var best = compatibleEcus.first;
    for (final ecu in compatibleEcus) {
      if (ecu.marketProbabilityWeight > best.marketProbabilityWeight) {
        best = ecu;
      }
    }
    return best;
  }
}

/// Katalogdaki bir model tanımı (ör. Fiat Linea, Citroën C4, Ford Transit Courier).
class CatalogModelEntry {
  const CatalogModelEntry({
    required this.id,
    required this.make,
    required this.model,
    required this.vehicleClassTurkish,
    required this.variants,
  });

  final String id;
  final String make;
  final String model;
  final String vehicleClassTurkish; // "Binek Otomobil" | "Hafif Ticari" | "SUV / Crossover"
  final List<CatalogEngineVariant> variants;

  List<int> get availableYears {
    final years = <int>{};
    for (final v in variants) {
      for (var y = v.minYear; y <= v.maxYear; y++) {
        years.add(y);
      }
    }
    final sorted = years.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  List<CatalogEngineVariant> variantsForYear(int year) =>
      variants.where((v) => v.supportsYear(year)).toList();
}
