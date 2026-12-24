import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/app_theme.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/obd_connect/obd_connection_sheet.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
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
          buildTimeApiKey: 'AQ.Phase2BWidgetTestKey1234',
          projectNumber: '330798354405',
        ),
      ),
      logger: DiagnosticLogger(),
      simulatorChunkDelay: Duration.zero,
    );
    await controller.initialize();
    return (controller, db);
  }

  testWidgets('Tek Uygulama Entegrasyonu: ObdConnectionSheet içinde DoIP Ethernet (ISO 13400) seçimi ve 13400 port ayarı',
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

    await tester.pumpWidget(
      MaterialApp(
        theme: ObtikTheme.buildDarkTheme(),
        home: Scaffold(body: ObdConnectionSheet(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    // Bağlantı türü açılır menüsünden DoIP Ethernet (ISO 13400) seç
    await tester.tap(find.byType(DropdownButtonFormField<ObdConnectionType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DoIP Ethernet (ISO 13400)').last);
    await tester.pumpAndSettle();

    expect(find.text('DoIP Geçit IP Adresi'), findsOneWidget);
    final portField = tester.widget<TextField>(
      find.byKey(const Key('wifi_port_input')),
    );
    expect(portField.controller?.text, '13400');
    expect(find.text('DoIP Araç Geçidi Ara (UDP 13400)'), findsOneWidget);
  });

  testWidgets('Tek Uygulama Entegrasyonu: DtcScanView -> ODX/PDX İçe Aktar -> DtcDetailCard ODX/PDX rozeti ve XXE koruması',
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
        id: 'psa-c4-odx',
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

    // ODX/PDX içe aktarma penceresini aç
    await tester.tap(find.byKey(const Key('dtc_open_odx_import_icon')));
    await tester.pumpAndSettle();
    expect(find.text('ODX / PDX Teşhis Tanım İçe Aktarma'), findsOneWidget);

    Future<void> waitForImportIdle() async {
      for (var i = 0; i < 80; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        if (find.byType(LinearProgressIndicator).evaluate().isEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();
    }

    // Önce geçerli PDX dosyasını yükle (arka plan Isolate.run -> duruma bağlı bekleme)
    final pdxPath = File('test/fixtures/odx/psa_edc17_sample.pdx').absolute.path;
    await tester.enterText(find.byKey(const Key('odx_path_input')), pdxPath);
    await tester.tap(find.byKey(const Key('odx_import_path_btn')));
    await tester.pump();
    await waitForImportIdle();

    expect(find.byKey(const Key('odx_bundle_psa_edc17_sample.pdx')), findsOneWidget);
    expect(find.textContaining('4 DTC'), findsWidgets);

    // Şimdi zararlı XXE dosyası ver -> güvenlik engeli mesajı görünmeli, uygulama çökmemeli
    final tmpDir = await tester.runAsync(
      () => Directory.systemTemp.createTemp('obtik_xxe_ui_'),
    );
    addTearDown(() async {
      if (tmpDir != null && tmpDir.existsSync()) {
        await tmpDir.delete(recursive: true);
      }
    });
    final xxeFile = File('${tmpDir!.path}/evil.odx');
    await tester.runAsync(
      () => xxeFile.writeAsString(
        '<?xml version="1.0"?><!DOCTYPE foo [<!ENTITY xxe SYSTEM "file:///etc/passwd">]><ODX/>',
      ),
    );
    await tester.enterText(find.byKey(const Key('odx_path_input')), xxeFile.path);
    await tester.tap(find.byKey(const Key('odx_import_path_btn')));
    await tester.pump();
    await waitForImportIdle();
    expect(find.textContaining('XXE/DTD'), findsOneWidget);

    // Sheet'i kapat -> DtcDetailCard artık ODX/PDX rozetini ve ODX başlığını göstermeli!
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
    expect(find.text('ODX/PDX'), findsWidgets);
    expect(find.textContaining('(ODX)'), findsWidgets);
  });
}
