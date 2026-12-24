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
        buildTimeApiKey: 'AQ.Phase4WidgetTestKey1234',
        projectNumber: '330798354405',
      ),
    );
    final controller = ObtikController(
      database: db,
      secureConfig: secureConfig,
      logger: logger,
      adapterPostResetDelay: Duration.zero,
    );
    await controller.initialize();
    return (controller, db);
  }

  testWidgets(
      'Arıza Kodlarını Tara: Mod 03/07/0101/02 okuma, Türkçe sözlük, geçmiş ve Mod 04 güvenli silme',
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
        id: 'phase4-c4-hdi',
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

    await connectTestObdDevice(
      controller,
      archetype: VehicleSimArchetype.modernTurboDiesel,
      channelType: ObdConnectionType.ble,
      initialRpmOverride: 0,
    );

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    // Arıza Kodlarını Tara modülüne gir -> otomatik tarama başlar
    await tester.tap(find.byKey(const Key('menu_scan_dtc')));
    await tester.pumpAndSettle();

    final verticalScroll = find.byType(Scrollable).first;
    expect(find.text('MIL: YANIYOR'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_card_P1400_active')),
      160,
      scrollable: verticalScroll,
    );
    expect(find.byKey(const Key('dtc_card_P1400_active')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_card_P0401_active')),
      180,
      scrollable: verticalScroll,
    );
    expect(find.byKey(const Key('dtc_card_P0401_active')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_card_P0299_pending')),
      180,
      scrollable: verticalScroll,
    );
    expect(find.byKey(const Key('dtc_card_P0299_pending')), findsOneWidget);

    // Sekme 2: Emisyon & Muayene (Mod 0101)
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_tab_readiness')),
      -200,
      scrollable: verticalScroll,
    );
    await tester.tap(find.byKey(const Key('dtc_tab_readiness')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dtc_readiness_card')), findsOneWidget);
    expect(find.textContaining('Dizel Partikül Filtresi (DPF)'), findsOneWidget);

    // Sekme 3: Dondurulmuş Kare (Mod 02)
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_tab_freezeFrame')),
      -180,
      scrollable: verticalScroll,
    );
    await tester.tap(find.byKey(const Key('dtc_tab_freezeFrame')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dtc_freeze_frame_card')), findsOneWidget);
    expect(find.text('2480 RPM'), findsOneWidget);
    expect(find.text('820 bar'), findsOneWidget);

    // Sekme 4: Türkçe Kod Sözlüğü (Bilinen & Bilinmeyen J2012 kodları)
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_tab_dictionary')),
      -180,
      scrollable: verticalScroll,
    );
    await tester.tap(find.byKey(const Key('dtc_tab_dictionary')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('dtc_dictionary_search')),
      'P1789',
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_card_P1789_dict')),
      180,
      scrollable: verticalScroll,
    );
    expect(find.byKey(const Key('dtc_card_P1789_dict')), findsOneWidget);
    expect(find.textContaining('Şanzıman'), findsWidgets);

    // Canlı Taramaya dön ve Güvenli Arıza Silme (Mod 04) akışını test et
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_tab_liveScan')),
      -220,
      scrollable: verticalScroll,
    );
    await tester.tap(find.byKey(const Key('dtc_tab_liveScan')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_clear_button')),
      -220,
      scrollable: verticalScroll,
    );
    await tester.tap(find.byKey(const Key('dtc_clear_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dtc_clear_confirm_dialog')), findsOneWidget);
    expect(find.textContaining('Mod 04'), findsWidgets);

    // Önce Vazgeç -> kodlar silinmemeli
    await tester.tap(find.byKey(const Key('dtc_clear_cancel_button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_card_P1400_active')),
      160,
      scrollable: verticalScroll,
    );
    expect(find.byKey(const Key('dtc_card_P1400_active')), findsOneWidget);

    // Şimdi fiziksel güvenlik onay kutusunu işaretle -> Evet, Hafızayı Temizle
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_clear_button')),
      -200,
      scrollable: verticalScroll,
    );
    await tester.tap(find.byKey(const Key('dtc_clear_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dtc_clear_parked_checkbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dtc_clear_confirm_button')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_clean_result_card')),
      180,
      scrollable: verticalScroll,
    );
    expect(find.byKey(const Key('dtc_clean_result_card')), findsOneWidget);
    expect(find.text('MIL: SÖNÜK'), findsOneWidget);

    // Geçmiş sekmesinde temizlenme tarihi kayıtlı olmalı
    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_tab_history')),
      -180,
      scrollable: verticalScroll,
    );
    await tester.tap(find.byKey(const Key('dtc_tab_history')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Temizlendi').first,
      180,
      scrollable: verticalScroll,
    );
    expect(find.textContaining('Temizlendi'), findsWidgets);
  });

  testWidgets(
      'LPG araç bağlamı, dar (360x780) ve yatay (844x390) ekranlarda sıfır taşma ile çalışır',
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
        id: 'linea-lpg-test',
        make: 'Fiat',
        model: 'Linea',
        year: 2014,
        engineCode: '350A1000',
        engineName: '1.4 Fire',
        fuelType: FuelType.benzin,
        hasLpg: true,
        selectedEcu: 'Magneti Marelli IAW 5SF8',
      ),
    );
    await connectTestObdDevice(controller, 
      archetype: VehicleSimArchetype.lpgConvertedGasoline,
      channelType: ObdConnectionType.wifi,
    );

    await tester.pumpWidget(
      ObtikApp(controller: controller, showLaunchDisclaimer: false),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('menu_scan_dtc')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('dtc_card_P0171_active')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('dtc_card_P0171_active')), findsOneWidget);
    expect(find.textContaining('LPG'), findsWidgets);

    // Yatay (Landscape) moda çevir ve taşma olmadığını doğrula
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
