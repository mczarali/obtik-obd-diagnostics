import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import '../models/obd_device.dart';
import 'obd_transport.dart';
import 'session_recorder.dart';

/// Kaydedilmiş JSONL teşhis oturumlarını gerçek donanım olmadan deterministik
/// olarak birim/entegrasyon testlerine ve geliştirici önizlemesine besleyen
/// Replay Fixture taşıma katmanı.
class ReplayObdTransport implements ObdTransport {
  ReplayObdTransport({
    required Map<String, Queue<String>> commandResponses,
    this.fallbackResponse = 'NO DATA\r>',
  }) : _responses = commandResponses;

  /// JSONL metninden sıralı TX → RX eşlemelerini çıkarıp `ReplayObdTransport` üretir.
  factory ReplayObdTransport.fromJsonl(
    String jsonlContent, {
    String fallbackResponse = 'NO DATA\r>',
  }) {
    final map = <String, Queue<String>>{};
    String? lastTx;

    for (final line in jsonlContent.split('\n')) {
      final entry = SessionLogEntry.fromJsonLine(line);
      if (entry == null) continue;
      if (entry.direction == SessionLogDirection.tx) {
        lastTx = _normalizeCmd(entry.raw);
      } else if (entry.direction == SessionLogDirection.rx && lastTx != null) {
        final normalizedRx = entry.raw.endsWith('>') ? entry.raw : '${entry.raw}\r>';
        map.putIfAbsent(lastTx, () => Queue<String>()).addLast(normalizedRx);
        lastTx = null;
      }
    }

    return ReplayObdTransport(
      commandResponses: map,
      fallbackResponse: fallbackResponse,
    );
  }

  final Map<String, Queue<String>> _responses;
  final String fallbackResponse;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();

  TransportConnectionState _state = TransportConnectionState.disconnected;

  static String _normalizeCmd(String raw) =>
      raw.replaceAll(RegExp(r'[\r\n\s]+'), '').toUpperCase();

  void _setState(TransportConnectionState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  @override
  Future<void> connect(ObdDevice device) async {
    _setState(TransportConnectionState.connecting);
    _setState(TransportConnectionState.connected);
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    if (_state != TransportConnectionState.connected) {
      throw StateError('Replay taşıyıcısı bağlı değil.');
    }
    final cmd = _normalizeCmd(ascii.decode(bytes, allowInvalid: true));
    final queue = _responses[cmd];
    final reply = (queue != null && queue.isNotEmpty)
        ? (queue.length > 1 ? queue.removeFirst() : queue.first)
        : fallbackResponse;

    scheduleMicrotask(() {
      if (!_rxController.isClosed &&
          _state == TransportConnectionState.connected) {
        _rxController.add(ascii.encode(reply));
      }
    });
  }

  @override
  Future<void> disconnect() async {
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
