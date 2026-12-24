import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/dtc/services/offline_dtc_catalog_repository.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/adapter_capability_profile.dart';
import 'package:obtik/obd/models/ecu_scan_outcome.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/models/obd_protocol.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/protocol/oem_protocol_profile.dart';
import 'package:obtik/obd/protocol/service_diagnostics_engine.dart';
import 'package:obtik/obd/transport/obd_transport.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 11-bit ve 29-bit CAN çoklu OEM sanal araç taşıma katmanı.
class MultiOemVirtualTransport implements ObdTransport {
  MultiOemVirtualTransport({
    required this.atdpnCode,
    this.mode09VinResponse,
    this.uds22F190Response,
    required this.onDiagnosticPayload,
  });

  final String atdpnCode; // ör. 'A6' (11-bit) veya 'A7' (29-bit)
  final String? mode09VinResponse;
  final String? uds22F190Response;
  final String Function(String txHeader, String? rxFilter, String command)
      onDiagnosticPayload;

  final StreamController<List<int>> _rx =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _st =
      StreamController<TransportConnectionState>.broadcast();
  TransportConnectionState _state = TransportConnectionState.disconnected;

  final List<String> sentCommands = <String>[];
  String _canPriority = '18';
  String _txHeader = '7DF';
  String? _rxFilter;
  bool _manualFc = false;

  String get currentFullTxHeader =>
      _txHeader.length == 6 ? '$_canPriority$_txHeader' : _txHeader;
  String? get currentRxFilter => _rxFilter;
  bool get manualFcActive => _manualFc;

  @override
  Stream<List<int>> get rxBytes => _rx.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _st.stream;

  @override
  TransportConnectionState get currentState => _state;

  @override
  Future<void> connect(ObdDevice device) async {
    _state = TransportConnectionState.connected;
    _st.add(_state);
  }

  @override
  Future<void> disconnect() async {
    _state = TransportConnectionState.disconnected;
    _st.add(_state);
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    final raw =
        ascii.decode(bytes).replaceAll('\r', '').replaceAll('\n', '').trim();
    if (raw.isEmpty) return;
    final upper = raw.toUpperCase();
    final compact = upper.replaceAll(' ', '');
    sentCommands.add(upper);

    DiagnosticSecurityGuard.assertAllowedCommand(upper);

    final resp = _handle(compact);
    scheduleMicrotask(() {
      if (!_rx.isClosed && _state == TransportConnectionState.connected) {
        _rx.add(ascii.encode('$resp\r\r>'));
      }
    });
  }

  String _handle(String compact) {
    if (compact == 'ATZ' || compact == 'ATI') return 'ELM327 v1.4b';
    if (compact == 'AT@1') return 'OBDII to RS232 Interpreter';
    if (compact == 'ATDPN') return atdpnCode;
    if (compact == 'ATRV') return '13.8V';
    if (compact.startsWith('ATCP')) {
      _canPriority = compact.substring(4);
      return 'OK';
    }
    if (compact.startsWith('ATSH')) {
      _txHeader = compact.substring(4);
      return 'OK';
    }
    if (compact == 'ATCRA' || compact == 'ATAR' || compact == 'ATCM000') {
      _rxFilter = null;
      return 'OK';
    }
    if (compact.startsWith('ATCRA')) {
      _rxFilter = compact.substring(5);
      return 'OK';
    }
    if (compact == 'ATFCSM1') {
      _manualFc = true;
      return 'OK';
    }
    if (compact == 'ATFCSM0') {
      _manualFc = false;
      return 'OK';
    }
    if (compact.startsWith('AT')) return 'OK';
    if (compact.startsWith('ST')) return '?';

    if (compact == '0100') {
      return atdpnCode.contains('7') || atdpnCode.contains('9')
          ? '18DAF110064100BE3EB811'
          : '7E8064100BE3EB811';
    }
    if (compact == '0120') {
      return atdpnCode.contains('7') || atdpnCode.contains('9')
          ? '18DAF11006412080000000'
          : '7E806412080000000';
    }
    if (compact == '0902') {
      return mode09VinResponse ?? '7E8037F0912';
    }
    if (compact == '22F190') {
      return uds22F190Response ?? 'NO DATA';
    }
    if (compact.startsWith('09')) return 'NO DATA';
    if (compact == '03' || compact == '07' || compact == '0A') {
      return atdpnCode.contains('7') || atdpnCode.contains('9')
          ? '18DAF110024300'
          : '7E8024300';
    }
    if (compact == '0101') {
      return atdpnCode.contains('7') || atdpnCode.contains('9')
          ? '18DAF11006410100076500'
          : '7E806410100076500';
    }
    if (compact.startsWith('02')) return 'NO DATA';

    return onDiagnosticPayload(currentFullTxHeader, _rxFilter, compact);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rx.close();
    await _st.close();
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  const btDevice = ObdDevice(
    id: 'multi-oem-bt',
    name: 'PIC18 ELM327',
    address: 'AA:BB:CC:DD:EE:01',
    connectionType: ObdConnectionType.bluetoothClassic,
  );

  group('OemProtocolProfileRegistry — 10 Marka + Opel İki-Dönem + Sıfır Çapraz Sızıntı', () {
    test('Tüm 10 marka profili tanımlı ve yalnızca PSA/Renault 17FF00 komutuna izin verir', () {
      expect(OemProtocolProfileRegistry.allProfiles.length, greaterThanOrEqualTo(11));

      for (final p in OemProtocolProfileRegistry.allProfiles) {
        if (p.id == 'psa' || p.id == 'renault') {
          expect(p.allowedKwpCommands, contains('17FF00'));
        } else {
          expect(
            p.allowedKwpCommands,
            isNot(contains('17FF00')),
            reason: '${p.id} profilinde PSA/Renault özel 17FF00 komutu asla yer almamalıdır.',
          );
        }
      }

      // Opel iki-dönem ayrımı: Astra J (GM) vs 2021 Corsa F (Stellantis/PSA)
      final opelAstraJ = OemProtocolProfileRegistry.resolve(
        brand: 'Opel',
        model: 'Astra J',
        year: 2013,
      );
      expect(opelAstraJ.id, 'opel_gm');
      expect(opelAstraJ.useGmSymptomFtb, isTrue);

      final opelCorsaF = OemProtocolProfileRegistry.resolve(
        brand: 'Opel',
        model: 'Corsa F',
        year: 2021,
      );
      expect(opelCorsaF.id, 'psa');
      expect(opelCorsaF.useGmSymptomFtb, isFalse);

      // WMI ile Stellantis-Opel (VXK) vs GM-Opel (W0L)
      expect(
        OemProtocolProfileRegistry.resolve(vin: 'VXKUPHNSTN4012345').id,
        'psa',
      );
      expect(
        OemProtocolProfileRegistry.resolve(vin: 'W0LPD6EC0B8012345').id,
        'opel_gm',
      );

      // Marka ve VIN yoksa yalnızca evrensel güvenli çekirdek
      final unknown = OemProtocolProfileRegistry.resolve();
      expect(unknown.id, 'universal');
      expect(unknown.allowedKwpCommands, isEmpty);
    });

    test('ATDPN 11-bit (6) araçta 29-bit hedef taranmaz; 29-bit (7) araçta 11-bit hedef taranmaz', () {
      final fiat29 = OemProtocolProfileRegistry.fiatFca.selectTargets(
        detectedProtocol: ObdProtocol.iso15765Can29Bit500,
        quickScanOnly: false,
      );
      expect(fiat29, isNotEmpty);
      expect(fiat29.every((t) => t.is29Bit), isTrue);

      final fiat11 = OemProtocolProfileRegistry.fiatFca.selectTargets(
        detectedProtocol: ObdProtocol.iso15765Can11Bit500,
        quickScanOnly: false,
      );
      expect(fiat11, isNotEmpty);
      expect(fiat11.every((t) => !t.is29Bit), isTrue);
    });
  });

  group('Çok Markalı 29-bit & 11-bit E2E Yalıtım Testleri', () {
    test('Fiat 29-bit Testi: ATCP 18 + ATSH DA10F1 + ATCRA 18DAF110 + UDS 19 02 + finally temizlik + 0 PSA komutu', () async {
      final transport = MultiOemVirtualTransport(
        atdpnCode: 'A7',
        onDiagnosticPayload: (tx, rx, cmd) {
          if (tx == '18DA10F1' && rx == '18DAF110') {
            if (cmd == '1901FF') return '18DAF110065901FF010001';
            if (cmd == '1902FF') return '18DAF110075902FF03011309'; // P0301-13
          }
          if (tx == '18DA28F1' && rx == '18DAF128') {
            if (cmd == '1901FF') return '18DAF128065901FF010000';
            if (cmd == '1902FF') return '18DAF128035902FF';
          }
          return 'NO DATA';
        },
      );
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(transport: transport, device: btDevice);
      expect(engine.ecuIdentity!.protocol, ObdProtocol.iso15765Can29Bit500);

      final profile = OemProtocolProfileRegistry.resolve(brand: 'Fiat', model: 'Egea', year: 2020);
      final targets = profile.selectTargets(
        detectedProtocol: engine.ecuIdentity!.protocol,
        quickScanOnly: false,
      );
      final diag = ServiceDiagnosticsEngine();
      final outcomes = await diag.scanModules(
        targets: targets,
        protocolProfile: profile,
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(
          AdapterHardwareClass.pic18FullCommandSet,
        ),
        readSnapshotsAndExtended: false,
        sendCommand: (c) => engine.sendRawCommand(c),
      );

      final ecm = outcomes.firstWhere((o) => o.target.txId == '18DA10F1');
      expect(ecm.state, EcuScanOutcomeState.faultsFound);
      expect(ecm.dtcs.first.code, 'P0301');
      expect(ecm.dtcs.first.ftbHex, '13');

      final bcm = outcomes.firstWhere((o) => o.target.txId == '18DA40F1');
      expect(bcm.state, EcuScanOutcomeState.secondaryBusRequired);

      // 29-bit komutları doğru gönderildi ve finally içinde temizlendi!
      expect(transport.sentCommands, contains('ATCP 18'));
      expect(transport.sentCommands, contains('ATSH DA10F1'));
      expect(transport.sentCommands, contains('ATCRA 18DAF110'));
      expect(transport.currentRxFilter, isNull);
      expect(transport.currentFullTxHeader, '18DB33F1');
      expect(transport.manualFcActive, isFalse);

      // SIFIR PSA çapraz sızıntı kanıtı!
      expect(transport.sentCommands, isNot(contains('17FF00')));
      expect(transport.sentCommands.where((c) => c.contains('752') || c.contains('6A8')), isEmpty);
      expect(transport.sentCommands.where((c) => c == 'ATSH 7E0'), isEmpty);
    });

    test('Honda 29-bit Testi: 18DA10F1 (ECM) + 18DA28F1 (VSA/ABS) çoklu modül okuma ve sıfır PSA sızıntısı', () async {
      // 09 02 reddedilip UDS 22 F1 90 ile Honda VIN (JHM...) otomatik tespitini de doğrula!
      // 62 F1 90 + ASCII("JHMFD16309S012345") = 20 bayt -> ISO-TP FF + 2 CF
      final vinHex = ascii.encode('JHMFD16309S012345').map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join();
      final payloadHex = '62F190$vinHex'; // 20 bytes = 0x14
      final ff = '18DAF1101014${payloadHex.substring(0, 12)}';
      final cf1 = '18DAF11021${payloadHex.substring(12, 26)}';
      final cf2 = '18DAF11022${payloadHex.substring(26)}00';

      final transport = MultiOemVirtualTransport(
        atdpnCode: 'A7',
        mode09VinResponse: '18DAF110037F0912',
        uds22F190Response: '$ff\r$cf1\r$cf2',
        onDiagnosticPayload: (tx, rx, cmd) {
          if (tx == '18DA10F1' && rx == '18DAF110') {
            if (cmd == '1901FF') return '18DAF110065901FF010001';
            if (cmd == '1902FF') return '18DAF110075902FF01710009'; // P0171
          }
          if (tx == '18DA28F1' && rx == '18DAF128') {
            if (cmd == '1901FF') return '18DAF128065901FF010001';
            if (cmd == '1902FF') return '18DAF128075902FF40351309'; // C0035-13 (VSA/ABS)
          }
          return 'NO DATA';
        },
      );
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(transport: transport, device: btDevice);
      expect(engine.ecuIdentity!.vin, 'JHMFD16309S012345');

      // Araç profili boş olsa bile VIN (JHM) üzerinden otomatik Honda 29-bit seçilmeli!
      final profile = OemProtocolProfileRegistry.resolve(vin: engine.ecuIdentity!.vin);
      expect(profile.id, 'honda');

      final targets = profile.selectTargets(
        detectedProtocol: engine.ecuIdentity!.protocol,
        quickScanOnly: false,
      );
      final outcomes = await ServiceDiagnosticsEngine().scanModules(
        targets: targets,
        protocolProfile: profile,
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(
          AdapterHardwareClass.pic18FullCommandSet,
        ),
        readSnapshotsAndExtended: false,
        sendCommand: (c) => engine.sendRawCommand(c),
      );

      final ecm = outcomes.firstWhere((o) => o.target.txId == '18DA10F1');
      final vsa = outcomes.firstWhere((o) => o.target.txId == '18DA28F1');
      expect(ecm.state, EcuScanOutcomeState.faultsFound);
      expect(ecm.dtcs.first.code, 'P0171');
      expect(vsa.state, EcuScanOutcomeState.faultsFound);
      expect(vsa.dtcs.first.code, 'C0035');
      expect(vsa.dtcs.first.ftbHex, '13');

      // SIFIR PSA sızıntısı!
      expect(transport.sentCommands, isNot(contains('17FF00')));
      expect(transport.sentCommands.where((c) => c.contains('752') || c.contains('652')), isEmpty);
    });

    test('Opel GM (Astra J): GM Symptom Byte FTB + SW-CAN SecondaryBusRequired; 2021 Corsa F: Stellantis/PSA', () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      final catalog = OfflineDtcCatalogRepository(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        overrideFilePath: File('assets/db/dtc_ftb_catalog.sqlite').path,
      );
      final transport = MultiOemVirtualTransport(
        atdpnCode: 'A6',
        onDiagnosticPayload: (tx, rx, cmd) {
          if (tx == '7E0' && rx == '7E8') {
            if (cmd == '1901FF') return '7E8065901FF010001';
            // P0170 + GM Semptom 01 (Aküye kısa devre)
            if (cmd == '1902FF') return '7E8075902FF01700109';
          }
          // SW-CAN Pin 1 (241/541 BCM) standart ELM327'de yanıt vermez
          return 'NO DATA';
        },
      );
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      final controller = ObtikController(
        database: db,
        secureConfig: SecureConfigService(
          store: InMemorySecureKeyValueStore(),
          environment: const AppEnvironment(),
        ),
        logger: DiagnosticLogger(),
        obdEngine: engine,
        offlineDtcCatalog: catalog,
        adapterPostResetDelay: Duration.zero,
        autoStartLivePolling: false,
      );
      addTearDown(() async {
        controller.dispose();
        await transport.dispose();
        await db.close();
      });

      await controller.initialize();
      await controller.addVehicle(
        const VehicleProfile(
          id: 'opel-astra-j-2012',
          make: 'Opel',
          model: 'Astra J',
          year: 2012,
          engineCode: 'A16XER',
          engineName: '1.6 Benzin',
          fuelType: FuelType.benzin,
          hasLpg: false,
          selectedEcu: 'ACDelco E83',
          isActive: true,
        ),
      );
      await engine.connectAndInitialize(transport: transport, device: btDevice);

      expect(controller.activeProtocolProfile.id, 'opel_gm');
      expect(controller.activeProtocolBannerTurkish, contains('GM Semptom FTB'));

      await controller.scanActiveVehicleDtcs(fullModuleScan: true);

      // ECM DTC GM Semptom tablosuyla çözülmüş olmalı!
      final ecm = controller.lastServiceOutcomes.firstWhere((o) => o.target.txId == '7E0');
      expect(ecm.state, EcuScanOutcomeState.faultsFound);
      expect(ecm.dtcs.first.isGmSymptomTable, isTrue);
      expect(ecm.dtcs.first.ftbDescriptionTurkish, contains('GM:'));

      // SW-CAN BCM (241) -> SecondaryBusRequired ("SW-CAN")
      final bcm = controller.lastServiceOutcomes.firstWhere((o) => o.target.txId == '241');
      expect(bcm.state, EcuScanOutcomeState.secondaryBusRequired);
      expect(bcm.messageTurkish, contains('SW-CAN'));

      // SIFIR PSA 17FF00 sızıntısı!
      expect(transport.sentCommands, isNot(contains('17FF00')));

      // 2021 Opel Corsa F ekle -> otomatik Stellantis/PSA profiline geçmeli!
      await controller.addVehicle(
        const VehicleProfile(
          id: 'opel-corsa-f-2021',
          make: 'Opel',
          model: 'Corsa F',
          year: 2021,
          engineCode: 'EB2ADTD',
          engineName: '1.2 Turbo',
          fuelType: FuelType.benzin,
          hasLpg: false,
          selectedEcu: 'Bosch MG1CS042',
          isActive: true,
        ),
      );
      expect(controller.activeProtocolProfile.id, 'psa');
      expect(controller.activeProtocolProfile.useGmSymptomFtb, isFalse);
    });

    test('Ford HS-CAN / MS-CAN Testi: 7E0 + 760 okunur, 726 BCM SecondaryBusRequired döner, sıfır KWP/PSA komutu', () async {
      final transport = MultiOemVirtualTransport(
        atdpnCode: 'A6',
        onDiagnosticPayload: (tx, rx, cmd) {
          if (tx == '7E0' && rx == '7E8') {
            if (cmd == '1901FF') return '7E8065901FF010001';
            if (cmd == '1902FF') return '7E8075902FF02340009'; // P0234
          }
          if (tx == '760' && rx == '768') {
            if (cmd == '1901FF') return '768065901FF010000';
            if (cmd == '1902FF') return '768035902FF';
          }
          // 726 BCM (MS-CAN 125k) -> standart adaptörde NO DATA
          return 'NO DATA';
        },
      );
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(transport: transport, device: btDevice);
      final profile = OemProtocolProfileRegistry.resolve(brand: 'Ford', model: 'Focus', year: 2018);
      expect(profile.id, 'ford');

      final targets = profile.selectTargets(
        detectedProtocol: engine.ecuIdentity!.protocol,
        quickScanOnly: false,
      );
      final outcomes = await ServiceDiagnosticsEngine().scanModules(
        targets: targets,
        protocolProfile: profile,
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(
          AdapterHardwareClass.pic18FullCommandSet,
        ),
        readSnapshotsAndExtended: false,
        sendCommand: (c) => engine.sendRawCommand(c),
      );

      final pcm = outcomes.firstWhere((o) => o.target.txId == '7E0');
      final abs = outcomes.firstWhere((o) => o.target.txId == '760');
      final bcm = outcomes.firstWhere((o) => o.target.txId == '726');
      expect(pcm.state, EcuScanOutcomeState.faultsFound);
      expect(pcm.dtcs.first.code, 'P0234');
      expect(abs.state, EcuScanOutcomeState.verifiedClean);
      expect(bcm.state, EcuScanOutcomeState.secondaryBusRequired);
      expect(bcm.messageTurkish, contains('MS-CAN'));

      // Ford profilinde HİÇBİR KWP (17/18) veya PSA ID gönderilmez!
      expect(
        transport.sentCommands.where((c) => c.startsWith('17') || c.startsWith('18')),
        isEmpty,
      );
      expect(
        transport.sentCommands.where((c) => c.contains('752') || c.contains('6A8')),
        isEmpty,
      );
    });
  });
}
