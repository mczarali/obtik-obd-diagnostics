import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/dashboard/services/dashboard_alert_engine.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/simulator/simulated_vehicle_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<(ObtikController, LocalDatabase, List<String>)> createController() async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    final audioAlerts = <String>[];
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
        onPlayAlert: (id, _) async => audioAlerts.add(id),
      ),
      simulatorChunkDelay: Duration.zero,
      autoStartLivePolling: false,
    );
    await controller.initialize();
    return (controller, db, audioAlerts);
  }

  Future<void> openDashboardModes(WidgetTester tester) async {
    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu_dashboard_modes')),
      140,
      scrollable: scroll,
    );
    await tester.ensureVisible(find.byKey(const Key('menu_dashboard_modes')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu_dashboard_modes')));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Çevrimdışı Gösterge Modları: araçsız başlangıç, pasif önizleme ve tek seferlik 2 sn toast',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final (controller, db, _) = await createController();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    // Başlangıçta hiçbir araç hazır seçili değil!
    expect(find.text('Araç Seçilmedi'), findsOneWidget);
    expect(find.byKey(const Key('no_vehicle_prompt_card')), findsOneWidget);

    await openDashboardModes(tester);

    // 1. dokunuş: 2 saniyelik uyarı görünür
    await tester.tap(find.byKey(const Key('passive_menu_tap_area')));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsOneWidget,
    );

    // 2 saniye dolunca kapanır ve aynı oturumda bir daha çıkmaz
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('passive_menu_tap_area')));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsNothing,
    );
  });

  testWidgets(
      'Spor Modu: kademeli Turuncu/Kırmızı/Sesli İkaz, uzun bas X kaldırma ve Kaydet (Yalnızca Bu Kez / Sürekli)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final (controller, db, audioAlerts) = await createController();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await controller.addVehicle(
      const VehicleProfile(
        id: 'honda-civic-na',
        make: 'Honda',
        model: 'Civic',
        year: 2015,
        engineCode: 'R16B1',
        engineName: '1.6 i-VTEC',
        fuelType: FuelType.benzin,
        hasLpg: false,
        selectedEcu: 'Keihin PGM-FI',
        detectedEcu: 'Keihin PGM-FI',
        ecuOptimized: true,
        isActive: true,
      ),
    );
    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.olderAtmosphericGasoline,
      channelType: ObdConnectionType.bluetoothClassic,
      enableLivePhysicsJitter: false,
    );
    if (controller.pendingEcuVerification != null) {
      await controller.acceptDetectedEcuSwitch();
    }

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    await openDashboardModes(tester);

    // Eski atmosferik araçta çift değerli Ortam & Emme Sıcaklığı ve Tahmini Güç otomatik gelir
    expect(find.byKey(const Key('gauge_tile_gauge_0105')), findsOneWidget);
    expect(
      find.byKey(const Key('gauge_tile_gauge_estimated_hp')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('gauge_tile_gauge_dual_ambient_intake')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.byKey(const Key('gauge_tile_gauge_dual_ambient_intake')),
      findsOneWidget,
    );

    // Yukarı çık ve Motor Suyu Sıcaklığına dokun -> tavsiye notu + Max=110 + Sesli İkaz ayarla
    await tester.scrollUntilVisible(
      find.byKey(const Key('gauge_tile_gauge_0105')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('gauge_tile_gauge_0105')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('threshold_recommended_note')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('threshold_max_input')),
      '110',
    );
    await tester.tap(find.byKey(const Key('threshold_audio_checkbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('threshold_apply_button')));
    await tester.pumpAndSettle();

    // Kademeli renk testi: 107°C -> Turuncu, 109°C -> Kırmızı, 110°C -> Sınır Aşıldı + Sesli İkaz!
    controller.activeSimulator!.stepDrivePhysics(coolantTempC: 107.0);
    await controller.pollLiveSensorsOnce(elapsedOverride: Duration.zero);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gauge_alert_orange_gauge_0105')), findsOneWidget);
    expect(audioAlerts, isEmpty);

    controller.activeSimulator!.stepDrivePhysics(coolantTempC: 109.0);
    await controller.pollLiveSensorsOnce(elapsedOverride: Duration.zero);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gauge_alert_red_gauge_0105')), findsOneWidget);
    expect(audioAlerts, isEmpty);

    controller.activeSimulator!.stepDrivePhysics(coolantTempC: 110.0);
    await controller.pollLiveSensorsOnce(elapsedOverride: Duration.zero);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('gauge_alert_critical_gauge_0105')),
      findsOneWidget,
    );
    expect(audioAlerts, contains('gauge_0105'));

    // Uzun bas -> X kaldırma ikonu çıkar -> dokununca gösterge kaldırılır
    await tester.longPress(find.byKey(const Key('gauge_tile_gauge_0111')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('remove_gauge_gauge_0111')), findsOneWidget);
    await tester.tap(find.byKey(const Key('remove_gauge_gauge_0111')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gauge_tile_gauge_0111')), findsNothing);

    // Kaydet butonu aktif -> Sürekli kaydet
    await tester.tap(find.byKey(const Key('dashboard_save_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save_scope_once_button')), findsOneWidget);
    expect(find.byKey(const Key('save_scope_permanent_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('save_scope_permanent_button')));
    await tester.pumpAndSettle();
    expect(controller.activeDashboardLayout.isSavedPermanently, isTrue);
  });

  testWidgets(
      'Normal Mod (Eko Çubuğu + 1–10 Puanla), Kendim Tasarlayacağım (Sağ Çekmece), HUD Aynalama ve Yatay/Dikey düzen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final (controller, db, _) = await createController();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await controller.addVehicle(
      const VehicleProfile(
        id: 'td-megane',
        make: 'Renault',
        model: 'Megane',
        year: 2020,
        engineCode: 'K9K',
        engineName: '1.5 Blue dCi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Bosch MD1CS006',
        detectedEcu: 'Bosch MD1CS006',
        ecuOptimized: true,
        isActive: true,
      ),
    );
    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.modernTurboDiesel,
      channelType: ObdConnectionType.wifi,
      enableLivePhysicsJitter: false,
    );
    if (controller.pendingEcuVerification != null) {
      await controller.acceptDetectedEcuSwitch();
    }

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    await openDashboardModes(tester);

    // 1. Normal Moda geç -> Eko Çubuğu + G-Kuvveti + Sürüş Ekonomisini Puanla (1–10)
    await tester.tap(find.byKey(const Key('dash_mode_normal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('eco_driving_bar')), findsOneWidget);
    expect(find.byKey(const Key('score_eco_driving_button')), findsOneWidget);

    await controller.pollLiveSensorsOnce(
      elapsedOverride: const Duration(seconds: 10),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('score_eco_driving_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('eco_score_value_text')), findsOneWidget);
    expect(find.byKey(const Key('eco_score_message_text')), findsOneWidget);
    expect(find.textContaining('10 üzerinden'), findsOneWidget);
    await tester.tap(find.byKey(const Key('eco_score_close_button')));
    await tester.pumpAndSettle();

    // 2. Kendim Tasarlayacağım -> Gösterge Ata -> Sağdan açılan çekmece -> Ekle
    await tester.tap(find.byKey(const Key('dash_mode_custom')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assign_gauge_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sensor_assign_end_drawer')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('drawer_sensor_search')),
      'Turbo',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drawer_sensor_derived:turbo_boost_bar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('drawer_add_gauges_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('gauge_tile_gauge_turbo_boost_bar')),
      findsOneWidget,
    );

    // 3. Ön Cam HUD Aynalama aç
    await tester.tap(find.byKey(const Key('dashboard_hud_toggle_button')));
    await tester.pumpAndSettle();
    expect(controller.hudMirrorEnabled, isTrue);
    expect(find.byKey(const Key('dashboard_hud_mirror_transform')), findsOneWidget);
    expect(find.byKey(const Key('dashboard_hud_active_banner')), findsOneWidget);

    // 4. Yatay (Landscape) ekran düzeninde taşma hatası olmamalı
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
