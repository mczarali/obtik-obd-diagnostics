import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../live_sensors/models/live_sensor_models.dart';
import '../models/driving_assistant_models.dart';

/// Sürüş Esnasında Test (Driving Test) yaşam döngüsü, 1 saniyelik güvenli zamanlayıcı,
/// canlı sensör örnekleme, 0–60 / 0–100 km/saat ivmelenme ve mesafe/maliyet hesaplayıcısı.
///
/// - Bağlantı koptuğunda, ekrandan çıkıldığında veya `dispose()` çağrıldığında tüm
///   `Timer` kaynakları sızıntı bırakmadan temizlenir.
/// - `NO DATA` veya `7F 01 12` nedeniyle eksik gelen PID değerleri güvenli biçimde atlanır.
class DrivingTestController extends ChangeNotifier {
  DrivingTestController({
    this.tickInterval = const Duration(seconds: 1),
  });

  final Duration tickInterval;

  Timer? _clockTimer;
  DrivingTestPhase _phase = DrivingTestPhase.idle;
  DateTime? _startedAt;
  DateTime? _endedAt;
  DateTime? _lastSampleAt;
  DateTime? _launchStartAt;
  double? _lastSpeedKmh;

  Duration _elapsed = Duration.zero;
  int _sampleCount = 0;
  double _distanceKm = 0.0;
  double _speedSumKmh = 0.0;
  int _speedSamples = 0;
  double _maxSpeedKmh = 0.0;
  double _maxRpm = 0.0;
  double? _minCoolantC;
  double? _maxCoolantC;
  double _loadSumPct = 0.0;
  int _loadSamples = 0;
  double? _minVoltage;
  double? _maxVoltage;
  double? _zeroTo60Sec;
  double? _zeroTo100Sec;
  double _initialLedgerTl = 0.0;
  double _fuelCostDeltaTl = 0.0;
  int _warningCount = 0;
  int? _ecoScore;

  double? _latestRpm;
  double? _latestSpeedKmh;
  double? _latestCoolantC;
  double? _latestLoadPct;
  double? _latestVoltage;
  double? _latestMafGs;
  double? _latestStftPct;
  double? _latestLtftPct;
  String? _statusNoteTurkish;
  bool _disposed = false;

  DrivingTestPhase get phase => _phase;
  bool get isRunning => _phase == DrivingTestPhase.running;
  bool get isPaused => _phase == DrivingTestPhase.paused;
  bool get isActive => isRunning || isPaused;
  bool get hasActiveTimer => _clockTimer?.isActive ?? false;
  DateTime? get startedAt => _startedAt;

  DrivingTestMetrics get metrics => DrivingTestMetrics(
        phase: _phase,
        elapsed: _elapsed,
        sampleCount: _sampleCount,
        distanceKm: _distanceKm,
        averageSpeedKmh:
            _speedSamples > 0 ? (_speedSumKmh / _speedSamples) : 0.0,
        maxSpeedKmh: _maxSpeedKmh,
        maxRpm: _maxRpm,
        minCoolantTempC: _minCoolantC,
        maxCoolantTempC: _maxCoolantC,
        averageLoadPct: _loadSamples > 0 ? (_loadSumPct / _loadSamples) : 0.0,
        minBatteryVoltage: _minVoltage,
        maxBatteryVoltage: _maxVoltage,
        zeroTo60Seconds: _zeroTo60Sec,
        zeroTo100Seconds: _zeroTo100Sec,
        fuelCostDeltaTl: _fuelCostDeltaTl,
        warningCount: _warningCount,
        ecoScore: _ecoScore,
        latestRpm: _latestRpm,
        latestSpeedKmh: _latestSpeedKmh,
        latestCoolantTempC: _latestCoolantC,
        latestLoadPct: _latestLoadPct,
        latestBatteryVoltage: _latestVoltage,
        latestMafGs: _latestMafGs,
        latestStftPct: _latestStftPct,
        latestLtftPct: _latestLtftPct,
        lastSampleAt: _lastSampleAt,
        statusNoteTurkish: _statusNoteTurkish,
      );

  /// Yeni bir sürüş testi oturumu başlatır.
  void start({
    double initialLedgerTl = 0.0,
    DateTime? nowOverride,
  }) {
    if (_disposed) return;
    _cancelTimer();
    _resetInternalCounters();
    _startedAt = nowOverride ?? DateTime.now();
    _initialLedgerTl = initialLedgerTl;
    _phase = DrivingTestPhase.running;
    _statusNoteTurkish = 'Sürüş testi aktif — canlı sensörler örnekleniyor.';
    _startClockTimer();
    notifyListeners();
  }

  /// Çalışan sürüş testini veri kaybı olmadan duraklatır.
  void pause({bool notify = true, String? reasonTurkish}) {
    if (_disposed || _phase != DrivingTestPhase.running) return;
    _cancelTimer();
    _phase = DrivingTestPhase.paused;
    _launchStartAt = null;
    _statusNoteTurkish = reasonTurkish ?? 'Sürüş testi duraklatıldı.';
    if (notify) notifyListeners();
  }

  /// Duraklatılmış sürüş testini kaldığı yerden sürdürür.
  void resume() {
    if (_disposed || _phase != DrivingTestPhase.paused) return;
    _phase = DrivingTestPhase.running;
    _lastSampleAt = null;
    _statusNoteTurkish = 'Sürüş testi devam ediyor.';
    _startClockTimer();
    notifyListeners();
  }

  /// Bağlantı ani koptuğunda zamanlayıcıyı sızıntısız durdurur ve kullanıcıyı bilgilendirir.
  void handleConnectionDropped(String reasonTurkish) {
    if (_disposed || !isActive) return;
    _cancelTimer();
    _phase = DrivingTestPhase.paused;
    _launchStartAt = null;
    _statusNoteTurkish =
        'OBD bağlantısı kesildi ($reasonTurkish). Toplanan veriler korundu; yeniden bağlanıp devam edebilir veya testi bitirebilirsiniz.';
    notifyListeners();
  }

  /// Sürüş testini tamamlar ve kalıcı `drive_sessions` kaydı üretir.
  DriveSessionRecord finish({
    required String vehicleId,
    int? ecoScore,
    double? currentLedgerTl,
    String? aiReportJson,
    DateTime? nowOverride,
  }) {
    _cancelTimer();
    final now = nowOverride ?? DateTime.now();
    _endedAt = now;
    if (ecoScore != null) {
      _ecoScore = ecoScore;
    }
    if (currentLedgerTl != null && currentLedgerTl >= _initialLedgerTl) {
      _fuelCostDeltaTl = currentLedgerTl - _initialLedgerTl;
    }
    _phase = DrivingTestPhase.completed;
    _launchStartAt = null;
    _statusNoteTurkish =
        'Sürüş testi tamamlandı (${metrics.formattedElapsed}, ${_distanceKm.toStringAsFixed(2)} km).';
    final record = DriveSessionRecord(
      id: 'drive_${now.microsecondsSinceEpoch}',
      vehicleId: vehicleId,
      startedAt: _startedAt ?? now,
      endedAt: _endedAt,
      durationSec: _elapsed.inSeconds,
      distanceKm: double.parse(_distanceKm.toStringAsFixed(3)),
      fuelCostTl: double.parse(_fuelCostDeltaTl.toStringAsFixed(2)),
      ecoScore: _ecoScore,
      compressedSummaryJson: metrics.toCompressedSummaryJson(),
      aiReportJson: aiReportJson,
    );
    if (!_disposed) {
      notifyListeners();
    }
    return record;
  }

  /// Tüm sayaç ve metrikleri başlangıç durumuna sıfırlar.
  void reset() {
    if (_disposed) return;
    _cancelTimer();
    _resetInternalCounters();
    _phase = DrivingTestPhase.idle;
    _statusNoteTurkish = null;
    notifyListeners();
  }

  /// Canlı telemetri turunu sürüş testi metriklerine güvenli şekilde işler.
  void recordTelemetrySnapshot(
    LiveTelemetrySnapshot snapshot, {
    double? currentLedgerTl,
    double? fallbackBatteryVoltage,
    int? ecoScore,
  }) {
    if (_disposed || _phase != DrivingTestPhase.running) return;

    double? rpm;
    double? speed;
    double? coolant;
    double? load;
    double? voltage;
    double? maf;
    double? stft;
    double? ltft;

    for (final item in snapshot.items) {
      final v = item.value;
      if (v == null || v.isNaN || v.isInfinite) continue;
      switch (item.definition.commandHex) {
        case '010C':
          rpm = v;
        case '010D':
          speed = v;
        case '0105':
          coolant = v;
        case '0104':
          load = v;
        case '0142':
          voltage = v;
        case '0110':
          maf = v;
        case '0106':
          stft = v;
        case '0107':
          ltft = v;
      }
    }
    voltage ??= fallbackBatteryVoltage;

    final now = snapshot.timestamp;
    final hasAnyValidSensor = rpm != null ||
        speed != null ||
        coolant != null ||
        load != null ||
        voltage != null ||
        maf != null;

    if (!hasAnyValidSensor) {
      _statusNoteTurkish =
          'Son turda sensör verisi alınamadı (NO DATA / desteklenmeyen PID); geçerli veriler bekleniyor.';
      notifyListeners();
      return;
    }

    _sampleCount++;
    if (rpm != null) {
      _latestRpm = rpm;
      if (rpm > _maxRpm) _maxRpm = rpm;
    }
    if (speed != null) {
      _latestSpeedKmh = speed;
      _speedSumKmh += speed;
      _speedSamples++;
      if (speed > _maxSpeedKmh) _maxSpeedKmh = speed;

      if (_lastSampleAt != null && _lastSpeedKmh != null) {
        final dtSec =
            now.difference(_lastSampleAt!).inMilliseconds.clamp(0, 10000) /
                1000.0;
        if (dtSec > 0) {
          final avgSegSpeed = (_lastSpeedKmh! + speed) / 2.0;
          _distanceKm += (avgSegSpeed * dtSec) / 3600.0;
        }
      }

      // 0–60 ve 0–100 km/saat hızlanma kronometresi (durgundan kalkışta)
      if (speed < 3.0) {
        _launchStartAt = now;
      } else if (_launchStartAt != null) {
        final runSec =
            now.difference(_launchStartAt!).inMilliseconds / 1000.0;
        if (runSec > 0.4 && runSec < 60.0) {
          if (speed >= 60.0 &&
              (_zeroTo60Sec == null || runSec < _zeroTo60Sec!)) {
            _zeroTo60Sec = runSec;
          }
          if (speed >= 100.0 &&
              (_zeroTo100Sec == null || runSec < _zeroTo100Sec!)) {
            _zeroTo100Sec = runSec;
            _launchStartAt = null;
          }
        }
      }
      _lastSpeedKmh = speed;
    }
    if (coolant != null) {
      _latestCoolantC = coolant;
      _minCoolantC = _minCoolantC == null
          ? coolant
          : (coolant < _minCoolantC! ? coolant : _minCoolantC);
      _maxCoolantC = _maxCoolantC == null
          ? coolant
          : (coolant > _maxCoolantC! ? coolant : _maxCoolantC);
    }
    if (load != null) {
      _latestLoadPct = load;
      _loadSumPct += load;
      _loadSamples++;
    }
    if (voltage != null) {
      _latestVoltage = voltage;
      _minVoltage = _minVoltage == null
          ? voltage
          : (voltage < _minVoltage! ? voltage : _minVoltage);
      _maxVoltage = _maxVoltage == null
          ? voltage
          : (voltage > _maxVoltage! ? voltage : _maxVoltage);
    }
    if (maf != null) _latestMafGs = maf;
    if (stft != null) _latestStftPct = stft;
    if (ltft != null) _latestLtftPct = ltft;

    if (snapshot.warningCount > _warningCount) {
      _warningCount = snapshot.warningCount;
    }
    if (ecoScore != null) {
      _ecoScore = ecoScore;
    }
    if (currentLedgerTl != null && currentLedgerTl >= _initialLedgerTl) {
      _fuelCostDeltaTl = currentLedgerTl - _initialLedgerTl;
    }

    _lastSampleAt = now;
    _statusNoteTurkish =
        'Canlı sürüş verileri kaydediliyor ($_sampleCount örnek).';
    notifyListeners();
  }

  void _startClockTimer() {
    _cancelTimer();
    _clockTimer = Timer.periodic(tickInterval, (_) {
      if (_disposed || _phase != DrivingTestPhase.running) {
        _cancelTimer();
        return;
      }
      _elapsed += tickInterval;
      notifyListeners();
    });
  }

  void _cancelTimer() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  void _resetInternalCounters() {
    _startedAt = null;
    _endedAt = null;
    _lastSampleAt = null;
    _launchStartAt = null;
    _lastSpeedKmh = null;
    _elapsed = Duration.zero;
    _sampleCount = 0;
    _distanceKm = 0.0;
    _speedSumKmh = 0.0;
    _speedSamples = 0;
    _maxSpeedKmh = 0.0;
    _maxRpm = 0.0;
    _minCoolantC = null;
    _maxCoolantC = null;
    _loadSumPct = 0.0;
    _loadSamples = 0;
    _minVoltage = null;
    _maxVoltage = null;
    _zeroTo60Sec = null;
    _zeroTo100Sec = null;
    _fuelCostDeltaTl = 0.0;
    _warningCount = 0;
    _ecoScore = null;
    _latestRpm = null;
    _latestSpeedKmh = null;
    _latestCoolantC = null;
    _latestLoadPct = null;
    _latestVoltage = null;
    _latestMafGs = null;
    _latestStftPct = null;
    _latestLtftPct = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimer();
    super.dispose();
  }
}
