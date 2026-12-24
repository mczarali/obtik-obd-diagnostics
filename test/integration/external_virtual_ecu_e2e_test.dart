import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/obd/models/adapter_capability_profile.dart';
import 'package:obtik/obd/models/ecu_scan_outcome.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/protocol/scan_cancellation_token.dart';
import 'package:obtik/obd/protocol/service_diagnostics_engine.dart';
import 'package:obtik/obd/transport/wifi_obd_transport.dart';

String? _resolveElmEmulatorExecutable() {
  final candidates = <String>[
    '.venv-diag/Scripts/elm.exe',
    '.venv-diag/bin/elm',
    '../OBD Tarama uygulaması/.venv-diag/Scripts/elm.exe',
    '../OBD Tarama uygulaması/.venv-diag/bin/elm',
  ];
  for (final rel in candidates) {
    final file = File(rel).absolute;
    if (file.existsSync()) return file.path;
  }
  return null;
}

Future<int> _pickPortPrefer35000() async {
  try {
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 35000);
    await probe.close();
    return 35000;
  } catch (_) {
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close();
    return port;
  }
}

Future<({Process process, int port})> _startElm327Emulator() async {
  final exe = _resolveElmEmulatorExecutable();
  if (exe == null) {
    throw StateError('ELM327-emulator (.venv-diag/Scripts/elm.exe) bulunamadı.');
  }
  final port = await _pickPortPrefer35000();
  final proc = await Process.start(
    exe,
    ['-n', '$port', '-i', '127.0.0.1', '-s', 'car'],
  );

  // Duruma bağlı bekleme (condition-based-waiting): TCP portu dinleyene dek bekle.
  final deadline = DateTime.now().add(const Duration(seconds: 8));
  while (DateTime.now().isBefore(deadline)) {
    try {
      final s = await Socket.connect(
        InternetAddress.loopbackIPv4,
        port,
        timeout: const Duration(milliseconds: 250),
      );
      s.destroy();
      return (process: proc, port: port);
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
  proc.kill();
  throw TimeoutException('ELM327-emulator TCP $port üzerinde başlamadı.');
}

Future<({Process process, int port})> _startUdsTcpServer(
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
  group('Faz 3 Harici Sanal ECU E2E (ELM327-emulator TCP 35000 + Kopma + İptal)', () {
    test('Ircama/ELM327-emulator (TCP 35000, scenario=car): WifiObdTransport + ObdProtocolEngine + ServiceDiagnosticsEngine canlı doğrulama', () async {
      final emu = await _startElm327Emulator();
      addTearDown(() => emu.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 4),
      );
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      final identity = await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'elm327-emu-tcp',
          name: 'ELM327-emulator TCP',
          address: '127.0.0.1',
          port: emu.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      expect(engine.isConnected, isTrue);
      expect(identity.adapterVersion.toUpperCase(), contains('ELM327'));
      expect(identity.supportedPids, isNotEmpty);

      final standardReport = await engine.performFullDiagnosticScan();
      expect(standardReport.scannedAt, isNotNull);

      // Standart OBD-II emülatörde UDS 0x19 desteklenmediğinde sessiz çökme olmamalı;
      // açık bir EcuScanOutcomeState dönmelidir.
      final diag = ServiceDiagnosticsEngine();
      final outcome = await diag.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'ecm',
          nameTurkish: 'Motor ECU',
          txId: '7E0',
          rxId: '7E8',
        ),
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(
          AdapterHardwareClass.pic18FullCommandSet,
        ),
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );
      expect(
        outcome.state,
        anyOf(
          EcuScanOutcomeState.noResponseTimeout,
          EcuScanOutcomeState.unsupportedNrc,
          EcuScanOutcomeState.verifiedClean,
          EcuScanOutcomeState.faultsFound,
        ),
      );
      expect(outcome.messageTurkish, isNotEmpty);
    });

    test('Ani TCP Bağlantı Kopması (--drop-after): uygulama çökmez ve açık noResponseTimeout döner', () async {
      final srv = await _startUdsTcpServer(
        'pic18_psa',
        extraArgs: const ['--drop-after', '20'],
      );
      addTearDown(() => srv.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'tcp-drop',
          name: 'Drop Fault TCP',
          address: '127.0.0.1',
          port: srv.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      final diag = ServiceDiagnosticsEngine();
      final outcomes = await diag.scanModules(
        targets: const [
          EcuTargetDefinition(id: 'ecm', nameTurkish: 'Motor ECU', txId: '7E0', rxId: '7E8'),
          EcuTargetDefinition(id: 'psa_bsi', nameTurkish: 'PSA BSI', txId: '752', rxId: '652'),
        ],
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(
          AdapterHardwareClass.pic18FullCommandSet,
        ),
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );

      // Kopma sonrası hiçbir istisna fırlatmadan açık sonuç durumu dönmeli
      expect(outcomes, isNotEmpty);
      expect(
        outcomes.any((o) => o.state == EcuScanOutcomeState.noResponseTimeout),
        isTrue,
      );
    });

    test('Tarama İptali (ScanCancellationToken): çoklu ECU taraması ortada kesilir, kuyruk kilitlenmez ve sonraki komut çalışır', () async {
      final srv = await _startUdsTcpServer('nrc78_delay');
      addTearDown(() => srv.process.kill());

      final transport = WifiObdTransport();
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 4),
      );
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: ObdDevice(
          id: 'tcp-cancel',
          name: 'Cancel Test TCP',
          address: '127.0.0.1',
          port: srv.port,
          connectionType: ObdConnectionType.wifi,
        ),
      );

      final token = ScanCancellationToken();
      final diag = ServiceDiagnosticsEngine();
      var progressCalls = 0;

      await expectLater(
        () => diag.scanModules(
          targets: const [
            EcuTargetDefinition(id: 'ecm', nameTurkish: 'Motor ECU', txId: '7E0', rxId: '7E8'),
            EcuTargetDefinition(id: 'tcm', nameTurkish: 'Şanzıman ECU', txId: '7E1', rxId: '7E9'),
            EcuTargetDefinition(id: 'abs', nameTurkish: 'ABS/ESP', txId: '760', rxId: '768'),
          ],
          adapterProfile: AdapterCapabilityProfile.syntheticForClass(
            AdapterHardwareClass.pic18FullCommandSet,
          ),
          cancellationToken: token,
          sendCommand: (cmd) => engine.sendRawCommand(cmd),
          onProgress: (p) {
            progressCalls++;
            if (progressCalls >= 2) {
              token.cancel();
            }
          },
        ),
        throwsA(isA<ScanCancelledException>()),
      );

      // İptal sonrası komut kuyruğu kilitlenmemeli ve 0100 komutu temiz çalışmalı!
      final postCancel = await engine.sendRawCommand('0100');
      expect(postCancel.isSuccess, isTrue);
      expect(postCancel.lines, isNotEmpty);
    });
  });
}
