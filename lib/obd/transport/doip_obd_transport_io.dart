import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/obd_connection_type.dart';
import '../models/obd_device.dart';
import '../protocol/diagnostic_security_guard.dart';
import 'doip_codec.dart';
import 'obd_transport.dart';

/// Saf Dart ISO 13400 DoIP (Diagnostics over IP) taşıma katmanı.
///
/// - UDP `13400` araç geçidi keşfi (`0x0001` / `0x0004`).
/// - TCP `13400` yönlendirme aktivasyonu (`0x0005` / `0x0006`), canlılık
///   kontrolü (`0x0007` / `0x0008`), teşhis mesajları (`0x8001` / `0x8002` /
///   `0x8003`), `NRC 0x78` (`P2*`) beklemesi ve `0x3E` TesterPresent canlı tutma.
/// - Tüm UDS istekleri istisnasız [DiagnosticSecurityGuard] salt-okunur
///   güvenlik kapısından geçer.
/// - Mevcut Obtik `ObdProtocolEngine` + `ServiceDiagnosticsEngine` +
///   `SessionRecorder` hattına doğrudan bağlanabilmek için [ObdTransport]
///   arayüzünü uygular.
class DoipObdTransport implements ObdTransport {
  DoipObdTransport({
    this.testerLogicalAddress = DoipProtocol.defaultTesterAddress,
    this.connectTimeout = const Duration(seconds: 6),
    this.responseTimeout = const Duration(seconds: 3),
    this.p2StarTimeout = const Duration(seconds: 5),
    this.keepAliveInterval = const Duration(seconds: 4),
    this.enableAutoTesterPresent = false,
  });

  final int testerLogicalAddress;
  final Duration connectTimeout;
  final Duration responseTimeout;
  final Duration p2StarTimeout;
  final Duration keepAliveInterval;
  final bool enableAutoTesterPresent;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();
  final DoipStreamDecoder _decoder = DoipStreamDecoder();

  Socket? _socket;
  StreamSubscription<Uint8List>? _socketSub;
  Timer? _keepAliveTimer;
  TransportConnectionState _state = TransportConnectionState.disconnected;

  bool _isRoutingActivated = false;
  int _gatewayLogicalAddress = DoipProtocol.defaultGatewayAddress;
  int _activeTargetLogicalAddress = DoipProtocol.defaultGatewayAddress;
  String _activeBridgeRxHeader = '7E8';
  String _asciiCommandBuffer = '';
  Future<void> _writeChain = Future<void>.value();

  Completer<DoipRoutingActivationResponse>? _pendingRouting;
  Completer<Uint8List>? _pendingUdsResponse;
  Timer? _pendingUdsTimer;
  int? _pendingUdsSid;
  Future<void> _udsQueue = Future<void>.value();
  ClearAuthorizationToken? _pendingClearToken;

  /// `ObdProtocolEngine` üzerinden doğrulanmış tek kullanımlık silme yetkisini
  /// bir sonraki `writeBytes` (`0x04`/`0x14`) satırı için köprüye aktarır.
  /// Doğrudan yetkisiz `writeBytes('14FFFFFF\r')` çağrıları `DiagnosticSecurityException` ile engellenir.
  void authorizeNextClear(ClearAuthorizationToken token) {
    _pendingClearToken = token;
  }

  bool get isRoutingActivated => _isRoutingActivated;
  int get gatewayLogicalAddress => _gatewayLogicalAddress;

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  /// UDP `13400` üzerinden yerel ağdaki DoIP araç geçitlerini keşfeder (`0x0001` -> `0x0004`).
  static Future<List<DoipVehicleAnnouncement>> discoverVehicles({
    InternetAddress? targetAddress,
    int port = DoipProtocol.defaultPort,
    Duration timeout = const Duration(milliseconds: 1200),
  }) async {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    final results = <String, DoipVehicleAnnouncement>{};
    final done = Completer<void>();

    try {
      socket.broadcastEnabled = true;
      final sub = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final dg = socket.receive();
        if (dg == null || dg.data.length < DoipProtocol.headerLength) return;
        final List<DoipFrame> frames;
        try {
          frames = DoipStreamDecoder().addBytes(dg.data);
        } catch (_) {
          return;
        }
        for (final frame in frames) {
          if (frame.payloadType == DoipPayloadType.vehicleAnnouncementResponse) {
            try {
              final ann = DoipCodec.decodeVehicleAnnouncement(
                frame.payload,
                sourceIp: dg.address.address,
                port: port,
              );
              results['${ann.sourceIp}:${ann.logicalAddressHex}'] = ann;
            } catch (_) {
              // Hatalı/kısa UDP paketi yoksayılır.
            }
          }
        }
      });

      final req = DoipCodec.encodeVehicleIdentificationRequest();
      final dest = targetAddress ?? InternetAddress('255.255.255.255');
      socket.send(req, dest, port);

      Timer(timeout, () {
        if (!done.isCompleted) done.complete();
      });
      await done.future;
      await sub.cancel();
      return results.values.toList(growable: false);
    } finally {
      socket.close();
    }
  }

  @override
  Future<void> connect(ObdDevice device) async {
    if (device.connectionType != ObdConnectionType.doipEthernet) {
      throw ArgumentError(
        'DoipObdTransport yalnızca DoIP Ethernet cihazları için kullanılabilir.',
      );
    }
    await disconnect();
    _setState(TransportConnectionState.connecting);
    _decoder.clear();
    _asciiCommandBuffer = '';

    try {
      final sock = await Socket.connect(
        device.address,
        device.port,
        timeout: connectTimeout,
      );
      sock.setOption(SocketOption.tcpNoDelay, true);
      _socket = sock;

      _socketSub = sock.listen(
        _onSocketBytes,
        onError: (_) {
          _failPendingRequests(StateError('DoIP TCP akış hatası oluştu.'));
          _setState(TransportConnectionState.error);
        },
        onDone: () {
          _failPendingRequests(StateError('DoIP TCP bağlantısı kapandı.'));
          _isRoutingActivated = false;
          _setState(TransportConnectionState.disconnected);
        },
        cancelOnError: false,
      );

      // ISO 13400-2: TCP bağlantısı kurulur kurulmaz Routing Activation (0x0005 -> 0x0006)
      final routingCompleter = Completer<DoipRoutingActivationResponse>();
      _pendingRouting = routingCompleter;
      sock.add(
        DoipCodec.encodeRoutingActivationRequest(
          sourceAddress: testerLogicalAddress,
        ),
      );

      final routingResp = await routingCompleter.future.timeout(
        connectTimeout,
        onTimeout: () => throw TimeoutException(
          'DoIP yönlendirme aktivasyonu (0x0005/0x0006) zaman aşımına uğradı.',
        ),
      );
      _pendingRouting = null;

      if (!routingResp.isActivated) {
        throw StateError(
          'DoIP yönlendirme aktivasyonu reddedildi (kod=0x${routingResp.responseCode.toRadixString(16).toUpperCase()}).',
        );
      }

      _gatewayLogicalAddress =
          device.doipLogicalAddress ?? routingResp.entityLogicalAddress;
      _activeTargetLogicalAddress = _gatewayLogicalAddress;
      _isRoutingActivated = true;
      _setState(TransportConnectionState.connected);

      if (enableAutoTesterPresent) {
        _keepAliveTimer = Timer.periodic(keepAliveInterval, (_) {
          if (_isRoutingActivated && _pendingUdsResponse == null) {
            unawaited(
              sendTesterPresent(suppressPositiveResponse: true).catchError((_) => Uint8List(0)),
            );
          }
        });
      }
    } catch (_) {
      await disconnect();
      _setState(TransportConnectionState.error);
      rethrow;
    }
  }

  /// Doğrudan ham UDS baytlarını DoIP `0x8001` zarfıyla sıralı kuyruk üzerinden gönderir.
  /// Tüm istekler önce [DiagnosticSecurityGuard] salt-okunur kapısından geçer.
  Future<Uint8List> sendUdsPayload(
    List<int> udsBytes, {
    int? targetAddress,
    ClearAuthorizationToken? clearAuthorization,
  }) {
    DiagnosticSecurityGuard.assertAllowedServiceBytes(
      udsBytes,
      rawLabel: _bytesToHex(udsBytes),
      clearAuthorization: clearAuthorization,
    );

    final nextTask = _udsQueue.then(
      (_) => _sendUdsPayloadLocked(
        udsBytes,
        targetAddress: targetAddress,
      ),
    );
    _udsQueue = nextTask.then((_) {}, onError: (_) {});
    return nextTask;
  }

  Future<Uint8List> _sendUdsPayloadLocked(
    List<int> udsBytes, {
    int? targetAddress,
  }) async {
    final sock = _socket;
    if (sock == null || !_isRoutingActivated) {
      throw StateError('DoIP yönlendirme aktivasyonu aktif değil.');
    }

    final target = targetAddress ?? _activeTargetLogicalAddress;
    final frame = DoipCodec.encodeDiagnosticMessage(
      sourceAddress: testerLogicalAddress,
      targetAddress: target,
      udsPayload: udsBytes,
    );

    final isSuppressPosRspTesterPresent =
        udsBytes.length >= 2 && udsBytes[0] == 0x3E && (udsBytes[1] & 0x80) != 0;

    if (isSuppressPosRspTesterPresent) {
      sock.add(frame);
      return Uint8List(0);
    }

    final completer = Completer<Uint8List>();
    _pendingUdsResponse = completer;
    _pendingUdsSid = udsBytes.isNotEmpty ? udsBytes.first : null;
    _armUdsTimeout(responseTimeout);

    try {
      sock.add(frame);
      return await completer.future;
    } finally {
      _pendingUdsTimer?.cancel();
      _pendingUdsTimer = null;
      if (identical(_pendingUdsResponse, completer)) {
        _pendingUdsResponse = null;
        _pendingUdsSid = null;
      }
    }
  }

  /// `0x3E` TesterPresent canlı tutma mesajı gönderir.
  Future<Uint8List> sendTesterPresent({
    bool suppressPositiveResponse = true,
    int? targetAddress,
  }) {
    return sendUdsPayload(
      <int>[0x3E, suppressPositiveResponse ? 0x80 : 0x00],
      targetAddress: targetAddress,
    );
  }

  /// [ObdTransport] uyumluluk köprüsü: `ObdProtocolEngine` ve `ServiceDiagnosticsEngine`'den
  /// gelen AT/Hex satırlarını güvenlik kapısından geçirip DoIP `0x8001` akışına çevirir.
  @override
  Future<void> writeBytes(List<int> bytes) {
    final decoded = ascii.decode(bytes, allowInvalid: true);
    _asciiCommandBuffer += decoded;
    final completer = Completer<void>();

    _writeChain = _writeChain.then((_) async {
      try {
        while (_asciiCommandBuffer.contains('\r') ||
            _asciiCommandBuffer.contains('\n')) {
          final cr = _asciiCommandBuffer.indexOf('\r');
          final lf = _asciiCommandBuffer.indexOf('\n');
          final splitIdx = (cr >= 0 && lf >= 0)
              ? (cr < lf ? cr : lf)
              : (cr >= 0 ? cr : lf);
          final line = _asciiCommandBuffer.substring(0, splitIdx).trim();
          _asciiCommandBuffer = _asciiCommandBuffer.substring(splitIdx + 1);
          if (line.isNotEmpty) {
            await _handleBridgedLine(line);
          }
        }
        completer.complete();
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<void> _handleBridgedLine(String rawLine) async {
    final upper = rawLine.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');

    if (upper.startsWith('AT') || upper.startsWith('ST')) {
      DiagnosticSecurityGuard.assertAllowedCommand(rawLine);
      final resp = _emulateReadOnlyGatewayAtCommand(upper);
      _emitAscii('$resp\r\r>');
      return;
    }

    // Hex UDS/OBD komutu -> DoIP 0x8001 üzerinden araç geçidine ilet
    final parsed = _hexToBytes(upper);
    if (parsed.isEmpty) {
      _emitAscii('?\r\r>');
      return;
    }

    try {
      // Tek kullanımlık doğrulanmış silme yetkisini tüket; asla yerel yetki uydurma!
      final clearAuth = _pendingClearToken;
      _pendingClearToken = null;
      final udsResp = await sendUdsPayload(
        parsed,
        clearAuthorization: clearAuth,
      );
      if (udsResp.isEmpty) {
        _emitAscii('NO DATA\r\r>');
        return;
      }
      _emitAscii('${_formatAsCanIsoTpLines(_activeBridgeRxHeader, udsResp)}\r\r>');
    } on TimeoutException {
      _emitAscii('NO DATA\r\r>');
    }
  }

  String _emulateReadOnlyGatewayAtCommand(String upper) {
    if (upper == 'ATZ') return 'DoIP ISO 13400 Gateway v2.0';
    if (upper == 'ATI') return 'DoIP ISO 13400 Ethernet Gateway';
    if (upper == 'ATDP') return 'ISO 13400 DoIP Ethernet';
    if (upper == 'ATDPN') return 'A6';
    if (upper == 'ATRV') return '13.8V';
    if (upper.startsWith('ATSH')) {
      final hdr = upper.substring(4);
      if (hdr.length == 4) {
        final addr = int.tryParse(hdr, radix: 16);
        if (addr != null) _activeTargetLogicalAddress = addr;
      } else {
        _activeTargetLogicalAddress = _gatewayLogicalAddress;
      }
      return 'OK';
    }
    if (upper.startsWith('ATCRA')) {
      final rx = upper.substring(5);
      _activeBridgeRxHeader = rx.isEmpty ? '7E8' : rx;
      return 'OK';
    }
    return 'OK';
  }

  void _onSocketBytes(Uint8List data) {
    final List<DoipFrame> frames;
    try {
      frames = _decoder.addBytes(data);
    } catch (e) {
      _failPendingRequests(StateError('Geçersiz DoIP akış çerçevesi: $e'));
      _setState(TransportConnectionState.error);
      return;
    }
    for (final frame in frames) {
      switch (frame.payloadType) {
        case DoipPayloadType.genericNegativeAck:
          final nack = frame.payload.isNotEmpty ? frame.payload.first : 0x00;
          _failPendingRequests(
            StateError(
              'DoIP genel negatif yanıt (0x0000, NACK=0x${nack.toRadixString(16).toUpperCase().padLeft(2, '0')}).',
            ),
          );

        case DoipPayloadType.routingActivationResponse:
          if (_pendingRouting != null && !_pendingRouting!.isCompleted) {
            try {
              _pendingRouting!.complete(
                DoipCodec.decodeRoutingActivationResponse(frame.payload),
              );
            } catch (e) {
              _pendingRouting!.completeError(e);
            }
          }

        case DoipPayloadType.aliveCheckRequest:
          // ISO 13400-2 zorunlu canlılık yanıtı (0x0007 -> 0x0008)
          _socket?.add(
            DoipCodec.encodeAliveCheckResponse(
              sourceAddress: testerLogicalAddress,
            ),
          );

        case DoipPayloadType.diagnosticMessagePositiveAck:
          // Araç geçidi UDS mesajını hedef ECU'ya iletti; 0x8001 yanıtı beklenir.
          break;

        case DoipPayloadType.diagnosticMessageNegativeAck:
          final nackCode = frame.payload.length >= 5 ? frame.payload[4] : 0x00;
          if (_pendingUdsResponse != null && !_pendingUdsResponse!.isCompleted) {
            _pendingUdsResponse!.completeError(
              StateError(DoipCodec.describeDiagnosticNackTurkish(nackCode)),
            );
          }

        case DoipPayloadType.diagnosticMessage:
          try {
            final msg = DoipCodec.decodeDiagnosticMessage(frame.payload);
            if (msg.targetAddress != testerLogicalAddress) {
              continue;
            }
            final uds = msg.udsPayload;
            // NRC 0x78 (ResponsePending) -> hata olarak kesme, P2* (5 sn) bekle!
            if (uds.length >= 3 &&
                uds[0] == 0x7F &&
                uds[2] == 0x78 &&
                (_pendingUdsSid == null || uds[1] == _pendingUdsSid)) {
              _armUdsTimeout(p2StarTimeout);
              continue;
            }
            if (_pendingUdsResponse != null && !_pendingUdsResponse!.isCompleted) {
              _pendingUdsResponse!.complete(uds);
            }
          } catch (e) {
            if (_pendingUdsResponse != null && !_pendingUdsResponse!.isCompleted) {
              _pendingUdsResponse!.completeError(e);
            }
          }
      }
    }
  }

  void _armUdsTimeout(Duration duration) {
    _pendingUdsTimer?.cancel();
    _pendingUdsTimer = Timer(duration, () {
      if (_pendingUdsResponse != null && !_pendingUdsResponse!.isCompleted) {
        _pendingUdsResponse!.completeError(
          TimeoutException('DoIP UDS yanıtı zaman aşımına uğradı.'),
        );
      }
    });
  }

  void _failPendingRequests(Object error) {
    _pendingClearToken = null;
    _pendingUdsTimer?.cancel();
    _pendingUdsTimer = null;
    if (_pendingRouting != null && !_pendingRouting!.isCompleted) {
      _pendingRouting!.completeError(error);
    }
    _pendingRouting = null;
    if (_pendingUdsResponse != null && !_pendingUdsResponse!.isCompleted) {
      _pendingUdsResponse!.completeError(error);
    }
    _pendingUdsResponse = null;
  }

  void _emitAscii(String text) {
    if (!_rxController.isClosed) {
      _rxController.add(ascii.encode(text));
    }
  }

  /// UDS yanıt baytlarını mevcut `IsoTpReassembler` uyumlu 11-bit CAN çerçevelerine sarar.
  static String _formatAsCanIsoTpLines(String rxHeader, List<int> payload) {
    final hdr = rxHeader.padLeft(3, '0').toUpperCase();
    if (payload.length <= 7) {
      final pci = payload.length.toRadixString(16).toUpperCase().padLeft(2, '0');
      return '$hdr$pci${_bytesToHex(payload)}';
    }
    final lines = <String>[];
    int offset;
    if (payload.length <= 4095) {
      final ffHeader = (0x1000 | payload.length)
          .toRadixString(16)
          .toUpperCase()
          .padLeft(4, '0');
      final firstChunk = payload.sublist(0, 6);
      lines.add('$hdr$ffHeader${_bytesToHex(firstChunk)}');
      offset = 6;
    } else {
      final lenHex = payload.length.toRadixString(16).toUpperCase().padLeft(8, '0');
      final firstChunk = payload.sublist(0, 2);
      lines.add('${hdr}1000$lenHex${_bytesToHex(firstChunk)}');
      offset = 2;
    }
    var seq = 1;
    while (offset < payload.length) {
      final end = (offset + 7 > payload.length) ? payload.length : offset + 7;
      final chunk = payload.sublist(offset, end);
      final cfPci = (0x20 | (seq & 0x0F))
          .toRadixString(16)
          .toUpperCase()
          .padLeft(2, '0');
      lines.add('$hdr$cfPci${_bytesToHex(chunk)}');
      offset = end;
      seq = (seq + 1) & 0x0F;
    }
    return lines.join('\r');
  }

  static String _bytesToHex(List<int> bytes) {
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write((b & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0'));
    }
    return sb.toString();
  }

  static final RegExp _strictHexRegex = RegExp(r'^[0-9A-F]+$');

  static List<int> _hexToBytes(String hex) {
    final compact = hex.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (compact.length < 2 ||
        compact.length.isOdd ||
        !_strictHexRegex.hasMatch(compact)) {
      return const [];
    }
    final out = <int>[];
    for (var i = 0; i < compact.length; i += 2) {
      out.add(int.parse(compact.substring(i, i + 2), radix: 16));
    }
    return out;
  }

  void _setState(TransportConnectionState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  @override
  Future<void> disconnect() async {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
    _failPendingRequests(StateError('DoIP bağlantısı kapatıldı.'));
    _isRoutingActivated = false;
    await _socketSub?.cancel();
    _socketSub = null;
    try {
      _socket?.destroy();
    } catch (_) {}
    _socket = null;
    _decoder.clear();
    _setState(TransportConnectionState.disconnected);
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rxController.close();
    await _stateController.close();
  }
}
