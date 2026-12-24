import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_cost_engine.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/live_sensors/models/live_sensor_models.dart';
import 'package:obtik/features/live_sensors/services/sensor_coherence_analyzer.dart';
import 'package:obtik/features/live_sensors/services/vehicle_sensor_range_service.dart';
import 'package:obtik/features/vehicles/models/vehicle_catalog_models.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/simulator/simulated_vehicle_profile.dart';
import 'package:obtik/obd/simulator/virtual_elm327_simulator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

VehicleProfile _makeVehicle({
  required String id,
  required String make,
  required String model,
  required String engineName,
  required FuelType fuelType,
  bool hasLpg = false,
}) {
  return VehicleProfile(
    id: id,
    make: make,
    model: model,
    year: 2018,
    engineCode: 'TEST01',
    engineName: engineName,
    fuelType: fuelType,
    hasLpg: hasLpg,
    selectedEcu: 'Test ECU',
    detectedEcu: 'Test ECU',
    ecuOptimized: true,
    isActive: true,
  );
}

VehicleTechnicalSpecs _makeSpecs({
  int displacementCc = 1598,
  int recommendedCoolantTempC = 90,
  bool isTurbocharged = false,
}) {
  return VehicleTechnicalSpecs(
    fuelTankLiters: 50,
    lengthMm: 4330,
    widthMm: 1790,
    heightMm: 1490,
    groundClearanceMm: 150,
    curbWeightKg: 1280,
    displacementCc: displacementCc,
    horsepowerHp: 110,
    torkNm: 200,
    batteryCapacityAh: 60,
    batteryCca: 540,
    oilViscosity: '5W-30',
    oilCapacityLiters: 4.2,
    recommendedCoolantTempC: recommendedCoolantTempC,
    tireDimension: '205/55 R16',
    frontTirePressureBar: 2.3,
    rearTirePressureBar: 2.2,
    fuelSystemDescription: 'Enjeksiyon',
    isTurbocharged: isTurbocharged,
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('VehicleSensorRangeService araca/LPG özel aralık testleri', () {
    const service = VehicleSensorRangeService();

    test('Marka termostat profili: BMW 105°C ideal iken Honda 103°C uyarısı verir', () {
      final bmw = _makeVehicle(
        id: 'bmw',
        make: 'BMW',
        model: '320i',
        engineName: '2.0 Turbo Benzinli',
        fuelType: FuelType.benzin,
      );
      final bmwSpecs = _makeSpecs(
        displacementCc: 1998,
        recommendedCoolantTempC: 105,
        isTurbocharged: true,
      );
      final bmwRange = service.buildRangeMap(bmw, bmwSpecs)['0105']!;
      expect(bmwRange.minIdeal, greaterThanOrEqualTo(95));
      expect(bmwRange.maxIdeal, greaterThanOrEqualTo(110));
      final bmwEval = service.evaluateReading(spec: bmwRange, value: 105.0);
      expect(bmwEval.state, SensorHealthState.ideal);

      final honda = _makeVehicle(
        id: 'honda',
        make: 'Honda',
        model: 'Civic',
        engineName: '1.6 i-VTEC',
        fuelType: FuelType.benzin,
      );
      final hondaSpecs = _makeSpecs(
        displacementCc: 1597,
        recommendedCoolantTempC: 88,
      );
      final hondaRange = service.buildRangeMap(honda, hondaSpecs)['0105']!;
      expect(hondaRange.maxIdeal, lessThanOrEqualTo(96));
      final hondaEval = service.evaluateReading(spec: hondaRange, value: 103.0);
      expect(hondaEval.state.showsWarningIcon, isTrue);

      final diesel = _makeVehicle(
        id: 'c4',
        make: 'Citroën',
        model: 'C4',
        engineName: '1.6 BlueHDi',
        fuelType: FuelType.motorin,
      );
      final dieselRange = service.buildRangeMap(
        diesel,
        _makeSpecs(displacementCc: 1560, isTurbocharged: true),
      )['0105']!;
      expect(dieselRange.minIdeal, inInclusiveRange(80, 84));
      expect(dieselRange.maxIdeal, inInclusiveRange(94, 98));
    });

    test('LPG STFT/LTFT ±%10 toleransı benzinli ±%7 ile farklanır', () {
      final benzin = _makeVehicle(
        id: 'f1',
        make: 'Fiat',
        model: 'Egea',
        engineName: '1.4 Fire',
        fuelType: FuelType.benzin,
        hasLpg: false,
      );
      final lpg = _makeVehicle(
        id: 'f2',
        make: 'Fiat',
        model: 'Egea',
        engineName: '1.4 Fire',
        fuelType: FuelType.benzin,
        hasLpg: true,
      );
      final specs = _makeSpecs(displacementCc: 1368);

      final benzinStft = service.buildRangeMap(benzin, specs)['0106']!;
      final lpgStft = service.buildRangeMap(lpg, specs)['0106']!;
      expect(benzinStft.minIdeal, -7.0);
      expect(benzinStft.maxIdeal, 7.0);
      expect(lpgStft.minIdeal, -10.0);
      expect(lpgStft.maxIdeal, 10.0);

      final evalBenzin = service.evaluateReading(spec: benzinStft, value: 9.4);
      final evalLpg = service.evaluateReading(spec: lpgStft, value: 9.4);
      expect(evalBenzin.state, SensorHealthState.warning);
      expect(evalLpg.state, SensorHealthState.ideal);
    });

    test('CC ölçekli MAF rölanti ve sürüş bandı, IAT ortam çapası ve 0142 KOEO vs çalışır eşiği', () {
      final car = _makeVehicle(
        id: 'v1',
        make: 'Renault',
        model: 'Megane',
        engineName: '1.5 dCi',
        fuelType: FuelType.motorin,
      );
      final specs = _makeSpecs(displacementCc: 1500, isTurbocharged: true);
      final map = service.buildRangeMap(car, specs);

      final mafSpec = map['0110']!;
      final mafIdleBounds = mafSpec.resolveBoundsForRegime(
        isIdle: true,
        isLoad: false,
      );
      final mafLoadBounds = mafSpec.resolveBoundsForRegime(
        isIdle: false,
        isLoad: true,
      );
      expect(mafIdleBounds.min, closeTo(6.75, 0.2));
      expect(mafIdleBounds.max, closeTo(15.75, 0.2));
      expect(mafLoadBounds.max, greaterThan(mafIdleBounds.max));

      // IAT ortam sıcaklığına bağlı dinamik aralık
      final iatEvalNormal = service.evaluateReading(
        spec: map['010F']!,
        value: 35.0,
        ambientTempC: 25.0,
      );
      final iatEvalHigh = service.evaluateReading(
        spec: map['010F']!,
        value: 68.0,
        ambientTempC: 25.0,
      );
      expect(iatEvalNormal.state, SensorHealthState.ideal);
      expect(iatEvalHigh.state.showsWarningIcon, isTrue);

      // 0142 Voltaj: Kontak açık (RPM=0) iken 12.4V ideal, motor çalışırken (RPM=900) 12.4V uyarı verir
      final voltSpec = map['0142']!;
      final koeoEval = service.evaluateReading(
        spec: voltSpec,
        value: 12.4,
        rpm: 0,
      );
      final runningLowEval = service.evaluateReading(
        spec: voltSpec,
        value: 12.4,
        rpm: 900,
      );
      expect(koeoEval.state, SensorHealthState.ideal);
      expect(runningLowEval.state.showsWarningIcon, isTrue);
    });
  });

  group('FuelCostEngine 3 katmanlı canlı yakıt debisi testleri', () {
    test('Katman 1 (015E) sıcak LPG araçta x1.22 düzeltmesi uygular', () {
      final result = FuelCostEngine.resolveLiveFuelRate(
        effectiveFuelType: FuelType.lpg,
        powertrain: PowertrainCalibrationClass.lpgGasoline,
        hasLpg: true,
        directFuelFlow015E: 2.0,
        coolant0105: 85.0,
        rpm010C: 2000,
      );
      expect(result.source, FuelRateSource.ecuDirect015E);
      expect(result.litersPerHour, closeTo(2.44, 0.01));
    });

    test('Katman 2 (MAF) dizel rölanti AFR vs benzin stokiyometrik ayrımı', () {
      final dieselIdle = FuelCostEngine.resolveLiveFuelRate(
        effectiveFuelType: FuelType.motorin,
        powertrain: PowertrainCalibrationClass.turboDiesel,
        hasLpg: false,
        maf0110: 8.5,
        rpm010C: 780,
        speed010D: 0,
        load0104: 18.0,
      );
      final petrolIdle = FuelCostEngine.resolveLiveFuelRate(
        effectiveFuelType: FuelType.benzin,
        powertrain: PowertrainCalibrationClass.naGasoline,
        hasLpg: false,
        maf0110: 2.8,
        rpm010C: 780,
        speed010D: 0,
        load0104: 22.0,
      );
      expect(dieselIdle.source, FuelRateSource.mafStoich0110);
      expect(petrolIdle.source, FuelRateSource.mafStoich0110);
      expect(dieselIdle.litersPerHour, inInclusiveRange(0.4, 2.0));
      expect(petrolIdle.litersPerHour, inInclusiveRange(0.5, 1.5));
    });

    test('Katman 3 Speed-Density, DFCO sıfırlama ve Elektrikli araç sıfır yakıt', () {
      final sd = FuelCostEngine.resolveLiveFuelRate(
        effectiveFuelType: FuelType.benzin,
        powertrain: PowertrainCalibrationClass.naGasoline,
        hasLpg: false,
        displacementCc: 1598,
        map010B: 45.0,
        iat010F: 28.0,
        rpm010C: 2400.0,
        speed010D: 75.0,
        load0104: 45.0,
        throttle0111: 30.0,
      );
      expect(sd.source, FuelRateSource.speedDensityMap010B);
      expect(sd.litersPerHour, greaterThan(2.5));

      final dfco = FuelCostEngine.resolveLiveFuelRate(
        effectiveFuelType: FuelType.benzin,
        powertrain: PowertrainCalibrationClass.naGasoline,
        hasLpg: false,
        map010B: 22.0,
        rpm010C: 2500.0,
        speed010D: 80.0,
        load0104: 9.0,
        throttle0111: 12.0,
        loopStatus0103: 4.0,
      );
      expect(dfco.source, FuelRateSource.dfcoZero);
      expect(dfco.litersPerHour, 0.0);

      final ev = FuelCostEngine.resolveLiveFuelRate(
        effectiveFuelType: FuelType.elektrik,
        powertrain: PowertrainCalibrationClass.electric,
        hasLpg: false,
        rpm010C: 3000,
      );
      expect(ev.source, FuelRateSource.engineOff);
      expect(ev.litersPerHour, 0.0);
    });
  });

  group('SensorCoherenceAnalyzer devre, donmuş PID ve LPG çakışma algılama', () {
    test('Devre hatası, düşük/aşırı akü ve açık termostat uyarıları üretilir', () {
      final analyzer = SensorCoherenceAnalyzer();
      final alerts = analyzer.analyzeTick(
        values: const {
          '0105': -40.0,
          '0142': 11.4,
        },
        powertrain: PowertrainCalibrationClass.naGasoline,
        isTurbo: false,
        hasLpg: false,
      );
      expect(alerts.any((a) => a.code == 'coolantSensorCircuit'), isTrue);
      expect(alerts.any((a) => a.code == 'lowBatteryCritical'), isTrue);

      final analyzer2 = SensorCoherenceAnalyzer();
      final alerts2 = analyzer2.analyzeTick(
        values: const {
          '0105': 62.0,
          '010C': 2200.0,
          '010D': 65.0,
          '011F': 720.0,
          '0142': 15.6,
        },
        powertrain: PowertrainCalibrationClass.turboDiesel,
        isTurbo: true,
        hasLpg: false,
      );
      expect(alerts2.any((a) => a.code == 'thermostatStuckOpen'), isTrue);
      expect(alerts2.any((a) => a.code == 'overvoltageCritical'), isTrue);
    });

    test('Değişen RPM altında sabit kalan sensör donmuş PID olarak yakalanır', () {
      final analyzer = SensorCoherenceAnalyzer(historyWindow: 8);
      List<CoherenceAlert> lastAlerts = const [];
      for (var i = 0; i < 6; i++) {
        lastAlerts = analyzer.analyzeTick(
          values: {
            '010C': 900.0 + i * 250.0,
            '0110': 3.5, // Donmuş MAF
          },
          powertrain: PowertrainCalibrationClass.lpgGasoline,
          isTurbo: false,
          hasLpg: true,
        );
      }
      expect(lastAlerts.any((a) => a.code == 'frozenPid_0110'), isTrue);
    });

    test('LPG OBD veri yolu çakışmasında 150ms -> 250ms geri çekilme ve 20 temiz yanıtta toparlanma', () {
      final analyzer = SensorCoherenceAnalyzer();
      for (var i = 0; i < 3; i++) {
        analyzer.recordCommandOutcome(hasErrorOrMismatch: true, hasLpg: true);
      }
      expect(analyzer.lpgBusBackoffActive, isTrue);
      expect(analyzer.recommendedInterPidDelayMs, 150);

      analyzer.recordCommandOutcome(hasErrorOrMismatch: true, hasLpg: true);
      expect(analyzer.recommendedInterPidDelayMs, 250);

      for (var i = 0; i < 20; i++) {
        analyzer.recordCommandOutcome(hasErrorOrMismatch: false, hasLpg: true);
      }
      expect(analyzer.lpgBusBackoffActive, isFalse);
      expect(analyzer.recommendedInterPidDelayMs, 20);
    });
  });

  group('ObtikController + LiveSensorsPollingController entegrasyonu', () {
    test('Canlı tarama turu kalıcı TL sayacını otomatik artırır ve simülatör anomalisini yakalar', () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      final secureConfig = SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(
          buildTimeApiKey: 'AQ.Phase5UnitKey',
          projectNumber: '330798354405',
        ),
      );
      final controller = ObtikController(
        database: db,
        secureConfig: secureConfig,
        logger: DiagnosticLogger(),
        simulatorChunkDelay: Duration.zero,
        livePollInterval: const Duration(milliseconds: 50),
      );
      await controller.initialize();
      addTearDown(() async {
        controller.dispose();
        await db.close();
      });

      await controller.addVehicle(
        _makeVehicle(
          id: 'diesel-unit-1',
          make: 'Citroën',
          model: 'C4',
          engineName: '1.6 HDi',
          fuelType: FuelType.motorin,
        ),
      );

      await controller.connectWithSimulator(
        archetype: VehicleSimArchetype.modernTurboDiesel,
        channelType: ObdConnectionType.wifi,
      );

      final startCost = controller.activeFuelLedger?.accumulatedTl ?? 0.0;
      final snap = await controller.pollLiveSensorsOnce(
        elapsedOverride: const Duration(seconds: 10),
      );
      expect(snap, isNotNull);
      expect(snap!.pollCount, 1);
      expect(snap.instantFuelFlowLph, greaterThan(0));
      expect(controller.activeFuelLedger?.accumulatedTl ?? 0.0, greaterThan(startCost));

      await controller.setSimulatorAnomalyMode(SimAnomalyMode.overheatCoolant);
      final anomalySnap = controller.liveTelemetrySnapshot;
      final coolantItem = anomalySnap.items.firstWhere(
        (e) => e.definition.commandHex == '0105',
      );
      expect(coolantItem.isOutOfRange, isTrue);
      expect(coolantItem.value, greaterThan(100));
    });
  });
}
