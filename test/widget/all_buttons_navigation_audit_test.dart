import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/test_obd_transport_helper.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  const sampleVehicle = VehicleProfile(
    id: 'audit-c4-2016',
    make: 'Citroën',
    model: 'C4',
    year: 2016,
    engineCode: 'DV6FD',
    engineName: '1.6 BlueHDi 120 BG',
    fuelType: FuelType.motorin,
    hasLpg: false,
    selectedEcu: 'Bosch EDC17C60',
    detectedEcu: 'Bosch EDC17C60',
    ecuOptimized: true,
    isActive: true,
  );

  Future<(ObtikController, LocalDatabase)> createController() async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    final logger = DiagnosticLogger();
    final controller = ObtikController(
      database: db,
      secureConfig: SecureConfigService(
        store: InMemorySecureKeyValueStore(),
        environment: const AppEnvironment(projectNumber: '330798354405'),
      ),
      logger: logger,
      fuelPriceService: FuelPriceService(
        database: db,
        logger: logger,
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      ),
      adapterPostResetDelay: Duration.zero,
      autoStartLivePolling: false,
    );
    await controller.initialize();
    return (controller, db);
  }

  Future<void> scrollHomeAndTap(WidgetTester tester, Key key) async {
    final homeScroll = find
        .descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable),
        )
        .first;
    final scrollableState = tester.state<ScrollableState>(homeScroll);
    scrollableState.position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(key),
      160,
      scrollable: homeScroll,
    );
    await tester.ensureVisible(find.byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
  }

  group('Tam Uygulama Buton ve Etkileşim Denetimi (Sıfır Ölü Buton)', () {
    testWidgets(
      'Bağlantısız (Çevrimdışı) modda tüm ana ekran, ayarlar, araç, DTC, ODX, konsol, gösterge, canlı sensör ve asistan butonları sıfır hatayla çalışır',
      (WidgetTester tester) async {
        // Her buton tıklamasında hit-test kaçmasını ölümcül hata yap (sıfır örtülü buton kanıtı)
        final prevFatal = WidgetController.hitTestWarningShouldBeFatal;
        WidgetController.hitTestWarningShouldBeFatal = true;
        addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = prevFatal);

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final clipboardLog = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final map = Map<String, dynamic>.from(call.arguments as Map);
            clipboardLog.add(map['text'] as String? ?? '');
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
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

        // 1. Üst Çubuk: Ayarlar & Hakkında (Obtik / by Zaralıoğlu) + Yakıt + API anahtarı diyalogları
        await tester.tap(find.byKey(const Key('top_left_fuel_settings_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('settings_about_obtik_card')), findsOneWidget);
        expect(find.text('Obtik: OBD & Araç Arıza Teşhis'), findsOneWidget);
        expect(find.textContaining('by Zaralıoğlu'), findsOneWidget);

        await tester.tap(find.byKey(const Key('fuel_tile_benzin')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('manual_price_save_button')), findsOneWidget);
        await tester.tap(find.text('Vazgeç'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('fuel_settings_set_api_key_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('ai_api_key_save_button')), findsOneWidget);
        await tester.tap(find.text('Vazgeç'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('close_fuel_settings_button')));
        await tester.pumpAndSettle();

        // 2. Üst Sağ '+' ve Hızlı Araç Ekle -> Araç Yönetimi -> Sihirbaz -> Geri -> Kapat
        await tester.tap(find.byKey(const Key('top_right_add_vehicle_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sheet_add_vehicle_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('wizard_list_make')), findsOneWidget);
        await tester.tap(find.byKey(const Key('wizard_back_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('close_vehicle_sheet_button')));
        await tester.pumpAndSettle();

        // 3. Alt Kontrol: HUD Aynalama Aç / Kapat
        await tester.tap(find.byKey(const Key('hud_mirror_toggle_button')));
        await tester.pumpAndSettle();
        expect(controller.hudMirrorEnabled, isTrue);
        await tester.tap(find.byKey(const Key('hud_mirror_toggle_button')));
        await tester.pumpAndSettle();
        expect(controller.hudMirrorEnabled, isFalse);

        // 4. Aracıma Dair Bilgiler (Araç yokken aktif 'Araç Ekle' butonu çalışmalı!)
        await scrollHomeAndTap(tester, const Key('menu_vehicle_specs'));
        expect(
          find.byKey(const Key('vehicle_specs_add_vehicle_button')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('vehicle_specs_add_vehicle_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('sheet_add_vehicle_button')), findsOneWidget);
        await tester.tap(find.byKey(const Key('close_vehicle_sheet_button')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 5. Arıza Kodlarını Tara (Çevrimdışı): Tüm 5 sekme + ODX/Adaptör/Konsol/Rapor araç çubuğu!
        await scrollHomeAndTap(tester, const Key('menu_scan_dtc'));
        for (final tab in const [
          'dtc_tab_readiness',
          'dtc_tab_freezeFrame',
          'dtc_tab_dictionary',
          'dtc_tab_history',
          'dtc_tab_liveScan',
        ]) {
          await tester.tap(find.byKey(Key(tab)));
          await tester.pumpAndSettle();
        }
        // Çevrimdışı araç çubuğu: ODX/PDX (boş yol -> açık Türkçe uyarı), Adaptör, Konsol, Rapor
        await tester.tap(find.byKey(const Key('dtc_scan_mode_full')));
        await tester.pumpAndSettle();
        expect(controller.fullModuleScanSelected, isTrue);
        await tester.tap(find.byKey(const Key('dtc_scan_mode_quick')));
        await tester.pumpAndSettle();
        expect(controller.fullModuleScanSelected, isFalse);

        await tester.tap(find.byKey(const Key('dtc_open_odx_import_icon')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('odx_import_path_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('odx_import_status_banner')), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dtc_open_adapter_report_icon')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('adapter_sheet_connect_btn')), findsOneWidget);
        await tester.tap(find.byKey(const Key('run_adapter_capability_test_btn')));
        await tester.pumpAndSettle();
        expect(find.textContaining('önce bir OBD adaptörüne bağlanın'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dtc_open_console_icon')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('console_export_jsonl_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('console_close_btn')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dtc_copy_report_icon')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 6. Gösterge Modları (Çevrimdışı): Spor / Normal / Kendim Tasarlayacağım + HUD
        await scrollHomeAndTap(tester, const Key('menu_dashboard_modes'));
        for (final modeKey in const [
          'dash_mode_normal',
          'dash_mode_custom',
          'dash_mode_sport',
        ]) {
          await tester.tap(find.byKey(Key(modeKey)));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(const Key('dashboard_hud_toggle_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dashboard_hud_toggle_button')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 7. Canlı Sensör Verileri (Çevrimdışı): Kategori sekmeleri çalışmalı
        await scrollHomeAndTap(tester, const Key('menu_live_sensors'));
        await tester.tap(find.byKey(const Key('sensor_filter_airFuel')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sensor_filter_all')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 8. Sürüş Esnasında Test & Asistan (Çevrimdışı): Yerel analiz + boş soru geri bildirimi
        await scrollHomeAndTap(tester, const Key('menu_ai_assistant'));
        final offlineAsstScroll = find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('assistant_analyze_button')),
          180,
          scrollable: offlineAsstScroll,
        );
        await tester.ensureVisible(
          find.byKey(const Key('assistant_analyze_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('assistant_analyze_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('assistant_status_banner')), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('assistant_send_question_button')),
          180,
          scrollable: offlineAsstScroll,
        );
        await tester.ensureVisible(
          find.byKey(const Key('assistant_send_question_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('assistant_send_question_button')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Lütfen bir soru yazın'), findsOneWidget);
        // 2 sn SnackBar temizce kapansın, sonra ana ekran alt dock butonunu test et
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 9. Bağlantı Kapısı: Reddet -> iptal; Kabul Et -> Bluetooth Classic (SPP) varsayılanı açılır (Sanal/Demo YOK!)
        await tester.tap(find.byKey(const Key('home_obd_connect_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('disclaimer_reject_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('scan_devices_button')), findsNothing);

        await tester.tap(find.byKey(const Key('home_obd_connect_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('disclaimer_accept_button')));
        await tester.pumpAndSettle();
        expect(find.text('Bluetooth Classic (SPP)'), findsWidgets);
        expect(find.textContaining('Sanal ELM327'), findsNothing);
        expect(find.byKey(const Key('scan_devices_button')), findsOneWidget);
        expect(find.byKey(const Key('open_odx_import_from_connect_btn')), findsOneWidget);
        expect(find.byKey(const Key('open_adapter_capability_report_btn')), findsOneWidget);
        expect(find.byKey(const Key('open_diagnostic_console_btn')), findsOneWidget);

        await tester.tap(find.byKey(const Key('open_odx_import_from_connect_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('odx_pick_device_file_btn')), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('close_connection_sheet_button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Bağlı (Simülatör Senaryo A) modda Bağlantı, DTC/Silme/Rapor, Canlı Sensör, Sürüş Testi, Asistan ve Gösterge butonları %100 çalışır',
      (WidgetTester tester) async {
        // Her buton tıklamasında hit-test kaçmasını ölümcül hata yap (sıfır örtülü buton kanıtı)
        final prevFatal = WidgetController.hitTestWarningShouldBeFatal;
        WidgetController.hitTestWarningShouldBeFatal = true;
        addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = prevFatal);

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final copiedTexts = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final map = Map<String, dynamic>.from(call.arguments as Map);
            copiedTexts.add(map['text'] as String? ?? '');
          }
          return null;
        });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        final (controller, db) = await createController();
        addTearDown(() async {
          controller.dispose();
          await db.close();
        });
        await controller.addVehicle(sampleVehicle);

        await tester.pumpWidget(
          ObtikApp(controller: controller, showLaunchDisclaimer: false),
        );
        await tester.pumpAndSettle();

        // 1. Bağlantı alt sayfası Bluetooth Classic (SPP) varsayılanını açar; ardından test OBD taşıma köprüsü bağlanır
        await tester.tap(find.byKey(const Key('home_obd_connect_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('disclaimer_accept_button')));
        await tester.pumpAndSettle();
        expect(find.text('Bluetooth Classic (SPP)'), findsWidgets);
        expect(find.textContaining('Sanal Adaptör'), findsNothing);
        await tester.tap(find.byKey(const Key('close_connection_sheet_button')));
        await tester.pumpAndSettle();

        await connectTestObdDevice(
          controller,
          archetype: VehicleSimArchetype.modernTurboDiesel,
          channelType: ObdConnectionType.bluetoothClassic,
          adapterScenario: SimAdapterScenario.scenarioAPic18Psa,
        );
        await tester.pumpAndSettle();
        expect(controller.isConnected, isTrue);

        // 2. TL Yakıt Kartı Sıfırla diyaloğu (Vazgeç)
        await tester.tap(find.byKey(const Key('tl_cost_reset_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Vazgeç'));
        await tester.pumpAndSettle();

        // 3. Arıza Kodlarını Tara: Otomatik tarama + Yeniden Tara + Rapor Kopyala + Konsol + Adaptör Raporu + Arıza Sil Diyaloğu
        await scrollHomeAndTap(tester, const Key('menu_scan_dtc'));
        expect(find.byKey(const Key('ecu_outcomes_summary_card')), findsOneWidget);

        await tester.tap(find.byKey(const Key('dtc_copy_report_icon')));
        await tester.pumpAndSettle();
        expect(
          copiedTexts.any((t) => t.contains('Obtik: OBD & Araç Arıza Teşhis')),
          isTrue,
        );

        await tester.tap(find.byKey(const Key('dtc_open_console_icon')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('console_pause_toggle_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('console_export_jsonl_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('console_close_btn')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dtc_open_adapter_report_icon')));
        await tester.pumpAndSettle();
        await Scrollable.ensureVisible(
          tester.element(find.byKey(const Key('export_adapter_jsonl_btn'))),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('export_adapter_jsonl_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        // Arıza Sil -> DtcClearSafetyDialog onay kutusu kontrolü -> Vazgeç
        await tester.tap(find.byKey(const Key('dtc_clear_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('dtc_clear_confirm_dialog')), findsOneWidget);
        await tester.tap(find.byKey(const Key('dtc_clear_parked_checkbox')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('dtc_clear_cancel_button')));
        await tester.pumpAndSettle();

        await tester.pageBack();
        await tester.pumpAndSettle();

        // 4. Canlı Sensör Verileri -> Başlat/Duraklat -> Kategori -> Canlı Analiz Asistanı kısayolu
        await scrollHomeAndTap(tester, const Key('menu_live_sensors'));
        await controller.pollLiveSensorsOnce(elapsedOverride: Duration.zero);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('live_poll_toggle_button')));
        await tester.pump();
        expect(controller.isLivePolling, isTrue);
        await tester.tap(find.byKey(const Key('live_poll_toggle_button')));
        await tester.pumpAndSettle();
        expect(controller.isLivePolling, isFalse);

        final liveScroll = find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first;
        await Scrollable.ensureVisible(
          tester.element(find.byKey(const Key('sensor_filter_airFuel'))),
          alignment: 0.4,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sensor_filter_airFuel')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sensor_filter_all')));
        await tester.pumpAndSettle();
        tester.state<ScrollableState>(liveScroll).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('live_open_assistant_button')));
        await tester.pumpAndSettle();

        // 5. Sürüş Esnasında Test + Canlı Analiz Asistanı tüm kontrol butonları
        final asstScroll = find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first;

        Future<void> tapInAssistant(Key key, {bool settle = true}) async {
          await Scrollable.ensureVisible(
            tester.element(find.byKey(key)),
            alignment: 0.5,
          );
          await tester.pump();
          await tester.tap(find.byKey(key));
          if (settle) {
            await tester.pumpAndSettle();
          } else {
            await tester.pump(const Duration(milliseconds: 50));
          }
        }

        await tapInAssistant(const Key('driving_test_start_button'), settle: false);
        await tapInAssistant(const Key('driving_test_pause_button'));
        await tapInAssistant(const Key('driving_test_resume_button'), settle: false);
        await tapInAssistant(const Key('driving_test_finish_button'));
        await tester.scrollUntilVisible(
          find.byKey(const Key('driving_test_history_card')),
          200,
          scrollable: asstScroll,
        );
        expect(find.byKey(const Key('driving_test_history_card')), findsOneWidget);

        tester.state<ScrollableState>(asstScroll).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tapInAssistant(const Key('driving_test_reset_button'));

        await tester.scrollUntilVisible(
          find.byKey(const Key('assistant_analyze_button')),
          180,
          scrollable: asstScroll,
        );
        await tapInAssistant(const Key('assistant_analyze_button'));
        await tapInAssistant(const Key('assistant_summary_button'));

        await tester.scrollUntilVisible(
          find.byKey(const Key('assistant_question_input')),
          180,
          scrollable: asstScroll,
        );
        await tester.ensureVisible(find.byKey(const Key('assistant_question_input')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('assistant_question_input')),
          'Motor sıcaklığı nasıl?',
        );
        await tapInAssistant(const Key('assistant_send_question_button'));
        expect(find.byKey(const Key('assistant_response_list')), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('assistant_copy_report_button')),
          -180,
          scrollable: asstScroll,
        );
        await tapInAssistant(const Key('assistant_copy_report_button'));
        expect(
          copiedTexts.any((t) => t.contains('Canlı Analiz ve Sürüş Raporu')),
          isTrue,
        );

        await tapInAssistant(const Key('assistant_clear_button'));
        expect(controller.assistantMessages, isEmpty);

        // Asistan -> Canlı Sensörler -> Ana Ekran geri dönüş
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 6. Gösterge Modları: Normal Puanla -> Kendim Tasarlayacağım Çekmece -> Kaydet (Yalnızca Bu Kez)
        await scrollHomeAndTap(tester, const Key('menu_dashboard_modes'));
        await tester.tap(find.byKey(const Key('dash_mode_normal')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('score_eco_driving_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('eco_score_close_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('dash_mode_custom')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('assign_gauge_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('sensor_assign_end_drawer')), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        await tester.pageBack();
        await tester.pumpAndSettle();

        // 7. Ana ekrandan Bağlantıyı Kes
        await tester.tap(find.byKey(const Key('home_obd_connect_button')));
        await tester.pumpAndSettle();
        expect(controller.isConnected, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
