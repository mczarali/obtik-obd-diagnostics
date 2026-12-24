import 'dart:async';

import '../../obd/models/pid_reading.dart';
import '../../obd/protocol/obd_protocol_engine.dart';
import '../../obd/protocol/pid_decoder.dart';
import '../fuel/fuel_cost_engine.dart';
import '../fuel/fuel_price_service.dart';
import '../vehicles/models/vehicle_catalog_models.dart';
import '../vehicles/vehicle_profile.dart';
import 'models/live_sensor_models.dart';
import 'services/sensor_coherence_analyzer.dart';
import 'services/vehicle_sensor_range_service.dart';

/// Tekil kendini yeniden zamanlayan döngü ile canlı OBD-II PID okumalarını yönetir,
/// araç/LPG ideal aralık kıyaslaması yapar ve FuelCostEngine'e canlı tüketim dilimi besler.
class LiveSensorsPollingController {
  LiveSensorsPollingController({
    required this.obdEngine,
    this.rangeService = const VehicleSensorRangeService(),
    SensorCoherenceAnalyzer? coherenceAnalyzer,
    this.pollInterval = const Duration(milliseconds: 700),
    this.maxRecentSamples = 30,
  }) : coherenceAnalyzer = coherenceAnalyzer ?? SensorCoherenceAnalyzer();

  static const List<String> _corePidOrder = <String>[
    '010C', // Devir
    '010D', // Hız
    '0105', // Motor Suyu Sıcaklığı
    '0110', // MAF
    '015E', // Yakıt Debisi
    '0104', // Yük
    '010B', // MAP
    '0111', // Gaz Kelebeği
    '0106', // STFT
    '0107', // LTFT
    '0142', // Akü Voltajı
    '0144', // Lambda
  ];

  final ObdProtocolEngine obdEngine;
  final VehicleSensorRangeService rangeService;
  final SensorCoherenceAnalyzer coherenceAnalyzer;
  final Duration pollInterval;
  final int maxRecentSamples;

  final Map<String, PidReading> _latestReadings = <String, PidReading>{};
  final Map<String, double> _minObserved = <String, double>{};
  final Map<String, double> _maxObserved = <String, double>{};
  final Map<String, List<double>> _recentSeries = <String, List<double>>{};
  final Map<String, int> _pidConsecutiveFailures = <String, int>{};
  final Map<String, int> _pidCooldownRemaining = <String, int>{};

  LiveTelemetrySnapshot? _snapshot;
  DateTime? _lastFuelSliceAt;
  Timer? _nextPollTimer;
  int _generation = 0;
  int _pollCount = 0;
  int _secondaryCursor = 0;
  bool _isPolling = false;
  bool _pollInFlight = false;
  bool _disposed = false;

  LiveTelemetrySnapshot? get snapshot => _snapshot;
  bool get isPolling => _isPolling;
  bool get isPollInFlight => _pollInFlight;
  int get pollCount => _pollCount;

  /// Araç değiştiğinde veya temiz oturum başlatıldığında sensör geçmişini sıfırlar.
  void resetHistory({bool clearSnapshot = true}) {
    _latestReadings.clear();
    _minObserved.clear();
    _maxObserved.clear();
    _recentSeries.clear();
    _pidConsecutiveFailures.clear();
    _pidCooldownRemaining.clear();
    _lastFuelSliceAt = null;
    _pollCount = 0;
    _secondaryCursor = 0;
    coherenceAnalyzer.reset();
    if (clearSnapshot) {
      _snapshot = null;
    }
  }

  /// Çevrimdışı önizleme veya başlangıç görünümü için araca/LPG'ye özel referans şeması üretir.
  LiveTelemetrySnapshot buildReferenceSnapshot({
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
  }) {
    final powertrain = rangeService.resolvePowertrain(vehicle, specs);
    final rangeMap = rangeService.buildRangeMap(vehicle, specs);

    final items = <EvaluatedSensorItem>[];
    for (final entry in PidDecoder.standardPids.entries) {
      final pidHex = entry.key;
      final spec = rangeMap[pidHex];
      if (spec == null || !spec.applicable) continue;
      final eval = rangeService.evaluateReading(
        spec: spec,
        value: null,
      );
      items.add(
        EvaluatedSensorItem(
          definition: entry.value,
          range: spec,
          state: SensorHealthState.unavailable,
          activeRangeMin: eval.activeMin,
          activeRangeMax: eval.activeMax,
          regimeLabelTurkish: eval.regimeLabel,
          statusMessageTurkish: 'OBD bağlantısı bekleniyor.',
        ),
      );
    }

    return LiveTelemetrySnapshot(
      timestamp: DateTime.now(),
      powertrain: powertrain,
      items: List.unmodifiable(items),
      alerts: const <CoherenceAlert>[],
      instantFuelFlowLph: 0.0,
      fuelRateSource: FuelRateSource.unavailable,
      instantTlPerKm: 0.0,
      instantLitersPer100Km: null,
    );
  }

  /// Kendi kendini yeniden zamanlayan tekil tarama döngüsünü başlatır.
  void start({
    required VehicleProfile? Function() getVehicle,
    required VehicleTechnicalSpecs? Function() getSpecs,
    required double Function() getFuelUnitPriceTl,
    required bool Function() shouldPausePoll,
    required Future<void> Function(
      Duration elapsed,
      double speedKmh,
      double fuelFlowLph,
    ) onFuelSlice,
    required void Function() onUpdated,
    void Function()? onBeforeTick,
    Future<void> Function()? prepareBeforeFirstTick,
  }) {
    if (_disposed || _isPolling || !obdEngine.isConnected) return;
    _isPolling = true;
    final myGen = ++_generation;
    var prepared = false;

    Future<void> runTick() async {
      if (_disposed || !_isPolling || myGen != _generation) return;
      if (!obdEngine.isConnected) {
        stop(clearSnapshot: false);
        onUpdated();
        return;
      }

      if (!shouldPausePoll() && !_pollInFlight) {
        try {
          if (!prepared && prepareBeforeFirstTick != null) {
            await prepareBeforeFirstTick();
            prepared = true;
            if (_disposed || !_isPolling || myGen != _generation) return;
          }
          onBeforeTick?.call();
          await pollOnce(
            vehicle: getVehicle(),
            specs: getSpecs(),
            fuelUnitPriceTl: getFuelUnitPriceTl(),
            onFuelSlice: onFuelSlice,
            expectedGeneration: myGen,
          );
          if (!_disposed && myGen == _generation) {
            onUpdated();
          }
        } catch (_) {
          // Tekil tur hatası döngüyü düşürmez; bağlantı koptuysa yukarıda kapanır.
        }
      }

      if (!_disposed && _isPolling && myGen == _generation && obdEngine.isConnected) {
        _nextPollTimer = Timer(pollInterval, runTick);
      }
    }

    // İlk turu mikro-görevden sonra başlat ki build() içi çağrılarda güvenli olsun.
    _nextPollTimer = Timer(Duration.zero, runTick);
  }

  void stop({bool clearSnapshot = false}) {
    _isPolling = false;
    _generation++;
    _nextPollTimer?.cancel();
    _nextPollTimer = null;
    _lastFuelSliceAt = null;
    if (clearSnapshot) {
      _snapshot = null;
    }
  }

  /// Tek bir canlı PID tarama ve değerlendirme turu çalıştırır (doğrudan test edilebilir).
  Future<LiveTelemetrySnapshot?> pollOnce({
    required VehicleProfile? vehicle,
    required VehicleTechnicalSpecs? specs,
    required double fuelUnitPriceTl,
    Future<void> Function(
      Duration elapsed,
      double speedKmh,
      double fuelFlowLph,
    )? onFuelSlice,
    Duration? elapsedOverride,
    DateTime? nowOverride,
    int? expectedGeneration,
  }) async {
    if (!obdEngine.isConnected || _pollInFlight) return _snapshot;
    final gen = expectedGeneration ?? _generation;
    _pollInFlight = true;

    try {
      final supported = obdEngine.ecuIdentity?.supportedPids ?? const <String>{};
      final matchedKeys = PidDecoder.standardPids.keys
          .where((k) => supported.isEmpty || supported.contains(k))
          .toList(growable: false);
      // Yalnızca standart dışı TCM/sistem PID'leri döndüyse çekirdek Mod 01 listesine düş.
      final targetKeys = matchedKeys.isNotEmpty
          ? matchedKeys
          : _corePidOrder
              .where(PidDecoder.standardPids.containsKey)
              .toList(growable: false);
      if (targetKeys.isEmpty) return _snapshot;

      final rangeMap = rangeService.buildRangeMap(vehicle, specs);
      final powertrain = rangeService.resolvePowertrain(vehicle, specs);
      final isTurbo = rangeService.isTurboProfile(vehicle, specs);
      final hasLpg = vehicle?.hasLpg ?? (vehicle?.fuelType == FuelType.lpg);

      final toQuery = _selectPidsForCycle(targetKeys);
      var cycleSuccessCount = 0;
      var cycleQueriedCount = 0;
      for (var i = 0; i < toQuery.length; i++) {
        if (_disposed ||
            (expectedGeneration != null && gen != _generation) ||
            !obdEngine.isConnected) {
          return _snapshot;
        }
        final pidHex = toQuery[i];
        final cooldown = _pidCooldownRemaining[pidHex] ?? 0;
        if (cooldown > 0) {
          _pidCooldownRemaining[pidHex] = cooldown - 1;
          continue;
        }
        final def = PidDecoder.standardPids[pidHex];
        if (def == null) continue;
        cycleQueriedCount++;

        var hadError = false;
        try {
          final reading = await obdEngine.queryPid(def);
          if (reading != null) {
            cycleSuccessCount++;
            _pidConsecutiveFailures.remove(pidHex);
            _pidCooldownRemaining.remove(pidHex);
            _latestReadings[pidHex] = reading;
            final prevMin = _minObserved[pidHex];
            final prevMax = _maxObserved[pidHex];
            _minObserved[pidHex] =
                prevMin == null ? reading.value : (reading.value < prevMin ? reading.value : prevMin);
            _maxObserved[pidHex] =
                prevMax == null ? reading.value : (reading.value > prevMax ? reading.value : prevMax);
            final series = _recentSeries.putIfAbsent(pidHex, () => <double>[]);
            series.add(reading.value);
            if (series.length > maxRecentSamples) {
              series.removeAt(0);
            }
          } else {
            hadError = true;
          }
        } catch (_) {
          hadError = true;
        }

        if (hadError) {
          final fails = (_pidConsecutiveFailures[pidHex] ?? 0) + 1;
          _pidConsecutiveFailures[pidHex] = fails;
          if (fails >= 3) {
            // Üst üste 3 kez NO DATA / 7F 01 12 dönen PID'yi geçici soğutmaya al.
            _pidCooldownRemaining[pidHex] = 10;
          }
        }

        coherenceAnalyzer.recordCommandOutcome(
          hasErrorOrMismatch: hadError,
          hasLpg: hasLpg,
        );

        final delayMs = coherenceAnalyzer.recommendedInterPidDelayMs;
        if (i + 1 < toQuery.length && delayMs > 25) {
          await Future<void>.delayed(Duration(milliseconds: delayMs));
        }
      }

      if (_disposed || (expectedGeneration != null && gen != _generation)) {
        return _snapshot;
      }

      _pollCount++;
      final now = nowOverride ?? DateTime.now();

      final numericValues = <String, double>{
        for (final e in _latestReadings.entries) e.key: e.value.value,
      };
      final alerts = coherenceAnalyzer.analyzeTick(
        values: numericValues,
        powertrain: powertrain,
        isTurbo: isTurbo,
        hasLpg: hasLpg,
      );

      final items = <EvaluatedSensorItem>[];
      for (final pidHex in targetKeys) {
        final def = PidDecoder.standardPids[pidHex]!;
        final spec = rangeMap[pidHex];
        if (spec == null || !spec.applicable) continue;
        final reading = _latestReadings[pidHex];
        final eval = rangeService.evaluateReading(
          spec: spec,
          value: reading?.value,
          rpm: numericValues['010C'],
          speedKmh: numericValues['010D'],
          loadPct: numericValues['0104'],
          coolantTempC: numericValues['0105'],
          engineRuntimeSec: numericValues['011F'],
          ambientTempC: numericValues['0146'],
        );

        items.add(
          EvaluatedSensorItem(
            definition: def,
            range: spec,
            state: eval.state,
            activeRangeMin: eval.activeMin,
            activeRangeMax: eval.activeMax,
            regimeLabelTurkish: eval.regimeLabel,
            statusMessageTurkish: eval.statusMessageTurkish,
            value: reading?.value,
            rawBytes: reading?.rawBytes ?? const <int>[],
            ecuAddress: reading?.ecuAddress,
            timestamp: reading?.timestamp,
            minObserved: _minObserved[pidHex],
            maxObserved: _maxObserved[pidHex],
            recentValues: List.unmodifiable(_recentSeries[pidHex] ?? const <double>[]),
          ),
        );
      }

      final fuelResult = FuelCostEngine.resolveLiveFuelRate(
        effectiveFuelType: vehicle?.effectiveCostFuelType ?? FuelType.benzin,
        powertrain: powertrain,
        hasLpg: hasLpg,
        displacementCc: specs?.displacementCc ?? 1598,
        directFuelFlow015E: numericValues['015E'],
        maf0110: numericValues['0110'],
        map010B: numericValues['010B'],
        iat010F: numericValues['010F'],
        rpm010C: numericValues['010C'],
        speed010D: numericValues['010D'],
        load0104: numericValues['0104'],
        throttle0111: numericValues['0111'],
        coolant0105: numericValues['0105'],
        lambda0144: numericValues['0144'],
        loopStatus0103: numericValues['0103'],
        egr012C: numericValues['012C'],
        pedalD0149: numericValues['0149'],
      );

      final speedKmh = numericValues['010D'] ?? 0.0;
      final tlPerKm = FuelCostEngine.computeInstantTlPerKm(
        speedKmh: speedKmh,
        fuelFlowLitersPerHour: fuelResult.litersPerHour,
        unitPriceTl: fuelUnitPriceTl,
      );
      final litersPer100Km =
          speedKmh >= 3.0 ? (fuelResult.litersPerHour / speedKmh) * 100.0 : null;

      Duration sliceElapsed;
      if (elapsedOverride != null) {
        sliceElapsed = elapsedOverride;
      } else if (_lastFuelSliceAt != null) {
        final diff = now.difference(_lastFuelSliceAt!);
        sliceElapsed = diff > const Duration(seconds: 10)
            ? const Duration(seconds: 10)
            : (diff < Duration.zero ? Duration.zero : diff);
      } else {
        // İlk canlı turda aracın aktif hareket/rölanti verisi geldiyse tek tur aralığı kadar yaz.
        sliceElapsed = pollInterval;
      }
      _lastFuelSliceAt = now;

      final statusNote = (cycleQueriedCount > 0 && cycleSuccessCount == 0)
          ? 'Bu turda hiçbir canlı sensörden yanıt alınamadı (NO DATA / ECU meşgul). Kontak açık mı veya adaptör hattı meşgul mü kontrol edin.'
          : null;

      _snapshot = LiveTelemetrySnapshot(
        timestamp: now,
        powertrain: powertrain,
        items: List.unmodifiable(items),
        alerts: List.unmodifiable(alerts),
        instantFuelFlowLph: fuelResult.litersPerHour,
        fuelRateSource: fuelResult.source,
        instantTlPerKm: tlPerKm,
        instantLitersPer100Km: litersPer100Km,
        lpgBusBackoffActive: coherenceAnalyzer.lpgBusBackoffActive,
        interPidDelayMs: coherenceAnalyzer.recommendedInterPidDelayMs,
        pollCount: _pollCount,
        activeRespondingPidCount: cycleSuccessCount,
        lastPollStatusMessageTurkish: statusNote,
      );

      if (onFuelSlice != null &&
          sliceElapsed > Duration.zero &&
          (fuelResult.litersPerHour > 0 || speedKmh > 0)) {
        await onFuelSlice(sliceElapsed, speedKmh, fuelResult.litersPerHour);
      }

      return _snapshot;
    } finally {
      _pollInFlight = false;
    }
  }

  List<String> _selectPidsForCycle(List<String> supportedKeys) {
    if (supportedKeys.length <= 16) {
      return supportedKeys;
    }
    final set = supportedKeys.toSet();
    final core = _corePidOrder.where(set.contains).toList();
    final secondary =
        supportedKeys.where((k) => !_corePidOrder.contains(k)).toList();
    if (secondary.isEmpty) return core;

    final batch = <String>[...core];
    const batchSize = 6;
    for (var i = 0; i < batchSize && i < secondary.length; i++) {
      final idx = (_secondaryCursor + i) % secondary.length;
      batch.add(secondary[idx]);
    }
    _secondaryCursor = (_secondaryCursor + batchSize) % secondary.length;
    return batch;
  }

  void dispose() {
    _disposed = true;
    stop();
  }
}
