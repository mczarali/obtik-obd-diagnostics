import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/dashboard/models/dashboard_models.dart';
import 'package:obtik/features/dashboard/services/dashboard_alert_engine.dart';
import 'package:obtik/features/dashboard/services/dashboard_layout_service.dart';
import 'package:obtik/features/dashboard/services/eco_driving_scorer.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/models/vehicle_catalog_models.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/simulator/simulated_vehicle_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

VehicleProfile _veh({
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
    engineCode: 'ENG1',
    engineName: engineName,
    fuelType: fuelType,
    hasLpg: hasLpg,
    selectedEcu: 'Test ECU',
    detectedEcu: 'Test ECU',
    ecuOptimized: true,
    isActive: true,
  );
}

VehicleTechnicalSpecs _specs({
  int displacementCc = 1598,
  int horsepowerHp = 115,
  int recommendedCoolantTempC = 88,
  bool isTurbocharged = false,
}) {
  return VehicleTechnicalSpecs(
    fuelTankLiters: 50,
    lengthMm: 4330,
    widthMm: 1790,
    heightMm: 1490,
    groundClearanceMm: 150,
    curbWeightKg: 1250,
    displacementCc: displacementCc,
    horsepowerHp: horsepowerHp,
    torkNm: 155,
    batteryCapacityAh: 60,
    batteryCca: 540,
    oilViscosity: '5W-30',
    oilCapacityLiters: 4.2,
    recommendedCoolantTempC: recommendedCoolantTempC,
    tireDimension: '205/55 R16',
    frontTirePressureBar: 2.3,
    rearTirePressureBar: 2.2,
    fuelSystemDescription: isTurbocharged ? 'Turbo Enjeksiyon' : 'Atmosferik',
    isTurbocharged: isTurbocharged,
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('DashboardAlertEngine kademeli renk ve sesli ikaz mantığı', () {
    const engine = DashboardAlertEngine();

    test('Sıcaklık göstergesi: Max=110°C -> 107°C Turuncu, 109°C Kırmızı, 110°C Sesli İkaz', () {
      const cfg = GaugeConfig(
        id: 'coolant',
        metricKey: '0105',
        titleTurkish: 'Motor Suyu Sıcaklığı',
        unit: '°C',
        scaleMin: -40,
        scaleMax: 130,
        visualKind: GaugeVisualKind.radial,
        userMaxThreshold: 110.0,
        audioAlertEnabled: true,
        decimals: 0,
      );

      final normal = engine.evaluate(config: cfg, value: 106.0);
      expect(normal.level, GaugeAlertLevel.normal);
      expect(normal.shouldPlayAudio, isFalse);

      final orange = engine.evaluate(config: cfg, value: 107.0);
      expect(orange.level, GaugeAlertLevel.orange);
      expect(orange.shouldPlayAudio, isFalse);

      final red = engine.evaluate(config: cfg, value: 109.0);
      expect(red.level, GaugeAlertLevel.red);
      expect(red.shouldPlayAudio, isFalse);

      final hitMax = engine.evaluate(config: cfg, value: 110.0);
      expect(hitMax.level, GaugeAlertLevel.criticalMax);
      expect(hitMax.shouldPlayAudio, isTrue);

      // Sesli İkaz kapalıysa Max değerinde ses çalmamalı!
      final silentMax = engine.evaluate(
        config: cfg.copyWith(audioAlertEnabled: false),
        value: 112.0,
      );
      expect(silentMax.level, GaugeAlertLevel.criticalMax);
      expect(silentMax.shouldPlayAudio, isFalse);
    });

    test('Küçük ölçekli birimlerde (bar) kademeli eşikler ölçeğe orantılı çalışır', () {
      const turboCfg = GaugeConfig(
        id: 'turbo',
        metricKey: 'derived:turbo_boost_bar',
        titleTurkish: 'Turbo Basıncı',
        unit: 'bar',
        scaleMin: -0.5,
        scaleMax: 2.4,
        visualKind: GaugeVisualKind.radial,
        userMaxThreshold: 1.50,
        audioAlertEnabled: true,
        decimals: 2,
      );

      expect(engine.evaluate(config: turboCfg, value: 1.00).level, GaugeAlertLevel.normal);
      expect(engine.evaluate(config: turboCfg, value: 1.32).level, GaugeAlertLevel.orange);
      expect(engine.evaluate(config: turboCfg, value: 1.44).level, GaugeAlertLevel.red);
      final hit = engine.evaluate(config: turboCfg, value: 1.52);
      expect(hit.level, GaugeAlertLevel.criticalMax);
      expect(hit.shouldPlayAudio, isTrue);
    });

    test('DashboardAudioAlertDispatcher bekleme süresi (cooldown) ve sessiz koruma', () async {
      final played = <String>[];
      final dispatcher = DashboardAudioAlertDispatcher(
        cooldown: const Duration(seconds: 4),
        onPlayAlert: (id, _) async => played.add(id),
      );
      const cfg = GaugeConfig(
        id: 'g1',
        metricKey: '0105',
        titleTurkish: 'Su Sıcaklığı',
        unit: '°C',
        scaleMin: 0,
        scaleMax: 130,
        visualKind: GaugeVisualKind.radial,
        audioAlertEnabled: true,
      );

      final t0 = DateTime(2026, 12, 11, 5, 0, 0);
      expect(await dispatcher.triggerIfAllowed(config: cfg, nowOverride: t0), isTrue);
      expect(
        await dispatcher.triggerIfAllowed(
          config: cfg,
          nowOverride: t0.add(const Duration(seconds: 2)),
        ),
        isFalse,
      );
      expect(
        await dispatcher.triggerIfAllowed(
          config: cfg,
          nowOverride: t0.add(const Duration(seconds: 5)),
        ),
        isTrue,
      );
      expect(played.length, 2);

      final muted = cfg.copyWith(audioAlertEnabled: false);
      expect(
        await dispatcher.triggerIfAllowed(
          config: muted,
          nowOverride: t0.add(const Duration(seconds: 12)),
        ),
        isFalse,
      );
    });
  });

  group('EcoDrivingScorer 1–10 puanlama ve tüm kademe mesajları', () {
    test('1/10 ile 10/10 arasındaki her kademe için benzersiz Türkçe mesaj vardır', () {
      final messages = <String>{};
      for (var s = 1; s <= 10; s++) {
        final msg = EcoDrivingScorer.messageForScore(s);
        expect(msg, contains('10 üzerinden $s puan'));
        expect(EcoDrivingScorer.badgeTitleFor(s), isNotEmpty);
        messages.add(msg);
      }
      expect(messages.length, 10);
    });

    test('Ekonomik sürüş yüksek puan (yeşil), agresif sürüş düşük puan (kırmızı) alır', () {
      final eco = EcoDrivingScorer();
      var t = DateTime(2026, 12, 11, 5, 0, 0);
      for (var i = 0; i < 12; i++) {
        eco.recordTelemetry(
          throttlePct: 16.0,
          rpm: 1550.0,
          speedKmh: 70.0 + i * 0.4,
          loadPct: 24.0,
          instantLitersPer100Km: 4.8,
          isDiesel: false,
          timestamp: t,
        );
        t = t.add(const Duration(seconds: 1));
      }
      final goodResult = eco.evaluateDrive(isDiesel: false);
      expect(goodResult.score, greaterThanOrEqualTo(8));
      expect(eco.ecoNeedlePosition, lessThan(0.35));

      final agg = EcoDrivingScorer();
      for (var i = 0; i < 12; i++) {
        agg.recordTelemetry(
          throttlePct: 86.0,
          rpm: 4600.0,
          speedKmh: 30.0 + i * 16.0,
          loadPct: 92.0,
          instantLitersPer100Km: 18.5,
          isDiesel: false,
          timestamp: t,
        );
        t = t.add(const Duration(seconds: 1));
      }
      final badResult = agg.evaluateDrive(isDiesel: false);
      expect(badResult.score, lessThanOrEqualTo(3));
      expect(agg.ecoNeedlePosition, greaterThan(0.65));
    });
  });

  group('DashboardLayoutService sensöre duyarlı otomatik düzen', () {
    const layoutService = DashboardLayoutService();

    test('Eski atmosferik araçta çift sıcaklık + tahmini BG + gaz kelebeği; modern turboda bar + EGT + yağ', () {
      final oldCar = _veh(
        id: 'na-1',
        make: 'Honda',
        model: 'Civic',
        engineName: '1.6 i-VTEC',
        fuelType: FuelType.benzin,
      );
      final oldSpecs = _specs(
        displacementCc: 1597,
        horsepowerHp: 125,
        recommendedCoolantTempC: 88,
        isTurbocharged: false,
      );
      final oldLayout = layoutService.buildDefaultLayout(
        mode: DashboardMode.sport,
        vehicle: oldCar,
        specs: oldSpecs,
        supportedPids: SimulatedVehicleProfile.olderAtmospheric().supportedPids,
      );
      final oldMetrics = oldLayout.gauges.map((g) => g.metricKey).toSet();
      expect(oldMetrics, contains('0105'));
      expect(oldMetrics, contains('0111'));
      expect(oldMetrics, contains('derived:estimated_hp'));
      expect(oldMetrics, contains('derived:dual_ambient_intake_temp'));
      expect(oldMetrics, contains('derived:tl_fuel_cost'));
      expect(oldMetrics, isNot(contains('derived:turbo_boost_bar')));

      final coolantCfg = oldLayout.gauges.firstWhere((g) => g.metricKey == '0105');
      expect(coolantCfg.recommendedNoteTurkish, contains('88 °C'));

      final turboDiesel = _veh(
        id: 'td-1',
        make: 'Citroën',
        model: 'C4',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
      );
      final turboSpecs = _specs(
        displacementCc: 1560,
        horsepowerHp: 100,
        recommendedCoolantTempC: 89,
        isTurbocharged: true,
      );
      final turboLayout = layoutService.buildDefaultLayout(
        mode: DashboardMode.sport,
        vehicle: turboDiesel,
        specs: turboSpecs,
        supportedPids: SimulatedVehicleProfile.modernTurboDiesel().supportedPids,
      );
      final turboMetrics = turboLayout.gauges.map((g) => g.metricKey).toSet();
      expect(turboMetrics, contains('derived:turbo_boost_bar'));
      expect(turboMetrics, contains('0178'));
      expect(turboMetrics, contains('015C'));
      expect(turboMetrics, contains('0105'));
      expect(turboMetrics, contains('010F'));
      expect(turboMetrics, contains('derived:tl_fuel_cost'));
    });
  });

  group('ObtikController araçsız başlangıç + Yalnızca Bu Kez / Sürekli kalıcılık', () {
    test('İlk açılışta araçsız başlar; Yalnızca Bu Kez kopmada sıfırlanır, Sürekli kalıcıdır, TL sayacı asla sıfırlanmaz', () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      final audioHits = <String>[];
      final secureConfig = SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(projectNumber: '330798354405'),
      );
      final controller = ObtikController(
        database: db,
        secureConfig: secureConfig,
        logger: DiagnosticLogger(),
        dashboardAudioDispatcher: DashboardAudioAlertDispatcher(
          cooldown: Duration.zero,
          onPlayAlert: (id, _) async => audioHits.add(id),
        ),
        simulatorChunkDelay: Duration.zero,
        autoStartLivePolling: false,
      );
      await controller.initialize();
      addTearDown(() async {
        controller.dispose();
        await db.close();
      });

      // 1. Araçsız başlangıç garantisi (Citroën C4 hazır gelmez!)
      expect(controller.vehicles, isEmpty);
      expect(controller.activeVehicle, isNull);

      // 2. Kendi aracımızı ekle ve bağlan
      await controller.addVehicle(
        _veh(
          id: 'my-golf',
          make: 'Volkswagen',
          model: 'Golf',
          engineName: '1.6 TDI',
          fuelType: FuelType.motorin,
        ),
      );
      await controller.connectWithSimulator(
        archetype: VehicleSimArchetype.modernTurboDiesel,
        channelType: ObdConnectionType.ble,
        enableLivePhysicsJitter: false,
      );

      // 3. Yakıt maliyeti biriktir
      await controller.pollLiveSensorsOnce(
        elapsedOverride: const Duration(seconds: 20),
      );
      final accumulatedBeforeDisconnect =
          controller.activeFuelLedger?.accumulatedTl ?? 0.0;
      expect(accumulatedBeforeDisconnect, greaterThan(0));

      // 4. "Yalnızca Bu Kez" ile su sıcaklığı Max=110°C ve Sesli İkaz=true kaydet
      final sportCoolant = controller.activeDashboardLayout.gauges
          .firstWhere((g) => g.metricKey == '0105');
      controller.updateDashboardGaugeConfig(
        sportCoolant.copyWith(
          userMaxThreshold: 110.0,
          audioAlertEnabled: true,
        ),
      );
      expect(controller.activeDashboardLayout.hasUnsavedChanges, isTrue);
      await controller.saveActiveDashboardLayout(permanent: false);
      expect(controller.activeDashboardLayout.isSessionOnlyOverride, isTrue);

      // 110 °C simüle et -> Sesli ikaz tetiklenmeli!
      controller.activeSimulator!.stepDrivePhysics(coolantTempC: 110.0);
      await controller.pollLiveSensorsOnce(elapsedOverride: Duration.zero);
      expect(audioHits, contains(sportCoolant.id));

      // OBD bağlantısı kopunca "Yalnızca Bu Kez" varsayılana dönmeli, AMA TL defteri korunmalı!
      await controller.disconnectObd();
      final revertedCoolant = controller.activeDashboardLayout.gauges
          .firstWhere((g) => g.metricKey == '0105');
      expect(revertedCoolant.audioAlertEnabled, isFalse);
      expect(
        controller.activeFuelLedger?.accumulatedTl,
        closeTo(accumulatedBeforeDisconnect, 0.0001),
      );

      // 5. "Sürekli" ile özel gösterge + eşik kaydet -> SQLite üzerinde kalıcı kalmalı
      controller.selectDashboardMode(DashboardMode.custom);
      final opts = controller.listAssignableDashboardGauges();
      final coolantOpt = opts.firstWhere((o) => o.metricKey == '0105');
      controller.addDashboardGauges([
        coolantOpt.defaultConfig.copyWith(
          userMaxThreshold: 108.0,
          audioAlertEnabled: true,
        ),
      ]);
      await controller.saveActiveDashboardLayout(permanent: true);
      expect(controller.activeDashboardLayout.isSavedPermanently, isTrue);

      // Uygulama yeniden açılmış gibi SQLite'dan yeniden yükle
      await controller.reloadDashboardLayouts();
      final reloaded = controller.activeDashboardLayout.gauges
          .firstWhere((g) => g.metricKey == '0105');
      expect(reloaded.userMaxThreshold, 108.0);
      expect(reloaded.audioAlertEnabled, isTrue);
    });
  });
}
