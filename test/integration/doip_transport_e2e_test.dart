import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/obd/models/ecu_scan_outcome.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/transport/doip_codec.dart';
import 'package:obtik/obd/transport/doip_obd_transport.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({Process process, int tcpPort, int udpPort})> startMockDoipServer({
  List<String> extraArgs = const [],
}) async {
  final script = File(
    '.agents/skills/virtual-ecu-ci-harness/scripts/doip_mock_server.py',
  ).absolute.path;
  final proc = await Process.start(
    'py',
    ['-3', script, '--host', '127.0.0.1', '--port', '0', ...extraArgs],
  );
  final ready = Completer<({int tcpPort, int udpPort})>();
  proc.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
    if (!ready.isCompleted && line.trim().startsWith('{')) {
      final map = jsonDecode(line) as Map<String, dynamic>;
      ready.complete((
        tcpPort: (map['port'] as num).toInt(),
        udpPort: (map['udp_port'] as num).toInt(),
      ));
    }
  });
  final ports = await ready.future.timeout(const Duration(seconds: 8));
  return (process: proc, tcpPort: ports.tcpPort, udpPort: ports.udpPort);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('DoIP (ISO 13400) Codec ve Salt-Okunur Güvenlik Kapısı', () {
    test('DoIP 8-bayt başlık, bölünmüş/birleşik TCP çerçeve akışı ve 0x0004 duyuru çözümü', () {
      final routingReq = DoipCodec.encodeRoutingActivationRequest(
        sourceAddress: 0x0E80,
      );
      expect(routingReq.sublist(0, 4), [0x02, 0xFD, 0x00, 0x05]);

      final diagMsg = DoipCodec.encodeDiagnosticMessage(
        sourceAddress: 0x0E80,
        targetAddress: 0x0E00,
        udsPayload: const [0x19, 0x02, 0xFF],
      );
      final combined = [...routingReq, ...diagMsg];
      final decoder = DoipStreamDecoder();

      // TCP parçalanma simülasyonu (5'er bayt besleme)
      final decoded = <DoipFrame>[];
      for (var i = 0; i < combined.length; i += 5) {
        final end = (i + 5 > combined.length) ? combined.length : i + 5;
        decoded.addAll(decoder.addBytes(combined.sublist(i, end)));
      }
      expect(decoded.length, 2);
      expect(decoded[0].payloadType, DoipPayloadType.routingActivationRequest);
      expect(decoded[1].payloadType, DoipPayloadType.diagnosticMessage);
      final diag = DoipCodec.decodeDiagnosticMessage(decoded[1].payload);
      expect(diag.sourceAddress, 0x0E80);
      expect(diag.targetAddress, 0x0E00);
      expect(diag.udsPayload, [0x19, 0x02, 0xFF]);
    });

    test('DoIP tüm yasaklı UDS yazma/reset/flash SID komutlarını sokete gitmeden engeller', () async {
      final transport = DoipObdTransport();
      addTearDown(transport.dispose);

      // Yasaklı SID'ler (0x11, 0x2E, 0x2F, 0x31, 0x34, 0x3D) kesinlikle reddedilmeli
      for (final forbidden in const [
        [0x11, 0x01],
        [0x2E, 0xF1, 0x90, 0x00],
        [0x2F, 0x12, 0x34, 0x03],
        [0x31, 0x01, 0xFF, 0x00],
        [0x34, 0x00, 0x44],
        [0x3D, 0x14, 0x00],
      ]) {
        await expectLater(
          () => transport.sendUdsPayload(forbidden),
          throwsA(isA<DiagnosticSecurityException>()),
        );
      }

      // Yetkisiz doğrudan writeBytes('14FFFFFF\r') ve '04\r' de kesinlikle engellenmeli (asla sahte token üretmez)
      await expectLater(
        () => transport.writeBytes(ascii.encode('14FFFFFF\r')),
        throwsA(isA<DiagnosticSecurityException>()),
      );
      await expectLater(
        () => transport.writeBytes(ascii.encode('04\r')),
        throwsA(isA<DiagnosticSecurityException>()),
      );
    });
  });

  group('DoIP (ISO 13400) Canlı Sahte Sunucu Uçtan Uca E2E & Obtik Entegrasyonu', () {
    test('UDP 0x0001 keşif -> TCP 0x0005 yönlendirme -> Alive Check -> NRC 0x78 -> UDS 19 02/04/06/22/3E', () async {
      final srv = await startMockDoipServer(
        extraArgs: const ['--inject-nrc78', '--send-alive-check'],
      );
      addTearDown(() => srv.process.kill());

      // 1. UDP 0x0001 -> 0x0004 araç geçidi keşfi
      final discovered = await DoipObdTransport.discoverVehicles(
        targetAddress: InternetAddress.loopbackIPv4,
        port: srv.udpPort,
        timeout: const Duration(seconds: 2),
      );
      expect(discovered, isNotEmpty);
      expect(discovered.first.vin, 'VF7DOIPTEST000001');
      expect(discovered.first.logicalAddress, 0x0E00);

      // 2. TCP Routing Activation (0x0005 -> 0x0006) + Alive Check + UDS 19 02 (NRC 0x78 bekleme dahil)
      final doip = DoipObdTransport();
      addTearDown(doip.dispose);

      await doip.connect(
        ObdDevice(
          id: 'doip-local',
          name: 'DoIP Test Gateway',
          address: '127.0.0.1',
          port: srv.tcpPort,
          connectionType: ObdConnectionType.doipEthernet,
          doipLogicalAddress: discovered.first.logicalAddress,
        ),
      );
      expect(doip.isRoutingActivated, isTrue);
      expect(doip.gatewayLogicalAddress, 0x0E00);

      final vinResp = await doip.sendUdsPayload(const [0x22, 0xF1, 0x90]);
      expect(vinResp.sublist(0, 3), [0x62, 0xF1, 0x90]);
      expect(ascii.decode(vinResp.sublist(3)), 'VF7DOIPTEST000001');

      // NRC 0x78 enjeksiyonlu 19 02 FF -> P2* bekleyip gerçek 59 02 yanıtını almalı
      final dtcResp = await doip.sendUdsPayload(const [0x19, 0x02, 0xFF]);
      expect(dtcResp, [0x59, 0x02, 0xFF, 0x04, 0x01, 0x62, 0x89]);

      final snapResp = await doip.sendUdsPayload(const [0x19, 0x04, 0x04, 0x01, 0x62, 0xFF]);
      expect(snapResp.sublist(0, 2), [0x59, 0x04]);

      final extResp = await doip.sendUdsPayload(const [0x19, 0x06, 0x04, 0x01, 0x62, 0xFF]);
      expect(extResp, [0x59, 0x06, 0x04, 0x01, 0x62, 0x89, 0x01, 0x03]);

      final tpResp = await doip.sendTesterPresent(suppressPositiveResponse: false);
      expect(tpResp, [0x7E, 0x00]);
    });

    test('Tek Uygulama Entegrasyonu: ObtikController doğrudan DoIP geçidine bağlanıp UDS 0x19 tarar', () async {
      final srv = await startMockDoipServer();
      addTearDown(() => srv.process.kill());

      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      final controller = ObtikController(
        database: db,
        secureConfig: SecureConfigService(
          store: InMemorySecureKeyValueStore(),
          environment: const AppEnvironment(
            buildTimeApiKey: 'AQ.DoipTestKey1234',
            projectNumber: '330798354405',
          ),
        ),
        logger: DiagnosticLogger(),
        adapterPostResetDelay: Duration.zero,
      );
      await controller.initialize();
      addTearDown(() async {
        controller.dispose();
        await db.close();
      });

      await controller.connectPhysicalDevice(
        ObdDevice(
          id: 'doip-e2e',
          name: 'DoIP Ethernet Gateway',
          address: '127.0.0.1',
          port: srv.tcpPort,
          connectionType: ObdConnectionType.doipEthernet,
          doipLogicalAddress: 0x0E00,
        ),
      );
      expect(controller.isConnected, isTrue);

      await controller.scanActiveVehicleDtcs(fullModuleScan: false);
      expect(controller.lastServiceOutcomes, isNotEmpty);
      expect(controller.lastServiceOutcomes.first.state, EcuScanOutcomeState.faultsFound);
      expect(controller.allServiceDtcs.map((d) => d.fullCode), contains('P0401-62'));
      expect(controller.activeSessionRecorder?.entries, isNotEmpty);
    });
  });
}
