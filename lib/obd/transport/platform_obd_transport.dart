import 'dart:async';

import 'package:flutter/services.dart';

import '../models/obd_connection_type.dart';
import '../models/obd_device.dart';
import 'obd_transport.dart';

/// Android (Kotlin Bluetooth Classic SPP & BLE GATT) ve iOS (Swift CoreBluetooth BLE)
/// yerel kanallarıyla haberleşen platform taşıma köprüsü.
class PlatformObdTransport implements ObdTransport {
  PlatformObdTransport({
    MethodChannel? methodChannel,
    EventChannel? rxEventChannel,
    EventChannel? stateEventChannel,
  })  : _methodChannel =
            methodChannel ?? const MethodChannel('com.zaralioglu.obtik/obd_transport'),
        _rxEventChannel =
            rxEventChannel ?? const EventChannel('com.zaralioglu.obtik/obd_rx'),
        _stateEventChannel = stateEventChannel ??
            const EventChannel('com.zaralioglu.obtik/obd_state');

  final MethodChannel _methodChannel;
  final EventChannel _rxEventChannel;
  final EventChannel _stateEventChannel;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();

  StreamSubscription<dynamic>? _rxSub;
  StreamSubscription<dynamic>? _stateSub;
  TransportConnectionState _state = TransportConnectionState.disconnected;
  bool _streamsInitialized = false;

  @override
  Stream<List<int>> get rxBytes {
    _ensureEventSubscriptions();
    return _rxController.stream;
  }

  @override
  Stream<TransportConnectionState> get stateStream {
    _ensureEventSubscriptions();
    return _stateController.stream;
  }

  @override
  TransportConnectionState get currentState => _state;

  void _ensureEventSubscriptions() {
    if (_streamsInitialized) return;
    _streamsInitialized = true;

    _rxSub = _rxEventChannel.receiveBroadcastStream().listen(
      (event) {
        if (_rxController.isClosed) return;
        if (event is Uint8List) {
          _rxController.add(event);
        } else if (event is List) {
          _rxController.add(event.cast<int>());
        }
      },
      onError: (_) {
        _setState(TransportConnectionState.error);
      },
    );

    _stateSub = _stateEventChannel.receiveBroadcastStream().listen(
      (event) {
        if (event is String) {
          _setState(_parseState(event));
        }
      },
    );
  }

  TransportConnectionState _parseState(String name) {
    switch (name) {
      case 'connecting':
        return TransportConnectionState.connecting;
      case 'connected':
        return TransportConnectionState.connected;
      case 'error':
        return TransportConnectionState.error;
      default:
        return TransportConnectionState.disconnected;
    }
  }

  void _setState(TransportConnectionState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  /// Çalışma zamanı Bluetooth/Konum izinlerini denetler ve gerekiyorsa ister.
  Future<bool> ensurePermissions() async {
    final granted = await _methodChannel.invokeMethod<bool>(
      'ensureBluetoothPermissions',
    );
    return granted ?? false;
  }

  /// Cihazdan yerel `.odx` / `.pdx` teşhis dosyası seçer ve güvenli önbellek yolunu döner.
  Future<String?> pickOdxPdxFile() async {
    return _methodChannel.invokeMethod<String>('pickOdxPdxFile');
  }

  /// Seçilen bağlantı türüne göre eşleşmiş veya yakındaki adaptörleri tarar.
  Future<List<ObdDevice>> scanDevices(ObdConnectionType type) async {
    final rawList = await _methodChannel.invokeListMethod<dynamic>(
      'scanDevices',
      <String, dynamic>{'connectionType': type.name},
    );
    if (rawList == null) return const [];
    return rawList.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      return ObdDevice(
        id: map['id'] as String? ?? map['address'] as String? ?? '',
        name: map['name'] as String? ?? 'Bilinmeyen OBD Adaptörü',
        address: map['address'] as String? ?? '',
        connectionType: type,
        rssi: map['rssi'] as int?,
        isPaired: map['isPaired'] as bool? ?? false,
      );
    }).toList();
  }

  @override
  Future<void> connect(ObdDevice device) async {
    _ensureEventSubscriptions();
    _setState(TransportConnectionState.connecting);
    try {
      await _methodChannel.invokeMethod<void>('connectDevice', <String, dynamic>{
        'id': device.id,
        'name': device.name,
        'address': device.address,
        'connectionType': device.connectionType.name,
      });
      _setState(TransportConnectionState.connected);
    } catch (_) {
      _setState(TransportConnectionState.error);
      rethrow;
    }
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    if (_state != TransportConnectionState.connected) {
      throw StateError('Bluetooth OBD adaptörüne aktif bağlantı yok.');
    }
    await _methodChannel.invokeMethod<void>(
      'writeBytes',
      <String, dynamic>{'bytes': Uint8List.fromList(bytes)},
    );
  }

  @override
  Future<void> disconnect() async {
    try {
      await _methodChannel.invokeMethod<void>('disconnectDevice');
    } catch (_) {
      // Platform tarafı zaten kapanmış olabilir.
    }
    _setState(TransportConnectionState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rxSub?.cancel();
    await _stateSub?.cancel();
    await _rxController.close();
    await _stateController.close();
  }
}
