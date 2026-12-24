import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/simulator/simulated_vehicle_profile.dart';
import 'package:obtik/obd/simulator/virtual_elm327_simulator.dart';
import 'package:obtik/obd/transport/ble_chunker.dart';
import 'package:obtik/obd/transport/replay_obd_transport.dart';
import 'package:obtik/obd/transport/session_recorder.dart';

void main() {
  group('BleChunker — MTU 20B / 244B Sıralı Parçalama', () {
    test('MTU 23 (20B) ve MTU 512 (244B tavan) için komutu eksiksiz parçalar', () {
      final cmdBytes = ascii.encode('ATFC SD 30 00 00 11 22 33 44 55\r');
      final chunks23 = BleChunker.split(cmdBytes, negotiatedMtu: 23);
      expect(chunks23.length, 2);
      expect(chunks23.first.length, 20);
      expect(chunks23.expand((c) => c).toList(), cmdBytes);

      // Düşük/geçersiz MTU güvenli 20B tabanına düşer
      expect(BleChunker.payloadSizeForMtu(10), 20);
      expect(BleChunker.payloadSizeForMtu(512), 244);

      final chunks512 = BleChunker.split(cmdBytes, negotiatedMtu: 512);
      expect(chunks512.length, 1);
    });

    test('Sıralı yazıcı her parça için önceki ACK bitmeden sonraki parçayı göndermez', () async {
      final order = <String>[];
      final payload = ascii.encode('0123456789ABCDEFGHIJ0123456789');
      await BleChunker.writeSequentially(
        bytes: payload,
        negotiatedMtu: 23,
        writeChunk: (chunk, index) async {
          order.add('start:$index:${chunk.length}');
          await Future<void>.delayed(const Duration(milliseconds: 5));
          order.add('ack:$index');
        },
      );
      expect(order, ['start:0:20', 'ack:0', 'start:1:10', 'ack:1']);
    });
  });

  group('SessionRecorder & ReplayObdTransport — JSONL Kayıt ve Fixture Oynatma', () {
    test('Canlı oturumu gizli anahtarları maskeleyerek JSONL kaydeder ve ReplayObdTransport ile birebir oynatır', () async {
      final sim = VirtualElm327Simulator(
        profile: SimulatedVehicleProfile.modernTurboDiesel(),
        simulatedChannelType: ObdConnectionType.ble,
        chunkDelay: Duration.zero,
      );
      final recorder = SessionRecorder(
        inner: sim,
        transportLabel: 'ble',
      );
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());

      await engine.connectAndInitialize(
        transport: recorder,
        device: const ObdDevice(
          id: 'rec-ble-1',
          name: 'Kayıt BLE',
          address: 'AA:BB:CC:01:02:03',
          connectionType: ObdConnectionType.ble,
        ),
      );
      final dtcsOriginal = await engine.scanAllDtcs();
      expect(dtcsOriginal.map((d) => d.code), containsAll(['P1400', 'P0401', 'P0299']));

      // Maskeleme doğrulaması
      recorder.recordEvent('AUTH', 'Bearer eyJhbGciOiJIUzI1NiJ9.secretToken12345');
      final jsonl = recorder.exportJsonl();
      expect(jsonl, isNot(contains('secretToken12345')));
      expect(jsonl, contains('[GİZLİ]'));
      expect(recorder.entries.any((e) => e.direction == SessionLogDirection.tx), isTrue);
      expect(recorder.entries.any((e) => e.direction == SessionLogDirection.rx), isTrue);

      await engine.dispose();
      await recorder.dispose();

      // Aynı JSONL kaydını ReplayObdTransport'a besle ve sıfır simülatörle aynı sonucu üret!
      final replay = ReplayObdTransport.fromJsonl(jsonl);
      final replayEngine = ObdProtocolEngine(logger: DiagnosticLogger());
      final replayIdentity = await replayEngine.connectAndInitialize(
        transport: replay,
        device: const ObdDevice(
          id: 'replay-1',
          name: 'JSONL Replay',
          address: 'replay://fixture',
          connectionType: ObdConnectionType.virtualSimulator,
        ),
      );
      expect(replayIdentity.vin, 'VF7LC9HBXJS123456');
      final dtcsReplayed = await replayEngine.scanAllDtcs();
      expect(
        dtcsReplayed.map((d) => d.code).toList(),
        dtcsOriginal.map((d) => d.code).toList(),
      );

      await replayEngine.dispose();
      await replay.dispose();
    });
  });
}
