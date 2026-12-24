import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/obd/models/dtc_code.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/models/obd_protocol.dart';
import 'package:obtik/obd/models/obd_state.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/protocol/pid_decoder.dart';
import 'package:obtik/obd/transport/wifi_obd_transport.dart';

import '../support/test_obd_transport_helper.dart';
void main() {
  group('Sanal ELM327 Donanım Simülasyonu Entegrasyon Testleri', () {
    test('Modern Turbo Dizel • BLE 20-bayt MTU • Çoklu ECU + BUFFER FULL kurtarma + DTC silme',
        () async {
      final logger = DiagnosticLogger();
      final engine = ObdProtocolEngine(logger: logger);
      final sim = VirtualElm327Simulator(
        profile: SimulatedVehicleProfile.modernTurboDiesel(),
        simulatedChannelType: ObdConnectionType.ble,
        chunkDelay: Duration.zero,
        injectBufferFullOnce: true,
      );

      final identity = await engine.connectAndInitialize(
        transport: sim,
        device: const ObdDevice(
          id: 'ble-diesel',
          name: 'BLE Turbo Dizel',
          address: 'AA:BB:CC:DD:EE:01',
          connectionType: ObdConnectionType.ble,
        ),
      );

      expect(engine.isConnected, isTrue);
      expect(identity.protocol, ObdProtocol.iso15765Can11Bit500);
      expect(identity.vin, 'VF7LC9HBXJS123456');
      expect(identity.calibrationId, 'EDC17C60-96921401');
      expect(identity.ecuAddresses, containsAll(['7E8', '7E9']));
      expect(identity.batteryVoltage, closeTo(14.1, 0.05));

      final rpm = await engine.queryPid(PidDecoder.standardPids['010C']!);
      final rail = await engine.queryPid(PidDecoder.standardPids['0123']!);
      final egt = await engine.queryPid(PidDecoder.standardPids['0178']!);
      expect(rpm?.value, closeTo(2150, 1));
      expect(rail?.value, closeTo(680, 1));
      expect(egt?.value, closeTo(425, 1));

      final dtcs = await engine.scanAllDtcs();
      expect(
        dtcs.where((d) => d.status == DtcStatus.active).map((d) => d.code),
        containsAll(['P1400', 'P0401']),
      );
      expect(
        dtcs.where((d) => d.status == DtcStatus.pending).map((d) => d.code),
        contains('P0299'),
      );

      final cleared = await engine.clearDtcs(
        clearAuthorization: ClearAuthorizationToken.issue(
          parkedIgnitionOnConfirmed: true,
          measuredRpm: 0,
        ),
      );
      expect(cleared, isTrue);
      expect(await engine.scanAllDtcs(), isEmpty);

      await engine.dispose();
      await sim.dispose();
    });

    test('Eski Atmosferik Benzinli • Bluetooth Classic SPP • ISO 9141-2',
        () async {
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      final sim = VirtualElm327Simulator(
        profile: SimulatedVehicleProfile.olderAtmospheric(),
        simulatedChannelType: ObdConnectionType.bluetoothClassic,
        chunkDelay: Duration.zero,
      );

      final identity = await engine.connectAndInitialize(
        transport: sim,
        device: const ObdDevice(
          id: 'spp-old',
          name: 'Klasik SPP Atmosferik',
          address: '00:11:22:33:44:99',
          connectionType: ObdConnectionType.bluetoothClassic,
        ),
      );

      expect(identity.protocol, ObdProtocol.iso9141_2);
      final coolant = await engine.queryPid(PidDecoder.standardPids['0105']!);
      final railUnsupported =
          await engine.queryPid(PidDecoder.standardPids['0123']!);
      expect(coolant?.value, closeTo(88, 1));
      expect(railUnsupported, isNull);

      final dtcs = await engine.scanAllDtcs();
      expect(dtcs.map((d) => d.code), ['P0135']);

      await engine.dispose();
      await sim.dispose();
    });

    test('LPG Dönüşümlü Benzinli • Wi-Fi • CAN 29-bit + Yakıt Düzeltme',
        () async {
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      final sim = VirtualElm327Simulator(
        profile: SimulatedVehicleProfile.lpgConverted(),
        simulatedChannelType: ObdConnectionType.wifi,
        chunkDelay: Duration.zero,
      );

      final identity = await engine.connectAndInitialize(
        transport: sim,
        device: ObdDevice.defaultWifiAdapter,
      );

      expect(identity.protocol, ObdProtocol.iso15765Can29Bit500);
      expect(identity.ecuAddresses, ['18DAF110']);

      final stft = await engine.queryPid(PidDecoder.standardPids['0106']!);
      final ltft = await engine.queryPid(PidDecoder.standardPids['0107']!);
      expect(stft?.value, closeTo(8.6, 0.8));
      expect(ltft?.value, closeTo(9.4, 0.8));

      final dtcs = await engine.scanAllDtcs();
      expect(dtcs.map((d) => d.code), ['P0171']);

      await engine.dispose();
      await sim.dispose();
    });

    test('Sürüş ortasında ani kopma senaryosu askıda kalan istekleri temizler',
        () async {
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      final sim = VirtualElm327Simulator(
        profile: SimulatedVehicleProfile.unstableConnection(),
        simulatedChannelType: ObdConnectionType.bluetoothClassic,
        chunkDelay: Duration.zero,
      );

      await engine.connectAndInitialize(
        transport: sim,
        device: const ObdDevice(
          id: 'sim-drop',
          name: 'Kararsız Adaptör',
          address: 'AA:BB:CC:00:00:01',
          connectionType: ObdConnectionType.bluetoothClassic,
        ),
      );
      expect(engine.isConnected, isTrue);

      await sim.simulateAbruptDisconnect();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(engine.isConnected, isFalse);
      expect(
        engine.currentStatus.phase,
        ObdConnectionPhase.disconnected,
      );

      await expectLater(
        () => engine.queryPid(PidDecoder.standardPids['010C']!),
        throwsStateError,
      );

      await engine.dispose();
      await sim.dispose();
    });

    test('Gerçek TCP Socket üzerinden WifiObdTransport el sıkışma testi',
        () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final serverSub = server.listen((Socket client) {
        client.listen((data) {
          final text = ascii.decode(data);
          if (text.contains('ATZ')) {
            client.add(ascii.encode('ELM327 v1.5\r>'));
          } else if (text.contains('ATDPN')) {
            client.add(ascii.encode('A6\r>'));
          } else if (text.contains('ATRV')) {
            client.add(ascii.encode('13.9V\r>'));
          } else if (text.contains('0100')) {
            client.add(ascii.encode('7E8 06 41 00 98 18 00 00\r>'));
          } else if (text.contains('010C')) {
            client.add(ascii.encode('7E8 04 41 0C 0F A0\r>'));
          } else if (text.contains('0902') || text.contains('0904')) {
            client.add(ascii.encode('NO DATA\r>'));
          } else {
            client.add(ascii.encode('OK\r>'));
          }
        });
      });

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      final device = ObdDevice(
        id: 'tcp-loopback',
        name: 'Loopback Wi-Fi OBD',
        address: InternetAddress.loopbackIPv4.address,
        port: server.port,
        connectionType: ObdConnectionType.wifi,
      );

      final identity = await engine.connectAndInitialize(
        transport: transport,
        device: device,
      );
      expect(identity.batteryVoltage, closeTo(13.9, 0.05));
      final rpm = await engine.queryPid(PidDecoder.standardPids['010C']!);
      expect(rpm?.value, closeTo(1000, 1));

      await engine.dispose();
      await transport.dispose();
      await serverSub.cancel();
      await server.close();
    });

    test('Sahte ELM327 v2.1 klon tespiti, ATH0 geri düşüşü, Mod 06 ve CVN/ECU Adı okuma',
        () async {
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      final cloneSim = VirtualElm327Simulator(
        profile: SimulatedVehicleProfile.lpgConverted(),
        simulatedChannelType: ObdConnectionType.bluetoothClassic,
        chunkDelay: Duration.zero,
        simulateFakeCloneV21: true,
      );

      final identity = await engine.connectAndInitialize(
        transport: cloneSim,
        device: const ObdDevice(
          id: 'clone-v21',
          name: 'Klon ELM327 v2.1',
          address: '00:11:22:33:44:88',
          connectionType: ObdConnectionType.bluetoothClassic,
        ),
      );

      expect(identity.adapterQuality, isNotNull);
      expect(identity.adapterQuality!.isLikelyClone, isTrue);
      expect(identity.adapterQuality!.supportsHeaders, isFalse);
      expect(identity.cvn, 'A4C8197E');
      expect(identity.ecuName, contains('ECM-EngineControl'));

      final mode06 = await engine.readMode06Tests(monitorIds: ['01', 'A2']);
      expect(mode06.length, greaterThanOrEqualTo(2));

      await engine.dispose();
      await cloneSim.dispose();
    });

    test('Üstel geri çekilmeli otomatik yeniden bağlanma sürüş kopmasını kurtarır',
        () async {
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        enableAutoReconnect: true,
        reconnectDelays: const [
          Duration(milliseconds: 5),
          Duration(milliseconds: 10),
        ],
      );
      final sim = VirtualElm327Simulator(
        profile: SimulatedVehicleProfile.modernTurboDiesel(),
        simulatedChannelType: ObdConnectionType.ble,
        chunkDelay: Duration.zero,
        connectDelay: Duration.zero,
      );

      final phases = <ObdConnectionPhase>[];
      final sub = engine.statusStream.listen((s) => phases.add(s.phase));

      await engine.connectAndInitialize(
        transport: sim,
        device: const ObdDevice(
          id: 'auto-reconn',
          name: 'Otomatik Yeniden Bağlan',
          address: 'AA:BB:CC:11:22:33',
          connectionType: ObdConnectionType.ble,
        ),
      );

      await sim.simulateAbruptDisconnect();
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(phases, contains(ObdConnectionPhase.reconnecting));
      expect(engine.isConnected, isTrue);

      await sub.cancel();
      await engine.dispose();
      await sim.dispose();
    });
  });
}
