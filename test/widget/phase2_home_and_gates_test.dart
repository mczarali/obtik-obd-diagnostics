import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:obtik/app/app_theme.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/test_obd_transport_helper.dart';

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
      environment: const AppEnvironment(
        buildTimeApiKey: 'AQ.SyntheticPhase2WidgetTestKey1234',
        projectNumber: '330798354405',
      ),
    );
    final mockHttp = MockClient(
      (req) async => http.Response(
        '{"data":{"benzin":46.50,"motorin":47.10,"lpg":24.40}}',
        200,
      ),
    );
    final controller = ObtikController(
      database: db,
      secureConfig: secureConfig,
      logger: logger,
      fuelPriceService: FuelPriceService(
        database: db,
        logger: logger,
        httpClient: mockHttp,
      ),
    );
    await controller.initialize();
    return (controller, db);
  }

  testWidgets('Açılışta zorunlu Sorumluluk Reddi çıkar; Reddet bağlantıyı engeller, Kabul Et açar',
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

    await tester.pumpWidget(ObtikApp(controller: controller));
    await tester.pumpAndSettle();

    // Açılış kapısı görünür
    expect(find.text('Sorumluluk Reddi ve Güvenlik Uyarısı'), findsOneWidget);
    expect(find.textContaining('yetkili servis'), findsOneWidget);

    await tester.tap(find.byKey(const Key('disclaimer_accept_button')));
    await tester.pumpAndSettle();
    expect(controller.disclaimerAcceptedAtLaunch, isTrue);

    // Bağlantı butonuna basıldığında tekrar Sorumluluk Reddi kapısı çıkar
    await tester.tap(find.byKey(const Key('home_obd_connect_button')));
    await tester.pumpAndSettle();
    expect(find.text('Sorumluluk Reddi ve Güvenlik Uyarısı'), findsOneWidget);

    // Reddet seçilirse bağlantı iptal edilip Ana Ekranda kalınır
    await tester.tap(find.byKey(const Key('disclaimer_reject_button')));
    await tester.pumpAndSettle();
    expect(controller.isConnected, isFalse);
    expect(find.text('OBD Bağlantısı Kur'), findsOneWidget);

    // Tekrar dene -> Kabul Et -> Bağlantı sayfası Bluetooth Classic (SPP) varsayılanıyla açılır (Sanal/Demo YOK!)
    await tester.tap(find.byKey(const Key('home_obd_connect_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('disclaimer_accept_button')));
    await tester.pumpAndSettle();

    expect(find.text('Bluetooth Classic (SPP)'), findsWidgets);
    expect(find.textContaining('Sanal ELM327'), findsNothing);
    expect(find.byKey(const Key('scan_devices_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('close_connection_sheet_button')));
    await tester.pumpAndSettle();

    // Test OBD taşıma katmanı üzerinden Bluetooth Classic bağlantısı kur
    await connectTestObdDevice(
      controller,
      archetype: VehicleSimArchetype.modernTurboDiesel,
      channelType: ObdConnectionType.bluetoothClassic,
    );
    await tester.pumpAndSettle();
    expect(controller.isConnected, isTrue);

    // LED rengi yeşil olmalı
    final ledContainer = tester.widget<Container>(
      find.byKey(const Key('obd_status_led')),
    );
    final decoration = ledContainer.decoration as BoxDecoration;
    expect(decoration.color, ObtikTheme.emeraldMint);
  });

  testWidgets('Çevrimdışı pasif menüde 2 saniyelik tekil uyarı kuralı eksiksiz çalışır',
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

    // Bağlantı yokken LED kırmızı
    final ledContainer = tester.widget<Container>(
      find.byKey(const Key('obd_status_led')),
    );
    expect((ledContainer.decoration as BoxDecoration).color, ObtikTheme.criticalRed);

    // Pasif menüye gir (Arıza Kodlarını Tara)
    await tester.tap(find.byKey(const Key('menu_scan_dtc')));
    await tester.pumpAndSettle();

    // 1. dokunuş: uyarı görünmeli
    await tester.tap(find.byKey(const Key('passive_menu_tap_area')));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsOneWidget,
    );

    // 2 saniye dolunca uyarı otomatik kapanmalı
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsNothing,
    );

    // Aynı menü oturumunda tekrar dokunulduğunda bir daha gösterilmemeli
    await tester.tap(find.byKey(const Key('passive_menu_tap_area')));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsNothing,
    );

    // Geri dönüp tekrar girince yeniden 1 kez gösterilebilmeli
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu_scan_dtc')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('passive_menu_tap_area')));
    await tester.pump();
    expect(
      find.text('OBD bağlantısı yapmadınız, lütfen OBD bağlantısı yapın.'),
      findsOneWidget,
    );
    // Çıkışta timer sızıntısı olmaması için 2 sn tüket
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Sol üst yakıt ayarları, sağ üst ECU optimize sarısı, TL sıfırla ve 5. Aynalama butonu çalışır',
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
        id: 'test-c4-hdi',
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
    await controller.markActiveVehicleEcuUnoptimized('Delphi DCM6.2A');
    await controller.recordDriveFuelSlice(
      elapsed: const Duration(hours: 1),
      speedKmh: 60.0,
      fuelFlowLitersPerHour: 2.0,
    );

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    // 1. Sağ üst araç adına dokun -> sarı "ECU Optimize Et" uyarısı görünür ve temizlenir
    await tester.tap(find.byKey(const Key('top_right_vehicle_name_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('ECU Optimize Et (Doğru Seçeneğe Bağlan)'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('ecu_optimize_yellow_banner')));
    await tester.pumpAndSettle();
    expect(controller.activeVehicle!.ecuOptimized, isTrue);

    // 2. Sol üst Ayarlar -> Güncelle ve Manuel Fiyat Girişi
    await tester.tap(find.byKey(const Key('top_left_fuel_settings_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fuel_refresh_button')));
    await tester.pumpAndSettle();
    expect(controller.fuelPrices.motorinTl, closeTo(47.10, 0.01));

    await tester.tap(find.byKey(const Key('fuel_tile_motorin')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('manual_price_input_motorin')),
      '48,25',
    );
    await tester.tap(find.byKey(const Key('manual_price_save_button')));
    await tester.pumpAndSettle();
    expect(controller.fuelPrices.motorinTl, closeTo(48.25, 0.01));

    // Sheet kapat
    await tester.tap(find.byKey(const Key('close_fuel_settings_button')));
    await tester.pumpAndSettle();

    // 3. TL Sayacı Sıfırla
    expect(find.text('0.00 TL'), findsNothing);
    await tester.tap(find.byKey(const Key('tl_cost_reset_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_reset_tl_button')));
    await tester.pumpAndSettle();
    expect(find.text('0.00 TL'), findsOneWidget);

    // 4. 5. Buton Aynalama (HUD) Aç/Kapat — Ana Ekran ters dönmeden rozet gösterir
    await tester.tap(find.byKey(const Key('hud_mirror_toggle_button')));
    await tester.pumpAndSettle();
    expect(controller.hudMirrorEnabled, isTrue);
    expect(find.text('Ayna: Açık'), findsOneWidget);
    expect(find.byKey(const Key('home_hud_active_badge')), findsOneWidget);

    // Yatay (Landscape) kontrol
    tester.view.physicalSize = const Size(780, 360);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_obd_connect_button')), findsOneWidget);

    // Çevrimdışı DtcScanView'da Kod Sözlüğü sekmesi etkileşimli açılabilmeli
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu_scan_dtc')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dtc_tab_dictionary')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dtc_dictionary_search')), findsOneWidget);
  });
}
