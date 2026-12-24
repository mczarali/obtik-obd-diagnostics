import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/core/config/app_environment.dart';
import 'package:obtik/core/config/secure_config_service.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/protocol/adapter_capability_profiler.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/protocol/pid_decoder.dart';
import 'package:obtik/obd/transport/obd_transport.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Gerçek araç Bluetooth Classic ELM327 v2.1 (`OBDII 00:10:CC:4F:36:03`) davranışını
/// birebir taklit eden sanal taşıma katmanı:
/// - `ATH1` + `ATS0` boşluksuz 11-bit çerçeveler
/// - `7E9` (Şanzıman TCM) her fonksiyonel yayında `7E8` (Motor ECM)'den ÖNCE yanıt verir
/// - Bazı PID'lerde `7E8037F0112` veya `7E9037F0112` olumsuz yanıtı döner
/// - Gerçek v2.1 klon/firmware davranışı: parametresiz `ATCRA` -> `?` döner ve RX filtresini
///   temizlemez; filtre ancak `ATAR` veya `ATCM000` (ya da `ATZ`) ile sıfırlanır!
class RealCarDualEcuElmTransport implements ObdTransport {
  RealCarDualEcuElmTransport({
    this.rejectBareAtcra = true,
    this.tcmAlsoRepliesTo010C = true,
    this.tcmOnlyBitmap = false,
  });

  final bool rejectBareAtcra;
  final bool tcmAlsoRepliesTo010C;
  final bool tcmOnlyBitmap;

  final StreamController<List<int>> _rxController =
      StreamController<List<int>>.broadcast();
  final StreamController<TransportConnectionState> _stateController =
      StreamController<TransportConnectionState>.broadcast();

  TransportConnectionState _state = TransportConnectionState.disconnected;
  final List<String> sentCommands = <String>[];
  String _txHeader = '7DF';
  String? _rxFilter;
  String _atst = '64';
  bool _manualFc = false;
  bool _protocolSetAfterReset = true;

  // Canlı sürüş telemetrisi (testte adım adım güncellenebilir)
  double rpm = 850.0;
  double speedKmh = 0.0;
  double coolantTempC = 88.0;
  double engineLoadPct = 24.0;
  double mapKpa = 99.0;
  double mafGs = 9.8;
  double railBar = 310.0;
  double batteryVolt = 13.9;
  bool dropOnNextCommand = false;

  String get currentTxHeader => _txHeader;
  String? get currentRxFilter => _rxFilter;
  String get currentAtst => _atst;
  bool get manualFlowControlActive => _manualFc;
  bool get protocolConfiguredAfterReset => _protocolSetAfterReset;

  ObdConnectionType get connectionType => ObdConnectionType.bluetoothClassic;

  @override
  Stream<List<int>> get rxBytes => _rxController.stream;

  @override
  Stream<TransportConnectionState> get stateStream => _stateController.stream;

  @override
  TransportConnectionState get currentState => _state;

  Future<bool> ensurePermissions() async => true;

  Future<List<ObdDevice>> scanDevices() async => const [];

  @override
  Future<void> connect(ObdDevice device) async {
    _state = TransportConnectionState.connected;
    _stateController.add(_state);
  }

  @override
  Future<void> disconnect() async {
    _state = TransportConnectionState.disconnected;
    _stateController.add(_state);
  }

  void simulateAbruptDrop() {
    _state = TransportConnectionState.disconnected;
    _stateController.add(_state);
  }

  @override
  Future<void> writeBytes(List<int> bytes) async {
    if (_state != TransportConnectionState.connected) {
      throw StateError('Transport bağlı değil.');
    }
    if (dropOnNextCommand) {
      dropOnNextCommand = false;
      simulateAbruptDrop();
      return;
    }

    final raw = ascii.decode(bytes).replaceAll('\r', '').replaceAll('\n', '').trim();
    if (raw.isEmpty) return;
    final cmd = raw.toUpperCase();
    final compact = cmd.replaceAll(' ', '');
    sentCommands.add(cmd);

    // Tüm giden komutların salt-okunur güvenlik yasasına uyduğunu anında denetle!
    DiagnosticSecurityGuard.assertAllowedCommand(cmd);

    final response = _handleCommand(compact);
    scheduleMicrotask(() {
      if (!_rxController.isClosed && _state == TransportConnectionState.connected) {
        _rxController.add(ascii.encode('$response\r\r>'));
      }
    });
  }

  String _handleCommand(String compact) {
    if (compact == 'ATZ') {
      _txHeader = '7DF';
      _rxFilter = null;
      _atst = '32';
      _manualFc = false;
      _protocolSetAfterReset = false;
      return 'ELM327 v2.1';
    }
    if (compact == 'ATI') return 'ELM327 v2.1';
    if (compact == 'AT@1') return 'OBDII to RS232 Interpreter';
    if (compact == 'ATDPN') return 'A6';
    if (compact == 'ATRV') return '${batteryVolt.toStringAsFixed(1)}V';
    if (compact.startsWith('ATSP')) {
      _protocolSetAfterReset = true;
      return 'OK';
    }
    if (compact.startsWith('ATSH')) {
      _txHeader = compact.substring(4);
      return 'OK';
    }
    if (compact == 'ATCRA') {
      if (rejectBareAtcra) {
        // Gerçek birçok v2.1 adaptörde parametresiz ATCRA '?' döner ve filtreyi SİLMEZ!
        return '?';
      }
      _rxFilter = null;
      return 'OK';
    }
    if (compact.startsWith('ATCRA')) {
      _rxFilter = compact.substring(5);
      return 'OK';
    }
    if (compact == 'ATAR' || compact == 'ATCM000') {
      _rxFilter = null;
      return 'OK';
    }
    if (compact.startsWith('ATST')) {
      _atst = compact.substring(4);
      return 'OK';
    }
    if (compact == 'ATFCSM1') {
      _manualFc = true;
      return 'OK';
    }
    if (compact == 'ATFCSM0') {
      _manualFc = false;
      return 'OK';
    }
    if (compact.startsWith('AT')) {
      return 'OK';
    }
    if (compact.startsWith('ST')) {
      return '?';
    }

    // CAN RX filtresi 7E8/7DF dışında bir modülde takılı kaldıysa fonksiyonel OBD-II yanıtları düşer!
    final canReceive7E8 = _rxFilter == null || _rxFilter == '7E8';
    final canReceive7E9 = _rxFilter == null || _rxFilter == '7E9';

    if (compact == '0100') {
      if (!canReceive7E8 && !canReceive7E9) return 'NO DATA';
      if (tcmOnlyBitmap) {
        return '7E906410080000011';
      }
      final lines = <String>[];
      if (canReceive7E9) lines.add('7E906410080000011');
      if (canReceive7E8) lines.add('7E8064100983B4011');
      return 'SEARCHING...\r${lines.join('\r')}';
    }
    if (compact == '0120') {
      if (!canReceive7E8 && !canReceive7E9) return 'NO DATA';
      if (tcmOnlyBitmap) {
        return '7E906412000000000';
      }
      final lines = <String>[];
      if (canReceive7E9) lines.add('7E906412000000000');
      if (canReceive7E8) lines.add('7E8064120A0000000');
      return lines.join('\r');
    }
    if (compact == '0902' || compact == '090A') {
      return canReceive7E8 ? '7E8037F0912' : 'NO DATA';
    }
    if (compact == '0904') {
      return '7E91013490401490401\r7E92139363538333839\r7E92238393900000000\r'
          '7E81013490401393636\r7E82135303834303939\r7E82200000000000000';
    }
    if (compact == '0906') {
      return '7E90549060114DE\r7E8037F0912';
    }

    // Arıza Kodları (OBD-II Mod 03 / 07 / 0A / 0101)
    if (compact == '03') {
      return canReceive7E8 ? '7E80443010135' : 'NO DATA';
    }
    if (compact == '07') {
      return canReceive7E8 ? '7E8024700' : 'NO DATA';
    }
    if (compact == '0A') {
      return canReceive7E8 ? '7E8024A00' : 'NO DATA';
    }
    if (compact == '0101') {
      return canReceive7E8 ? '7E806410181076504' : 'NO DATA';
    }
    if (compact.startsWith('02')) {
      return 'NO DATA';
    }

    // UDS 0x19 fiziksel sorgular (7E0 -> 7E8 ve PSA 752 -> 652)
    if (compact == '1901FF') {
      if (_txHeader == '7E0' && _rxFilter == '7E8') {
        return '7E8065901FF010001';
      }
      if (_txHeader == '752' && _rxFilter == '652') {
        return '652065901FF010000';
      }
      return 'NO DATA';
    }
    if (compact == '1902FF') {
      if (_txHeader == '7E0' && _rxFilter == '7E8') {
        return '7E8075902FF01351309';
      }
      if (_txHeader == '752' && _rxFilter == '652') {
        return '652035902FF';
      }
      return 'NO DATA';
    }
    if (compact.startsWith('1904') || compact.startsWith('1906')) {
      return '${_rxFilter ?? '7E8'}037F1931';
    }

    // Canlı Mod 01 PID sorguları (ATH1 + ATS0 + 7E9 önce / 7E8 sonra!)
    if (!canReceive7E8) return 'NO DATA';
    switch (compact) {
      case '010C':
        final rawRpm = (rpm * 4).round().clamp(0, 65535);
        final a = (rawRpm >> 8).toRadixString(16).padLeft(2, '0').toUpperCase();
        final b = (rawRpm & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();
        if (tcmAlsoRepliesTo010C && canReceive7E9) {
          // TCM 7E9 sıfır/eski devirle ÖNCE yanıt verir; ECM 7E8 gerçek devirle SONRA yanıt verir!
          return '7E904410C0000\r7E804410C$a$b';
        }
        return '7E804410C$a$b';
      case '010D':
        final s = speedKmh.round().clamp(0, 255).toRadixString(16).padLeft(2, '0').toUpperCase();
        return canReceive7E9 ? '7E9037F0112\r7E803410D$s' : '7E803410D$s';
      case '0105':
        final c = (coolantTempC + 40).round().clamp(0, 255).toRadixString(16).padLeft(2, '0').toUpperCase();
        return canReceive7E9 ? '7E9037F0112\r7E8034105$c' : '7E8034105$c';
      case '0104':
        final l = ((engineLoadPct * 255) / 100).round().clamp(0, 255).toRadixString(16).padLeft(2, '0').toUpperCase();
        return '7E8034104$l';
      case '010B':
        final m = mapKpa.round().clamp(0, 255).toRadixString(16).padLeft(2, '0').toUpperCase();
        return '7E803410B$m';
      case '010F':
        return '7E803410F3C'; // 20 °C
      case '0110':
        final mf = (mafGs * 100).round().clamp(0, 65535);
        final a = (mf >> 8).toRadixString(16).padLeft(2, '0').toUpperCase();
        final b = (mf & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();
        return '7E8044110$a$b';
      case '0121':
        return '7E80441210000';
      case '0123':
        final rb = (railBar * 10).round().clamp(0, 65535);
        final a = (rb >> 8).toRadixString(16).padLeft(2, '0').toUpperCase();
        final b = (rb & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();
        return '7E8044123$a$b';
      case '0142':
        final mv = (batteryVolt * 1000).round().clamp(0, 65535);
        final a = (mv >> 8).toRadixString(16).padLeft(2, '0').toUpperCase();
        final b = (mv & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();
        return '7E8044142$a$b';
      default:
        // Desteklenmeyen PID'lerde gerçek araç formatında 7E8037F0112 reddi
        return '7E8037F0112';
    }
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _rxController.close();
    await _stateController.close();
  }
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  const realCarDevice = ObdDevice(
    id: '00:10:CC:4F:36:03',
    name: 'OBDII',
    address: '00:10:CC:4F:36:03',
    connectionType: ObdConnectionType.bluetoothClassic,
  );

  test(
    'Çift ECU (7E9 önce + 7E8 sonra) yanıtlarında queryPid Motor ECM (7E8) değerini tercih eder ve 7F 01 12 reddini atlar',
    () async {
      final transport = RealCarDualEcuElmTransport(
        tcmAlsoRepliesTo010C: true,
      )..rpm = 2150.0
        ..coolantTempC = 91.0
        ..speedKmh = 64.0;
      addTearDown(transport.dispose);

      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      addTearDown(engine.dispose);

      await engine.connectAndInitialize(
        transport: transport,
        device: realCarDevice,
      );

      final rpmReading = await engine.queryPid(PidDecoder.standardPids['010C']!);
      expect(rpmReading, isNotNull);
      expect(
        rpmReading!.ecuAddress,
        '7E8',
        reason: '7E9 (TCM) 0 RPM ile önce gelse bile Motor ECM (7E8) tercih edilmelidir.',
      );
      expect(rpmReading.value, closeTo(2150.0, 1.0));

      // 7E9037F0112 + 7E803410583 -> 7E8 sıcaklığı doğru çözülür
      final coolantReading =
          await engine.queryPid(PidDecoder.standardPids['0105']!);
      expect(coolantReading, isNotNull);
      expect(coolantReading!.ecuAddress, '7E8');
      expect(coolantReading.value, closeTo(91.0, 0.5));

      // 7E9037F0112 + 7E803410D40 -> 7E8 hızı doğru çözülür
      final speedReading =
          await engine.queryPid(PidDecoder.standardPids['010D']!);
      expect(speedReading, isNotNull);
      expect(speedReading!.value, closeTo(64.0, 0.5));
    },
  );

  test(
    'KRİTİK REGRESYON: Arıza Kodları Tara (Tam Modül) -> Canlı Analiz geçişinde parametresiz ATCRA reddedilse bile ATAR/ATCM000 ile filtre temizlenir ve canlı PID akışı çalışır',
    () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      final transport = RealCarDualEcuElmTransport(
        rejectBareAtcra: true,
        tcmAlsoRepliesTo010C: true,
      )..rpm = 1420.0
        ..coolantTempC = 89.0
        ..speedKmh = 45.0;
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      final controller = ObtikController(
        database: db,
        secureConfig: SecureConfigService(
          store: InMemorySecureKeyValueStore(),
          environment: const AppEnvironment(),
        ),
        logger: DiagnosticLogger(),
        obdEngine: engine,
        adapterPostResetDelay: Duration.zero,
        autoStartLivePolling: false,
      );
      addTearDown(() async {
        controller.dispose();
        await transport.dispose();
        await db.close();
      });

      await controller.initialize();
      await controller.addVehicle(
        const VehicleProfile(
          id: 'real-psa-c4',
          make: 'Citroën',
          model: 'C4',
          year: 2012,
          engineCode: 'DV6DTED',
          engineName: '1.6 HDi',
          fuelType: FuelType.motorin,
          hasLpg: false,
          selectedEcu: 'Bosch EDC16C34',
          detectedEcu: 'Bosch EDC16C34',
          ecuOptimized: true,
          isActive: true,
        ),
      );
      await engine.connectAndInitialize(
        transport: transport,
        device: realCarDevice,
      );

      // 1. Önce Tam Modül Arıza Taraması yap (PSA 752->652 vb. ATCRA değiştirir!)
      await controller.scanActiveVehicleDtcs(fullModuleScan: true);

      // 2. Tarama bittikten sonra adaptör filtresi temizlenmiş olmalı (652'de takılı kalmamalı!)
      expect(
        transport.currentRxFilter,
        isNull,
        reason:
            'Parametresiz ATCRA "?" döndüğünde ATAR/ATCM000 gönderilerek CAN RX filtresi sıfırlanmalıdır.',
      );
      expect(transport.currentTxHeader, '7DF');
      expect(transport.manualFlowControlActive, isFalse);

      // 3. Hemen ardından Canlı Analiz PID okuması yap -> değerler eksiksiz dönmeli!
      final snap = await controller.pollLiveSensorsOnce(
        elapsedOverride: const Duration(seconds: 2),
      );
      expect(snap, isNotNull);
      final rpmItem =
          snap!.items.firstWhere((i) => i.definition.commandHex == '010C');
      final speedItem =
          snap.items.firstWhere((i) => i.definition.commandHex == '010D');
      final coolantItem =
          snap.items.firstWhere((i) => i.definition.commandHex == '0105');

      expect(rpmItem.value, closeTo(1420.0, 1.0));
      expect(speedItem.value, closeTo(45.0, 1.0));
      expect(coolantItem.value, closeTo(89.0, 1.0));
    },
  );

  test(
    'AdapterCapabilityProfiler bitişte ATZ sonrasında ATSP0, ATAT1 ve ATAR geri yükler',
    () async {
      final transport = RealCarDualEcuElmTransport(rejectBareAtcra: true);
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      addTearDown(() async {
        await engine.dispose();
        await transport.dispose();
      });

      await engine.connectAndInitialize(
        transport: transport,
        device: realCarDevice,
      );

      final profiler = AdapterCapabilityProfiler(
        postResetDelay: Duration.zero,
      );
      await profiler.runFullCapabilityTest(
        adapterKey: realCarDevice.address,
        sendCommand: (cmd) => engine.sendRawCommand(cmd),
      );

      expect(
        transport.protocolConfiguredAfterReset,
        isTrue,
        reason: 'ATZ sonrası ATSP0 yeniden uygulanmalıdır.',
      );
      final lastAtzIndex = transport.sentCommands.lastIndexOf('ATZ');
      expect(lastAtzIndex, greaterThanOrEqualTo(0));
      final afterReset = transport.sentCommands.sublist(lastAtzIndex + 1);
      expect(afterReset, contains('ATSP0'));
      expect(afterReset, contains('ATAT1'));
      expect(afterReset, contains('ATAR'));
      expect(transport.currentRxFilter, isNull);
    },
  );

  test(
    'Desteklenen PID bit maskesi yalnızca standart dışı TCM PIDleri (0101/011C/0120) içerirse canlı sensör çekirdek PID yedeğine düşer',
    () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      final transport = RealCarDualEcuElmTransport(
        tcmOnlyBitmap: true,
        tcmAlsoRepliesTo010C: false,
      )..rpm = 920.0
        ..coolantTempC = 84.0;
      final engine = ObdProtocolEngine(
        logger: DiagnosticLogger(),
        commandTimeout: const Duration(seconds: 2),
      );
      final controller = ObtikController(
        database: db,
        secureConfig: SecureConfigService(
          store: InMemorySecureKeyValueStore(),
          environment: const AppEnvironment(),
        ),
        logger: DiagnosticLogger(),
        obdEngine: engine,
        adapterPostResetDelay: Duration.zero,
        autoStartLivePolling: false,
      );
      addTearDown(() async {
        controller.dispose();
        await transport.dispose();
        await db.close();
      });

      await controller.initialize();
      await engine.connectAndInitialize(
        transport: transport,
        device: realCarDevice,
      );

      // supportedPids = {0101, 011C, 0120} -> standart PID kataloğuyla kesişimi 0!
      expect(engine.ecuIdentity!.supportedPids, isNotEmpty);

      final snap = await controller.pollLiveSensorsOnce(
        elapsedOverride: const Duration(seconds: 1),
      );
      expect(
        snap,
        isNotNull,
        reason: 'Boş kesişimde çekirdek PID listesine düşülüp canlı veri okunmalıdır.',
      );
      final rpmItem =
          snap!.items.firstWhere((i) => i.definition.commandHex == '010C');
      expect(rpmItem.value, closeTo(920.0, 1.0));
    },
  );
}
