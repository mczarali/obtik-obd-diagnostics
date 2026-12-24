import 'dart:async';
import 'dart:convert';

import '../../core/logging/diagnostic_logger.dart';
import '../../core/logging/turkish_error_formatter.dart';
import '../models/adapter_capability_profile.dart';
import '../models/adapter_quality_report.dart';
import '../models/dtc_code.dart';
import '../models/dtc_scan_report.dart';
import '../models/ecu_identity.dart';
import '../models/freeze_frame_snapshot.dart';
import '../models/mode06_test_result.dart';
import '../models/obd_connection_type.dart';
import '../models/obd_device.dart';
import '../models/obd_protocol.dart';
import '../models/obd_state.dart';
import '../models/pid_definition.dart';
import '../models/pid_reading.dart';
import '../models/readiness_status.dart';
import '../simulator/virtual_elm327_simulator.dart';
import '../transport/doip_obd_transport.dart';
import '../transport/obd_transport.dart';
import '../transport/session_recorder.dart';
import 'diagnostic_security_guard.dart';
import 'dtc_decoder.dart';
import 'elm327_framer.dart';
import 'iso_tp_reassembler.dart';
import 'mode06_decoder.dart';
import 'pid_decoder.dart';
import 'readiness_and_freeze_decoder.dart';

/// ELM327 / STN tabanlı tüm OBD-II haberleşme durum makinesi,
/// sıralı komut kuyruğu, ECU el sıkışma ve canlı telemetri motoru.
class ObdProtocolEngine {
  ObdProtocolEngine({
    required this._logger,
    this.commandTimeout = const Duration(seconds: 4),
    this.enableAutoReconnect = false,
    this.initialBluetoothConnectAttempts = 3,
    this.initialConnectRetryDelay,
    this.reconnectDelays = const <Duration>[
      Duration(milliseconds: 500),
      Duration(milliseconds: 1500),
      Duration(milliseconds: 3000),
    ],
  });

  final DiagnosticLogger _logger;
  final Duration commandTimeout;
  final bool enableAutoReconnect;
  final int initialBluetoothConnectAttempts;
  final Duration? initialConnectRetryDelay;
  final List<Duration> reconnectDelays;
  final Elm327Framer _framer = Elm327Framer();

  final StreamController<ObdStatusSnapshot> _statusController =
      StreamController<ObdStatusSnapshot>.broadcast();

  ObdTransport? _transport;
  SessionRecorder? _sessionRecorder;
  AdapterCapabilityProfile? _adapterCapabilityProfile;
  StreamSubscription<List<int>>? _rxSub;
  StreamSubscription<TransportConnectionState>? _stateSub;

  ObdStatusSnapshot _status = ObdStatusSnapshot.initial;
  EcuIdentity? _ecuIdentity;
  ObdDevice? _activeDevice;
  ObdProtocol _preferredProtocol = ObdProtocol.auto;
  Future<void> _commandQueue = Future<void>.value();
  Completer<ElmFrame>? _pendingCompleter;
  String? _pendingCommand;
  bool _manualDisconnect = false;
  bool _isReconnecting = false;
  bool _isConnectingOrInitializing = false;
  int _connectionEpoch = 0;

  Stream<ObdStatusSnapshot> get statusStream => _statusController.stream;
  ObdStatusSnapshot get currentStatus => _status;
  EcuIdentity? get ecuIdentity => _ecuIdentity;
  ObdDevice? get activeDevice => _activeDevice;
  SessionRecorder? get sessionRecorder => _sessionRecorder;
  AdapterCapabilityProfile? get adapterCapabilityProfile =>
      _adapterCapabilityProfile;
  bool get isConnected => _status.phase == ObdConnectionPhase.connected;

  void setAdapterCapabilityProfile(AdapterCapabilityProfile? profile) {
    _adapterCapabilityProfile = profile;
  }

  void _emitStatus(ObdStatusSnapshot next) {
    _status = next;
    if (!_statusController.isClosed) {
      _statusController.add(next);
    }
  }

  /// Seçili taşıma katmanı üzerinden adaptöre bağlanır ve ECU el sıkışmasını tamamlar.
  ///
  /// KRİTİK GÜVENLİK: İlk bağlantı/el sıkışma sürerken `_handleUnexpectedDrop` ve arka plan
  /// `_attemptAutoReconnect` kesinlikle tetiklenmez; bağlantı başarısız olursa `disconnect()`
  /// çağrılır ve UI hata gösterirken arka planda yetim bağlantı oluşması engellenir.
  Future<EcuIdentity> connectAndInitialize({
    required ObdTransport transport,
    required ObdDevice device,
    ObdProtocol preferredProtocol = ObdProtocol.auto,
  }) async {
    await disconnect();
    final epoch = ++_connectionEpoch;
    _manualDisconnect = false;
    _isConnectingOrInitializing = true;

    final recordedTransport = transport is SessionRecorder
        ? transport
        : SessionRecorder(
            inner: transport,
            transportLabel: device.connectionType.name,
          );
    _sessionRecorder = recordedTransport;
    _transport = recordedTransport;
    _activeDevice = device;
    _preferredProtocol = preferredProtocol;
    _framer.reset();

    _emitStatus(
      ObdStatusSnapshot(
        phase: ObdConnectionPhase.connecting,
        messageTurkish: '${device.name} ile bağlantı kuruluyor...',
        deviceName: device.name,
        isLedGreen: false,
      ),
    );

    _rxSub = recordedTransport.rxBytes.listen(
      _onBytesReceived,
      onError: (Object err) {
        if (_manualDisconnect ||
            _isConnectingOrInitializing ||
            epoch != _connectionEpoch) {
          return;
        }
        _logger.error('OBD-RX', 'Veri akışı hatası: $err');
        _handleUnexpectedDrop('Bağlantı veri akışı kesildi.');
      },
    );

    _stateSub = recordedTransport.stateStream.listen((tState) {
      if (_manualDisconnect ||
          _isConnectingOrInitializing ||
          epoch != _connectionEpoch) {
        return;
      }
      if (tState == TransportConnectionState.disconnected ||
          tState == TransportConnectionState.error) {
        _handleUnexpectedDrop('Adaptör bağlantısı koptu.');
      }
    });

    try {
      await _connectTransportWithHandshakeRetry(
        recordedTransport: recordedTransport,
        device: device,
        epoch: epoch,
      );

      if (_manualDisconnect || epoch != _connectionEpoch) {
        throw StateError('Bağlantı kullanıcı tarafından iptal edildi.');
      }

      _emitStatus(
        ObdStatusSnapshot(
          phase: ObdConnectionPhase.initializing,
          messageTurkish: 'ELM327 başlatılıyor ve araç ECU kimliği okunuyor...',
          deviceName: device.name,
          isLedGreen: false,
        ),
      );

      final identity = await _runInitializationSequence(preferredProtocol);
      if (_manualDisconnect || epoch != _connectionEpoch) {
        throw StateError('Bağlantı kullanıcı tarafından iptal edildi.');
      }

      _ecuIdentity = identity;
      _isConnectingOrInitializing = false;
      _emitStatus(
        ObdStatusSnapshot(
          phase: ObdConnectionPhase.connected,
          messageTurkish: 'Araç ECU bağlantısı kuruldu.',
          deviceName: device.name,
          protocolName: identity.protocol.labelTurkish,
          isLedGreen: true,
        ),
      );
      return identity;
    } catch (e) {
      _isConnectingOrInitializing = false;
      final msg = TurkishErrorFormatter.format(
        e,
        fallbackTurkish: 'ECU başlatma işlemi tamamlanamadı.',
      );
      _logger.error('OBD-INIT', 'Başlatma başarısız: $msg');
      if (epoch == _connectionEpoch) {
        await disconnect();
        _emitStatus(
          ObdStatusSnapshot(
            phase: ObdConnectionPhase.error,
            messageTurkish: 'Bağlantı kurulamadı: $msg',
            deviceName: device.name,
            isLedGreen: false,
          ),
        );
      }
      rethrow;
    }
  }

  /// Bluetooth Classic (SPP) RFCOMM soketlerinin ilk denemede geçici reddi durumunda
  /// el sıkışma içinde senkron yeniden deneme yapar; tüm denemeler başarısızsa hata fırlatır.
  Future<void> _connectTransportWithHandshakeRetry({
    required ObdTransport recordedTransport,
    required ObdDevice device,
    required int epoch,
  }) async {
    final isBtClassicPhysical =
        device.connectionType == ObdConnectionType.bluetoothClassic &&
            _unwrapTransport(recordedTransport) is! VirtualElm327Simulator;
    final maxAttempts =
        isBtClassicPhysical ? initialBluetoothConnectAttempts.clamp(1, 4) : 1;
    final retryDelay = initialConnectRetryDelay ??
        (reconnectDelays.isNotEmpty &&
                reconnectDelays.first < const Duration(milliseconds: 450)
            ? reconnectDelays.first
            : const Duration(milliseconds: 450));

    Object? lastError;
    StackTrace? lastStack;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      if (_manualDisconnect || epoch != _connectionEpoch) {
        throw StateError('Bağlantı kullanıcı tarafından iptal edildi.');
      }
      if (attempt > 1) {
        _emitStatus(
          ObdStatusSnapshot(
            phase: ObdConnectionPhase.connecting,
            messageTurkish:
                '${device.name} ile bağlantı kuruluyor (Deneme $attempt/$maxAttempts)...',
            deviceName: device.name,
            isLedGreen: false,
          ),
        );
        await Future<void>.delayed(retryDelay);
        if (_manualDisconnect || epoch != _connectionEpoch) {
          throw StateError('Bağlantı kullanıcı tarafından iptal edildi.');
        }
      }
      try {
        await recordedTransport.connect(device);
        return;
      } catch (e, st) {
        lastError = e;
        lastStack = st;
        if (attempt >= maxAttempts || !_isTransientBtConnectError(e)) {
          rethrow;
        }
        _logger.warn(
          'OBD-CONNECT',
          'Geçici Bluetooth SPP bağlantı hatası (deneme $attempt/$maxAttempts), tekrar deneniyor: $e',
        );
      }
    }
    if (lastError != null && lastStack != null) {
      Error.throwWithStackTrace(lastError, lastStack);
    }
  }

  bool _isTransientBtConnectError(Object error) {
    final text = error.toString().toUpperCase();
    // İzin, kapalı Bluetooth veya geçersiz adres hatalarında asla tekrar deneme
    if (text.contains('BT_DISABLED') ||
        text.contains('BT_PERMISSION') ||
        text.contains('INVALID_ADDRESS') ||
        text.contains('UNSUPPORTED')) {
      return false;
    }
    return text.contains('SPP_CONNECT_FAILED') ||
        text.contains('SOCKET') ||
        text.contains('TIMEOUT');
  }

  /// Arka planda doğrulanmış yeni ECU protokolüne veya başlık adresine sorunsuz geçiş yapar.
  Future<EcuIdentity> switchProtocolAndReconnect({
    required ObdProtocol targetProtocol,
  }) async {
    final transport = _transport;
    final device = _activeDevice;
    if (transport == null || device == null) {
      throw StateError('Yeniden bağlanılacak aktif cihaz bulunamadı.');
    }
    _emitStatus(
      ObdStatusSnapshot(
        phase: ObdConnectionPhase.reconnecting,
        messageTurkish: 'Doğru ECU protokolüne geçiliyor...',
        deviceName: device.name,
        isLedGreen: false,
      ),
    );
    return connectAndInitialize(
      transport: transport,
      device: device,
      preferredProtocol: targetProtocol,
    );
  }

  Future<EcuIdentity> _runInitializationSequence(
    ObdProtocol preferredProtocol,
  ) async {
    final initWatch = Stopwatch()..start();
    final unsupportedCommands = <String>[];

    final atzFrame = await sendRawCommand(
      'ATZ',
      timeoutOverride: const Duration(seconds: 5),
    );
    var adapterVersion = atzFrame.lines.isNotEmpty
        ? atzFrame.lines.last
        : 'ELM327 Uyumlu Adaptör';

    Future<ElmFrame> probeAt(String cmd) async {
      final res = await sendRawCommand(cmd);
      if (res.status == ElmFrameStatus.unknownCommand) {
        unsupportedCommands.add(cmd);
      }
      return res;
    }

    final atiFrame = await probeAt('ATI');
    if (atiFrame.isSuccess &&
        atiFrame.lines.isNotEmpty &&
        !atiFrame.lines.first.toUpperCase().startsWith('OK')) {
      adapterVersion = atiFrame.lines.first;
    }

    final atAt1Frame = await probeAt('AT@1');
    final deviceDesc = (atAt1Frame.isSuccess && atAt1Frame.lines.isNotEmpty)
        ? atAt1Frame.lines.first
        : 'Standart ELM327 Yorumlayıcı';

    await probeAt('ATE0'); // Yankıyı kapat
    await probeAt('ATL0'); // Satır beslemeyi kapat
    await probeAt('ATS0'); // Boşlukları kapat

    var supportsHeaders = true;
    final ath1Frame = await probeAt('ATH1'); // CAN/ISO başlıklarını aç
    if (ath1Frame.status == ElmFrameStatus.unknownCommand) {
      supportsHeaders = false;
      await sendRawCommand('ATH0');
    }

    await probeAt('ATAL'); // Uzun çerçevelere izin ver
    await probeAt('ATCFC1'); // CAN otomatik akış kontrolü

    final atat1Frame = await probeAt('ATAT1'); // Uyarlamalı zamanlama
    if (atat1Frame.status == ElmFrameStatus.unknownCommand) {
      // Klon adaptörlerde sabit güvenli yanıt zamanlaması uygula
      await sendRawCommand('ATST64');
    }

    await sendRawCommand('ATSP${preferredProtocol.atspCode}');

    // Temel PID destek bitmapi ve ECU keşfi (0100)
    final pid00Frame = await sendRawCommand('0100');
    if (!pid00Frame.isSuccess || pid00Frame.lines.isEmpty) {
      throw StateError(
        'Araç ECU yanıt vermiyor (${pid00Frame.status.labelTurkish}). Kontak açık mı?',
      );
    }

    initWatch.stop();
    final avgLatencyMs = (initWatch.elapsedMilliseconds / 9).round();
    final adapterQuality = _evaluateAdapterQuality(
      adapterVersion: adapterVersion,
      deviceDescription: deviceDesc,
      supportsHeaders: supportsHeaders,
      unsupportedCommands: unsupportedCommands,
      averageLatencyMs: avgLatencyMs,
    );

    final supportedPids = <String>{};
    final ecuSet = <String>{};

    void absorbSupported(int baseOffset, ElmFrame frame) {
      if (!frame.isSuccess) return;
      final payloads = IsoTpReassembler.reassemble(frame.lines);
      for (final p in payloads) {
        ecuSet.add(p.ecuAddress);
        supportedPids.addAll(
          PidDecoder.parseSupportedPidsBitmap(baseOffset, p.bytes),
        );
      }
    }

    absorbSupported(0x00, pid00Frame);
    if (supportedPids.contains('0120')) {
      absorbSupported(0x20, await sendRawCommand('0120'));
    }
    if (supportedPids.contains('0140')) {
      absorbSupported(0x40, await sendRawCommand('0140'));
    }
    if (supportedPids.contains('0160')) {
      absorbSupported(0x60, await sendRawCommand('0160'));
    }

    final dpnFrame = await sendRawCommand('ATDPN');
    final detectedProtocol = dpnFrame.lines.isNotEmpty
        ? ObdProtocol.fromElmDescribeNumber(dpnFrame.lines.first)
        : preferredProtocol;

    double? batteryVoltage;
    final rvFrame = await sendRawCommand('ATRV');
    if (rvFrame.isSuccess && rvFrame.lines.isNotEmpty) {
      final cleanedVolt =
          rvFrame.lines.first.replaceAll(RegExp(r'[^0-9.]'), '');
      batteryVoltage = double.tryParse(cleanedVolt);
    }

    String? vin;
    final vinFrame = await sendRawCommand('0902');
    if (vinFrame.isSuccess && vinFrame.lines.isNotEmpty) {
      for (final p in IsoTpReassembler.reassemble(vinFrame.lines)) {
        vin ??= PidDecoder.decodeVinFromMode09(p.bytes);
      }
    }
    // Mod 09 02 desteklenmezse (NRC 0x11/0x12 veya NO DATA) salt-okunur UDS 22 F1 90 ile VIN dene.
    if (vin == null) {
      try {
        final udsVinFrame = await sendRawCommand('22F190');
        if (udsVinFrame.isSuccess && udsVinFrame.lines.isNotEmpty) {
          for (final p in IsoTpReassembler.reassemble(udsVinFrame.lines)) {
            vin ??= PidDecoder.decodeVinFromUds22F190(p.bytes);
          }
        }
      } catch (_) {}
    }

    String? calId;
    final calFrame = await sendRawCommand('0904');
    if (calFrame.isSuccess && calFrame.lines.isNotEmpty) {
      for (final p in IsoTpReassembler.reassemble(calFrame.lines)) {
        calId ??= PidDecoder.decodeCalibrationIdFromMode09(p.bytes);
      }
    }

    String? cvn;
    final cvnFrame = await sendRawCommand('0906');
    if (cvnFrame.isSuccess && cvnFrame.lines.isNotEmpty) {
      for (final p in IsoTpReassembler.reassemble(cvnFrame.lines)) {
        cvn ??= PidDecoder.decodeCvnFromMode09(p.bytes);
      }
    }

    String? ecuName;
    final ecuNameFrame = await sendRawCommand('090A');
    if (ecuNameFrame.isSuccess && ecuNameFrame.lines.isNotEmpty) {
      for (final p in IsoTpReassembler.reassemble(ecuNameFrame.lines)) {
        ecuName ??= PidDecoder.decodeEcuNameFromMode09(p.bytes);
      }
    }

    return EcuIdentity(
      protocol: detectedProtocol,
      adapterVersion: adapterVersion,
      ecuAddresses: ecuSet.toList(),
      supportedPids: supportedPids,
      vin: vin,
      calibrationId: calId,
      cvn: cvn,
      ecuName: ecuName,
      batteryVoltage: batteryVoltage,
      adapterQuality: adapterQuality,
    );
  }

  AdapterQualityReport _evaluateAdapterQuality({
    required String adapterVersion,
    required String deviceDescription,
    required bool supportsHeaders,
    required List<String> unsupportedCommands,
    required int averageLatencyMs,
  }) {
    final verUpper = adapterVersion.toUpperCase();
    final isV21 = verUpper.contains('V2.1') || verUpper.contains('2.1');
    var riskScore = 0;
    final recommendations = <String>[];

    if (!supportsHeaders) {
      riskScore += 35;
      recommendations.add(
        'Adaptör ATH1 başlık komutunu desteklemiyor; çoklu ECU ayrıştırması sınırlı modda çalışıyor.',
      );
    }
    if (unsupportedCommands.isNotEmpty) {
      riskScore += (unsupportedCommands.length * 15).clamp(10, 45);
    }
    if (isV21 && unsupportedCommands.isNotEmpty) {
      riskScore += 25;
      recommendations.add(
        'Bu cihaz düşük kaliteli bir ELM327 v2.1 klonu olabilir; kararlı tarama ve DPF/LPG verileri için gerçek v1.5 veya STN çipli adaptör önerilir.',
      );
    }
    if (averageLatencyMs > 180) {
      riskScore += 15;
      recommendations.add(
        'Adaptör yanıt gecikmesi yüksek ($averageLatencyMs ms); canlı grafik hızı düşebilir.',
      );
    }
    riskScore = riskScore.clamp(0, 100);
    final isLikelyClone = (isV21 && unsupportedCommands.isNotEmpty) ||
        !supportsHeaders ||
        riskScore >= 50;

    final summary = isLikelyClone
        ? 'Klon / Eksik Komutlu Adaptör Tespit Edildi (Risk: %$riskScore)'
        : 'Sağlıklı ve Uyumlu ELM327 / STN Adaptör ($adapterVersion)';

    return AdapterQualityReport(
      adapterVersion: adapterVersion,
      deviceDescription: deviceDescription,
      isLikelyClone: isLikelyClone,
      supportsHeaders: supportsHeaders,
      unsupportedCommands: List.unmodifiable(unsupportedCommands),
      averageLatencyMs: averageLatencyMs,
      riskScore: riskScore,
      summaryTurkish: summary,
      recommendationsTurkish: List.unmodifiable(recommendations),
    );
  }

  /// Tek bir AT veya OBD-II/UDS/KWP komutunu güvenlik kapısından geçirerek
  /// sıralı kuyruk üzerinden gönderir.
  Future<ElmFrame> sendRawCommand(
    String command, {
    Duration? timeoutOverride,
    int maxRetriesOnBufferFull = 1,
    ClearAuthorizationToken? clearAuthorization,
  }) {
    DiagnosticSecurityGuard.assertAllowedCommand(
      command,
      clearAuthorization: clearAuthorization,
    );
    final nextTask = _commandQueue.then(
      (_) => _executeQueuedCommand(
        command,
        timeout: timeoutOverride ?? commandTimeout,
        retriesLeft: maxRetriesOnBufferFull,
        clearAuthorization: clearAuthorization,
      ),
    );
    _commandQueue = nextTask.then((_) {}, onError: (_) {});
    return nextTask;
  }

  ObdTransport? _unwrapTransport(ObdTransport? t) {
    var cur = t;
    while (cur is SessionRecorder) {
      cur = cur.inner;
    }
    return cur;
  }

  Future<ElmFrame> _executeQueuedCommand(
    String command, {
    required Duration timeout,
    required int retriesLeft,
    ClearAuthorizationToken? clearAuthorization,
  }) async {
    final transport = _transport;
    if (transport == null ||
        transport.currentState != TransportConnectionState.connected) {
      throw StateError('OBD adaptörü bağlı değil.');
    }

    final trimmed = command.trim().toUpperCase();
    final completer = Completer<ElmFrame>();
    _pendingCompleter = completer;
    _pendingCommand = trimmed;
    _framer.reset();

    if (clearAuthorization != null) {
      final rawTransport = _unwrapTransport(transport);
      if (rawTransport is DoipObdTransport) {
        rawTransport.authorizeNextClear(clearAuthorization);
      }
    }

    _logger.protocol('OBD-TX', trimmed);
    await transport.writeBytes(ascii.encode('$trimmed\r'));

    final frame = await completer.future.timeout(
      timeout,
      onTimeout: () {
        if (identical(_pendingCompleter, completer)) {
          _pendingCompleter = null;
          _pendingCommand = null;
        }
        throw TimeoutException(
          '$trimmed komutu için ${timeout.inSeconds} sn içinde yanıt alınamadı.',
        );
      },
    );

    _logger.protocol(
      'OBD-RX',
      '${frame.status.name}: ${frame.lines.join(" | ")}',
    );

    if (frame.status == ElmFrameStatus.bufferFull && retriesLeft > 0) {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      return _executeQueuedCommand(
        command,
        timeout: timeout,
        retriesLeft: retriesLeft - 1,
        clearAuthorization: clearAuthorization,
      );
    }

    return frame;
  }

  /// Fiziksel/UDS modül taraması sonrası fonksiyonel OBD-II (Mod 01) başlık,
  /// alıcı filtresi ve akış kontrolü durumunu güvenli biçimde geri yükler (salt-okunur RAM komutları).
  Future<void> restoreFunctionalObdDefaults({
    String detailAtstHex = '64',
  }) async {
    if (!isConnected) return;
    final is29BitBus = _ecuIdentity?.protocol.isCan29Bit ?? false;
    final commands = <String>[
      'ATFC SM 0',
      'ATCRA',
      'ATAR',
      'ATCM 000',
      'ATCF 000',
      if (is29BitBus) ...const <String>['ATCP 18', 'ATSH DB33F1'] else 'ATSH 7DF',
      'ATCFC1',
      'ATCAF1',
      'ATST $detailAtstHex',
    ];
    for (final cmd in commands) {
      try {
        await sendRawCommand(cmd);
      } catch (_) {
        // Bireysel AT desteği olmayan klonlarda bir sonraki temizleme komutuna geç.
      }
    }
  }

  /// Belirli bir PID tanımını araçtan sorgular ve çözümlenmiş değer döner.
  /// Çift ECU yanıtlarında (örn. 7E9 TCM + 7E8 Motor ECM) birincil Motor ECM (`7E8` / `18DAF110`)
  /// öncelikli seçilir; `7F 01 12` negatif yanıtları otomatik atlanır.
  Future<PidReading?> queryPid(PidDefinition definition) async {
    final frame = await sendRawCommand(definition.commandHex);
    if (!frame.isSuccess || frame.lines.isEmpty) return null;
    final payloads = IsoTpReassembler.reassemble(frame.lines);
    PidReading? fallbackReading;
    for (final p in payloads) {
      final decoded = PidDecoder.decodePidPayload(p, definition);
      if (decoded == null) continue;
      final addr = decoded.ecuAddress.toUpperCase();
      if (addr == '7E8' || addr == '18DAF110' || addr == '10' || addr == '11') {
        return decoded;
      }
      fallbackReading ??= decoded;
    }
    return fallbackReading;
  }

  /// Aktif (Mod 03), Bekleyen (Mod 07) ve Kalıcı (Mod 0A) arıza kodlarını tarar.
  Future<List<DtcCode>> scanAllDtcs() async {
    final protocol = _ecuIdentity?.protocol ?? ObdProtocol.auto;
    final results = <DtcCode>[];
    final seen = <String>{};

    Future<void> collect(String cmd, DtcStatus status) async {
      final frame = await sendRawCommand(cmd);
      if (!frame.isSuccess || frame.lines.isEmpty) return;
      final payloads = IsoTpReassembler.reassemble(frame.lines);
      for (final p in payloads) {
        final dtcs = DtcDecoder.decodePayload(
          p,
          status: status,
          protocol: protocol,
        );
        for (final d in dtcs) {
          final key = '${d.ecuAddress}:${d.status.name}:${d.code}';
          if (seen.add(key)) results.add(d);
        }
      }
    }

    await collect('03', DtcStatus.active);
    await collect('07', DtcStatus.pending);
    await collect('0A', DtcStatus.permanent);
    return results;
  }

  /// Mod 01 PID 01 üzerinden Arıza Lambası (MIL) ve hazırlık monitörlerini okur.
  Future<ImReadinessReport?> readImReadiness() async {
    final frame = await sendRawCommand('0101');
    if (!frame.isSuccess || frame.lines.isEmpty) return null;
    final payloads = IsoTpReassembler.reassemble(frame.lines);
    for (final p in payloads) {
      final decoded = ReadinessAndFreezeDecoder.decodeReadiness0101(p);
      if (decoded != null) return decoded;
    }
    return null;
  }

  /// Mod 02 üzerinden son aktif arızanın oluştuğu ana ait Dondurulmuş Kare verisini okur.
  Future<FreezeFrameSnapshot?> readFreezeFrame({int frameNumber = 0}) async {
    final frameSuffix = frameNumber.toRadixString(16).padLeft(2, '0').toUpperCase();
    final dtcFrame = await sendRawCommand('0202$frameSuffix');
    String? triggerDtc;
    if (dtcFrame.isSuccess && dtcFrame.lines.isNotEmpty) {
      for (final p in IsoTpReassembler.reassemble(dtcFrame.lines)) {
        triggerDtc ??= ReadinessAndFreezeDecoder.decodeFreezeFrameTriggerDtc(p);
      }
    }
    if (triggerDtc == null) return null;

    // Mod 02'ye özgü desteklenen PID bit maskelerini (0200, 0220, 0240) kontrol et;
    // boşsa Mod 01 destek setine düş.
    final mode02Supported = <String>{};
    Future<void> absorbFreezeBitmap(int baseOffset, String pidHex) async {
      final frame = await sendRawCommand('02$pidHex$frameSuffix');
      if (!frame.isSuccess || frame.lines.isEmpty) return;
      for (final p in IsoTpReassembler.reassemble(frame.lines)) {
        mode02Supported.addAll(
          PidDecoder.parseMode02SupportedPidsBitmap(
            p.bytes,
            baseOffset: baseOffset,
          ),
        );
      }
    }

    await absorbFreezeBitmap(0x00, '00');
    if (mode02Supported.contains('0120')) {
      await absorbFreezeBitmap(0x20, '20');
    }
    if (mode02Supported.contains('0140')) {
      await absorbFreezeBitmap(0x40, '40');
    }
    final supported = mode02Supported.isNotEmpty
        ? mode02Supported
        : (_ecuIdentity?.supportedPids ?? const <String>{});
    Future<double?> queryFreezePid(String pid01Hex) async {
      if (supported.isNotEmpty && !supported.contains(pid01Hex)) {
        return null;
      }
      final def = PidDecoder.standardPids[pid01Hex];
      if (def == null) return null;
      final res = await sendRawCommand('02${def.pidHex}$frameSuffix');
      if (!res.isSuccess || res.lines.isEmpty) return null;
      for (final p in IsoTpReassembler.reassemble(res.lines)) {
        final v = ReadinessAndFreezeDecoder.decodeFreezeFrameMetric(p, def);
        if (v != null) return v;
      }
      return null;
    }

    final rpm = await queryFreezePid('010C');
    final speedKmh = await queryFreezePid('010D');
    final coolantTempC = await queryFreezePid('0105');
    final engineLoadPct = await queryFreezePid('0104');
    final mapKpa = await queryFreezePid('010B');
    final stftPct = await queryFreezePid('0106');
    final ltftPct = await queryFreezePid('0107');
    final railPressureBar = await queryFreezePid('0123');

    return FreezeFrameSnapshot(
      triggerDtcCode: triggerDtc,
      rpm: rpm,
      speedKmh: speedKmh,
      coolantTempC: coolantTempC,
      engineLoadPct: engineLoadPct,
      mapKpa: mapKpa,
      stftPct: stftPct,
      ltftPct: ltftPct,
      railPressureBar: railPressureBar,
    );
  }

  /// Mod 03, 07, 0A kodlarını, MIL/Hazırlık monitörlerini (0101) ve varsa Dondurulmuş Kareyi (Mod 02) okur.
  Future<DtcScanReport> performFullDiagnosticScan() async {
    final all = await scanAllDtcs();
    final active = all.where((d) => d.status == DtcStatus.active).toList(growable: false);
    final pending = all.where((d) => d.status == DtcStatus.pending).toList(growable: false);
    final permanent = all.where((d) => d.status == DtcStatus.permanent).toList(growable: false);

    final readiness = await readImReadiness();
    final shouldCheckFreeze = active.isNotEmpty || (readiness?.milOn ?? false);
    final freezeFrame = shouldCheckFreeze ? await readFreezeFrame() : null;

    final ecus = <String>{
      ...(_ecuIdentity?.ecuAddresses ?? const []),
      ...all.map((d) => d.ecuAddress),
    }.toList(growable: false);

    return DtcScanReport(
      scannedAt: DateTime.now(),
      activeDtcs: active,
      pendingDtcs: pending,
      permanentDtcs: permanent,
      ecuAddresses: ecus,
      readiness: readiness,
      freezeFrame: freezeFrame,
    );
  }

  /// Mod 06 bileşen öz-izleme (misfire, O2, katalizör, EVAP, EGR) test sonuçlarını okur.
  Future<List<Mode06TestResult>> readMode06Tests({
    List<String> monitorIds = const ['01', '21', '31', '3A', 'A2', 'A3', 'A4', 'A5'],
  }) async {
    final results = <Mode06TestResult>[];
    for (final mid in monitorIds) {
      final frame = await sendRawCommand('06$mid');
      if (!frame.isSuccess || frame.lines.isEmpty) continue;
      for (final p in IsoTpReassembler.reassemble(frame.lines)) {
        results.addAll(Mode06Decoder.decodePayload(p));
      }
    }
    return results;
  }

  /// Mod 04 göndererek arıza kodlarını ve arıza lambasını temizler.
  /// Fiziksel/DoIP bağlantılarda doğrulanmış [ClearAuthorizationToken] zorunludur.
  Future<bool> clearDtcs({ClearAuthorizationToken? clearAuthorization}) async {
    final rawTransport = _unwrapTransport(_transport);
    final ClearAuthorizationToken? token = clearAuthorization ??
        (rawTransport is VirtualElm327Simulator
            ? ClearAuthorizationToken.issue(
                parkedIgnitionOnConfirmed: true,
                measuredRpm: 0,
              )
            : null);
    final frame = await sendRawCommand('04', clearAuthorization: token);
    if (!frame.isSuccess) return false;
    final payloads = IsoTpReassembler.reassemble(frame.lines);
    return payloads.any((p) => p.bytes.isNotEmpty && p.bytes[0] == 0x44);
  }

  void _onBytesReceived(List<int> bytes) {
    final frames = _framer.feed(bytes, lastSentCommand: _pendingCommand);
    if (frames.isEmpty) return;
    final completer = _pendingCompleter;
    if (completer != null && !completer.isCompleted) {
      _pendingCompleter = null;
      _pendingCommand = null;
      completer.complete(frames.last);
    }
  }

  void _handleUnexpectedDrop(String reasonTurkish) {
    final completer = _pendingCompleter;
    if (completer != null && !completer.isCompleted) {
      _pendingCompleter = null;
      _pendingCommand = null;
      completer.completeError(StateError(reasonTurkish));
    }

    if (!_manualDisconnect &&
        enableAutoReconnect &&
        _transport != null &&
        _activeDevice != null &&
        !_isReconnecting) {
      unawaited(_attemptAutoReconnect(reasonTurkish));
      return;
    }

    _emitStatus(
      ObdStatusSnapshot(
        phase: ObdConnectionPhase.disconnected,
        messageTurkish: reasonTurkish,
        deviceName: _activeDevice?.name,
        isLedGreen: false,
      ),
    );
  }

  Future<void> _attemptAutoReconnect(String initialReasonTurkish) async {
    final transport = _transport;
    final device = _activeDevice;
    final preferred = _preferredProtocol;
    final epoch = _connectionEpoch;
    if (transport == null || device == null) return;

    _isReconnecting = true;
    try {
      for (var i = 0; i < reconnectDelays.length; i++) {
        if (_manualDisconnect || epoch != _connectionEpoch) return;
        _emitStatus(
          ObdStatusSnapshot(
            phase: ObdConnectionPhase.reconnecting,
            messageTurkish:
                '$initialReasonTurkish Yeniden bağlanılıyor (${i + 1}/${reconnectDelays.length})...',
            deviceName: device.name,
            isLedGreen: false,
          ),
        );
        await Future<void>.delayed(reconnectDelays[i]);
        if (_manualDisconnect || epoch != _connectionEpoch) return;

        _isConnectingOrInitializing = true;
        try {
          await _rxSub?.cancel().timeout(
                const Duration(milliseconds: 200),
                onTimeout: () {},
              );
          await _stateSub?.cancel().timeout(
                const Duration(milliseconds: 200),
                onTimeout: () {},
              );
          if (_manualDisconnect || epoch != _connectionEpoch) return;
          _framer.reset();

          _rxSub = transport.rxBytes.listen(
            _onBytesReceived,
            onError: (Object err) {
              _logger.error('OBD-RX', 'Veri akışı hatası: $err');
            },
          );
          _stateSub = transport.stateStream.listen((tState) {
            if (_manualDisconnect ||
                _isConnectingOrInitializing ||
                epoch != _connectionEpoch) {
              return;
            }
            if (tState == TransportConnectionState.disconnected ||
                tState == TransportConnectionState.error) {
              _handleUnexpectedDrop('Adaptör bağlantısı koptu.');
            }
          });

          await transport.connect(device);
          if (_manualDisconnect || epoch != _connectionEpoch) return;
          final identity = await _runInitializationSequence(preferred);
          if (_manualDisconnect || epoch != _connectionEpoch) return;
          _ecuIdentity = identity;
          _isConnectingOrInitializing = false;
          _emitStatus(
            ObdStatusSnapshot(
              phase: ObdConnectionPhase.connected,
              messageTurkish: 'Araç ECU bağlantısı yeniden kuruldu.',
              deviceName: device.name,
              protocolName: identity.protocol.labelTurkish,
              isLedGreen: true,
            ),
          );
          return;
        } catch (e) {
          _isConnectingOrInitializing = false;
          _logger.error('OBD-RECONNECT', 'Deneme ${i + 1} başarısız: $e');
        }
      }

      if (!_manualDisconnect && epoch == _connectionEpoch) {
        _ecuIdentity = null;
        _emitStatus(
          ObdStatusSnapshot(
            phase: ObdConnectionPhase.disconnected,
            messageTurkish:
                '$initialReasonTurkish Otomatik yeniden bağlantı başarısız.',
            deviceName: device.name,
            isLedGreen: false,
          ),
        );
      }
    } finally {
      _isConnectingOrInitializing = false;
      _isReconnecting = false;
    }
  }

  Future<void> disconnect() async {
    _connectionEpoch++;
    _manualDisconnect = true;
    _isConnectingOrInitializing = false;
    final completer = _pendingCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(StateError('Bağlantı kullanıcı tarafından kapatıldı.'));
    }
    _pendingCompleter = null;
    _pendingCommand = null;

    final rxCancel = _rxSub?.cancel();
    _rxSub = null;
    if (rxCancel != null) {
      // Platform kanal iptali asılı kalırsa yeniden bağlantıyı kilitlememek için sınırlı bekle.
      await rxCancel.timeout(
        const Duration(milliseconds: 300),
        onTimeout: () {},
      );
    }
    final stateCancel = _stateSub?.cancel();
    _stateSub = null;
    if (stateCancel != null) {
      await stateCancel.timeout(
        const Duration(milliseconds: 300),
        onTimeout: () {},
      );
    }
    await _transport?.disconnect();
    _transport = null;
    _ecuIdentity = null;

    _emitStatus(ObdStatusSnapshot.initial);
  }

  Future<void> dispose() async {
    await disconnect();
    await _statusController.close();
  }
}
