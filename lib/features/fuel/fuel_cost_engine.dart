import '../../core/storage/local_database.dart';
import '../live_sensors/models/live_sensor_models.dart';
import 'fuel_price_service.dart';

/// Canlı yakıt debisi hesaplama kaynağı.
enum FuelRateSource {
  ecuDirect015E('ECU Doğrudan Debi (015E)'),
  mafStoich0110('MAF Hava Akışı (0110)'),
  speedDensityMap010B('MAP / Hız-Yoğunluk Tahmini'),
  dfcoZero('Kompresyon Kesme (DFCO)'),
  engineOff('Motor Durgun'),
  unavailable('Veri Yok');

  const FuelRateSource(this.labelTurkish);
  final String labelTurkish;
}

/// Canlı hız ve yakıt debisinden (veya MAF / Speed-Density üzerinden) artımlı yakıt tüketimi,
/// TL/km maliyeti ve sıfırlanmayan toplam TL maliyet sayacını yönetir.
class FuelCostEngine {
  FuelCostEngine({required this._database});

  final LocalDatabase _database;

  /// MAF hava akışı (g/s) verisinden yakıt akış debisi (L/saat) kestirimi yapar.
  /// Araç 015E (Yakıt Debisi) PID'ini desteklemiyorsa deterministik stokiyometrik hesap kullanır.
  static double estimateFuelFlowLitersPerHour({
    required double mafGramsPerSec,
    required FuelType fuelType,
  }) {
    if (mafGramsPerSec <= 0) return 0.0;
    final (afr, densityGramsPerLiter) = switch (fuelType) {
      FuelType.benzin || FuelType.hibrit => (14.7, 745.0),
      FuelType.motorin => (18.5, 835.0),
      FuelType.lpg => (15.5, 540.0),
      FuelType.elektrik => (1.0, 1000.0),
    };
    if (fuelType == FuelType.elektrik) return 0.0;
    return (mafGramsPerSec * 3600.0) / (afr * densityGramsPerLiter);
  }

  /// Eski MAP tabanlı (MAF ve 015E olmayan) araçlar için ideal gaz yasası ile
  /// tahmini hava akışı (g/s) hesaplar.
  static double estimateMafFromSpeedDensity({
    required double mapKpa,
    required double iatC,
    required double rpm,
    required int displacementCc,
    required PowertrainCalibrationClass powertrain,
    double? egrPct,
  }) {
    if (mapKpa <= 5 || rpm < 300 || displacementCc <= 0 || powertrain == PowertrainCalibrationClass.electric) {
      return 0.0;
    }
    final vdLiters = displacementCc / 1000.0;
    final tempKelvin = (iatC + 273.15).clamp(210.0, 420.0);
    final ve = switch (powertrain) {
      PowertrainCalibrationClass.turboDiesel =>
        0.90 * (1.0 - ((egrPct ?? 0.0).clamp(0.0, 85.0) / 100.0) * 0.45),
      PowertrainCalibrationClass.turboGasoline => mapKpa >= 100.0 ? 0.90 : 0.82,
      PowertrainCalibrationClass.naGasoline ||
      PowertrainCalibrationClass.lpgGasoline =>
        rpm < 1200 ? 0.78 : (rpm <= 4500 ? 0.85 : 0.80),
      PowertrainCalibrationClass.electric => 0.0,
    };
    return 0.0290305 * (mapKpa * vdLiters * rpm * ve) / tempKelvin;
  }

  /// Katman 1 (015E + LPG düzeltmesi) -> Katman 2 (MAF + yük ölçekli Dizel AFR)
  /// -> Katman 3 (MAP/Hız-Yoğunluk) sırasıyla canlı yakıt debisini (L/saat) belirler.
  static ({double litersPerHour, FuelRateSource source}) resolveLiveFuelRate({
    required FuelType effectiveFuelType,
    required PowertrainCalibrationClass powertrain,
    required bool hasLpg,
    int displacementCc = 1598,
    double? directFuelFlow015E,
    double? maf0110,
    double? map010B,
    double? iat010F,
    double? rpm010C,
    double? speed010D,
    double? load0104,
    double? throttle0111,
    double? coolant0105,
    double? lambda0144,
    double? loopStatus0103,
    double? egr012C,
    double? pedalD0149,
  }) {
    if (effectiveFuelType == FuelType.elektrik ||
        powertrain == PowertrainCalibrationClass.electric) {
      return (litersPerHour: 0.0, source: FuelRateSource.engineOff);
    }
    if (rpm010C != null && rpm010C < 300) {
      return (litersPerHour: 0.0, source: FuelRateSource.engineOff);
    }

    final speed = speed010D ?? 0.0;
    final rpm = rpm010C ?? 0.0;
    final load = load0104 ?? 25.0;
    final throttle = throttle0111 ?? 20.0;

    // Katman 1: Doğrudan ECU Yakıt Debisi (015E)
    if (directFuelFlow015E != null &&
        directFuelFlow015E >= 0.0 &&
        directFuelFlow015E <= 120.0) {
      final isLpgActive = (hasLpg || effectiveFuelType == FuelType.lpg) &&
          (coolant0105 == null || coolant0105 >= 35.0);
      final adjusted =
          isLpgActive ? directFuelFlow015E * 1.22 : directFuelFlow015E;
      return (litersPerHour: adjusted, source: FuelRateSource.ecuDirect015E);
    }

    // Yokuş aşağı yakıt kesme (DFCO) kontrolü
    if (speed >= 15.0 && rpm >= 1300.0) {
      if (powertrain == PowertrainCalibrationClass.turboDiesel) {
        if ((pedalD0149 != null && pedalD0149 < 2.0) || load <= 8.0) {
          return (litersPerHour: 0.0, source: FuelRateSource.dfcoZero);
        }
      } else {
        final closedDfco = loopStatus0103 == 4 && throttle <= 18.0;
        final coastDfco = load <= 12.0 && throttle <= 16.0;
        if (closedDfco || coastDfco) {
          return (litersPerHour: 0.0, source: FuelRateSource.dfcoZero);
        }
      }
    }

    double computeFromMaf(double mafGs) {
      final isLpgWarm = (hasLpg || effectiveFuelType == FuelType.lpg) &&
          (coolant0105 == null || coolant0105 >= 35.0);
      if (effectiveFuelType == FuelType.motorin ||
          powertrain == PowertrainCalibrationClass.turboDiesel) {
        final double dieselAfr;
        if (lambda0144 != null && lambda0144 >= 1.05 && lambda0144 <= 2.0) {
          dieselAfr = 14.5 * lambda0144;
        } else if (load0104 != null) {
          dieselAfr = load >= 25.0
              ? 26.0 - ((load.clamp(25.0, 100.0) - 25.0) / 75.0) * 8.0
              : 42.0 - (load.clamp(0.0, 25.0) / 25.0) * 16.0;
        } else {
          dieselAfr = speed < 3.0 ? 36.0 : 22.0;
        }
        return (mafGs * 3600.0) / (dieselAfr * 835.0);
      }

      final clampedLambda = (lambda0144 != null &&
              lambda0144 >= 0.72 &&
              lambda0144 <= 1.25)
          ? lambda0144
          : 1.0;
      if (isLpgWarm) {
        return (mafGs * 3600.0) / ((15.5 * clampedLambda) * 540.0);
      }
      return (mafGs * 3600.0) / ((14.7 * clampedLambda) * 745.0);
    }

    // Katman 2: MAF (0110)
    if (maf0110 != null && maf0110 > 0.2 && maf0110 <= 450.0) {
      return (
        litersPerHour: computeFromMaf(maf0110),
        source: FuelRateSource.mafStoich0110,
      );
    }

    // Katman 3: Speed-Density (010B MAP + 010F IAT + 010C RPM + hacim)
    if (map010B != null && map010B >= 12.0 && rpm010C != null && rpm010C >= 300) {
      final estMaf = estimateMafFromSpeedDensity(
        mapKpa: map010B,
        iatC: iat010F ?? 30.0,
        rpm: rpm010C,
        displacementCc: displacementCc > 0 ? displacementCc : 1598,
        powertrain: powertrain,
        egrPct: egr012C,
      );
      if (estMaf > 0) {
        return (
          litersPerHour: computeFromMaf(estMaf),
          source: FuelRateSource.speedDensityMap010B,
        );
      }
    }

    return (litersPerHour: 0.0, source: FuelRateSource.unavailable);
  }

  /// Geçen süre dilimindeki yakıt ve mesafeyi mevcut yakıt fiyatıyla TL sayacına ekler.
  /// Önceki birikim ASLA sıfırlanmaz; fiyat değiştiğinde yeni harcama yeni fiyattan eklenir.
  Future<TlFuelLedgerRecord> recordDriveSlice({
    required String vehicleId,
    required Duration elapsed,
    required double speedKmh,
    required double fuelFlowLitersPerHour,
    required double currentFuelPriceTl,
  }) async {
    final hours = elapsed.inMilliseconds / 3600000.0;
    if (hours <= 0) {
      final current = await _database.getFuelLedger(vehicleId);
      return current ??
          TlFuelLedgerRecord(
            vehicleId: vehicleId,
            accumulatedTl: 0,
            accumulatedLiters: 0,
            accumulatedKm: 0,
            lastUnitPrice: currentFuelPriceTl,
            updatedAt: DateTime.now(),
          );
    }

    final deltaLiters = (fuelFlowLitersPerHour.clamp(0.0, 200.0)) * hours;
    final deltaKm = (speedKmh.clamp(0.0, 320.0)) * hours;

    return _database.addIncrementalFuelConsumption(
      vehicleId: vehicleId,
      deltaLiters: deltaLiters,
      deltaKm: deltaKm,
      currentUnitPriceTl: currentFuelPriceTl,
    );
  }

  /// Anlık hız ve yakıt debisinden anlık TL/km maliyetini hesaplar.
  static double computeInstantTlPerKm({
    required double speedKmh,
    required double fuelFlowLitersPerHour,
    required double unitPriceTl,
  }) {
    if (speedKmh < 3.0) return 0.0;
    final litersPerKm = fuelFlowLitersPerHour / speedKmh;
    return litersPerKm * unitPriceTl;
  }

  Future<TlFuelLedgerRecord?> loadLedger(String vehicleId) =>
      _database.getFuelLedger(vehicleId);

  Future<TlFuelLedgerRecord> resetLedger(String vehicleId) =>
      _database.resetFuelLedger(vehicleId);
}
