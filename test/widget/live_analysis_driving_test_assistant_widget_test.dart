import 'dart:convert';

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
import 'package:obtik/features/ai_assistant/services/live_analysis_assistant_service.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../integration/real_car_live_analysis_and_driving_e2e_test.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  const realCarDevice = ObdDevice(
    id: '00:10:CC:4F:36:03',
    name: 'OBDII',
    address: '00:10:CC:4F:36:03',
    connectionType: ObdConnectionType.bluetoothClassic,
  );

  Future<(ObtikController, LocalDatabase, RealCarDualEcuElmTransport)>
      createConnectedRealCarApp({
    String apiKey = '',
    http.Client? assistantHttpClient,
  }) async {
    final db = LocalDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      customPath: inMemoryDatabasePath,
    );
    final logger = DiagnosticLogger();
    final transport = RealCarDualEcuElmTransport(
      rejectBareAtcra: true,
      tcmAlsoRepliesTo010C: true,
    )
      ..rpm = 1650.0
      ..speedKmh = 52.0
      ..coolantTempC = 90.0
      ..engineLoadPct = 36.0
      ..batteryVolt = 14.1;
    final engine = ObdProtocolEngine(
      logger: logger,
      commandTimeout: const Duration(seconds: 2),
    );
    final secureConfig = SecureConfigService(
      store: InMemorySecureKeyValueStore(),
      environment: AppEnvironment(buildTimeApiKey: apiKey),
    );
    final assistantService = LiveAnalysisAssistantService(
      secureConfig: secureConfig,
      logger: logger,
      httpClient: assistantHttpClient ??
          MockClient((_) async => throw http.ClientException('Offline test')),
    );
    final controller = ObtikController(
      database: db,
      secureConfig: secureConfig,
      logger: logger,
      obdEngine: engine,
      liveAnalysisAssistantService: assistantService,
      adapterPostResetDelay: Duration.zero,
      autoStartLivePolling: true,
      livePollInterval: const Duration(milliseconds: 250),
    );
    await controller.initialize();
    await controller.addVehicle(
      const VehicleProfile(
        id: 'real-car-c4',
        make: 'Citroën',
        model: 'C4',
        year: 2012,
        engineCode: 'DV6DTED',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Bosch EDC16C34',
        detectedEcu: 'Bosch EDC16C34',
        ecuOptimized: true,
        isActive: true,
      ),
    );
    await engine.connectAndInitialize(
      transport: transport,
      device: realCarDevice,
    );
    return (controller, db, transport);
  }

  Future<void> scrollToAndEnsureVisible(
    WidgetTester tester,
    Finder target,
  ) async {
    final listScroll = find.descendant(
      of: find.byType(ListView).last,
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      target,
      160,
      scrollable: listScroll.first,
    );
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Gerçek araç akışı: Arıza Kodları Tara -> Geri -> Canlı Sensör Verilerini İzle canlı verileri günceller ve Asistan kısayolu açılır',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final (controller, db, transport) = await createConnectedRealCarApp();
      addTearDown(() async {
        controller.dispose();
        await transport.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        ObtikApp(controller: controller, showLaunchDisclaimer: false),
      );
      await tester.pumpAndSettle();

      // 1. Arıza Kodlarını Tara aç ve Tam Modül taraması yap
      await tester.tap(find.byKey(const Key('menu_scan_dtc')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dtc_scan_mode_full')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dtc_rescan_button')));
      await tester.pumpAndSettle();

      // 2. Ana ekrana dön ve hemen Canlı Sensör Verilerini İzle ekranına gir
      await tester.pageBack();
      await tester.pumpAndSettle();

      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('menu_live_sensors')),
      );
      await tester.tap(find.byKey(const Key('menu_live_sensors')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));

      // Gerçek araç 7E8 değerleri (1650 RPM, 90 °C, 52 km/saat) ekranda güncellenmiş olmalı!
      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('sensor_value_010C')),
      );
      final rpmText = tester.widget<Text>(
        find.byKey(const Key('sensor_value_010C')),
      );
      expect(
        rpmText.data,
        contains('1650'),
        reason: 'Arıza taraması sonrası Canlı Analizde gerçek 7E8 devri okunmalıdır.',
      );

      // Canlı Sensörler içindeki "Canlı Analiz Asistanı" kısayolu asistan ekranını açar
      final liveScroll = find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('live_open_assistant_button')),
        -220,
        scrollable: liveScroll,
      );
      await tester.ensureVisible(
        find.byKey(const Key('live_open_assistant_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live_open_assistant_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('live_analysis_assistant_card')), findsOneWidget);

      // Çıkışta timer sızıntısı olmamalı
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(controller.isLivePolling, isFalse);
      expect(controller.drivingTest.hasActiveTimer, isFalse);
    },
  );

  testWidgets(
    'Sürüş Esnasında Hata Analiz Asistanı: Başlat/Duraklat/Devam/Bitir/Kaydet, çevrimdışı yerel asistan ve soru-cevap akışı',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final (controller, db, transport) = await createConnectedRealCarApp();
      addTearDown(() async {
        controller.dispose();
        await transport.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        ObtikApp(controller: controller, showLaunchDisclaimer: false),
      );
      await tester.pumpAndSettle();

      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('menu_ai_assistant')),
      );
      await tester.tap(find.byKey(const Key('menu_ai_assistant')));
      await tester.pumpAndSettle();

      // 1. Sürüş Analizini Başlat -> gerçek veri örnekleme + 1 sn sayaç
      expect(find.byKey(const Key('driving_test_start_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('driving_test_start_button')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 250));

      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('driving_test_pause_button')),
      );
      expect(find.byKey(const Key('driving_test_pause_button')), findsOneWidget);
      expect(controller.drivingTest.metrics.sampleCount, greaterThan(0));

      // 2. Duraklat -> Devam Et -> Bitir ve Kaydet
      await tester.tap(find.byKey(const Key('driving_test_pause_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('driving_test_resume_button')), findsOneWidget);
      expect(controller.drivingTest.hasActiveTimer, isFalse);

      await tester.tap(find.byKey(const Key('driving_test_resume_button')));
      await tester.pump(const Duration(milliseconds: 300));

      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('driving_test_finish_button')),
      );
      await tester.tap(find.byKey(const Key('driving_test_finish_button')));
      await tester.pumpAndSettle();
      expect(controller.driveSessions, hasLength(1));

      // 3. Canlı Analiz Asistanı: API anahtarı yokken açık Türkçe durum + yerel analiz üretir
      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('assistant_analyze_button')),
      );
      await tester.tap(find.byKey(const Key('assistant_analyze_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('assistant_status_banner')), findsOneWidget);
      expect(find.byKey(const Key('assistant_response_list')), findsOneWidget);
      expect(find.textContaining('yerel'), findsWidgets);

      // 4. Kullanıcı sorusu sor -> yanıt ekranda görünür
      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('assistant_question_input')),
      );
      await tester.enterText(
        find.byKey(const Key('assistant_question_input')),
        'Motor hararet durumu nasıl?',
      );
      await tester.tap(find.byKey(const Key('assistant_send_question_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('90 °C'), findsWidgets);

      // 5. Kaydedilen sürüş testi geçmiş kartı görünür
      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('driving_test_history_card')),
      );
      expect(find.byKey(const Key('driving_test_history_card')), findsOneWidget);

      // Ekrandan çıkınca tüm zamanlayıcılar temizlenmeli
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(controller.isLivePolling, isFalse);
      expect(controller.drivingTest.hasActiveTimer, isFalse);
    },
  );

  testWidgets(
    'Çevrimiçi Gemini yanıtı + ani bağlantı kopmasında sürüş testi sızıntısız durur ve ağ hatasında yerel yedeğe düşer',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var failNextHttp = false;
      final mockHttp = MockClient((req) async {
        if (failNextHttp) {
          throw http.ClientException('Socket closed');
        }
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          'Çevrimiçi analiz: 1.6 HDi motor sıcaklığı 90 °C ve şarj 14.1 V idealdir.\n- Parça değişimi gerekmiyor.',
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

      final (controller, db, transport) = await createConnectedRealCarApp(
        apiKey: 'AIzaSyntheticOnlineWidgetKey1234',
        assistantHttpClient: mockHttp,
      );
      addTearDown(() async {
        controller.dispose();
        await transport.dispose();
        await db.close();
      });

      await tester.pumpWidget(
        ObtikApp(controller: controller, showLaunchDisclaimer: false),
      );
      await tester.pumpAndSettle();

      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('menu_ai_assistant')),
      );
      await tester.tap(find.byKey(const Key('menu_ai_assistant')));
      await tester.pumpAndSettle();

      // 1. Sürüş testini başlat ve canlı veri topla
      await tester.tap(find.byKey(const Key('driving_test_start_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(controller.drivingTest.hasActiveTimer, isTrue);

      // 2. Çevrimiçi analiz -> Gemini yanıtını doğrula
      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('assistant_analyze_button')),
      );
      await tester.tap(find.byKey(const Key('assistant_analyze_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Çevrimiçi analiz: 1.6 HDi'), findsOneWidget);

      // 3. Ani OBD bağlantısı kopması -> sürüş testi zamanlayıcısı kilitlenmeden durmalı!
      transport.simulateAbruptDrop();
      await tester.pumpAndSettle();
      expect(controller.drivingTest.hasActiveTimer, isFalse);
      expect(controller.isLivePolling, isFalse);

      // 4. Ağ hatasında Sürüş Özeti Çıkar -> çökmeden yerel kural tabanlı yedek üretir
      failNextHttp = true;
      await scrollToAndEnsureVisible(
        tester,
        find.byKey(const Key('assistant_summary_button')),
      );
      await tester.tap(find.byKey(const Key('assistant_summary_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('assistant_status_banner')), findsOneWidget);
      expect(find.textContaining('Yerel Kural Tabanlı'), findsWidgets);
    },
  );
}
