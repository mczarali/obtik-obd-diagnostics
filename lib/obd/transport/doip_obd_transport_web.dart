import 'dart:async';
import 'dart:typed_data';

import '../models/obd_device.dart';
import '../protocol/diagnostic_security_guard.dart';
import 'doip_codec.dart';
import 'obd_transport.dart';

/// Web önizleme için DoIP (ISO 13400) taşıma vekili (tarayıcılar ham UDP/TCP soketi desteklemez).
class DoipObdTransport implements ObdTransport {
  DoipObdTransport({
    this.testerLogicalAddress = DoipProtocol.defaultTesterAddress,
    this.connectTimeout = const Duration(seconds: 6),
    this.responseTimeout = const Duration(seconds: 4),
    this.p2StarTimeout = const Duration(seconds: 5),
    this.enableAutoTesterPresent = false,
    this.keepAliveInterval = const Duration(seconds: 2),
  });

  final int testerLogicalAddress;
  final Duration connectTimeout;
  final Duration responseTimeout;
  final Duration p2StarTimeout;
  final bool enableAutoTesterPresent;
  final Duration keepAliveInterval;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();
  TransportConnectionState _state = TransportConnectionState.disconnected;

  bool get isRoutingActivated => false;
  int get gatewayLogicalAddress => DoipProtocol.defaultGatewayAddress;

  void authorizeNextClear(ClearAuthorizationToken token) {}

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  static Future<List<DoipVehicleAnnouncement>> discoverVehicles({
    Object? targetAddress,
    int port = DoipProtocol.defaultPort,
    Duration timeout = const Duration(milliseconds: 1200),
  }) async {
    return const <DoipVehicleAnnouncement>[];
  }

  @override
  Future<void> connect(ObdDevice device) async {
    _state = TransportConnectionState.error;
    if (!_stateController.isClosed) _stateController.add(_state);
    throw UnsupportedError(
      'Web önizlemesinde ham DoIP (UDP/TCP 13400) Ethernet soketi desteklenmez. '
      'Lütfen Sanal Adaptör senaryolarını veya Android/iOS uygulamasını kullanın.',
    );
  }

  Future<Uint8List> sendUdsPayload(
    List<int> udsBytes, {
    int? targetAddress,
    ClearAuthorizationToken? clearAuthorization,
  }) async {
    DiagnosticSecurityGuard.assertAllowedServiceBytes(
      udsBytes,
      clearAuthorization: clearAuthorization,
    );
    throw StateError('DoIP yönlendirme aktivasyonu web önizlemesinde etkin değil.');
  }

  Future<Uint8List> sendTesterPresent({
    bool suppressPositiveResponse = true,
    int? targetAddress,
  }) {
    return sendUdsPayload(
      <int>[0x3E, suppressPositiveResponse ? 0x80 : 0x00],
      targetAddress: targetAddress,
    );
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    throw StateError('DoIP yönlendirme aktivasyonu web önizlemesinde etkin değil.');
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
