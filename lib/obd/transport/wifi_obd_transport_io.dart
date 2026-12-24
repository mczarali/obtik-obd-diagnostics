import 'dart:async';
import 'dart:io';

import '../models/obd_connection_type.dart';
import '../models/obd_device.dart';
import 'obd_transport.dart';

/// Çapraz platform (Android + iOS) Wi-Fi TCP ELM327 taşıma katmanı.
/// Varsayılan adaptör adresi 192.168.0.10:35000 üzerinden doğrudan soket açar.
class WifiObdTransport implements ObdTransport {
  WifiObdTransport({
    this.connectTimeout = const Duration(seconds: 6),
  });

  final Duration connectTimeout;
  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();

  Socket? _socket;
  StreamSubscription<List<int>>? _socketSub;
  TransportConnectionState _state = TransportConnectionState.disconnected;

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
    if (device.connectionType != ObdConnectionType.wifi) {
      throw ArgumentError('Wi-Fi taşıyıcısı yalnızca Wi-Fi adaptörü kabul eder.');
    }
    await disconnect();
    _setState(TransportConnectionState.connecting);

    try {
      final socket = await Socket.connect(
        device.address,
        device.port,
        timeout: connectTimeout,
      );
      socket.setOption(SocketOption.tcpNoDelay, true);
      _socket = socket;

      _socketSub = socket.listen(
        (data) {
          if (!_rxController.isClosed) {
            _rxController.add(data);
          }
        },
        onError: (_) {
          _setState(TransportConnectionState.error);
          unawaited(disconnect());
        },
        onDone: () {
          if (_state != TransportConnectionState.disconnected) {
            _setState(TransportConnectionState.disconnected);
          }
          _socket = null;
        },
        cancelOnError: false,
      );

      _setState(TransportConnectionState.connected);
    } catch (e) {
      _setState(TransportConnectionState.error);
      rethrow;
    }
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    final socket = _socket;
    if (socket == null || _state != TransportConnectionState.connected) {
      throw StateError('Wi-Fi OBD adaptörüne aktif bağlantı yok.');
    }
    socket.add(bytes);
    await socket.flush();
  }

  @override
  Future<void> disconnect() async {
    await _socketSub?.cancel();
    _socketSub = null;
    try {
      await _socket?.close();
    } catch (_) {
      // Soket zaten kapanmış olabilir.
    }
    _socket = null;
    if (_state != TransportConnectionState.disconnected) {
      _setState(TransportConnectionState.disconnected);
    }
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rxController.close();
    await _stateController.close();
  }
}
