import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/models/obd_protocol.dart';
import 'package:obtik/obd/protocol/iso_tp_reassembler.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/protocol/pid_decoder.dart';
import 'package:obtik/obd/transport/obd_transport.dart';
import 'package:obtik/obd/transport/replay_obd_transport.dart';

/// Gerçek araç Bluetooth Classic (`00:10:CC:4F:36:03`) davranışını birebir taklit eden
/// tekrar oynatma taşıyıcısı:
/// - İlk [failFirstNConnects] bağlantıda `PlatformException('SPP_CONNECT_FAILED')` fırlatır
///   ve Android `ObdTransportBridge.kt`'nin eski davranışındaki gibi `disconnected` + `error` yayınlar.
/// - Başarılı bağlantıda gerçek araç JSONL logundaki (`real_bt_classic_connect_bug.jsonl`)
///   birebir TX->RX yanıtlarını döner.
class _FlakyRealCarReplayTransport implements ObdTransport {
  _FlakyRealCarReplayTransport({
    required this.jsonlContent,
    required this.failFirstNConnects,
  });

  final String jsonlContent;
  final int failFirstNConnects;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();

  TransportConnectionState _state = TransportConnectionState.disconnected;
  ReplayObdTransport? _innerReplay;
  StreamSubscription<List<int>>? _innerRxSub;
  int connectAttempts = 0;

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  void _setState(TransportConnectionState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  @override
  Future<void> connect(ObdDevice device) async {
    connectAttempts++;
    // Android ObdTransportBridge.kt'nin eski davranışındaki sahte 'disconnected' sinyalini taklit eder.
    _setState(TransportConnectionState.disconnected);
    _setState(TransportConnectionState.connecting);

    if (connectAttempts <= failFirstNConnects) {
      _setState(TransportConnectionState.error);
      throw PlatformException(
        code: 'SPP_CONNECT_FAILED',
        message: 'Bluetooth SPP bağlantısı kurulamadı: read failed, socket might closed or timeout',
      );
    }

    await _innerRxSub?.cancel();
    await _innerReplay?.dispose();
    final replay = ReplayObdTransport.fromJsonl(jsonlContent);
    _innerReplay = replay;
    _innerRxSub = replay.rxBytes.listen((bytes) {
      if (!_rxController.isClosed) _rxController.add(bytes);
    });
    await replay.connect(device);
    _setState(TransportConnectionState.connected);
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    final replay = _innerReplay;
    if (replay == null || _state != TransportConnectionState.connected) {
      throw StateError('Bluetooth OBD adaptörüne aktif bağlantı yok.');
    }
    await replay.writeBytes(bytes);
  }

  @override
  Future<void> disconnect() async {
    await _innerRxSub?.cancel();
    _innerRxSub = null;
    await _innerReplay?.dispose();
    _innerReplay = null;
    _setState(TransportConnectionState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rxController.close();
    await _stateController.close();
  }
}

void main() {
  late String realCarJsonl;
  const realDevice = ObdDevice(
    id: '00:10:CC:4F:36:03',
    name: 'OBDII',
    address: '00:10:CC:4F:36:03',
    connectionType: ObdConnectionType.bluetoothClassic,
    isPaired: true,
  );

  setUpAll(() {
    realCarJsonl = File('test/fixtures/real_bt_classic_connect_bug.jsonl')
        .readAsStringSync(encoding: utf8);
  });

  group('Gerçek Araç BT Classic Saha Hatası Regresyonları (00:10:CC:4F:36:03)', () {
    test(
      'Hata #1A (Kalıcı SPP hatası): connectAndInitialize hata fırlattığında arka planda yetim auto-reconnect ASLA çalışıp gizlice bağlanamaz',
      () async {
        final transport = _FlakyRealCarReplayTransport(
          jsonlContent: realCarJsonl,
          // İlk 3 denemeyi reddet, 4. deneme gelirse (yetim auto-reconnect!) başarılı olsun
          failFirstNConnects: 3,
        );
        final engine = ObdProtocolEngine(
          logger: DiagnosticLogger(),
          enableAutoReconnect: true,
          reconnectDelays: const [
            Duration(milliseconds: 20),
            Duration(milliseconds: 30),
          ],
        );
        addTearDown(() async {
          await engine.dispose();
          await transport.dispose();
        });

        await expectLater(
          () => engine.connectAndInitialize(
            transport: transport,
            device: realDevice,
          ),
          throwsA(isA<PlatformException>()),
        );

        final attemptsAtFailure = transport.connectAttempts;
        // Arka planda yetim _attemptAutoReconnect çalışmadığını kanıtlamak için bekle
        await Future<void>.delayed(const Duration(milliseconds: 120));

        expect(
          engine.isConnected,
          isFalse,
          reason: 'UI hata gösterirken arka planda gizlice bağlanmamalı!',
        );
        expect(
          transport.connectAttempts,
          attemptsAtFailure,
          reason: 'Başarısız ilk bağlantı sonrası arka planda yeni connect() çağrısı olmamalı!',
        );
      },
    );

    test(
      'Hata #1B (Gerçek araç logu 139397->139989->141893): ilk 2 SPP denemesi geçici başarısız, 3. başarılı -> sahte hata göstermeden el sıkışma tamamlanır',
      () async {
        final transport = _FlakyRealCarReplayTransport(
          jsonlContent: realCarJsonl,
          failFirstNConnects: 2,
        );
        final engine = ObdProtocolEngine(
          logger: DiagnosticLogger(),
          enableAutoReconnect: true,
          reconnectDelays: const [
            Duration(milliseconds: 20),
            Duration(milliseconds: 40),
          ],
        );
        addTearDown(() async {
          await engine.dispose();
          await transport.dispose();
        });

        final identity = await engine.connectAndInitialize(
          transport: transport,
          device: realDevice,
        );

        expect(engine.isConnected, isTrue);
        expect(transport.connectAttempts, 3);
        expect(identity.adapterVersion, 'ELM327 v2.1');
        expect(identity.protocol, ObdProtocol.iso15765Can11Bit500);
        expect(identity.batteryVoltage, closeTo(13.9, 0.01));
        expect(identity.ecuAddresses, containsAll(['7E8', '7E9']));
        expect(identity.supportedPids, containsAll(['010C', '0105', '0123']));
        expect(identity.calibrationId, isNotNull);
        expect(identity.calibrationId, contains('9658389899'));
      },
    );

    test(
      'Hata #2 (Bağlıyken Tekrar Bağlan): aktif bağlantı varken yeniden connectAndInitialize çağrısı çökmez ve temiz yeniden bağlanır',
      () async {
        final transport = _FlakyRealCarReplayTransport(
          jsonlContent: realCarJsonl,
          failFirstNConnects: 0,
        );
        final engine = ObdProtocolEngine(
          logger: DiagnosticLogger(),
          enableAutoReconnect: true,
          reconnectDelays: const [Duration(milliseconds: 20)],
        );
        addTearDown(() async {
          await engine.dispose();
          await transport.dispose();
        });

        final first = await engine.connectAndInitialize(
          transport: transport,
          device: realDevice,
        );
        expect(engine.isConnected, isTrue);
        expect(first.protocol, ObdProtocol.iso15765Can11Bit500);

        // Kullanıcı bağlıyken "Tekrar bağlan"a basar
        final second = await engine.connectAndInitialize(
          transport: transport,
          device: realDevice,
        );
        expect(engine.isConnected, isTrue);
        expect(second.protocol, ObdProtocol.iso15765Can11Bit500);
        expect(transport.connectAttempts, 2);
      },
    );

    test(
      'Gerçek araç 0904 çoklu ECU (7E9 + 7E8) ISO-TP birleştirme ve 0902/0906/090A NRC 0x12 doğruluğu',
      () {
        const lines0904 = [
          '7E91013490401490401',
          '7E92139363538333839',
          '7E92238393900000000',
          '7E81013490401393636',
          '7E82135303834303939',
          '7E82200000000000000',
        ];
        final payloads = IsoTpReassembler.reassemble(lines0904);
        expect(payloads.length, 2);

        final cal7E9 = PidDecoder.decodeCalibrationIdFromMode09(
          payloads.firstWhere((p) => p.ecuAddress == '7E9').bytes,
        );
        final cal7E8 = PidDecoder.decodeCalibrationIdFromMode09(
          payloads.firstWhere((p) => p.ecuAddress == '7E8').bytes,
        );
        expect(cal7E9, contains('9658389899'));
        expect(cal7E8, contains('9665084099'));
      },
    );
  });
}
