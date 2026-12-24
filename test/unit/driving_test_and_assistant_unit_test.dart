import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/ai_assistant/models/driving_assistant_models.dart';
import 'package:obtik/features/ai_assistant/services/driving_test_controller.dart';
import 'package:obtik/features/ai_assistant/services/live_analysis_assistant_service.dart';
import 'package:obtik/features/fuel/fuel_cost_engine.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/live_sensors/models/live_sensor_models.dart';
import 'package:obtik/features/live_sensors/services/vehicle_sensor_range_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/dtc_code.dart';
import 'package:obtik/obd/models/dtc_scan_report.dart';
import 'package:obtik/obd/protocol/pid_decoder.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

LiveTelemetrySnapshot _makeTelemetrySnapshot({
  required DateTime timestamp,
  double? rpm,
  double? speedKmh,
  double? coolantTempC,
  double? loadPct,
  double? batteryVolt,
  double? stftPct,
  double? ltftPct,
  double? mafGs,
  int extraWarnings = 0,
}) {
  const rangeService = VehicleSensorRangeService();
  final rangeMap = rangeService.buildRangeMap(null, null);
  final values = <String, double?>{
    '010C': rpm,
    '010D': speedKmh,
    '0105': coolantTempC,
    '0104': loadPct,
    '0142': batteryVolt,
    '0106': stftPct,
    '0107': ltftPct,
    '0110': mafGs,
  };
  final items = <EvaluatedSensorItem>[];
  values.forEach((pid, val) {
    final def = PidDecoder.standardPids[pid]!;
    final spec = rangeMap[pid]!;
    final eval = rangeService.evaluateReading(
      spec: spec,
      value: val,
      rpm: rpm,
      speedKmh: speedKmh,
      loadPct: loadPct,
      coolantTempC: coolantTempC,
    );
    items.add(
      EvaluatedSensorItem(
        definition: def,
        range: spec,
        state: extraWarnings > 0 && pid == '0105'
            ? SensorHealthState.warning
            : eval.state,
        activeRangeMin: eval.activeMin,
        activeRangeMax: eval.activeMax,
        regimeLabelTurkish: eval.regimeLabel,
        statusMessageTurkish: eval.statusMessageTurkish,
        value: val,
      ),
    );
  });

  return LiveTelemetrySnapshot(
    timestamp: timestamp,
    powertrain: PowertrainCalibrationClass.turboDiesel,
    items: items,
    alerts: const <CoherenceAlert>[],
    instantFuelFlowLph: 5.2,
    fuelRateSource: FuelRateSource.mafStoich0110,
    instantTlPerKm: 3.1,
    instantLitersPer100Km: 6.5,
    pollCount: 5,
    activeRespondingPidCount: values.values.where((v) => v != null).length,
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  const sampleVehicle = VehicleProfile(
    id: 'veh-unit-1',
    make: 'Citroën',
    model: 'C4',
    year: 2016,
    engineCode: 'DV6FD',
    engineName: '1.6 HDi',
    fuelType: FuelType.motorin,
    hasLpg: false,
    selectedEcu: 'Bosch EDC17C60',
    detectedEcu: 'Bosch EDC17C60',
    ecuOptimized: true,
    isActive: true,
  );

  group('DrivingTestController yaşam döngüsü ve metrikler', () {
    test('Başlat, örnekle, 0–60/0–100 ivmelenme, duraklat, devam et, bitir ve sıfırla sızıntısız çalışır', () async {
      final ctrl = DrivingTestController(
        tickInterval: const Duration(milliseconds: 50),
      );
      addTearDown(ctrl.dispose);

      final t0 = DateTime(2026, 12, 24, 12, 0, 0);
      ctrl.start(initialLedgerTl: 10.0, nowOverride: t0);
      expect(ctrl.phase, DrivingTestPhase.running);
      expect(ctrl.hasActiveTimer, isTrue);

      // Durgundan 0 -> 65 -> 105 km/saat ivmelenme
      ctrl.recordTelemetrySnapshot(
        _makeTelemetrySnapshot(
          timestamp: t0,
          rpm: 850,
          speedKmh: 0,
          coolantTempC: 86,
          loadPct: 22,
          batteryVolt: 14.1,
        ),
        currentLedgerTl: 10.0,
      );
      ctrl.recordTelemetrySnapshot(
        _makeTelemetrySnapshot(
          timestamp: t0.add(const Duration(seconds: 5)),
          rpm: 3100,
          speedKmh: 65,
          coolantTempC: 90,
          loadPct: 78,
          batteryVolt: 14.2,
        ),
        currentLedgerTl: 12.5,
      );
      ctrl.recordTelemetrySnapshot(
        _makeTelemetrySnapshot(
          timestamp: t0.add(const Duration(seconds: 10)),
          rpm: 3650,
          speedKmh: 105,
          coolantTempC: 93,
          loadPct: 84,
          batteryVolt: 14.0,
        ),
        currentLedgerTl: 16.0,
        ecoScore: 7,
      );

      // NO DATA / desteklenmeyen tur (tüm değerler null) çökmeden ve NaN üretmeden atlanır
      ctrl.recordTelemetrySnapshot(
        _makeTelemetrySnapshot(
          timestamp: t0.add(const Duration(seconds: 11)),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 120));
      ctrl.pause();
      expect(ctrl.phase, DrivingTestPhase.paused);
      expect(ctrl.hasActiveTimer, isFalse);

      ctrl.resume();
      expect(ctrl.phase, DrivingTestPhase.running);
      expect(ctrl.hasActiveTimer, isTrue);

      final record = ctrl.finish(
        vehicleId: sampleVehicle.id,
        ecoScore: 7,
        currentLedgerTl: 16.0,
        nowOverride: t0.add(const Duration(seconds: 12)),
      );
      expect(ctrl.phase, DrivingTestPhase.completed);
      expect(ctrl.hasActiveTimer, isFalse);

      final m = ctrl.metrics;
      expect(m.sampleCount, 3);
      expect(m.maxSpeedKmh, closeTo(105.0, 0.1));
      expect(m.maxRpm, closeTo(3650.0, 1.0));
      expect(m.minCoolantTempC, closeTo(86.0, 0.1));
      expect(m.maxCoolantTempC, closeTo(93.0, 0.1));
      expect(m.distanceKm, greaterThan(0.1));
      expect(m.zeroTo60Seconds, closeTo(5.0, 0.05));
      expect(m.zeroTo100Seconds, closeTo(10.0, 0.05));
      expect(m.fuelCostDeltaTl, closeTo(6.0, 0.01));
      expect(record.distanceKm, closeTo(m.distanceKm, 0.01));
      expect(record.fuelCostTl, closeTo(6.0, 0.01));
      expect(record.ecoScore, 7);

      ctrl.reset();
      expect(ctrl.phase, DrivingTestPhase.idle);
      expect(ctrl.metrics.sampleCount, 0);
      expect(ctrl.metrics.distanceKm, 0.0);
    });

    test('Bağlantı koptuğunda zamanlayıcı temizce durur ve toplanan metrikler korunur', () {
      final ctrl = DrivingTestController(
        tickInterval: const Duration(milliseconds: 40),
      );
      addTearDown(ctrl.dispose);

      final t0 = DateTime(2026, 12, 24, 12, 0, 0);
      ctrl.start(nowOverride: t0);
      ctrl.recordTelemetrySnapshot(
        _makeTelemetrySnapshot(
          timestamp: t0,
          rpm: 1900,
          speedKmh: 70,
          coolantTempC: 89,
          batteryVolt: 13.8,
        ),
      );
      expect(ctrl.hasActiveTimer, isTrue);

      ctrl.handleConnectionDropped('Bluetooth koptu');
      expect(ctrl.hasActiveTimer, isFalse);
      expect(ctrl.phase, DrivingTestPhase.paused);
      expect(ctrl.metrics.sampleCount, 1);
      expect(ctrl.metrics.statusNoteTurkish, contains('kesildi'));
    });

    test('LocalDatabase drive_sessions tablosu kayıt/listeleme/silme işlemlerini yapar', () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      await db.upsertVehicle(
        id: sampleVehicle.id,
        make: sampleVehicle.make,
        model: sampleVehicle.model,
        year: sampleVehicle.year,
        engineCode: sampleVehicle.engineCode,
        engineName: sampleVehicle.engineName,
        fuelType: sampleVehicle.fuelType.labelTurkish,
        hasLpg: sampleVehicle.hasLpg,
        selectedEcu: sampleVehicle.selectedEcu,
        isActive: true,
      );

      final rec = DriveSessionRecord(
        id: 'drive_test_1',
        vehicleId: sampleVehicle.id,
        startedAt: DateTime(2026, 12, 24, 12, 0),
        endedAt: DateTime(2026, 12, 24, 12, 5),
        durationSec: 300,
        distanceKm: 4.82,
        fuelCostTl: 18.50,
        ecoScore: 8,
        compressedSummaryJson: '{"durationSec":300,"distanceKm":4.82}',
      );
      await db.saveDriveSession(rec);

      final loaded = await db.listDriveSessions(sampleVehicle.id);
      expect(loaded, hasLength(1));
      expect(loaded.first.id, 'drive_test_1');
      expect(loaded.first.distanceKm, closeTo(4.82, 0.001));
      expect(loaded.first.ecoScore, 8);

      await db.deleteDriveSession('drive_test_1');
      expect(await db.listDriveSessions(sampleVehicle.id), isEmpty);
    });
  });

  group('LiveAnalysisAssistantService çevrimiçi ve çevrimdışı modlar', () {
    test('Geçerli API anahtarı + HTTP 200 ile sıkıştırılmış bağlam gönderip Gemini yanıtını ayrıştırır', () async {
      String? capturedHeaderKey;
      Uri? capturedUri;
      String? capturedBody;

      final mockClient = MockClient((req) async {
        capturedUri = req.url;
        capturedHeaderKey = req.headers['x-goog-api-key'];
        capturedBody = req.body;
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          'Motor sıcaklığı ve şarj sistemi dengeli.\n- P0135 için önce oksijen sensörü ısıtıcı soketini ölçtürün.\n- Gereksiz sensör değişimi yapmayın.',
                    },
                  ],
                },
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final secureConfig = SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(
          buildTimeApiKey: 'AIzaTestSyntheticKey1234567890',
        ),
      );
      await secureConfig.initializeAndSeedIfPresent();

      final service = LiveAnalysisAssistantService(
        secureConfig: secureConfig,
        logger: DiagnosticLogger(),
        httpClient: mockClient,
      );

      final snap = _makeTelemetrySnapshot(
        timestamp: DateTime(2026, 12, 24, 12, 0),
        rpm: 1650,
        speedKmh: 52,
        coolantTempC: 90,
        loadPct: 35,
        batteryVolt: 14.1,
      );
      final report = DtcScanReport(
        scannedAt: DateTime(2026, 12, 24, 11, 59),
        activeDtcs: const [
          DtcCode(
            code: 'P0135',
            status: DtcStatus.active,
            ecuAddress: '7E8',
          ),
        ],
        pendingDtcs: const [],
        permanentDtcs: const [],
      );

      final result = await service.analyzeLiveTelemetry(
        vehicle: sampleVehicle,
        telemetry: snap,
        drivingMetrics: const DrivingTestMetrics(sampleCount: 10),
        dtcReport: report,
        isObdConnected: true,
      );

      expect(result.source, AssistantAnalysisSource.remoteGemini);
      expect(capturedHeaderKey, 'AIzaTestSyntheticKey1234567890');
      expect(
        capturedUri.toString(),
        isNot(contains('AIzaTestSyntheticKey')),
        reason: 'API anahtarı URL sorgusunda değil yalnızca header içinde gönderilmelidir.',
      );
      expect(capturedBody, contains('P0135'));
      expect(result.bodyTurkish, contains('Motor sıcaklığı'));
      expect(result.recommendationsTurkish.length, greaterThanOrEqualTo(2));
    });

    test('API anahtarı eksikse, HTTP 401/500 dönerse veya ağ hatası olursa açık Türkçe durum + yerel analiz döner', () async {
      final snap = _makeTelemetrySnapshot(
        timestamp: DateTime(2026, 12, 24, 12, 0),
        rpm: 900,
        speedKmh: 0,
        coolantTempC: 112, // Hararet!
        batteryVolt: 12.1, // Düşük şarj!
        stftPct: 16.5, // Fakir karışım!
      );

      // 1. API anahtarı yok
      final noKeyConfig = SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(buildTimeApiKey: ''),
      );
      await noKeyConfig.initializeAndSeedIfPresent();
      final offlineSvc = LiveAnalysisAssistantService(
        secureConfig: noKeyConfig,
        logger: DiagnosticLogger(),
        httpClient: MockClient((_) async => throw StateError('Çağrılmamalı')),
      );
      final noKeyRes = await offlineSvc.askQuestion(
        question: 'Motor hararet ve akü durumu nasıl?',
        vehicle: sampleVehicle,
        telemetry: snap,
        drivingMetrics: const DrivingTestMetrics(sampleCount: 8),
        isObdConnected: true,
      );
      expect(noKeyRes.source, AssistantAnalysisSource.localRuleEngineFallback);
      expect(noKeyRes.statusBannerTurkish, contains('API anahtarı'));
      expect(noKeyRes.bodyTurkish, contains('112'));
      expect(noKeyRes.recommendationsTurkish, isNotEmpty);

      // 2. HTTP 401 geçersiz anahtar
      final badKeyConfig = SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(buildTimeApiKey: 'AIzaInvalidKey999999'),
      );
      await badKeyConfig.initializeAndSeedIfPresent();
      final authErrSvc = LiveAnalysisAssistantService(
        secureConfig: badKeyConfig,
        logger: DiagnosticLogger(),
        httpClient: MockClient((_) async => http.Response('{"error":"unauth"}', 401)),
      );
      final authErrRes = await authErrSvc.analyzeLiveTelemetry(
        vehicle: sampleVehicle,
        telemetry: snap,
        drivingMetrics: const DrivingTestMetrics(sampleCount: 8),
        isObdConnected: true,
      );
      expect(authErrRes.source, AssistantAnalysisSource.localRuleEngineFallback);
      expect(authErrRes.statusBannerTurkish, contains('401'));
      expect(authErrRes.bodyTurkish, contains('hararet'));

      // 3. Ağ/internet hatası
      final netErrSvc = LiveAnalysisAssistantService(
        secureConfig: badKeyConfig,
        logger: DiagnosticLogger(),
        httpClient: MockClient(
          (_) async => throw http.ClientException('No internet'),
        ),
      );
      final netErrRes = await netErrSvc.generateDriveSummary(
        vehicle: sampleVehicle,
        telemetry: snap,
        drivingMetrics: const DrivingTestMetrics(
          sampleCount: 8,
          distanceKm: 3.4,
          maxSpeedKmh: 82,
          maxRpm: 3200,
        ),
        isObdConnected: true,
      );
      expect(netErrRes.source, AssistantAnalysisSource.localRuleEngineFallback);
      expect(netErrRes.statusBannerTurkish, contains('bağlantısı'));
      expect(netErrRes.bodyTurkish, contains('3.40 km'));
    });
  });
}
