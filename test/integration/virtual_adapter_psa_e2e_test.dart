import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/obd/models/adapter_capability_profile.dart';
import 'package:obtik/obd/models/ecu_scan_outcome.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/protocol/adapter_capability_profiler.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/protocol/service_diagnostics_engine.dart';
import 'package:obtik/obd/transport/wifi_obd_transport.dart';

/// Python sanal ECU sunucusunu geçici bir yerel TCP portunda başlatır ve portunu döner.
Future<({Process process, int port})> startTcpEcuServer(
  String scenario, {
  List<String> extraArgs = const [],
}) async {
  final script = File(
    '.agents/skills/virtual-ecu-ci-harness/scripts/uds_tcp_ecu_server.py',
  ).absolute.path;
  final proc = await Process.start(
    'py',
    ['-3', script, '--host', '127.0.0.1', '--port', '0', '--scenario', scenario, ...extraArgs],
  );
  final portCompleter = Completer<int>();
  proc.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
    if (!portCompleter.isCompleted && line.trim().startsWith('{')) {
      final map = jsonDecode(line) as Map<String, dynamic>;
      portCompleter.complete((map['port'] as num).toInt());
    }
  });
  final port = await portCompleter.future.timeout(const Duration(seconds: 8));
  return (process: proc, port: port);
}

void main() {
  group('4 Gerçekçi Sanal Adaptör & PSA/OEM TCP E2E Senaryosu (A / B / C / D + Hata Enjeksiyonu)', () {
    test('Senaryo A (PIC18F25K80 + PPS KO + PSA RX != TX+8 ATFC SM 1): gerçek TCP soketiyle tam okuma', () async {
      final srv = await startTcpEcuServer('pic18_psa');
      addTearDown(() => srv.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'tcp-pic18',
          name: 'PIC18 TCP',
          address: '127.0.0.1',
          port: srv.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      final profiler = AdapterCapabilityProfiler(postResetDelay: Duration.zero);
      final profile = await profiler.runFullCapabilityTest(
        adapterKey: '127.0.0.1:${srv.port}',
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(profile.hardwareClass, AdapterHardwareClass.pic18FullCommandSet);
      expect(profile.v14CriticalGatesPassed, isTrue);
      expect(profile.v14bCriticalGatesPassed, isTrue);
      expect(profile.tuning.psaSubModulesReady, isTrue);

      // PSA BSI (752 -> 652, RX != TX + 8): otomatik ATFC SM 1 ile çoklu çerçeve 3B DTC + Snapshot + ExtData
      final diag = ServiceDiagnosticsEngine();
      final bsiOutcome = await diag.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'psa_bsi',
          nameTurkish: 'PSA BSI',
          txId: '752',
          rxId: '652',
          platformTag: 'PSA CAN2004/2010',
        ),
        adapterProfile: profile,
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(bsiOutcome.state, EcuScanOutcomeState.faultsFound);
      expect(bsiOutcome.protocolSource, DiagnosticProtocolSource.uds0x19);
      expect(bsiOutcome.dtcs.map((d) => d.fullCode).toList(), ['B1003-11', 'U1F00-87']);
      expect(bsiOutcome.dtcs.first.snapshots, isNotEmpty);
      expect(bsiOutcome.dtcs.first.extendedData, isNotEmpty);
    });

    test('Senaryo B (Sahte Klon ELM327 v2.1): ATI v2.1 metnine kanmaz -> restrictedClone + PSA AdapterLimitation', () async {
      final srv = await startTcpEcuServer('clone_v21');
      addTearDown(() => srv.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'tcp-clone',
          name: 'Clone v2.1 TCP',
          address: '127.0.0.1',
          port: srv.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      final profiler = AdapterCapabilityProfiler(postResetDelay: Duration.zero);
      final profile = await profiler.runFullCapabilityTest(
        adapterKey: 'clone-tcp',
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(profile.atiBanner, contains('v2.1'));
      expect(profile.hardwareClass, AdapterHardwareClass.restrictedClone);
      expect(profile.tuning.supportsManualAtfc, isFalse);

      final diag = ServiceDiagnosticsEngine();
      final outcome = await diag.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'psa_bsi',
          nameTurkish: 'PSA BSI',
          txId: '752',
          rxId: '652',
        ),
        adapterProfile: profile,
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(outcome.state, EcuScanOutcomeState.adapterLimitation);
    });

    test('Senaryo C (STN2120 / OBDLink): STI/STDI/STPX pozitif -> stnGenuine + UDS 19 02/04/06', () async {
      final srv = await startTcpEcuServer('stn2120');
      addTearDown(() => srv.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'tcp-stn',
          name: 'STN2120 TCP',
          address: '127.0.0.1',
          port: srv.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      final profiler = AdapterCapabilityProfiler(postResetDelay: Duration.zero);
      final profile = await profiler.runFullCapabilityTest(
        adapterKey: 'stn-tcp',
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(profile.hardwareClass, AdapterHardwareClass.stnGenuine);
      expect(profile.tuning.supportsStpx, isTrue);
      expect(profile.tuning.bufferSizeBytes, greaterThanOrEqualTo(2048));
    });

    test('Senaryo D (KWP2000-over-CAN PSA 6A8->688): 19 -> NRC 0x11 sonrası otomatik 18 02 FF 00 3-bayt çözümleme', () async {
      final srv = await startTcpEcuServer('psa_kwp_can');
      addTearDown(() => srv.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'tcp-kwp',
          name: 'PSA KWP TCP',
          address: '127.0.0.1',
          port: srv.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      final diag = ServiceDiagnosticsEngine();
      final outcome = await diag.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'psa_ecm_kwp',
          nameTurkish: 'PSA Motor CAN2004',
          txId: '6A8',
          rxId: '688',
          preferKwpFallback: true,
        ),
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(
          AdapterHardwareClass.pic18FullCommandSet,
        ),
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(outcome.state, EcuScanOutcomeState.faultsFound);
      expect(outcome.protocolSource, DiagnosticProtocolSource.kwp2000_0x18);
      expect(outcome.dtcs.map((d) => d.code).toList(), ['P1400', 'P0401']);
    });

    test('Hata Enjeksiyonu: NRC 0x78 gecikmeli yanıt ve SGW NRC 0x33 silme reddi canlı TCP üzerinde doğrulanır', () async {
      final srv = await startTcpEcuServer(
        'sgw_locked',
        extraArgs: const ['--inject-nrc78', '--inject-buffer-full'],
      );
      addTearDown(() => srv.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'tcp-faults',
          name: 'Fault Injection TCP',
          address: '127.0.0.1',
          port: srv.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      final diag = ServiceDiagnosticsEngine();
      final stnProfile = AdapterCapabilityProfile.syntheticForClass(
        AdapterHardwareClass.stnGenuine,
      );

      // BUFFER FULL kurtarma + NRC 0x78 gecikmeli pozitif 59 02 okuma
      final scanOutcome = await diag.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'ecm',
          nameTurkish: 'Motor ECU',
          txId: '7E0',
          rxId: '7E8',
        ),
        adapterProfile: stnProfile,
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(scanOutcome.state, EcuScanOutcomeState.faultsFound);
      expect(scanOutcome.dtcs.map((d) => d.fullCode).toList(), ['P0401-62']);

      // Fiziksel 0x14 silme -> SGW 7F 14 33 reddetmeli, asla temizlendi dememeli
      final auth = ClearAuthorizationToken.issue(
        parkedIgnitionOnConfirmed: true,
        measuredRpm: 0,
      );
      final clearRes = await diag.clearDtcsPhysically(
        targets: const [
          EcuTargetDefinition(id: 'ecm', nameTurkish: 'Motor ECU', txId: '7E0', rxId: '7E8'),
        ],
        authorization: auth,
        adapterProfile: stnProfile,
        sendCommand: (cmd) => engine.sendRawCommand(cmd, clearAuthorization: auth),
      );
      expect(clearRes.single.cleared, isFalse);
      expect(clearRes.single.nrcCode, 0x33);
      expect(clearRes.single.statusLabelTurkish, contains('SGW'));
    });
  });
}
