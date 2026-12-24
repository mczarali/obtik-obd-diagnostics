import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/simulator/simulated_vehicle_profile.dart';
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
    final logger = DiagnosticLogger();
    final secureConfig = SecureConfigService(
      store: InMemorySecureKeyValueStore(),
      environment: const AppEnvironment(projectNumber: '330798354405'),
    );
    final controller = ObtikController(
      database: db,
      secureConfig: secureConfig,
      logger: logger,
      simulatorChunkDelay: Duration.zero,
      fuelPriceService: FuelPriceService(
        database: db,
        logger: logger,
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      ),
    );
    await controller.initialize();
    return (controller, db);
  }

  testWidgets(
      'Araç ekleme sihirbazı: hızlı arama, benzinlide LPG sorusu, Bilmiyorum ECU ve tekil araç silme',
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

    // '+' ile Araç Yönetimi aç -> Araç Ekle sihirbazına gir
    await tester.tap(find.byKey(const Key('top_right_add_vehicle_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_add_vehicle_button')));
    await tester.pumpAndSettle();

    // Hızlı arama ile Fiat filtrele
    await tester.enterText(
      find.byKey(const Key('vehicle_catalog_search_field')),
      'Fiat',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_make_Fiat')));
    await tester.pumpAndSettle();

    final lineaFinder = find.byKey(const Key('catalog_model_fiat-linea'));
    await tester.scrollUntilVisible(
      lineaFinder,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(lineaFinder);
    await tester.pumpAndSettle();

    final year2014 = find.byKey(const Key('catalog_year_2014'));
    await tester.scrollUntilVisible(
      year2014,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(year2014);
    await tester.pumpAndSettle();

    // Benzinli motor seçildiğinde "Aracınızda LPG var mı?" sorusu gelmeli
    await tester.tap(find.byKey(const Key('catalog_engine_350a1000-2007')));
    await tester.pumpAndSettle();
    expect(find.text('Aracınızda LPG var mı?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('lpg_yes_button')));
    await tester.pumpAndSettle();

    // ECU ekranı ve "Bilmiyorum" seçeneği
    expect(find.text("Aracınızdaki ECU'yu seçin"), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('ecu_unknown_button')),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(const Key('ecu_unknown_button')));
    await tester.tap(find.byKey(const Key('ecu_unknown_button')));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Yeni aktif araç Fiat Linea 1.4 Fire (LPG) olmalı (başlangıçta araç yoktur)
    expect(controller.activeVehicle?.make, 'Fiat');
    expect(controller.activeVehicle?.model, 'Linea');
    expect(controller.activeVehicle?.hasLpg, isTrue);
    expect(controller.activeVehicle?.effectiveCostFuelType, FuelType.lpg);
    expect(controller.vehicles.length, 1);

    // Şimdi eklenen Fiat Linea'yı güvenli silme ile kaldır
    await tester.tap(find.byKey(const Key('top_right_add_vehicle_button')));
    await tester.pumpAndSettle();
    final lineaId = controller.activeVehicle!.id;
    await tester.tap(find.byKey(Key('delete_vehicle_$lineaId')));
    await tester.pumpAndSettle();

    expect(
      find.text('Bu araç kaldırıldığında araca dair tüm veriler silinecektir.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('confirm_delete_vehicle_button')));
    await tester.pumpAndSettle();

    expect(controller.vehicles, isEmpty);
    expect(controller.activeVehicle, isNull);
    expect(find.text('Araç Seçilmedi'), findsOneWidget);
  });

  testWidgets('Dizel ve Elektrikli araçlarda LPG sorusu kesinlikle sorulmaz',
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

    // Dizel akışı (Fiat Linea 1.3 Multijet)
    await tester.tap(find.byKey(const Key('top_right_add_vehicle_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_add_vehicle_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('vehicle_catalog_search_field')),
      'Fiat',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_make_Fiat')));
    await tester.pumpAndSettle();
    final lineaDiesel = find.byKey(const Key('catalog_model_fiat-linea'));
    await tester.scrollUntilVisible(
      lineaDiesel,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(lineaDiesel);
    await tester.pumpAndSettle();
    final year2014Diesel = find.byKey(const Key('catalog_year_2014'));
    await tester.scrollUntilVisible(
      year2014Diesel,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(year2014Diesel);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_engine_199a3000-2007')));
    await tester.pumpAndSettle();

    expect(find.text('Aracınızda LPG var mı?'), findsNothing);
    expect(find.text("Aracınızdaki ECU'yu seçin"), findsOneWidget);

    // Geri dönüp Elektrikli araç (Togg T10X) kontrol et
    await tester.tap(find.byKey(const Key('wizard_back_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wizard_back_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wizard_back_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wizard_back_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('vehicle_catalog_search_field')),
      'Togg',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_make_Togg')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_model_togg-t10x')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_year_2025')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_engine_togg-edm-2023')));
    await tester.pumpAndSettle();

    expect(find.text('Aracınızda LPG var mı?'), findsNothing);
    expect(find.text("Aracınızdaki ECU'yu seçin"), findsOneWidget);
  });

  testWidgets(
      'Canlı ECU tespiti Reddet -> sarı ECU Optimize Et ve Kabul Et otomatik geçiş',
      timeout: const Timeout(Duration(seconds: 8)),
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

    // Yanlış seçilmiş ECU'lu Citroën C4 yükle
    await controller.addVehicle(
      const VehicleProfile(
        id: 'c4-wrong-ecu',
        make: 'Citroën',
        model: 'C4',
        year: 2016,
        engineCode: 'DV6FD',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Siemens / Continental SID807',
        isActive: true,
      ),
    );

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    // Simülatörle bağlan (CALID EDC17C60-96921401 -> Bosch EDC17C60 tespit edecek)
    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.modernTurboDiesel,
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Aracınıza takılı olan ECU'yu tespit ettim. Aracınızın doğru ECU'suna bağlanacağım.",
      ),
      findsOneWidget,
    );

    // 1. Reddet -> bağlantı kesilmeden devam etmeli ve sarı optimize banner açılmalı
    await tester.tap(find.byKey(const Key('ecu_mismatch_reject_button')));
    await tester.pumpAndSettle();

    expect(controller.isConnected, isTrue);
    expect(controller.activeVehicle?.ecuOptimized, isFalse);

    await tester.tap(find.byKey(const Key('top_right_vehicle_name_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('ECU Optimize Et (Doğru Seçeneğe Bağlan)'),
      findsOneWidget,
    );

    // Sarı bannera basınca otomatik doğru ECU'ya geçer ve yeniden bağlanır
    await tester.tap(find.byKey(const Key('ecu_optimize_yellow_banner')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pumpAndSettle();
    expect(controller.activeVehicle?.ecuOptimized, isTrue);
    expect(
      controller.activeVehicle?.selectedEcu,
      contains('EDC17C60'),
    );

    // 2. Kabul Et senaryosunu da doğrula (yanlış ECU -> bağlan -> Kabul Et)
    await controller.disconnectObd();
    await controller.addVehicle(
      const VehicleProfile(
        id: 'c4-wrong-ecu-accept',
        make: 'Citroën',
        model: 'C4',
        year: 2016,
        engineCode: 'DV6FD',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Siemens / Continental SID807',
        isActive: true,
      ),
    );
    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.modernTurboDiesel,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ecu_mismatch_accept_button')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pumpAndSettle();

    expect(controller.isConnected, isTrue);
    expect(controller.activeVehicle?.ecuOptimized, isTrue);
    expect(controller.activeVehicle?.selectedEcu, contains('EDC17C60'));
  });

  testWidgets('Aracıma Dair Bilgiler ekranı tüm fabrika teknik özelliklerini dar telefonda taşmasız gösterir',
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
        id: 'specs-c4-hdi',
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

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('menu_vehicle_specs')),
      200,
    );
    await tester.ensureVisible(find.byKey(const Key('menu_vehicle_specs')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu_vehicle_specs')));
    await tester.pumpAndSettle();

    expect(find.text('Aracıma Dair Bilgiler'), findsOneWidget);
    expect(find.text('DV6FD'), findsOneWidget);
    expect(find.text('89 °C'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('50 Litre'), 200);
    expect(find.text('50 Litre'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('62 Ah • 600 CCA'), 250);
    expect(find.text('62 Ah • 600 CCA'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('205/55 R16'), 200);
    expect(find.text('205/55 R16'), findsOneWidget);
  });
}
