import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:obtik/obd/models/dtc_code.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/models/obd_protocol.dart';
import 'package:obtik/obd/transport/obd_transport.dart';
import 'simulated_vehicle_profile.dart';

/// Sanal ELM327 simülatöründe kullanıcıların sarı uyarı (⚠️) ve tutarlılık
/// algoritmalarını test edebileceği yapay sensör anomali senaryoları.
enum SimAnomalyMode {
  none('Normal Çalışma'),
  overheatCoolant('Hararet (109 °C)'),
  mafDriftFault('MAF Sapması'),
  lowBatteryCharge('Düşük Akü (11.4 V)'),
  lpgLeanTrim('LPG Fakir (+17%)'),
  openCircuitCoolant('Kopuk Su (-40 °C)'),
  lpgBusCollision('LPG Veri Yolu Çakışması');

  const SimAnomalyMode(this.labelTurkish);
  final String labelTurkish;
}

/// Sanal adaptör & çoklu ECU protokol test senaryoları (Senaryo A / B / C / D).
enum SimAdapterScenario {
  standard('Standart Sanal ELM327 v1.5'),
  scenarioAPic18Psa('Senaryo A: Gerçek PIC18F25K80 (103/114, PPS KO) + PSA & SGW'),
  scenarioBCloneV21('Senaryo B: Sahte Klon ELM327 v2.1 (AdapterLimitation)'),
  scenarioCStn2120('Senaryo C: STN2120 / OBDLink (stnGenuine, STPX)'),
  scenarioDPsaKwpCan('Senaryo D: KWP2000-over-CAN PSA Modülü (17/18 Geri Düşüş)');

  const SimAdapterScenario(this.labelTurkish);
  final String labelTurkish;
}

/// Bluetooth Classic (SPP), BLE (GATT) ve Wi-Fi taşıma davranışlarını,
/// ELM327 AT komutlarını, çok çerçeveli ISO-TP CAN ve ISO 9141-2 yanıtlarını
/// gerçekçi şekilde taklit eden dahili sanal ELM327 donanım simülatörü.
class VirtualElm327Simulator implements ObdTransport {
  VirtualElm327Simulator({
    required this.profile,
    this.simulatedChannelType = ObdConnectionType.bluetoothClassic,
    this.connectDelay = const Duration(milliseconds: 10),
    this.chunkDelay = const Duration(milliseconds: 2),
    this.injectBufferFullOnce = false,
    this.autoDisconnectAfterCommands,
    this.simulateFakeCloneV21 = false,
    this.enableLivePhysicsJitter = false,
    this.adapterScenario = SimAdapterScenario.standard,
  })  : _activeDtcs = List<DtcCode>.from(profile.initialActiveDtcs),
        _pendingDtcs = List<DtcCode>.from(profile.initialPendingDtcs),
        _permanentDtcs = List<DtcCode>.from(profile.initialPermanentDtcs),
        _incompleteMonitorsMask = profile.incompleteMonitorsMask,
        _freezeFrameDtc = profile.initialActiveDtcs.isNotEmpty
            ? profile.initialActiveDtcs.first.code
            : null,
        _baseRpm0 = profile.baseRpm,
        _baseSpeed0 = profile.baseSpeedKmh,
        _coolant0 = profile.coolantTempC,
        _intake0 = profile.intakeTempC,
        _throttle0 = profile.throttlePct,
        _maf0 = profile.mafGramsPerSec,
        _map0 = profile.mapKpa,
        _stft0 = profile.stftPct,
        _ltft0 = profile.ltftPct,
        _battery0 = profile.batteryVoltage,
        _oil0 = profile.oilTempC,
        _egt0 = profile.egtC,
        _rail0 = profile.railPressureBar,
        _fuelFlow0 = profile.fuelFlowLph;

  final SimulatedVehicleProfile profile;
  final ObdConnectionType simulatedChannelType;
  final Duration connectDelay;
  final Duration chunkDelay;
  final bool injectBufferFullOnce;
  final int? autoDisconnectAfterCommands;
  final bool simulateFakeCloneV21;
  final bool enableLivePhysicsJitter;
  final SimAdapterScenario adapterScenario;

  bool get _isCloneV21 =>
      simulateFakeCloneV21 ||
      adapterScenario == SimAdapterScenario.scenarioBCloneV21;
  bool get _isStn2120 => adapterScenario == SimAdapterScenario.scenarioCStn2120;
  bool get _isRichMultiModule =>
      adapterScenario == SimAdapterScenario.scenarioAPic18Psa ||
      adapterScenario == SimAdapterScenario.scenarioCStn2120 ||
      adapterScenario == SimAdapterScenario.scenarioDPsaKwpCan;

  double _baseRpm0;
  double _baseSpeed0;
  double _coolant0;
  final double _intake0;
  double _throttle0;
  final double _maf0;
  final double _map0;
  final double _stft0;
  final double _ltft0;
  final double _battery0;
  final double? _oil0;
  final double? _egt0;
  final double? _rail0;
  final double _fuelFlow0;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();
  final Random _random = Random(42);
  final StringBuffer _rxCommandBuffer = StringBuffer();

  final List<DtcCode> _activeDtcs;
  final List<DtcCode> _pendingDtcs;
  final List<DtcCode> _permanentDtcs;
  int _incompleteMonitorsMask;
  String? _freezeFrameDtc;

  TransportConnectionState _state = TransportConnectionState.disconnected;
  bool _echo = true;
  bool _linefeeds = true;
  bool _spaces = true;
  bool _headers = false;
  String _txHeader = '7DF';
  String _fcSh = '';
  int _fcSm = 0;
  bool _psaDpfCleared = false;
  ObdProtocol _selectedProtocol = ObdProtocol.auto;
  int _commandCount = 0;
  int _physicsStep = 0;
  bool _bufferFullInjected = false;
  bool _busInitErrorNext = false;
  SimAnomalyMode _anomalyMode = SimAnomalyMode.none;

  SimAnomalyMode get anomalyMode => _anomalyMode;

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  void setNextBusInitError() => _busInitErrorNext = true;

  /// Sürüş sırasında ani kablo/adaptör/kontak kopmasını simüle eder.
  Future<void> simulateAbruptDisconnect() async {
    _setState(TransportConnectionState.error);
    _setState(TransportConnectionState.disconnected);
  }

  /// Sürüş döngüsünde sensör değerlerini gerçekçi şekilde günceller.
  void stepDrivePhysics({
    double? rpm,
    double? speedKmh,
    double? throttlePct,
    double? coolantTempC,
  }) {
    if (rpm != null) {
      _baseRpm0 = rpm;
      profile.baseRpm = rpm;
    }
    if (speedKmh != null) {
      _baseSpeed0 = speedKmh;
      profile.baseSpeedKmh = speedKmh;
    }
    if (throttlePct != null) {
      _throttle0 = throttlePct;
      profile.throttlePct = throttlePct;
    }
    if (coolantTempC != null) {
      _coolant0 = coolantTempC;
      profile.coolantTempC = coolantTempC;
    }
  }

  /// Anomali test modunu değiştirir ve taban/hata değerlerini hemen uygular.
  void setAnomalyMode(SimAnomalyMode mode) {
    _anomalyMode = mode;
    _applyPhysicsAndAnomaly(withWave: enableLivePhysicsJitter);
  }

  /// Canlı tarama döngüsünde bir fizik adımı ilerletir (enableLivePhysicsJitter açıkken dalga ekler).
  void advanceLivePhysicsTick() {
    _physicsStep++;
    _applyPhysicsAndAnomaly(withWave: enableLivePhysicsJitter);
  }

  void _applyPhysicsAndAnomaly({required bool withWave}) {
    final wave = withWave ? sin(_physicsStep * 0.45) : 0.0;
    final cosWave = withWave ? cos(_physicsStep * 0.30) : 0.0;

    profile.baseRpm = _baseRpm0 <= 0
        ? 0.0
        : (_baseRpm0 + wave * (_baseSpeed0 > 5 ? 65 : 18)).clamp(650, 6500);
    profile.baseSpeedKmh = _baseSpeed0 > 0 ? (_baseSpeed0 + wave * 3.0).clamp(0, 220) : 0.0;
    profile.throttlePct = (_throttle0 + wave * 2.5).clamp(5, 100);
    profile.coolantTempC = (_coolant0 + cosWave * 1.0).clamp(-40, 140);
    profile.intakeTempC = (_intake0 + cosWave * 1.0).clamp(-35, 90);
    profile.mafGramsPerSec = (_maf0 + wave * (_maf0 * 0.03)).clamp(0.2, 400);
    profile.mapKpa = (_map0 + wave * 4.0).clamp(15, 250);
    profile.stftPct = _stft0 + wave * 1.2;
    profile.ltftPct = _ltft0 + cosWave * 0.4;
    profile.batteryVoltage = _battery0 + cosWave * 0.05;
    profile.fuelFlowLph = (_fuelFlow0 + wave * 0.25).clamp(0.3, 45);
    if (_oil0 != null) profile.oilTempC = _oil0 + cosWave * 1.5;
    if (_egt0 != null) profile.egtC = _egt0 + wave * 8.0;
    if (_rail0 != null) profile.railPressureBar = (_rail0 + wave * 18.0).clamp(150, 2000);

    switch (_anomalyMode) {
      case SimAnomalyMode.none:
      case SimAnomalyMode.lpgBusCollision:
        break;
      case SimAnomalyMode.overheatCoolant:
        profile.coolantTempC = 109.0;
        if (profile.oilTempC != null) profile.oilTempC = 126.0;
      case SimAnomalyMode.mafDriftFault:
        profile.mafGramsPerSec = 0.7;
        profile.stftPct = 17.5;
      case SimAnomalyMode.lowBatteryCharge:
        profile.batteryVoltage = 11.4;
      case SimAnomalyMode.lpgLeanTrim:
        profile.stftPct = 16.5;
        profile.ltftPct = 17.2;
      case SimAnomalyMode.openCircuitCoolant:
        profile.coolantTempC = -40.0;
    }
  }

  void _setState(TransportConnectionState next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  @override
  Future<void> connect(ObdDevice device) async {
    _setState(TransportConnectionState.connecting);
    if (connectDelay > Duration.zero) {
      await Future<void>.delayed(connectDelay);
    }
    _commandCount = 0;
    _rxCommandBuffer.clear();
    _setState(TransportConnectionState.connected);
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    if (_state != TransportConnectionState.connected) {
      throw StateError('Sanal ELM327 simülatörü bağlı değil.');
    }

    _rxCommandBuffer.write(ascii.decode(bytes, allowInvalid: true));
    final current = _rxCommandBuffer.toString();
    if (!current.contains('\r') && !current.contains('\n')) return;

    final parts = current.split(RegExp(r'[\r\n]+'));
    _rxCommandBuffer.clear();
    if (!current.endsWith('\r') && !current.endsWith('\n')) {
      _rxCommandBuffer.write(parts.removeLast());
    }

    for (final raw in parts) {
      final cmd = raw.trim();
      if (cmd.isEmpty) continue;
      _commandCount++;

      if (autoDisconnectAfterCommands != null &&
          _commandCount >= autoDisconnectAfterCommands!) {
        await simulateAbruptDisconnect();
        return;
      }

      final response = _buildResponseForCommand(cmd);
      await _emitChunked(response);
    }
  }

  Future<void> _emitChunked(String payload) async {
    final encoded = ascii.encode(payload);
    final maxChunkSize = switch (simulatedChannelType) {
      ObdConnectionType.ble => 20, // BLE ATT MTU 20 bayt sınırı
      ObdConnectionType.bluetoothClassic => 7 + _random.nextInt(7),
      ObdConnectionType.wifi => encoded.length,
      ObdConnectionType.doipEthernet => encoded.length,
    };

    var offset = 0;
    while (offset < encoded.length) {
      if (_state != TransportConnectionState.connected) return;
      final end = min(offset + maxChunkSize, encoded.length);
      final chunk = encoded.sublist(offset, end);
      if (!_rxController.isClosed) {
        _rxController.add(chunk);
      }
      offset = end;
      if (offset < encoded.length && chunkDelay > Duration.zero) {
        await Future<void>.delayed(chunkDelay);
      }
    }
  }

  String _buildResponseForCommand(String rawCommand) {
    final cmd = rawCommand.replaceAll(' ', '').toUpperCase();
    final echoPrefix = _echo ? '$rawCommand\r' : '';

    if (_busInitErrorNext && !cmd.startsWith('AT')) {
      _busInitErrorNext = false;
      return '${echoPrefix}BUS INIT: ...ERROR\r>';
    }

    if (injectBufferFullOnce && !_bufferFullInjected && cmd == '010C') {
      _bufferFullInjected = true;
      return '${echoPrefix}BUFFER FULL\r>';
    }

    if (_anomalyMode == SimAnomalyMode.lpgBusCollision &&
        cmd.startsWith('01') &&
        cmd != '0100' &&
        cmd != '0120' &&
        cmd != '0140' &&
        cmd != '0160' &&
        (_commandCount % 2 == 0)) {
      return '${echoPrefix}CAN ERROR\r>';
    }

    if (cmd == 'ATZ') {
      _echo = true;
      _linefeeds = true;
      _spaces = true;
      _headers = false;
      _txHeader = '7DF';
      _fcSh = '';
      _fcSm = 0;
      final ver = _isCloneV21
          ? 'ELM327 v2.1'
          : (_isStn2120 ? 'ELM327 v1.4b' : 'ELM327 v1.5');
      return '$echoPrefix\r$ver\r>';
    }
    if (cmd == 'ATI') {
      final ver = _isCloneV21
          ? 'ELM327 v2.1'
          : (_isStn2120 ? 'ELM327 v1.4b' : 'ELM327 v1.5');
      return '$echoPrefix$ver\r>';
    }
    if (cmd == 'AT@1') {
      if (_isCloneV21) return '$echoPrefix?\r>';
      return '${echoPrefix}OBDII to RS232 Interpreter\r>';
    }
    if (cmd == 'STI') {
      return _isStn2120 ? '${echoPrefix}STN2120 v5.6.5\r>' : '$echoPrefix?\r>';
    }
    if (cmd == 'STDI') {
      return _isStn2120 ? '${echoPrefix}OBDLink MX+ r2.0\r>' : '$echoPrefix?\r>';
    }
    if (cmd == 'STVR') {
      return _isStn2120 ? '${echoPrefix}STN2120 v5.6.5\r>' : '$echoPrefix?\r>';
    }
    if (cmd.startsWith('STPX')) {
      return _isStn2120 ? '${echoPrefix}OK\r>' : '$echoPrefix?\r>';
    }
    if (cmd.startsWith('ST')) {
      return _isStn2120 ? '${echoPrefix}OK\r>' : '$echoPrefix?\r>';
    }
    if (cmd.startsWith('ATST')) {
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATE0') {
      _echo = false;
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATE1') {
      _echo = true;
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATL0') {
      _linefeeds = false;
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATL1') {
      _linefeeds = true;
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATS0') {
      _spaces = false;
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATS1') {
      _spaces = true;
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATH0') {
      _headers = false;
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATH1') {
      if (_isCloneV21) return '$echoPrefix?\r>';
      _headers = true;
      return '${echoPrefix}OK\r>';
    }
    if (cmd.startsWith('ATSH')) {
      _txHeader = cmd.substring(4);
      return '${echoPrefix}OK\r>';
    }
    if (cmd.startsWith('ATFCSH')) {
      if (_isCloneV21) return '$echoPrefix?\r>';
      _fcSh = cmd.substring(6);
      return '${echoPrefix}OK\r>';
    }
    if (cmd.startsWith('ATFCSM')) {
      if (_isCloneV21) return '$echoPrefix?\r>';
      _fcSm = int.tryParse(cmd.substring(6)) ?? 0;
      return '${echoPrefix}OK\r>';
    }
    if (cmd.startsWith('ATFCSD')) {
      if (_isCloneV21) return '$echoPrefix?\r>';
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATPPS') {
      return _isStn2120
          ? '${echoPrefix}00:FF F 01:FF F\r>'
          : '$echoPrefix?\r>';
    }
    // Senaryo A referans vakası (PIC18F25K80: 103/114 yeşil, önemsiz yardımcı satırlar ?)
    const pic18NonCriticalFails = {
      'ATFE',
      'ATJS',
      'ATJE',
      'ATIFR0',
      'ATAMC',
      'ATAMT20',
      'ATCTM1',
      'ATCTM5',
      'ATFT',
      'AT@2',
    };
    if (adapterScenario == SimAdapterScenario.scenarioAPic18Psa &&
        pic18NonCriticalFails.contains(cmd)) {
      return '$echoPrefix?\r>';
    }
    if (_isCloneV21 &&
        (cmd == 'ATAL' ||
            cmd.startsWith('ATCF') ||
            cmd.startsWith('ATCM') ||
            pic18NonCriticalFails.contains(cmd))) {
      return '$echoPrefix?\r>';
    }
    if (cmd.startsWith('ATSP')) {
      final code = cmd.substring(4);
      _selectedProtocol = ObdProtocol.fromElmDescribeNumber(code);
      return '${echoPrefix}OK\r>';
    }
    if (cmd == 'ATDPN') {
      final activeCode = _selectedProtocol == ObdProtocol.auto
          ? 'A${profile.protocol.atspCode}'
          : _selectedProtocol.atspCode;
      return '$echoPrefix$activeCode\r>';
    }
    if (cmd == 'ATRV') {
      return '$echoPrefix${profile.batteryVoltage.toStringAsFixed(1)}V\r>';
    }
    if (cmd.startsWith('AT')) {
      return '${echoPrefix}OK\r>';
    }

    // Araç OBD-II Mod komutları
    final sep = _linefeeds ? '\r\n' : '\r';
    if (cmd == '0100') {
      final lines = [
        _formatEcuPayload(
          profile.primaryEcuAddress,
          [0x41, 0x00, ..._buildBitmapBytes(0x00)],
        ),
        if (profile.secondaryEcuAddress != null)
          _formatEcuPayload(
            profile.secondaryEcuAddress!,
            [0x41, 0x00, 0x80, 0x00, 0x00, 0x01],
          ),
      ];
      return '$echoPrefix${lines.join(sep)}\r>';
    }
    if (cmd == '0120') {
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x41, 0x20, ..._buildBitmapBytes(0x20)])}\r>';
    }
    if (cmd == '0140') {
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x41, 0x40, ..._buildBitmapBytes(0x40)])}\r>';
    }
    if (cmd == '0160') {
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x41, 0x60, ..._buildBitmapBytes(0x60)])}\r>';
    }

    if (cmd == '0902') {
      final vinBytes = ascii.encode(profile.vin.padRight(17, '0').substring(0, 17));
      final payload = [0x49, 0x02, 0x01, ...vinBytes];
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, payload, forceMultiFrame: true)}\r>';
    }

    if (cmd == '0904') {
      final calBytes = ascii.encode(profile.calibrationId);
      final payload = [0x49, 0x04, 0x01, ...calBytes];
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, payload, forceMultiFrame: payload.length > 7)}\r>';
    }
    if (cmd == '0906') {
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x49, 0x06, 0x01, 0xA4, 0xC8, 0x19, 0x7E])}\r>';
    }
    if (cmd == '090A') {
      final nameBytes = ascii.encode('ECM-EngineControl\u0000\u0000\u0000');
      final payload = [0x49, 0x0A, 0x01, ...nameBytes];
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, payload, forceMultiFrame: true)}\r>';
    }
    if (cmd.startsWith('06') && cmd.length == 4) {
      if (cmd == '0601' || cmd == '0600') {
        return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x46, 0x01, 0x05, 0x0A, 0x00, 0xFA, 0x00, 0x64, 0x02, 0x58])}\r>';
      }
      if (cmd == '0621') {
        return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x46, 0x21, 0x80, 0x30, 0x00, 0x52, 0x00, 0x32, 0x00, 0x64])}\r>';
      }
      if (cmd == '06A2') {
        final misfireCount = _activeDtcs.isNotEmpty ? 4 : 0;
        return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x46, 0xA2, 0x0C, 0x24, 0x00, misfireCount, 0x00, 0x00, 0x00, 0x14])}\r>';
      }
      return '${echoPrefix}NO DATA\r>';
    }

    if (cmd == '03') {
      return '$echoPrefix${_formatDtcResponse(0x43, _activeDtcs)}\r>';
    }
    if (cmd == '07') {
      return '$echoPrefix${_formatDtcResponse(0x47, _pendingDtcs)}\r>';
    }
    if (cmd == '0A') {
      return '$echoPrefix${_formatDtcResponse(0x4A, _permanentDtcs)}\r>';
    }
    if (cmd == '04') {
      _activeDtcs.clear();
      _pendingDtcs.clear();
      _freezeFrameDtc = null;
      // Mod 04 sonrası emisyon hazırlık monitörleri sürüş döngüsü tamamlana dek "Hazır Değil" olur.
      _incompleteMonitorsMask = profile.supportedMonitorsMask;
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x44])}\r>';
    }

    // Çoklu modül PSA / SGW / KWP2000-over-CAN senaryoları (Senaryo A / C / D)
    if (_isRichMultiModule && _isCan()) {
      final multiResp = _handleScenarioMultiModuleCommand(cmd, echoPrefix);
      if (multiResp != null) return multiResp;
    }

    // Salt-okunur UDS 0x19 simülasyonu (dahili simülatör için gerçekçi 3-bayt DTC + FTB + Snapshot + Extended Data)
    if (cmd.startsWith('1901') && _isCan()) {
      final total = _activeDtcs.length + _pendingDtcs.length + _permanentDtcs.length;
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x59, 0x01, 0xFF, 0x01, (total >> 8) & 0xFF, total & 0xFF])}\r>';
    }
    if (cmd.startsWith('1902') && _isCan()) {
      final bytes = <int>[0x59, 0x02, 0xFF];
      for (final d in _activeDtcs) {
        bytes.addAll([..._encodeDtc(d.code), 0x62, 0x89]);
      }
      for (final d in _pendingDtcs) {
        bytes.addAll([..._encodeDtc(d.code), 0x00, 0x04]);
      }
      for (final d in _permanentDtcs) {
        bytes.addAll([..._encodeDtc(d.code), 0x00, 0x28]);
      }
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, bytes)}\r>';
    }
    if (cmd.startsWith('1904') && cmd.length >= 10 && _isCan()) {
      final dtcBytes = [
        int.parse(cmd.substring(4, 6), radix: 16),
        int.parse(cmd.substring(6, 8), radix: 16),
        int.parse(cmd.substring(8, 10), radix: 16),
      ];
      final rawRpm = (profile.freezeFrameRpm * 4).round().clamp(0, 65535);
      final rawCoolant = (profile.freezeFrameCoolantC + 40).round().clamp(0, 255);
      final payload = [
        0x59, 0x04, ...dtcBytes, 0x89,
        0x01, 0x03,
        0xF4, 0x0C, (rawRpm >> 8) & 0xFF, rawRpm & 0xFF,
        0xF4, 0x05, rawCoolant,
        0xD4, 0x01, 0x00, 0xFA, // ODX varsa '25 g', yoksa şeffaf ham hex!
      ];
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, payload)}\r>';
    }
    if (cmd.startsWith('1906') && cmd.length >= 10 && _isCan()) {
      final dtcBytes = [
        int.parse(cmd.substring(4, 6), radix: 16),
        int.parse(cmd.substring(6, 8), radix: 16),
        int.parse(cmd.substring(8, 10), radix: 16),
      ];
      final payload = [0x59, 0x06, ...dtcBytes, 0x89, 0x01, 0x03, 0x10, 0x2A];
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, payload)}\r>';
    }
    if (cmd == '14FFFFFF' && _isCan()) {
      _activeDtcs.clear();
      _pendingDtcs.clear();
      _freezeFrameDtc = null;
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x54])}\r>';
    }

    if (cmd == '0101') {
      final byteA =
          (_activeDtcs.isNotEmpty ? 0x80 : 0x00) | (_activeDtcs.length & 0x7F);
      // Byte B: alt 3 bit sürekli destek (0x07), bit 3 dizel çevrim (0x08),
      // üst nibıl tamamlanmayan sürekli izleme bitleri (silme sonrası yakıt/tekleme bekliyor).
      final byteB = 0x07 | (profile.isDieselCycle ? 0x08 : 0x00);
      final bytes = [
        0x41,
        0x01,
        byteA,
        byteB,
        profile.supportedMonitorsMask & 0xFF,
        _incompleteMonitorsMask & 0xFF,
      ];
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, bytes)}\r>';
    }

    if (cmd.startsWith('02') && cmd.length >= 4) {
      final pidHex = cmd.substring(2, 4);
      if (pidHex == '00' || pidHex == '20' || pidHex == '40') {
        final offset = int.parse(pidHex, radix: 16);
        return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x42, offset, 0x00, ..._buildBitmapBytes(offset)])}\r>';
      }
      if (_freezeFrameDtc == null) {
        if (pidHex == '02') {
          return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x42, 0x02, 0x00, 0x00, 0x00])}\r>';
        }
        return '${echoPrefix}NO DATA\r>';
      }
      if (pidHex == '02') {
        final encoded = _encodeDtc(_freezeFrameDtc!);
        return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, [0x42, 0x02, 0x00, ...encoded])}\r>';
      }
      final mode01Equiv = '01$pidHex';
      if (!profile.supportedPids.contains(mode01Equiv)) {
        return '${echoPrefix}NO DATA\r>';
      }
      final pidBytes = _buildPidBytes(mode01Equiv, useFreezeFrameValues: true);
      if (pidBytes == null || pidBytes.length < 3) {
        return '${echoPrefix}NO DATA\r>';
      }
      final freezePayload = [0x42, pidBytes[1], 0x00, ...pidBytes.sublist(2)];
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, freezePayload)}\r>';
    }

    if (cmd.startsWith('01') && cmd.length == 4) {
      if (!profile.supportedPids.contains(cmd)) {
        return '${echoPrefix}NO DATA\r>';
      }
      final pidBytes = _buildPidBytes(cmd);
      if (pidBytes == null) return '${echoPrefix}NO DATA\r>';
      return '$echoPrefix${_formatEcuPayload(profile.primaryEcuAddress, pidBytes)}\r>';
    }

    return '${echoPrefix}NO DATA\r>';
  }

  String? _handleScenarioMultiModuleCommand(String cmd, String echoPrefix) {
    final isDiag = cmd.startsWith('19') ||
        cmd.startsWith('18') ||
        cmd.startsWith('17') ||
        cmd == '14FFFFFF';
    if (!isDiag) return null;

    // Senaryo D: PSA KWP2000-over-CAN (7E0 & 6A8 -> 19'a NRC 0x11, 18 02 FF 00 -> 3-bayt kayıt)
    if (adapterScenario == SimAdapterScenario.scenarioDPsaKwpCan) {
      if (_txHeader == '7E0' || _txHeader == '7DF' || _txHeader == '6A8') {
        final rx = _txHeader == '6A8' ? '688' : '7E8';
        if (cmd.startsWith('19')) {
          return '$echoPrefix${_formatEcuPayload(rx, [0x7F, 0x19, 0x11])}\r>';
        }
        if (cmd.startsWith('18')) {
          // 2 KWP 3B kayıt (P1400 st=0x60, P0401 st=0xE0) + PSA dolgu (55 55)
          return '$echoPrefix${_formatEcuPayload(rx, [0x58, 0x02, 0x14, 0x00, 0x60, 0x04, 0x01, 0xE0, 0x55, 0x55])}\r>';
        }
        if (cmd.startsWith('17')) {
          return '$echoPrefix${_formatEcuPayload(rx, [0x57, 0x01, 0x14, 0x00, 0x60, 0x55])}\r>';
        }
      }
      if (_txHeader == '7E1') {
        return '$echoPrefix${_formatEcuPayload('7E9', [0x59, 0x02, 0xFF])}\r>';
      }
      return '${echoPrefix}NO DATA\r>';
    }

    // Senaryo A & C: Çoklu PSA modül ağı
    if (_txHeader == '7E0' || _txHeader == '7DF') {
      return null; // Standart Motor ECU handler'ı çalışsın (P1400, P0401, P0299)
    }
    if (_txHeader == '7E1') {
      if (cmd.startsWith('1901')) {
        return '$echoPrefix${_formatEcuPayload('7E9', [0x59, 0x01, 0xFF, 0x01, 0x00, 0x00])}\r>';
      }
      if (cmd.startsWith('1902')) {
        return '$echoPrefix${_formatEcuPayload('7E9', [0x59, 0x02, 0xFF])}\r>';
      }
      return '${echoPrefix}NO DATA\r>';
    }
    if (_txHeader == '752') {
      // PSA BSI (752 -> 652, RX != TX + 8): ATFC SM 1 olmadan çoklu çerçeve tamamlanmaz
      if (cmd == '14FFFFFF') {
        // BSI SGW kilitli -> silme reddedilir (NRC 0x33)
        return '$echoPrefix${_formatEcuPayload('652', [0x7F, 0x14, 0x33])}\r>';
      }
      if (cmd.startsWith('1901')) {
        return '$echoPrefix${_formatEcuPayload('652', [0x59, 0x01, 0xFF, 0x01, 0x00, 0x02])}\r>';
      }
      if (cmd.startsWith('1902')) {
        if (_fcSm != 1 || _fcSh != '752') {
          return '${echoPrefix}652100B5902FF900311\rNO DATA\r>';
        }
        return '$echoPrefix${_formatEcuPayload('652', [0x59, 0x02, 0xFF, 0x90, 0x03, 0x11, 0x2F, 0xDF, 0x00, 0x87, 0x09])}\r>';
      }
      if (cmd.startsWith('1904') && cmd.length >= 10) {
        final d3 = [
          int.parse(cmd.substring(4, 6), radix: 16),
          int.parse(cmd.substring(6, 8), radix: 16),
          int.parse(cmd.substring(8, 10), radix: 16),
        ];
        return '$echoPrefix${_formatEcuPayload('652', [0x59, 0x04, ...d3, 0x2F, 0x01, 0x03, 0xF4, 0x42, 0x31, 0x38, 0xF4, 0x05, 0x82, 0xD5, 0x01, 0xDE, 0xAD])}\r>';
      }
      if (cmd.startsWith('1906') && cmd.length >= 10) {
        final d3 = [
          int.parse(cmd.substring(4, 6), radix: 16),
          int.parse(cmd.substring(6, 8), radix: 16),
          int.parse(cmd.substring(8, 10), radix: 16),
        ];
        return '$echoPrefix${_formatEcuPayload('652', [0x59, 0x06, ...d3, 0x2F, 0x01, 0x05, 0x02, 0x0A])}\r>';
      }
      return '${echoPrefix}NO DATA\r>';
    }
    if (_txHeader == '6AD') {
      // PSA ABS / ESP: SGW / Güvenlik Geçidi Kilitli (NRC 0x33)
      final reqSid = cmd.length >= 2 ? int.tryParse(cmd.substring(0, 2), radix: 16) ?? 0x19 : 0x19;
      return '$echoPrefix${_formatEcuPayload('68D', [0x7F, reqSid, 0x33])}\r>';
    }
    if (_txHeader == '6B2') {
      // PSA DPF / FAP Katkı Pompası (6B2 -> 692, RX != TX + 8)
      if (cmd == '14FFFFFF') {
        _psaDpfCleared = true;
        return '$echoPrefix${_formatEcuPayload('692', [0x54])}\r>';
      }
      if (cmd.startsWith('1901')) {
        return '$echoPrefix${_formatEcuPayload('692', [0x59, 0x01, 0xFF, 0x01, 0x00, _psaDpfCleared ? 0 : 1])}\r>';
      }
      if (cmd.startsWith('1902')) {
        if (_fcSm != 1 || _fcSh != '6B2') {
          return '${echoPrefix}NO DATA\r>';
        }
        if (_psaDpfCleared) {
          return '$echoPrefix${_formatEcuPayload('692', [0x59, 0x02, 0xFF])}\r>';
        }
        // P1434-13 (0x14 0x34 0x13, status 0x89)
        return '$echoPrefix${_formatEcuPayload('692', [0x59, 0x02, 0xFF, 0x14, 0x34, 0x13, 0x89])}\r>';
      }
      if (cmd.startsWith('1904') && cmd.length >= 10) {
        final d3 = [
          int.parse(cmd.substring(4, 6), radix: 16),
          int.parse(cmd.substring(6, 8), radix: 16),
          int.parse(cmd.substring(8, 10), radix: 16),
        ];
        return '$echoPrefix${_formatEcuPayload('692', [0x59, 0x04, ...d3, 0x89, 0x01, 0x01, 0xF4, 0x42, 0x37, 0x14])}\r>';
      }
      if (cmd.startsWith('1906') && cmd.length >= 10) {
        final d3 = [
          int.parse(cmd.substring(4, 6), radix: 16),
          int.parse(cmd.substring(6, 8), radix: 16),
          int.parse(cmd.substring(8, 10), radix: 16),
        ];
        return '$echoPrefix${_formatEcuPayload('692', [0x59, 0x06, ...d3, 0x89, 0x01, 0x07, 0x14, 0x03])}\r>';
      }
      return '${echoPrefix}NO DATA\r>';
    }
    return '${echoPrefix}NO DATA\r>';
  }

  List<int> _buildBitmapBytes(int baseOffset) {
    final result = [0, 0, 0, 0];
    final hasHigherBlockPid = profile.supportedPids.any((p) {
      if (!p.startsWith('01') || p.length != 4) return false;
      final pid = int.tryParse(p.substring(2), radix: 16);
      return pid != null && pid > baseOffset + 32;
    });
    for (var idx = 1; idx <= 32; idx++) {
      final pidNum = baseOffset + idx;
      final cmd = '01${pidNum.toRadixString(16).padLeft(2, '0').toUpperCase()}';
      if (profile.supportedPids.contains(cmd) ||
          (idx == 32 && hasHigherBlockPid)) {
        final byteIdx = (idx - 1) ~/ 8;
        final bit = 7 - ((idx - 1) % 8);
        result[byteIdx] |= (1 << bit);
      }
    }
    return result;
  }

  List<int>? _buildPidBytes(String cmd, {bool useFreezeFrameValues = false}) {
    final rpm = useFreezeFrameValues ? profile.freezeFrameRpm : profile.baseRpm;
    final speedKmh =
        useFreezeFrameValues ? profile.freezeFrameSpeedKmh : profile.baseSpeedKmh;
    final coolantTempC =
        useFreezeFrameValues ? profile.freezeFrameCoolantC : profile.coolantTempC;
    final throttlePct =
        useFreezeFrameValues ? profile.freezeFrameLoadPct : profile.throttlePct;
    final mapKpa = useFreezeFrameValues
        ? (profile.freezeFrameMapKpa ?? profile.mapKpa)
        : profile.mapKpa;
    final stftPct = useFreezeFrameValues
        ? (profile.freezeFrameStftPct ?? profile.stftPct)
        : profile.stftPct;
    final ltftPct = useFreezeFrameValues
        ? (profile.freezeFrameLtftPct ?? profile.ltftPct)
        : profile.ltftPct;
    final railBar = useFreezeFrameValues
        ? (profile.freezeFrameRailBar ?? profile.railPressureBar)
        : profile.railPressureBar;

    switch (cmd) {
      case '0103':
        return [0x41, 0x03, 0x02]; // Kapalı döngü (O2 sensörü aktif)
      case '0104':
        return [0x41, 0x04, ((throttlePct * 255) / 100).round().clamp(0, 255)];
      case '0105':
        return [0x41, 0x05, (coolantTempC + 40).round().clamp(0, 255)];
      case '0106':
        return [0x41, 0x06, ((stftPct * 128 / 100) + 128).round().clamp(0, 255)];
      case '0107':
        return [0x41, 0x07, ((ltftPct * 128 / 100) + 128).round().clamp(0, 255)];
      case '010B':
        return [0x41, 0x0B, mapKpa.round().clamp(0, 255)];
      case '010C':
        final rawRpm = (rpm * 4).round().clamp(0, 65535);
        return [0x41, 0x0C, (rawRpm >> 8) & 0xFF, rawRpm & 0xFF];
      case '010D':
        return [0x41, 0x0D, speedKmh.round().clamp(0, 255)];
      case '010F':
        return [0x41, 0x0F, (profile.intakeTempC + 40).round().clamp(0, 255)];
      case '0110':
        final rawMaf = (profile.mafGramsPerSec * 100).round().clamp(0, 65535);
        return [0x41, 0x10, (rawMaf >> 8) & 0xFF, rawMaf & 0xFF];
      case '0111':
        return [0x41, 0x11, ((throttlePct * 255) / 100).round().clamp(0, 255)];
      case '0114':
        return [0x41, 0x14, 0x5A, 0x80]; // ~0.45V
      case '011F':
        return [0x41, 0x1F, 0x03, 0x84]; // 900 sn (15 dk)
      case '0121':
        final milDist = _activeDtcs.isNotEmpty ? 42 : 0;
        return [0x41, 0x21, (milDist >> 8) & 0xFF, milDist & 0xFF];
      case '0123':
        if (railBar == null) return null;
        final rawRail = (railBar * 10).round().clamp(0, 65535);
        return [0x41, 0x23, (rawRail >> 8) & 0xFF, rawRail & 0xFF];
      case '012C':
        return [0x41, 0x2C, 64];
      case '012F':
        return [0x41, 0x2F, 165];
      case '0131':
        return [0x41, 0x31, 0x04, 0xD2]; // 1234 km
      case '0133':
        return [0x41, 0x33, 101];
      case '013C':
        return [0x41, 0x3C, 0x17, 0x70]; // (6000/10)-40 = 560 °C
      case '0142':
        final mv = (profile.batteryVoltage * 1000).round().clamp(0, 65535);
        return [0x41, 0x42, (mv >> 8) & 0xFF, mv & 0xFF];
      case '0144':
        final lambdaRaw =
            profile.archetype == VehicleSimArchetype.lpgConvertedGasoline
                ? 34078 // ~1.04 (hafif fakir LPG karışımı)
                : 32768; // ~1.00 stokiyometrik
        return [0x41, 0x44, (lambdaRaw >> 8) & 0xFF, lambdaRaw & 0xFF];
      case '0146':
        return [0x41, 0x46, (profile.ambientTempC + 40).round().clamp(0, 255)];
      case '0149':
        return [0x41, 0x49, ((throttlePct * 255) / 100).round().clamp(0, 255)];
      case '014A':
        return [0x41, 0x4A, ((throttlePct * 0.5 * 255) / 100).round().clamp(0, 255)];
      case '015C':
        if (profile.oilTempC == null) return null;
        return [0x41, 0x5C, (profile.oilTempC! + 40).round().clamp(0, 255)];
      case '015E':
        final rawFlow = (profile.fuelFlowLph * 20).round().clamp(0, 65535);
        return [0x41, 0x5E, (rawFlow >> 8) & 0xFF, rawFlow & 0xFF];
      case '0178':
        if (profile.egtC == null) return null;
        final rawEgt = ((profile.egtC! + 40) * 10).round().clamp(0, 65535);
        return [0x41, 0x78, 0x01, (rawEgt >> 8) & 0xFF, rawEgt & 0xFF];
      default:
        return null;
    }
  }

  String _formatDtcResponse(int modeByte, List<DtcCode> dtcs) {
    final isCan = _isCan();
    final bytes = <int>[modeByte];
    if (isCan) {
      bytes.add(dtcs.length);
    }
    for (final dtc in dtcs) {
      bytes.addAll(_encodeDtc(dtc.code));
    }
    if (!isCan) {
      while (bytes.length < 7) {
        bytes.add(0x00);
      }
    }
    return _formatEcuPayload(profile.primaryEcuAddress, bytes);
  }

  List<int> _encodeDtc(String code) {
    final upper = code.toUpperCase();
    final prefixIdx = switch (upper[0]) {
      'P' => 0,
      'C' => 1,
      'B' => 2,
      'U' => 3,
      _ => 0,
    };
    final d1 = int.parse(upper[1], radix: 16);
    final d2 = int.parse(upper[2], radix: 16);
    final d3 = int.parse(upper[3], radix: 16);
    final d4 = int.parse(upper[4], radix: 16);
    return [(prefixIdx << 6) | (d1 << 4) | d2, (d3 << 4) | d4];
  }

  bool _isCan() {
    switch (profile.protocol) {
      case ObdProtocol.iso15765Can11Bit500:
      case ObdProtocol.iso15765Can29Bit500:
      case ObdProtocol.iso15765Can11Bit250:
      case ObdProtocol.iso15765Can29Bit250:
      case ObdProtocol.auto:
        return true;
      case ObdProtocol.iso9141_2:
      case ObdProtocol.iso14230Kwp5Baud:
      case ObdProtocol.iso14230KwpFast:
      case ObdProtocol.saeJ1850Pwm:
      case ObdProtocol.saeJ1850Vpw:
        return false;
    }
  }

  String _formatEcuPayload(
    String ecuAddr,
    List<int> payload, {
    bool forceMultiFrame = false,
  }) {
    final joiner = _spaces ? ' ' : '';
    final sep = _linefeeds ? '\r\n' : '\r';

    if (!_headers) {
      return payload.map(_hex2).join(joiner);
    }

    if (!_isCan()) {
      // ISO 9141 / KWP2000 başlık: 48 6B <ECU> <payload> <checksum>
      final ecuByte = int.tryParse(ecuAddr, radix: 16) ?? 0x10;
      final full = [0x48, 0x6B, ecuByte, ...payload];
      final checksum = full.fold<int>(0, (sum, b) => (sum + b) & 0xFF);
      full.add(checksum);
      return full.map(_hex2).join(joiner);
    }

    // CAN ISO-TP çerçeveleme
    if (payload.length <= 7 && !forceMultiFrame) {
      final line = [payload.length, ...payload].map(_hex2).toList();
      return '$ecuAddr$joiner${line.join(joiner)}';
    }

    final totalLen = payload.length;
    final ffPciHi = 0x10 | ((totalLen >> 8) & 0x0F);
    final ffPciLo = totalLen & 0xFF;
    final firstChunk = payload.sublist(0, min(6, payload.length));
    final lines = <String>[
      '$ecuAddr$joiner${[ffPciHi, ffPciLo, ...firstChunk].map(_hex2).join(joiner)}',
    ];

    var offset = firstChunk.length;
    var seq = 1;
    while (offset < payload.length) {
      final end = min(offset + 7, payload.length);
      final chunk = payload.sublist(offset, end);
      final pci = 0x20 | (seq & 0x0F);
      lines.add('$ecuAddr$joiner${[pci, ...chunk].map(_hex2).join(joiner)}');
      offset = end;
      seq++;
    }

    return lines.join(sep);
  }

  String _hex2(int b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();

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
