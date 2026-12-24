import 'dart:async';

import '../models/obd_device.dart';

/// Fiziksel taşıma kanalı bağlantı durumu.
enum TransportConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

/// Bluetooth Classic (SPP), BLE, Wi-Fi ve DoIP için ortak bayt akışı arayüzü.
abstract interface class ObdTransport {
  Stream<List<int>> get rxBytes;
  Stream<TransportConnectionState> get stateStream;
  TransportConnectionState get currentState;

  Future<void> connect(ObdDevice device);
  Future<void> writeBytes(List<int> bytes);
  Future<void> disconnect();
  Future<void> dispose();
}
