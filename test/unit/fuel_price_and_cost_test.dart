import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_cost_engine.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('FuelPriceService İnternet Güncelleme ve Manuel Fiyat Testleri', () {
    test('İnternetten JSON yakıt fiyatlarını başarıyla günceller ve kaydeder',
        () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      final mockClient = MockClient((req) async {
        return http.Response(
          '{"success":true,"data":[{"city":"İstanbul","prices":{"benzin":46.15,"motorin":46.80,"lpg":24.10}}]}',
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = FuelPriceService(
        database: db,
        logger: DiagnosticLogger(),
        httpClient: mockClient,
      );

      final result = await service.refreshFromInternet();
      expect(result.fetchedFromNetwork, isTrue);
      expect(result.prices.benzinTl, closeTo(46.15, 0.001));
      expect(result.prices.motorinTl, closeTo(46.80, 0.001));
      expect(result.prices.lpgTl, closeTo(24.10, 0.001));

      final reloaded = await service.loadPrices();
      expect(reloaded.benzinTl, closeTo(46.15, 0.001));

      await db.close();
    });

    test('Ağ hatasında kullanıcının manuel girdiği pompa fiyatları korunur',
        () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      final failingClient = MockClient((req) async => http.Response('Err', 503));

      final service = FuelPriceService(
        database: db,
        logger: DiagnosticLogger(),
        httpClient: failingClient,
      );

      await service.setManualPrice(fuelType: FuelType.lpg, newPriceTl: 25.40);
      final result = await service.refreshFromInternet();

      expect(result.fetchedFromNetwork, isFalse);
      expect(result.prices.lpgTl, closeTo(25.40, 0.001));
      expect(result.prices.isManualLpg, isTrue);

      await expectLater(
        () => service.setManualPrice(fuelType: FuelType.benzin, newPriceTl: -5),
        throwsArgumentError,
      );

      await db.close();
    });
  });

  group('FuelCostEngine Sürekli Birikimli TL Maliyet Testleri', () {
    test('MAF üzerinden yakıt debisi hesaplanır ve fiyat değişiminde eski TL korunur',
        () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      await db.upsertVehicle(
        id: 'veh-lpg',
        make: 'Fiat',
        model: 'Linea',
        year: 2014,
        engineCode: '350A1000',
        engineName: '1.4 Fire',
        fuelType: 'Benzin',
        hasLpg: true,
        selectedEcu: 'IAW 5SF8',
        isActive: true,
      );

      final engine = FuelCostEngine(database: db);
      final flow = FuelCostEngine.estimateFuelFlowLitersPerHour(
        mafGramsPerSec: 12.0,
        fuelType: FuelType.lpg,
      );
      expect(flow, greaterThan(4.0));

      // 1. dilim: 1 saat sabit 5.0 L/saat, 80 km/saat hız, 24.00 TL/L -> 120.00 TL
      final first = await engine.recordDriveSlice(
        vehicleId: 'veh-lpg',
        elapsed: const Duration(hours: 1),
        speedKmh: 80.0,
        fuelFlowLitersPerHour: 5.0,
        currentFuelPriceTl: 24.0,
      );
      expect(first.accumulatedTl, closeTo(120.0, 0.01));

      // Fiyat 26.00 TL/L olduğunda 30 dk (2.5 L, 40 km) -> 120 + 65 = 185.00 TL
      final second = await engine.recordDriveSlice(
        vehicleId: 'veh-lpg',
        elapsed: const Duration(minutes: 30),
        speedKmh: 80.0,
        fuelFlowLitersPerHour: 5.0,
        currentFuelPriceTl: 26.0,
      );
      expect(second.accumulatedTl, closeTo(185.0, 0.01));
      expect(second.accumulatedKm, closeTo(120.0, 0.01));

      await db.close();
    });
  });
}
