import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import '../../core/logging/diagnostic_logger.dart';
import '../models/obd_device.dart';
import 'obd_transport.dart';

enum SessionLogDirection { tx, rx, event }

/// Tek bir ham TX/RX/EVENT oturum kaydı (JSONL Record & Replay satırı).
class SessionLogEntry {
  const SessionLogEntry({
    required this.timestampMs,
    required this.direction,
    required this.raw,
    required this.transport,
    this.ecu = '',
    this.status = '',
  });

  final int timestampMs;
  final SessionLogDirection direction;
  final String raw;
  final String transport;
  final String ecu;
  final String status;

  Map<String, Object?> toJson() => {
        'ts_ms': timestampMs,
        'dir': direction.name.toUpperCase(),
        'raw': raw,
        'transport': transport,
        if (ecu.isNotEmpty) 'ecu': ecu,
        if (status.isNotEmpty) 'status': status,
      };

  String toJsonLine() => jsonEncode(toJson());

  static SessionLogEntry? fromJsonLine(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return null;
    final map = jsonDecode(trimmed);
    if (map is! Map) return null;
    final dirStr = (map['dir'] as String? ?? '').toUpperCase();
    final dir = switch (dirStr) {
      'TX' => SessionLogDirection.tx,
      'RX' => SessionLogDirection.rx,
      _ => SessionLogDirection.event,
    };
    return SessionLogEntry(
      timestampMs: (map['ts_ms'] as num?)?.toInt() ?? 0,
      direction: dir,
      raw: map['raw'] as String? ?? '',
      transport: map['transport'] as String? ?? 'unknown',
      ecu: map['ecu'] as String? ?? '',
      status: map['status'] as String? ?? '',
    );
  }
}

/// Herhangi bir `ObdTransport` kanalını şeffaf biçimde sarıp tüm ham TX/RX
/// trafiğini maskeli (sıfır gizli anahtar sızıntısı) halka tampona ve JSONL
/// formatına kaydeden taşıma sarmalayıcısı.
class SessionRecorder implements ObdTransport {
  SessionRecorder({
    required this.inner,
    required this.transportLabel,
    this.maxEntries = 2000,
  });

  final ObdTransport inner;
  final String transportLabel;
  final int maxEntries;

  final ListQueue<SessionLogEntry> _entries = ListQueue<SessionLogEntry>();
  final StreamController<SessionLogEntry> _entryStreamController =
      StreamController<SessionLogEntry>.broadcast();
  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StringBuffer _rxFrameAccumulator = StringBuffer();

  StreamSubscription<List<int>>? _rxSub;
  bool _paused = false;

  List<SessionLogEntry> get entries => List.unmodifiable(_entries);
  Stream<SessionLogEntry> get entryStream => _entryStreamController.stream;
  bool get isPaused => _paused;

  void setPaused(bool paused) => _paused = paused;
  void clear() => _entries.clear();

  void _append(SessionLogEntry entry) {
    if (_paused) return;
    if (_entries.length >= maxEntries) {
      _entries.removeFirst();
    }
    _entries.addLast(entry);
    if (!_entryStreamController.isClosed) {
      _entryStreamController.add(entry);
    }
  }

  void recordEvent(String tag, String message, {String ecu = ''}) {
    _append(
      SessionLogEntry(
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        direction: SessionLogDirection.event,
        raw: DiagnosticLogger.redactSecrets('$tag: $message'),
        transport: transportLabel,
        ecu: ecu,
      ),
    );
  }

  /// Tüm kaydedilmiş oturumu standart JSONL metni olarak dışa aktarır.
  String exportJsonl() {
    final buf = StringBuffer();
    for (final entry in _entries) {
      buf.writeln(entry.toJsonLine());
    }
    return buf.toString();
  }

  void _ensureRxSubscribed() {
    if (_rxSub != null) return;
    _rxSub = inner.rxBytes.listen(
      (chunk) {
        final decoded = ascii.decode(chunk, allowInvalid: true);
        _rxFrameAccumulator.write(decoded);
        final acc = _rxFrameAccumulator.toString();
        if (acc.contains('>')) {
          final safeRaw = DiagnosticLogger.redactSecrets(acc);
          _append(
            SessionLogEntry(
              timestampMs: DateTime.now().millisecondsSinceEpoch,
              direction: SessionLogDirection.rx,
              raw: safeRaw,
              transport: transportLabel,
            ),
          );
          _rxFrameAccumulator.clear();
        }
        if (!_rxController.isClosed) {
          _rxController.add(chunk);
        }
      },
      onError: (Object err) {
        recordEvent('RX_ERROR', '$err');
        if (!_rxController.isClosed) {
          _rxController.addError(err);
        }
      },
    );
  }

  @override
  Stream<List<int>> get rxBytes {
    _ensureRxSubscribed();
    return _rxController.stream;
  }

  @override
  Stream<TransportConnectionState> get stateStream => inner.stateStream;

  @override
  TransportConnectionState get currentState => inner.currentState;

  @override
  Future<void> connect(ObdDevice device) async {
    _ensureRxSubscribed();
    recordEvent('CONNECT', '${device.name} (${device.address})');
    await inner.connect(device);
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    final rawText = DiagnosticLogger.redactSecrets(
      ascii.decode(bytes, allowInvalid: true).trim(),
    );
    _append(
      SessionLogEntry(
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        direction: SessionLogDirection.tx,
        raw: rawText,
        transport: transportLabel,
      ),
    );
    await inner.writeBytes(bytes);
  }

  @override
  Future<void> disconnect() async {
    recordEvent('DISCONNECT', 'Bağlantı kapatıldı');
    await inner.disconnect();
  }

  @override
  Future<void> dispose() async {
    await _rxSub?.cancel();
    _rxSub = null;
    await inner.dispose();
    await _rxController.close();
    await _entryStreamController.close();
  }
}
