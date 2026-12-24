import 'dart:async';

import '../models/obd_device.dart';
import 'obd_transport.dart';

/// Web önizleme için TCP Wi-Fi taşıma vekili (tarayıcılar ham TCP soketini desteklemez).
class WifiObdTransport implements ObdTransport {
  WifiObdTransport({this.connectTimeout = const Duration(seconds: 6)});

  final Duration connectTimeout;
  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();
  TransportConnectionState _state = TransportConnectionState.disconnected;

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  @override
  Future<void> connect(ObdDevice device) async {
    _state = TransportConnectionState.error;
    if (!_stateController.isClosed) _stateController.add(_state);
    throw UnsupportedError(
      'Web önizlemesinde doğrudan Wi-Fi TCP soketi desteklenmez. '
      'Lütfen Sanal Adaptör (Senaryo A / B / C / D) veya Android/iOS uygulamasını kullanın.',
    );
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    throw StateError('Wi-Fi OBD bağlantısı web önizlemesinde etkin değil.');
  }

  @override
  Future<void> disconnect() async {
    _state = TransportConnectionState.disconnected;
    if (!_stateController.isClosed) _stateController.add(_state);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rxController.close();
    await _stateController.close();
  }
}
