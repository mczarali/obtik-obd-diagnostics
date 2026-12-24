import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_app.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/dtc/services/dtc_knowledge_service.dart';
import 'package:obtik/features/dtc/services/offline_dtc_catalog_repository.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/live_sensors/services/vehicle_sensor_range_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/ecu_scan_outcome.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/simulator/simulated_vehicle_profile.dart';
import 'package:obtik/obd/simulator/virtual_elm327_simulator.dart';
import 'package:obtik/obd/transport/obd_transport.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 2009 Citroën C4 1.6 HDi (Bosch EDC16C34 + BMP6 TCM) gerçek araç davranışını
/// birebir taklit eden sanal taşıma:
/// - `0100`/`0120` çift ECU (`7E9` + `7E8`) yanıtı verir
/// - `1901FF` (UDS 0x19) için `NO DATA` döner (2009 EDC16 UDS 0x19 desteklemez)
/// - `03` (OBD-II Mod 03) yanıtında `7E8` -> `P1351`, `7E9` -> `P0561` döner!
class RealC42009HdiTransport implements ObdTransport {
  RealC42009HdiTransport({
    this.kwpMotorResponds = false,
  });

  final bool kwpMotorResponds;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();

  TransportConnectionState _state = TransportConnectionState.disconnected;
  final List<String> sentCommands = <String>[];
  String _txHeader = '7DF';

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  @override
  Future<void> connect(ObdDevice device) async {
    _state = TransportConnectionState.connected;
    _stateController.add(_state);
  }

  @override
  Future<void> disconnect() async {
    _state = TransportConnectionState.disconnected;
    _stateController.add(_state);
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    final raw =
        ascii.decode(bytes).replaceAll('\r', '').replaceAll('\n', '').trim();
    if (raw.isEmpty) return;
    final compact = raw.replaceAll(' ', '').toUpperCase();
    sentCommands.add(raw.toUpperCase());

    final response = _respond(compact);
    scheduleMicrotask(() {
      if (!_rxController.isClosed &&
          _state == TransportConnectionState.connected) {
        _rxController.add(ascii.encode('$response\r\r>'));
      }
    });
  }

  String _respond(String compact) {
    if (compact == 'ATZ') return 'ELM327 v2.1';
    if (compact == 'ATI') return 'ELM327 v2.1';
    if (compact == 'AT@1') return 'OBDII to RS232 Interpreter';
    if (compact == 'ATDPN') return 'A6';
    if (compact == 'ATRV') return '13.9V';
    if (compact.startsWith('ATSH')) {
      _txHeader = compact.substring(4);
      return 'OK';
    }
    if (compact.startsWith('AT')) return 'OK';
    if (compact.startsWith('ST')) return '?';

    if (compact == '0100') {
      return '7E906410080000011\r7E8064100983B4011';
    }
    if (compact == '0120') {
      return '7E906412000000000\r7E8064120A0000000';
    }
    if (compact == '0101') return '7E806410182076504';
    if (compact == '0105') return '7E803410596'; // 110 °C -> hararet uyarısı (⚠️ tek ikon testi)
    if (compact == '010C') return '7E804410C0D48'; // 850 RPM
    if (compact == '010D') return '7E803410D00'; // 0 km/saat
    if (compact == '0121') return '7E80441210000'; // 0 km MIL mesafe
    if (compact == '0104') return '7E80341043A';
    if (compact == '010B') return '7E803410B63';
    if (compact == '010F') return '7E803410F3C';
    if (compact == '0110') return '7E804411003D4';
    if (compact == '0123') return '7E80441230C1C';

    // Gerçek 2009 C4 1.6 HDi OBD-II Mod 03: 7E8 -> P1351, 7E9 -> P0561!
    if (compact == '03') {
      return '7E90443010561\r7E80443011351';
    }
    if (compact == '07') return '7E8024700';
    if (compact == '0A') return '7E8024A00';
    if (compact.startsWith('02')) return 'NO DATA';
    if (compact.startsWith('09')) return '7E8037F0912';

    // 2009 EDC16C34: UDS 0x19'a NO DATA döner!
    if (compact.startsWith('19')) return 'NO DATA';
    if (kwpMotorResponds &&
        _txHeader == '7E0' &&
        (compact == '1802FF00' || compact == '17FF00')) {
      return '7E805580113512F';
    }
    if (compact.startsWith('18') || compact.startsWith('17')) {
      return 'NO DATA';
    }
    return 'NO DATA';
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rxController.close();
    await _stateController.close();
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  const c4Vehicle2009 = VehicleProfile(
    id: 'real-c4-2009',
    make: 'Citroën',
    model: 'C4',
    year: 2009,
    engineCode: '9HZ',
    engineName: '1.6 HDi 110 BG',
    fuelType: FuelType.motorin,
    hasLpg: false,
    selectedEcu: 'Bosch EDC16C34',
    detectedEcu: 'Bosch EDC16C34',
    ecuOptimized: true,
    isActive: true,
  );

  const realBtDevice = ObdDevice(
    id: '00:10:CC:4F:36:03',
    name: 'OBDII',
    address: '00:10:CC:4F:36:03',
    connectionType: ObdConnectionType.bluetoothClassic,
  );

  group('Bulgu 3 — P0561/SAE sözlük, Euro 4 dinamik not ve SQLite kataloğu', () {
    test('P0561 Sistem Voltajı Kararsız olarak çözülür; gaz kelebeği veya DPF notu üretmez', () async {
      final catalogFile = File('assets/db/dtc_ftb_catalog.sqlite');
      final repo = OfflineDtcCatalogRepository(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        overrideFilePath: catalogFile.path,
      );
      await repo.open();
      addTearDown(repo.close);

      // SQLite katalogda P0560-P0563 ve yaygın P07xx tanımlı olmalı
      expect((await repo.lookupDtc('P0561'))?.titleTurkish, contains('Voltaj'));
      expect((await repo.lookupDtc('P0560'))?.titleTurkish, contains('Voltaj'));
      expect((await repo.lookupDtc('P0562'))?.titleTurkish, contains('Voltaj'));
      expect((await repo.lookupDtc('P0563'))?.titleTurkish, contains('Voltaj'));
      expect(await repo.lookupDtc('P0730'), isNotNull);

      final knowledge = DtcKnowledgeService(catalogRepository: repo);
      final p0561 = knowledge.resolve('P0561', vehicle: c4Vehicle2009);
      expect(p0561.isExactDatabaseMatch, isTrue);
      expect(p0561.titleTurkish, contains('Sistem Voltajı Kararsız'));
      expect(
        p0561.commonCausesTurkish.join(' ').toLowerCase(),
        isNot(contains('gaz kelebeği')),
      );
      expect(
        p0561.commonCausesTurkish.join(' ').toLowerCase(),
        contains('akü'),
      );
      expect(
        p0561.commonCausesTurkish.join(' ').toLowerCase(),
        contains('alternatör'),
      );
      // Şanzıman (7E9) voltaj kodunda DPF/kızdırma notu ASLA çıkmamalı!
      final note7E9 = p0561.resolveVehicleNote(c4Vehicle2009);
      expect(note7E9, isNull);

      // 2009 Euro 4 dizel araçta P1400 / P0380 notunda "Euro 5/6" değil "Euro 4" yazmalı!
      final p1400 = knowledge.resolve('P1400', vehicle: c4Vehicle2009);
      final p1400Note = p1400.resolveVehicleNote(c4Vehicle2009);
      expect(p1400Note, isNotNull);
      expect(p1400Note, contains('Euro 4'));
      expect(p1400Note, isNot(contains('Euro 5/6')));
    });

    test('Canlı sensör aralık metni: 010D için anlamsız 0-140 aralığı yok, 0121 için İdeal Değer: 0 km', () {
      const rangeService = VehicleSensorRangeService();
      final map = rangeService.buildRangeMap(c4Vehicle2009, null);

      final speedText = map['010D']!.formatRangeText(unit: 'km/saat', decimals: 0);
      expect(speedText, isNot(contains('0 – 140')));
      expect(speedText, isNot(contains('İdeal Değer Aralığı')));

      final milDistText = map['0121']!.formatRangeText(unit: 'km', decimals: 0);
      expect(milDistText, 'İdeal Değer: 0 km');
    });
  });

  group('Bulgu 1, 2 & 4 — Demo izolasyonu, 2009 C4 UDS timeout geri düşüşü ve Canlı Sensör UI', () {
    testWidgets(
      'Demo verisi (P1400/P0401/P0299) fiziksel geçişte asla sızmaz; kaynak rozeti ve 2009 C4 7E8:P1351 + 7E9:P0561 tutarlı çalışır',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = LocalDatabase(
          databaseFactoryOverride: databaseFactoryFfiNoIsolate,
          customPath: inMemoryDatabasePath,
        );
        final logger = DiagnosticLogger();
        final engine = ObdProtocolEngine(
          logger: logger,
          commandTimeout: const Duration(seconds: 2),
        );
        final controller = ObtikController(
          database: db,
          secureConfig: SecureConfigService(
            store: InMemorySecureKeyValueStore(),
            environment: const AppEnvironment(),
          ),
          logger: logger,
          obdEngine: engine,
          simulatorChunkDelay: Duration.zero,
          autoStartLivePolling: false,
        );
        final realTransport = RealC42009HdiTransport();
        addTearDown(() async {
          controller.dispose();
          await realTransport.dispose();
          await db.close();
        });

        // Test ortamında platform Bluetooth/Event kanallarını deterministik olarak
        // "BT_DISABLED" hatası dönecek şekilde bağla (socket/event-cancel bekletmesin).
        const methodChannel =
            MethodChannel('com.zaralioglu.obtik/obd_transport');
        const rxChannel = MethodChannel('com.zaralioglu.obtik/obd_rx');
        const stateChannel = MethodChannel('com.zaralioglu.obtik/obd_state');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(methodChannel, (call) async {
          throw PlatformException(
            code: 'BT_DISABLED',
            message: 'Bluetooth kapalı (test simülasyonu)',
          );
        });
        messenger.setMockMethodCallHandler(rxChannel, (call) async => null);
        messenger.setMockMethodCallHandler(stateChannel, (call) async => null);
        addTearDown(() {
          messenger.setMockMethodCallHandler(methodChannel, null);
          messenger.setMockMethodCallHandler(rxChannel, null);
          messenger.setMockMethodCallHandler(stateChannel, null);
        });

        await controller.initialize();
        await controller.addVehicle(c4Vehicle2009);

        // 1. Önce DEMO / Simülatör (Senaryo A: P1400-62, P0401, P0299, 0xD401) bağla
        await controller.connectWithSimulator(
          archetype: VehicleSimArchetype.modernTurboDiesel,
          adapterScenario: SimAdapterScenario.scenarioAPic18Psa,
        );
        // Simülatör ECU uyumsuzluk diyaloğu test navigasyonunu örtmesin
        await controller.declineDetectedEcuSwitch();
        expect(controller.isSimulatorActive, isTrue);

        await tester.pumpWidget(
          ObtikApp(controller: controller, showLaunchDisclaimer: false),
        );
        await tester.pumpAndSettle();

        // Demo modunda Arıza Kodlarını Tara aç -> otomatik tarama + DEMO şeridi & AppBar rozeti!
        await tester.tap(find.byKey(const Key('menu_scan_dtc')));
        await tester.pumpAndSettle();
        expect(controller.allServiceDtcs.any((d) => d.code == 'P1400'), isTrue);
        expect(find.byKey(const Key('connection_source_badge')), findsOneWidget);
        expect(find.textContaining('DEMO'), findsWidgets);
        expect(find.byKey(const Key('demo_mode_warning_banner')), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2. Fiziksel bağlantı hatasında ASLA demoya dönülmez ve eski demo verisi anında temizlenir!
        try {
          await controller.connectPhysicalDevice(realBtDevice);
        } catch (_) {
          // Mock MethodChannel BT_DISABLED fırlatması beklenir.
        }
        await tester.pump();
        expect(controller.isSimulatorActive, isFalse);
        expect(controller.isConnected, isFalse);
        expect(controller.lastDtcReport, isNull);
        expect(controller.allServiceDtcs, isEmpty);

        // 3. Şimdi GERÇEK ARAÇ (2009 Citroën C4 1.6 HDi) bağlantısına geç
        await engine.connectAndInitialize(
          transport: realTransport,
          device: realBtDevice,
        );
        await tester.pumpAndSettle();
        // Gerçek araç bağlıyken demo geçmişi gerçek geçmişe karışmamalı!
        expect(
          controller.dtcHistory.where((h) => h.code == 'P1400'),
          isEmpty,
          reason: 'Demo/Simülatör taramaları gerçek araç geçmişine karışmamalıdır.',
        );

        // 3. Gerçek 2009 C4 1.6 HDi üzerinde Arıza Kodlarını Tara aç -> otomatik tarama!
        await tester.tap(find.byKey(const Key('menu_scan_dtc')));
        await tester.pumpAndSettle();

        // AppBar'da "GERÇEK ARAÇ • BT" rozeti görünmeli ve demo uyarı şeridi OLMAMALI!
        expect(find.byKey(const Key('connection_source_badge')), findsOneWidget);
        expect(find.textContaining('GERÇEK ARAÇ • BT'), findsOneWidget);
        expect(find.byKey(const Key('demo_mode_warning_banner')), findsNothing);

        // Demo verileri (P1400 / P0401 / P0299 / 0xD401) ASLA görünmemeli!
        expect(find.byKey(const Key('dtc_card_P1400_active')), findsNothing);
        expect(find.byKey(const Key('dtc_card_P0401_active')), findsNothing);

        // Gerçek 2009 C4 kodları (7E8: P1351 & 7E9: P0561) listelenmeli!
        final dtcScroll = find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first;

        // KWP2000 fallback (1802FF00 / 17FF00) UDS 1901FF NO DATA sonrasında denenmiş olmalı!
        expect(
          realTransport.sentCommands.any((c) => c.startsWith('18') || c.startsWith('17')),
          isTrue,
          reason: 'UDS 19 01 NO DATA/zaman aşımında KWP2000 yedeği denenmelidir.',
        );

        // ECM (7E8) rozeti ASLA "Yanıt Yok / Zaman Aşımı" olmamalı — "Arıza Bulundu • OBD-II" olmalı!
        final ecmOutcome = controller.lastServiceOutcomes.firstWhere(
          (o) => o.target.rxId == '7E8',
        );
        expect(ecmOutcome.state, EcuScanOutcomeState.faultsFound);
        expect(ecmOutcome.protocolSource, DiagnosticProtocolSource.obd2Standard);
        expect(
          find.textContaining('Yanıt Yok / Zaman Aşımı'),
          findsNothing,
          reason: 'OBD-II üzerinden P1351 döndüren 7E8 ECM asla Yanıt Yok gösterilemez.',
        );

        // Okunabilir ECU etiketleri: 7E8 • Motor (ECM) ve 7E9 • Şanzıman (TCM)
        await tester.scrollUntilVisible(
          find.byKey(const Key('dtc_card_P1351_active')),
          160,
          scrollable: dtcScroll,
        );
        expect(find.textContaining('7E8 • Motor (ECM)'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('dtc_card_P0561_active')),
          160,
          scrollable: dtcScroll,
        );
        expect(find.textContaining('7E9 • Şanzıman (TCM)'), findsOneWidget);
        expect(find.textContaining('Sistem Voltajı Kararsız'), findsOneWidget);
        expect(find.textContaining('SAE J2012 Yapısal Analiz'), findsNothing);

        // 4. Canlı Sensör Verilerini İzle ekranı UI doğrulaması
        await tester.pageBack();
        await tester.pumpAndSettle();

        final homeScroll = find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('menu_live_sensors')),
          140,
          scrollable: homeScroll,
        );
        await tester.ensureVisible(find.byKey(const Key('menu_live_sensors')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('menu_live_sensors')));
        await tester.pumpAndSettle();

        await controller.pollLiveSensorsOnce(elapsedOverride: Duration.zero);
        await tester.pumpAndSettle();

        // Kategori sekmesi "Hava & Yakıt" soldan kesilmemiş olmalı (x >= 0)
        final airFuelChip = find.byKey(const Key('sensor_filter_airFuel'));
        expect(airFuelChip, findsOneWidget);
        expect(tester.getTopLeft(airFuelChip).dx, greaterThanOrEqualTo(0.0));

        // 0105 (110 °C hararet) uyarı rozetinde ÇİFT uyarı üçgeni (Icon + ⚠️) OLMAMALI!
        final liveScroll = find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('sensor_warning_0105')),
          160,
          scrollable: liveScroll,
        );
        final warnBadge = find.byKey(const Key('sensor_warning_0105'));
        expect(warnBadge, findsOneWidget);
        expect(
          find.descendant(
            of: warnBadge,
            matching: find.byIcon(Icons.warning_amber_rounded),
          ),
          findsNothing,
          reason: 'Uyarı rozetinde Icon + ⚠️ çift uyarı üçgeni yan yana olmamalıdır.',
        );

        // 0121 kartında "İdeal Değer: 0 km" görünmeli ("0 – 0 km" değil!)
        await tester.scrollUntilVisible(
          find.byKey(const Key('live_sensor_card_0121')),
          180,
          scrollable: liveScroll,
        );
        expect(find.text('İdeal Değer: 0 km'), findsOneWidget);
      },
    );
  });
}
