import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/app_theme.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/dtc/widgets/dtc_clear_safety_dialog.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/obd_connect/adapter_capability_report_sheet.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/adapter_capability_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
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
    final controller = ObtikController(
      database: db,
      secureConfig: SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(
          buildTimeApiKey: 'AQ.Phase2AWidgetTestKey1234',
          projectNumber: '330798354405',
        ),
      ),
      logger: DiagnosticLogger(),
      simulatorChunkDelay: Duration.zero,
    );
    await controller.initialize();
    return (controller, db);
  }

  testWidgets('Adaptör Sağlık ve Yetkinlik Raporu UI: PIC18 rozeti, 103/114 skoru, PPS KO açıklaması ve JSONL dışa aktarma',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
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

    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.modernTurboDiesel,
      channelType: ObdConnectionType.ble,
    );

    final pic18Preview = AdapterCapabilityProfile.syntheticForClass(
      AdapterHardwareClass.pic18FullCommandSet,
      adapterKey: 'AA:BB:CC:11:22:33',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ObtikTheme.buildDarkTheme(),
        home: Scaffold(
          body: AdapterCapabilityReportSheet(
            controller: controller,
            previewProfile: pic18Preview,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('adapter_capability_summary_card')), findsOneWidget);
    expect(find.textContaining('PIC18F25K80'), findsWidgets);
    expect(find.text('103/114'), findsOneWidget);
    expect(find.textContaining('v1.4 / v1.4b Kritik Kapı: GEÇTİ'), findsOneWidget);
    expect(find.textContaining('PSA'), findsWidgets);
    expect(find.byKey(const Key('export_adapter_jsonl_btn')), findsOneWidget);
  });

  testWidgets('DtcClearSafetyDialog fiziksel onay kutusu kilidi ve RPM > 0 motor çalışıyor engeli',
      (WidgetTester tester) async {
    final (controller, db) = await createController();
    addTearDown(() async {
      controller.dispose();
      await db.close();
    });

    await controller.connectWithSimulator(
      archetype: VehicleSimArchetype.modernTurboDiesel,
      channelType: ObdConnectionType.ble,
    );
    // Motor 2150 RPM çalışıyor -> enforceEngineOffCheck: true kesinlikle engellemeli!
    await expectLater(
      () => controller.clearActiveVehicleDtcs(
        parkedIgnitionOnConfirmed: true,
        enforceEngineOffCheck: true,
      ),
      throwsA(isA<EngineRunningClearBlockedException>()),
    );
    expect(
      controller.lastDtcActionMessage,
      contains('motoru durdurup kontağı açık konuma getirin'),
    );

    // Fiziksel onay kutusu işaretlenmeden "Evet, Hafızayı Temizle" butonu pasif olmalı
    bool? dialogResult;
    await tester.pumpWidget(
      MaterialApp(
        theme: ObtikTheme.buildDarkTheme(),
        home: Builder(
          builder: (ctx) => ElevatedButton(
            onPressed: () async {
              dialogResult = await DtcClearSafetyDialog.show(
                ctx,
                activeCount: 2,
                pendingCount: 1,
                permanentCount: 0,
                requireExplicitCheckbox: true,
                hasSecurityGatewayLocked: true,
              );
            },
            child: const Text('Ac'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ac'));
    await tester.pumpAndSettle();

    final confirmBtnBefore = tester.widget<FilledButton>(
      find.byKey(const Key('dtc_clear_confirm_button')),
    );
    expect(confirmBtnBefore.onPressed, isNull);
    expect(find.textContaining('Güvenlik Geçidi'), findsOneWidget);

    await tester.tap(find.byKey(const Key('dtc_clear_parked_checkbox')));
    await tester.pumpAndSettle();

    final confirmBtnAfter = tester.widget<FilledButton>(
      find.byKey(const Key('dtc_clear_confirm_button')),
    );
    expect(confirmBtnAfter.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('dtc_clear_confirm_button')));
    await tester.pumpAndSettle();
    expect(dialogResult, isTrue);
  });

  testWidgets('DtcScanView Hızlı/Tam Modül Taraması, 6 açık ECU durumu, UDS 3B detay ve TX/RX konsolu',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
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
        id: 'psa-c4-ui',
        make: 'Citroën',
        model: 'C4',
        year: 2016,
        engineCode: 'DV6FD',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Bosch EDC17C60',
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

    await tester.tap(find.byKey(const Key('menu_scan_dtc')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('dtc_scan_mode_quick')), findsOneWidget);
    expect(find.byKey(const Key('dtc_scan_mode_full')), findsOneWidget);
    expect(find.byKey(const Key('ecu_outcomes_summary_card')), findsOneWidget);
    expect(find.textContaining('UDS 0x19'), findsWidgets);
    expect(find.byKey(const Key('uds_details_P1400')), findsOneWidget);

    // Canlı TX/RX Konsolunu aç
    await tester.tap(find.byKey(const Key('dtc_open_console_icon')));
    await tester.pumpAndSettle();
    expect(find.text('Canlı TX/RX Teşhis Konsolu (JSONL)'), findsOneWidget);
    expect(find.byKey(const Key('console_export_jsonl_btn')), findsOneWidget);
  });
}
