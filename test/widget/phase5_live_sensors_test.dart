import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/simulator/simulated_vehicle_profile.dart';
import 'package:obtik/obd/simulator/virtual_elm327_simulator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  Future<(ObtikController, LocalDatabase)> createController() async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    final secureConfig = SecureConfigService(
      store: InMemorySecureKeyValueStore(),
      environment: const AppEnvironment(
        buildTimeApiKey: 'AQ.Phase5WidgetTestKey',
        projectNumber: '330798354405',
      ),
    );
    final controller = ObtikController(
      database: db,
      secureConfig: secureConfig,
      logger: DiagnosticLogger(),
      simulatorChunkDelay: Duration.zero,
      autoStartLivePolling: false,
    );
    await controller.initialize();
    return (controller, db);
  }

  Future<void> openLiveSensorsMenu(WidgetTester tester) async {
    final homeScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('menu_live_sensors')),
      120,
      scrollable: homeScroll,
    );
    await tester.drag(homeScroll, const Offset(0, -160));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu_live_sensors')));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'Çevrimdışı Canlı Sensörler: araca özel referans aralıklar, arama ve tek seferlik 2 sn toast',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final (controller, db) = await createController();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    await openLiveSensorsMenu(tester);

    // Araç özel referans aralıkları ve TL kartı çevrimdışıyken de görünür.
    await tester.scrollUntilVisible(
      find.byKey(const Key('live_sensor_card_0105')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('live_sensor_card_0105')), findsOneWidget);
    expect(find.textContaining('İdeal Değer Aralığı:'), findsWidgets);

    await tester.scrollUntilVisible(
      find.byKey(const Key('passive_menu_tap_area')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    // Pasif alana dokunma -> 1 kez toast çıkar ve 2 sn sonra kaybolur.
    await tester.tap(find.byKey(const Key('passive_menu_tap_area')));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsNothing,
    );

    // Aynı oturumda ikinci dokunuşta tekrar çıkmaz.
    await tester.tap(find.byKey(const Key('passive_menu_tap_area')));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsNothing,
    );

    // Çevrimdışı durumda bile sensör arama filtresi çalışır.
    await tester.enterText(
      find.byKey(const Key('live_sensor_search_input')),
      'MAF',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live_sensor_card_0110')), findsOneWidget);
    expect(find.byKey(const Key('live_sensor_card_0105')), findsNothing);
  });

  testWidgets(
      'Bağlı Canlı Sensörler: hararet/anomali sarı ⚠️ uyarısı, filtre, TL beslemesi ve dikey/yatay taşmasız düzen',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final (controller, db) = await createController();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await controller.addVehicle(
      const VehicleProfile(
        id: 'diesel_test_vehicle',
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
      ),
    );

    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.modernTurboDiesel,
      channelType: ObdConnectionType.ble,
    );

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    await openLiveSensorsMenu(tester);

    // Canlı veri çek + yakıt dilimi biriktir
    final beforeTl = controller.activeFuelLedger?.accumulatedTl ?? 0.0;
    await controller.pollLiveSensorsOnce(
      elapsedOverride: const Duration(seconds: 12),
    );
    await tester.pumpAndSettle();
    expect(controller.activeFuelLedger?.accumulatedTl ?? 0.0, greaterThan(beforeTl));

    // Hararet senaryosunu aç -> 0105 kartında sarı ⚠️ rozeti görünmeli
    await controller.setSimulatorAnomalyMode(SimAnomalyMode.overheatCoolant);
    await tester.pumpAndSettle();

    final listScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('sensor_warning_0105')),
      180,
      scrollable: listScroll,
    );
    expect(find.byKey(const Key('live_sensor_card_0105')), findsOneWidget);
    expect(find.byKey(const Key('sensor_warning_0105')), findsOneWidget);
    expect(find.text('⚠️'), findsWidgets);

    // Yukarı çık ve "Uyarılar ⚠️" filtresine bas
    await tester.scrollUntilVisible(
      find.byKey(const Key('sensor_filter_warnings')),
      -200,
      scrollable: listScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sensor_filter_warnings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live_sensor_card_0105')), findsOneWidget);

    // Geniş yatay (landscape) ekranda taşma hatası olmamalı
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'LPG araçta yakıt trim aralıkları (±%10) ve devirli otomatik döngü başlat/duraklat kontrolü',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final (controller, db) = await createController();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await controller.addVehicle(
      const VehicleProfile(
        id: 'lpg_sedan_test',
        make: 'Fiat',
        model: 'Egea',
        year: 2019,
        engineCode: '350A1000',
        engineName: '1.4 Fire 95 BG',
        fuelType: FuelType.benzin,
        hasLpg: true,
        selectedEcu: 'Magneti Marelli IAW 9GF',
        detectedEcu: 'Magneti Marelli IAW 9GF',
        ecuOptimized: true,
        isActive: true,
      ),
    );

    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.lpgConvertedGasoline,
      channelType: ObdConnectionType.bluetoothClassic,
    );
    // Simülatör daha iyi bir ECU tespit edip onay penceresi açarsa kullanıcı adına kabul et.
    if (controller.pendingEcuVerification != null) {
      await controller.acceptDetectedEcuSwitch();
    }

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    await openLiveSensorsMenu(tester);

    expect(find.textContaining('LPG Dönüşümlü Benzinli'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live_poll_toggle_button')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.isLivePolling, isTrue);

    await tester.tap(find.byKey(const Key('live_poll_toggle_button')));
    await tester.pump();
    expect(controller.isLivePolling, isFalse);

    // 0106 STFT kartına kaydır -> ±%10 LPG tolerans aralığını doğrula
    await tester.scrollUntilVisible(
      find.byKey(const Key('live_sensor_card_0106')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('-10.0 – 10.0 %'), findsWidgets);
  });
}
