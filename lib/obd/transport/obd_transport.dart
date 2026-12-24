import 'dart:async';

import '../models/obd_device.dart';

/// Fiziksel veya sanal taşıma kanalı durumu.
enum TransportConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

/// Bluetooth Classic, BLE, Wi-Fi ve Sanal Simülatör için ortak bayt akışı arayüzü.
abstract interface class ObdTransport {
  Stream<List<int>> get rxBytes;
  Stream<TransportConnectionState> get stateStream;
  TransportConnectionState get currentState;

  Future<void> connect(ObdDevice device);
  Future<void> writeBytes(List<int> bytes);
  Future<void> disconnect();
  Future<void> dispose();
}
