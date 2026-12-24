import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('TL yakıt sayacı fiyat değişiminde birikimi korur ve sadece Sıfırla ile sıfırlanır',
      () async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );

    await db.upsertVehicle(
      id: 'v-c4',
      make: 'Citroën',
      model: 'C4',
      year: 2016,
      engineCode: 'DV6FD',
      engineName: '1.6 HDi',
      fuelType: 'Motorin',
      hasLpg: false,
      selectedEcu: 'Bosch EDC17C60',
      isActive: true,
    );

    // 1. Fiyat: 45 TL/L iken 2.0 L (40 km) tüketim -> 90.0 TL
    final step1 = await db.addIncrementalFuelConsumption(
      vehicleId: 'v-c4',
      deltaLiters: 2.0,
      deltaKm: 40.0,
      currentUnitPriceTl: 45.0,
    );
    expect(step1.accumulatedTl, closeTo(90.0, 0.001));

    // Fiyat 50 TL/L'ye güncellendi; yeni 1.5 L (30 km) tüketim -> 90 + 75 = 165.0 TL
    final step2 = await db.addIncrementalFuelConsumption(
      vehicleId: 'v-c4',
      deltaLiters: 1.5,
      deltaKm: 30.0,
      currentUnitPriceTl: 50.0,
    );
    expect(step2.accumulatedTl, closeTo(165.0, 0.001));
    expect(step2.accumulatedLiters, closeTo(3.5, 0.001));
    expect(step2.accumulatedKm, closeTo(70.0, 0.001));

    // Açık Sıfırla çağrısı
    final afterReset = await db.resetFuelLedger('v-c4');
    expect(afterReset.accumulatedTl, 0.0);
    expect(afterReset.lastResetAt, isNotNull);

    await db.close();
  });

  test('Araç silme yalnızca hedef aracın verilerini siler, diğer araçları ve fiyatları korur',
      () async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );

    await db.upsertFuelPrice(
      fuelType: 'Benzin',
      pricePerLiter: 44.50,
      isManualOverride: true,
    );
    await db.upsertFuelPrice(
      fuelType: 'LPG',
      pricePerLiter: 23.10,
      isManualOverride: false,
    );

    await db.upsertVehicle(
      id: 'v-1',
      make: 'Fiat',
      model: 'Linea',
      year: 2014,
      engineCode: '350A1000',
      engineName: '1.4 Fire',
      fuelType: 'Benzin',
      hasLpg: true,
      selectedEcu: 'Marelli IAW 5SF8',
      isActive: true,
    );
    await db.upsertVehicle(
      id: 'v-2',
      make: 'Honda',
      model: 'Civic',
      year: 2019,
      engineCode: 'R16B1',
      engineName: '1.6 i-VTEC',
      fuelType: 'Benzin',
      hasLpg: false,
      selectedEcu: 'Keihin PGM-FI',
      isActive: false,
    );

    await db.addIncrementalFuelConsumption(
      vehicleId: 'v-1',
      deltaLiters: 4.0,
      deltaKm: 50.0,
      currentUnitPriceTl: 23.10,
    );
    await db.addIncrementalFuelConsumption(
      vehicleId: 'v-2',
      deltaLiters: 3.0,
      deltaKm: 45.0,
      currentUnitPriceTl: 44.50,
    );

    await db.deleteVehicleCompletely('v-1');

    final vehicles = await db.listVehicles();
    expect(vehicles.length, 1);
    expect(vehicles.first['id'], 'v-2');

    expect(await db.getFuelLedger('v-1'), isNull);
    final v2Ledger = await db.getFuelLedger('v-2');
    expect(v2Ledger, isNotNull);
    expect(v2Ledger!.accumulatedTl, closeTo(133.5, 0.001));

    final prices = await db.listFuelPrices();
    expect(prices.length, 2);

    await db.close();
  });

  test('Mevcut araç üzerinde upsertVehicle çağrısı TL defterini, DTC geçmişini ve created_at tarihini silmez',
      () async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );

    await db.upsertVehicle(
      id: 'v-persist',
      make: 'Renault',
      model: 'Megane',
      year: 2018,
      engineCode: 'K9K',
      engineName: '1.5 dCi',
      fuelType: 'Motorin',
      hasLpg: false,
      selectedEcu: 'Continental SID310',
      isActive: true,
    );

    final beforeRow = (await db.listVehicles()).first;
    final originalCreatedAt = beforeRow['created_at'] as String;

    await db.addIncrementalFuelConsumption(
      vehicleId: 'v-persist',
      deltaLiters: 3.0,
      deltaKm: 60.0,
      currentUnitPriceTl: 45.0,
    );
    await db.recordDtcScanBatch(
      vehicleId: 'v-persist',
      entries: [(code: 'P1400', status: 'active')],
    );

    // Araç profili tekrar upsert edildiğinde (ör. ECU optimize edildi / aktif seçildi)
    await db.upsertVehicle(
      id: 'v-persist',
      make: 'Renault',
      model: 'Megane',
      year: 2018,
      engineCode: 'K9K',
      engineName: '1.5 dCi',
      fuelType: 'Motorin',
      hasLpg: false,
      selectedEcu: 'Bosch EDC17C84',
      detectedEcu: 'Bosch EDC17C84',
      ecuOptimized: true,
      isActive: true,
    );

    final afterRow = (await db.listVehicles()).first;
    expect(afterRow['created_at'], originalCreatedAt);
    expect(afterRow['selected_ecu'], 'Bosch EDC17C84');

    final ledger = await db.getFuelLedger('v-persist');
    expect(ledger, isNotNull);
    expect(ledger!.accumulatedTl, closeTo(135.0, 0.001));

    final dtcs = await db.listVehicleDtcHistory('v-persist');
    expect(dtcs.length, 1);
    expect(dtcs.first.code, 'P1400');

    await db.close();
  });
}
