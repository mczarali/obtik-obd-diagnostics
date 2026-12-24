import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/config/secure_config_service.dart';
import '../core/logging/diagnostic_logger.dart';
import '../core/logging/turkish_error_formatter.dart';
import '../core/storage/local_database.dart';
import '../core/storage/temp_file_cleaner.dart';
import '../features/ai_assistant/models/driving_assistant_models.dart';
import '../features/ai_assistant/services/driving_test_controller.dart';
import '../features/ai_assistant/services/live_analysis_assistant_service.dart';
import '../features/app_update/models/app_update_models.dart';
import '../features/app_update/services/app_update_service.dart';
import '../features/dashboard/models/dashboard_models.dart';
import '../features/dashboard/services/dashboard_alert_engine.dart';
import '../features/dashboard/services/dashboard_layout_service.dart';
import '../features/dashboard/services/eco_driving_scorer.dart';
import '../features/dtc/models/dtc_detail.dart';
import '../features/dtc/models/odx_import_models.dart';
import '../features/dtc/services/dtc_knowledge_service.dart';
import '../features/dtc/services/odx_overlay_catalog.dart';
import '../features/dtc/services/odx_pdx_importer.dart';
import '../features/dtc/services/offline_dtc_catalog_repository.dart';
import '../features/fuel/fuel_cost_engine.dart';
import '../features/fuel/fuel_price_service.dart';
import '../features/live_sensors/live_sensors_polling_controller.dart';
import '../features/live_sensors/models/live_sensor_models.dart';
import '../features/vehicles/models/vehicle_catalog_models.dart';
import '../features/vehicles/services/ecu_verification_service.dart';
import '../features/vehicles/services/vehicle_catalog_service.dart';
import '../features/vehicles/vehicle_profile.dart';
import '../obd/models/adapter_capability_profile.dart';
import '../obd/models/adapter_quality_report.dart';
import '../obd/models/dtc_code.dart';
import '../obd/models/dtc_scan_report.dart';
import '../obd/models/ecu_identity.dart';
import '../obd/models/ecu_scan_outcome.dart';
import '../obd/models/obd_connection_type.dart';
import '../obd/models/obd_device.dart';
import '../obd/models/obd_protocol.dart';
import '../obd/models/obd_state.dart';
import '../obd/models/uds_dtc_models.dart';
import '../obd/protocol/adapter_capability_profiler.dart';
import '../obd/protocol/diagnostic_security_guard.dart';
import '../obd/protocol/ecu_directory_service.dart';
import '../obd/protocol/obd_protocol_engine.dart';
import '../obd/protocol/oem_protocol_profile.dart';
import '../obd/protocol/pid_decoder.dart';
import '../obd/protocol/scan_cancellation_token.dart';
import '../obd/protocol/service_diagnostics_engine.dart';
import '../obd/simulator/simulated_vehicle_profile.dart';
import '../obd/simulator/virtual_elm327_simulator.dart';
import '../obd/transport/doip_codec.dart';
import '../obd/transport/doip_obd_transport.dart';
import '../obd/transport/platform_obd_transport.dart';
import '../obd/transport/session_recorder.dart';
import '../obd/transport/wifi_obd_transport.dart';

/// Obtik uygulama geneli durum yöneticisi (Araç, OBD bağlantısı,
/// Akaryakıt fiyatları, Sıfırlanmayan TL sayacı, Yasal onay ve 5. HUD Aynalama durumu).
class ObtikController extends ChangeNotifier {
  ObtikController({
    required this.database,
    required this.secureConfig,
    required this.logger,
    FuelPriceService? fuelPriceService,
    FuelCostEngine? fuelCostEngine,
    ObdProtocolEngine? obdEngine,
    VehicleCatalogService? catalogService,
    EcuVerificationService? ecuVerificationService,
    DtcKnowledgeService? dtcKnowledge,
    this.offlineDtcCatalog,
    OdxOverlayCatalog? odxOverlay,
    OdxPdxImporter? odxImporter,
    ServiceDiagnosticsEngine? serviceDiagnosticsEngine,
    AdapterCapabilityProfiler? adapterCapabilityProfiler,
    LiveSensorsPollingController? liveSensorsController,
    DashboardLayoutService? dashboardLayoutService,
    DashboardAlertEngine? dashboardAlertEngine,
    DashboardAudioAlertDispatcher? dashboardAudioDispatcher,
    EcoDrivingScorer? ecoDrivingScorer,
    DrivingTestController? drivingTestController,
    LiveAnalysisAssistantService? liveAnalysisAssistantService,
    AppUpdateService? appUpdateService,
    this.simulatorChunkDelay = const Duration(milliseconds: 2),
    this.livePollInterval = const Duration(milliseconds: 700),
    this.autoStartLivePolling = true,
    this.autoCheckUpdatesOnStartup = false,
  })  : fuelPriceService = fuelPriceService ??
            FuelPriceService(database: database, logger: logger),
        fuelCostEngine = fuelCostEngine ?? FuelCostEngine(database: database),
        obdEngine = obdEngine ??
            ObdProtocolEngine(logger: logger, enableAutoReconnect: true),
        catalogService = catalogService ?? const VehicleCatalogService(),
        ecuVerificationService = ecuVerificationService ??
            EcuVerificationService(
              catalogService: catalogService ?? const VehicleCatalogService(),
            ),
        odxOverlay = odxOverlay ?? OdxOverlayCatalog(),
        odxImporter = odxImporter ?? const OdxPdxImporter(),
        serviceDiagnosticsEngine =
            serviceDiagnosticsEngine ?? ServiceDiagnosticsEngine(),
        adapterCapabilityProfiler = adapterCapabilityProfiler ??
            AdapterCapabilityProfiler(
              cache: SqliteAdapterProfileCache(database),
              postResetDelay: simulatorChunkDelay == Duration.zero
                  ? Duration.zero
                  : const Duration(milliseconds: 1000),
            ),
        dashboardLayoutService =
            dashboardLayoutService ?? const DashboardLayoutService(),
        dashboardAlertEngine =
            dashboardAlertEngine ?? const DashboardAlertEngine(),
        dashboardAudioDispatcher =
            dashboardAudioDispatcher ?? DashboardAudioAlertDispatcher(),
        ecoDrivingScorer = ecoDrivingScorer ?? EcoDrivingScorer(),
        drivingTest = drivingTestController ?? DrivingTestController() {
    this.dtcKnowledge = dtcKnowledge ??
        DtcKnowledgeService(
          catalogRepository: offlineDtcCatalog,
          odxOverlay: this.odxOverlay,
        );
    liveSensors = liveSensorsController ??
        LiveSensorsPollingController(
          obdEngine: this.obdEngine,
          pollInterval: livePollInterval,
        );
    liveAnalysisAssistant = liveAnalysisAssistantService ??
        LiveAnalysisAssistantService(
          secureConfig: secureConfig,
          logger: logger,
        );
    this.appUpdateService =
        appUpdateService ?? AppUpdateService(logger: logger);
    drivingTest.addListener(_onDrivingTestChanged);
  }

  final LocalDatabase database;
  final SecureConfigService secureConfig;
  final DiagnosticLogger logger;
  final FuelPriceService fuelPriceService;
  final FuelCostEngine fuelCostEngine;
  final ObdProtocolEngine obdEngine;
  final VehicleCatalogService catalogService;
  final EcuVerificationService ecuVerificationService;
  late final DtcKnowledgeService dtcKnowledge;
  final OfflineDtcCatalogRepository? offlineDtcCatalog;
  final OdxOverlayCatalog odxOverlay;
  final OdxPdxImporter odxImporter;
  final ServiceDiagnosticsEngine serviceDiagnosticsEngine;
  final AdapterCapabilityProfiler adapterCapabilityProfiler;
  final DashboardLayoutService dashboardLayoutService;
  final DashboardAlertEngine dashboardAlertEngine;
  final DashboardAudioAlertDispatcher dashboardAudioDispatcher;
  final EcoDrivingScorer ecoDrivingScorer;
  final DrivingTestController drivingTest;
  late final LiveAnalysisAssistantService liveAnalysisAssistant;
  late final LiveSensorsPollingController liveSensors;
  late final AppUpdateService appUpdateService;
  final Duration simulatorChunkDelay;
  final Duration livePollInterval;
  final bool autoStartLivePolling;
  final bool autoCheckUpdatesOnStartup;

  InstalledAppVersion _installedAppVersion = const InstalledAppVersion(
    versionName: '1.0.0',
    buildNumber: 1,
  );
  AppUpdateState _updateState = const AppUpdateState();
  bool _updateBannerDismissed = false;
  UpdateCancelToken? _activeUpdateCancelToken;

  InstalledAppVersion get installedAppVersion => _installedAppVersion;
  AppUpdateState get updateState => _updateState;
  AppReleaseInfo? get availableUpdate => _updateState.release;
  bool get hasAvailableUpdate => _updateState.release != null;
  bool get updateBannerDismissed => _updateBannerDismissed;
  bool get showHomeUpdateBanner =>
      hasAvailableUpdate && !_updateBannerDismissed;

  StreamSubscription<ObdStatusSnapshot>? _obdStatusSub;
  VirtualElm327Simulator? _activeSimulator;
  PlatformObdTransport? _platformTransport;
  WifiObdTransport? _wifiTransport;
  DoipObdTransport? _doipTransport;

  bool _initialized = false;
  bool _disclaimerAcceptedAtLaunch = false;
  bool _hudMirrorEnabled = false;
  bool _fuelRefreshing = false;
  bool _isScanningDtcs = false;
  bool _isClearingDtcs = false;
  bool _isRunningAdapterTest = false;
  bool _isPhysicalConnectInFlight = false;
  bool _needsFunctionalFilterRestore = false;
  bool _fullModuleScanSelected = false;
  String? _lastFuelStatusMessage;
  String? _lastDtcActionMessage;
  ScanCancellationToken? _activeScanCancelToken;
  ServiceScanProgress? _serviceScanProgress;
  List<EcuScanOutcome> _lastServiceOutcomes = const [];
  List<EcuClearResult> _lastClearResults = const [];
  Map<String, DtcKnowledgeEntry> _resolvedDtcEntries = const {};
  AdapterCapabilityProfile? _activeAdapterCapabilityProfile;
  (int completed, int total, String command)? _adapterTestProgress;

  ObdStatusSnapshot _obdStatus = ObdStatusSnapshot.initial;
  FuelPriceSet _fuelPrices = FuelPriceSet.defaults;
  List<VehicleProfile> _vehicles = const [];
  TlFuelLedgerRecord? _activeFuelLedger;
  AiProjectConfig? _aiConfig;
  EcuVerificationResult? _pendingEcuVerification;
  DtcScanReport? _lastDtcReport;
  List<DtcHistoryRecord> _dtcHistory = const [];
  DashboardMode _activeDashboardMode = DashboardMode.sport;
  final Map<DashboardMode, DashboardModeLayout> _dashboardLayouts =
      <DashboardMode, DashboardModeLayout>{};
  EcoScoreEvaluation? _lastEcoEvaluation;
  bool _wasEngineRunning = false;
  List<DriveSessionRecord> _driveSessions = const <DriveSessionRecord>[];
  final List<AssistantChatMessage> _assistantMessages = <AssistantChatMessage>[];
  AssistantAnalysisResult? _lastAssistantResult;
  bool _isAssistantBusy = false;

  List<DriveSessionRecord> get driveSessions => _driveSessions;
  List<AssistantChatMessage> get assistantMessages =>
      List.unmodifiable(_assistantMessages);
  AssistantAnalysisResult? get lastAssistantResult => _lastAssistantResult;
  bool get isAssistantBusy => _isAssistantBusy;

  void _onDrivingTestChanged() {
    notifyListeners();
  }

  bool get isInitialized => _initialized;
  bool get disclaimerAcceptedAtLaunch => _disclaimerAcceptedAtLaunch;
  bool get isConnected => _obdStatus.isLedGreen || obdEngine.isConnected;
  bool get hudMirrorEnabled => _hudMirrorEnabled;
  bool get isFuelRefreshing => _fuelRefreshing;
  bool get isScanningDtcs => _isScanningDtcs;
  bool get isClearingDtcs => _isClearingDtcs;
  bool get isRunningAdapterTest => _isRunningAdapterTest;
  bool get fullModuleScanSelected => _fullModuleScanSelected;
  ServiceScanProgress? get serviceScanProgress => _serviceScanProgress;
  List<EcuScanOutcome> get lastServiceOutcomes => _lastServiceOutcomes;
  List<EcuClearResult> get lastClearResults => _lastClearResults;
  AdapterCapabilityProfile? get activeAdapterCapabilityProfile =>
      _activeAdapterCapabilityProfile ?? obdEngine.adapterCapabilityProfile;
  (int completed, int total, String command)? get adapterTestProgress =>
      _adapterTestProgress;
  SessionRecorder? get activeSessionRecorder => obdEngine.sessionRecorder;

  List<UdsDtcRecord> get allServiceDtcs => [
        for (final o in _lastServiceOutcomes) ...o.dtcs,
      ];

  bool get hasAnySecurityGatewayLocked => _lastServiceOutcomes
      .any((o) => o.state == EcuScanOutcomeState.securityGatewayLocked);

  void setFullModuleScanMode(bool enabled) {
    if (_fullModuleScanSelected == enabled) return;
    _fullModuleScanSelected = enabled;
    notifyListeners();
  }

  /// Öncelik sırası (DECISIONS.md D10):
  /// 1. İçe Aktarılan ODX/PDX -> 2. Çevrimdışı SQLite Katalog / Kürasyonlu TR -> 3. J2012/Ham Hex.
  DtcKnowledgeEntry resolveDtcEntry(String rawCode, {String? ftbHex}) {
    final code = rawCode.trim().toUpperCase();
    final fullKey =
        (ftbHex != null && ftbHex.trim().isNotEmpty) ? '$code-${ftbHex.trim().toUpperCase()}' : code;
    final preResolved = _resolvedDtcEntries[fullKey] ?? _resolvedDtcEntries[code];
    if (preResolved != null) {
      // ODX paketi tarama sonrası içe aktarıldıysa en yüksek öncelik yine ODX'tir.
      if (odxOverlay.lookupDtc(code, ftbHex: ftbHex) != null) {
        return dtcKnowledge.resolve(code, ftbHex: ftbHex, vehicle: activeVehicle);
      }
      return preResolved;
    }
    return dtcKnowledge.resolve(code, ftbHex: ftbHex, vehicle: activeVehicle);
  }

  Future<void> _refreshResolvedDtcKnowledge({
    required DtcScanReport? report,
    required List<UdsDtcRecord> serviceDtcs,
    required bool isGmPlatform,
  }) async {
    final active = activeVehicle;
    final resolved = <String, DtcKnowledgeEntry>{};

    for (final u in serviceDtcs) {
      final entry = await dtcKnowledge.resolveAsync(
        u.code,
        ftbHex: u.ftbHex,
        oemBrand: active?.make,
        useGmSymptomTable: isGmPlatform,
        vehicle: active,
      );
      resolved[u.fullCode] = entry;
      resolved.putIfAbsent(u.code, () => entry);
    }

    if (report != null) {
      for (final d in report.allDtcs) {
        if (resolved.containsKey(d.code)) continue;
        resolved[d.code] = await dtcKnowledge.resolveAsync(
          d.code,
          oemBrand: active?.make,
          useGmSymptomTable: isGmPlatform,
          vehicle: active,
        );
      }
    }
    _resolvedDtcEntries = Map.unmodifiable(resolved);
  }

  /// Yerel bir `.odx` / `.pdx` dosyasını arka plan Isolate içinde güvenle ayrıştırıp
  /// en yüksek öncelikli çözümleme katmanına (`odxOverlay` + SQLite) ekler.
  Future<OdxImportBundle> importOdxPdxFile(String filePath) async {
    final bundle = await odxImporter.importFile(filePath);
    odxOverlay.addBundle(bundle);
    await database.saveOdxBundle(bundle);
    final active = activeVehicle;
    await _refreshResolvedDtcKnowledge(
      report: _lastDtcReport,
      serviceDtcs: allServiceDtcs,
      isGmPlatform: EcuDirectoryService.isGmPlatform(
        brand: active?.make,
        vin: obdEngine.ecuIdentity?.vin,
        year: active?.year,
      ),
    );
    notifyListeners();
    return bundle;
  }

  /// Cihaz dosya seçicisinden `.odx` / `.pdx` seçip içe aktarır.
  Future<OdxImportBundle?> pickAndImportOdxPdxFile() async {
    _platformTransport ??= PlatformObdTransport();
    final pickedPath = await _platformTransport!.pickOdxPdxFile();
    if (pickedPath == null || pickedPath.trim().isEmpty) return null;
    try {
      return await importOdxPdxFile(pickedPath);
    } finally {
      // Android cacheDir/odx_imports veya iOS geçici kopya dosyasını ayrıştırma sonrası temizle.
      final norm = pickedPath.replaceAll('\\', '/');
      if (norm.contains('/odx_imports/') || norm.contains('/tmp/')) {
        deleteTempImportFileIfExists(pickedPath);
      }
    }
  }

  Future<void> removeOdxBundle(String sourceFileName) async {
    odxOverlay.removeBundle(sourceFileName);
    await database.deleteOdxBundle(sourceFileName);
    final active = activeVehicle;
    await _refreshResolvedDtcKnowledge(
      report: _lastDtcReport,
      serviceDtcs: allServiceDtcs,
      isGmPlatform: EcuDirectoryService.isGmPlatform(
        brand: active?.make,
        vin: obdEngine.ecuIdentity?.vin,
        year: active?.year,
      ),
    );
    notifyListeners();
  }

  Future<void> clearAllOdxBundles() async {
    odxOverlay.clear();
    await database.clearOdxBundles();
    final active = activeVehicle;
    await _refreshResolvedDtcKnowledge(
      report: _lastDtcReport,
      serviceDtcs: allServiceDtcs,
      isGmPlatform: EcuDirectoryService.isGmPlatform(
        brand: active?.make,
        vin: obdEngine.ecuIdentity?.vin,
        year: active?.year,
      ),
    );
    notifyListeners();
  }

  /// Devam eden çoklu ECU taramasını veya adaptör testini kilitlenmeden anında iptal eder.
  void cancelActiveScan({bool notify = true}) {
    _activeScanCancelToken?.cancel();
    _serviceScanProgress = const ServiceScanProgress(
      phase: DiagnosticScanPhase.cancelled,
      completedCount: 0,
      totalCount: 0,
      currentTargetName: '',
      statusMessageTurkish: 'Tarama kullanıcı tarafından iptal edildi.',
    );
    _lastDtcActionMessage = 'Tarama kullanıcı tarafından iptal edildi.';
    if (notify) {
      notifyListeners();
    }
  }

  /// Salt-okunur 114+ komutluk Dahili Adaptör Yetenek Testini çalıştırır (EEPROM yazma YOK).
  Future<AdapterCapabilityProfile> runAdapterCapabilityTest({
    bool forceFullTest = true,
  }) async {
    if (!isConnected) {
      throw StateError('Adaptör yetenek testi için aktif OBD bağlantısı gerekli.');
    }
    _isRunningAdapterTest = true;
    final token = ScanCancellationToken();
    _activeScanCancelToken = token;
    notifyListeners();
    try {
      final adapterKey = obdEngine.activeDevice?.address ?? 'active-adapter';
      final profile = await adapterCapabilityProfiler.profileOrLoadCached(
        adapterKey: adapterKey,
        forceFullTest: forceFullTest,
        cancellationToken: token,
        sendCommand: (cmd) => obdEngine.sendRawCommand(cmd),
        onProgress: (done, total, cmd) {
          _adapterTestProgress = (done, total, cmd);
          notifyListeners();
        },
      );
      _activeAdapterCapabilityProfile = profile;
      obdEngine.setAdapterCapabilityProfile(profile);
      return profile;
    } finally {
      _isRunningAdapterTest = false;
      _adapterTestProgress = null;
      if (identical(_activeScanCancelToken, token)) {
        _activeScanCancelToken = null;
      }
      notifyListeners();
    }
  }
  bool get isLivePolling => liveSensors.isPolling;
  bool get isSimulatorActive => _activeSimulator != null && isConnected;
  bool get isRealVehicleConnected => isConnected && !isSimulatorActive;

  /// Üst çubuk ve ekranlarda gerçek araç ile Demo/Simülatör kaynağını net ayıran rozet metni.
  String get connectionSourceBadgeLabel {
    if (!isConnected) return 'Çevrimdışı';
    if (isSimulatorActive) return 'DEMO / SİMÜLATÖR';
    final type = obdEngine.activeDevice?.connectionType;
    return switch (type) {
      ObdConnectionType.bluetoothClassic => 'GERÇEK ARAÇ • BT',
      ObdConnectionType.ble => 'GERÇEK ARAÇ • BLE',
      ObdConnectionType.wifi => 'GERÇEK ARAÇ • Wi-Fi',
      ObdConnectionType.doipEthernet => 'GERÇEK ARAÇ • DoIP',
      _ => 'GERÇEK ARAÇ',
    };
  }

  /// Aktif araç/VIN için çözümlenmiş katı marka yalıtımlı OEM protokol strateji profili.
  OemProtocolProfile get activeProtocolProfile =>
      OemProtocolProfileRegistry.resolve(
        vin: obdEngine.ecuIdentity?.vin,
        brand: activeVehicle?.make,
        model: activeVehicle?.model,
        year: activeVehicle?.year,
      );

  /// Tarama ekranı üst şeridinde gösterilen şeffaf protokol profili özeti.
  String get activeProtocolBannerTurkish => activeProtocolProfile.formatUiBanner(
        detectedProtocol: obdEngine.ecuIdentity?.protocol ?? ObdProtocol.auto,
        isDoipConnection:
            obdEngine.activeDevice?.connectionType == ObdConnectionType.doipEthernet,
      );

  /// Önceki taramanın tüm DTC, ECU durum rozeti, snapshot ve canlı sensör önbelleğini sıfırlar.
  /// Gerçek araç <-> Demo geçişlerinde çapraz veri sızıntısını kesin engeller.
  void clearScanState({bool clearLive = true, bool notify = false}) {
    _lastDtcReport = null;
    _lastDtcActionMessage = null;
    _lastServiceOutcomes = const [];
    _lastClearResults = const [];
    _resolvedDtcEntries = const {};
    _serviceScanProgress = null;
    if (clearLive) {
      liveSensors.stop(clearSnapshot: true);
      liveSensors.resetHistory(clearSnapshot: true);
    }
    if (notify) {
      notifyListeners();
    }
  }

  VirtualElm327Simulator? get activeSimulator => _activeSimulator;
  SimAdapterScenario get activeSimulatorScenario =>
      _activeSimulator?.adapterScenario ?? SimAdapterScenario.standard;
  bool get requireStrictClearSafetyOnSimulator =>
      _activeSimulator != null &&
      _activeSimulator!.adapterScenario != SimAdapterScenario.standard;

  /// Önizleme/simülatör modunda motor devrini (0 RPM kontak açık <-> 850 RPM çalışıyor) ayarlar.
  void setSimulatorEngineRpm(double rpm) {
    _activeSimulator?.stepDrivePhysics(rpm: rpm, speedKmh: rpm > 0 ? 0 : 0);
    notifyListeners();
  }
  SimAnomalyMode get simulatorAnomalyMode =>
      _activeSimulator?.anomalyMode ?? SimAnomalyMode.none;
  DashboardMode get activeDashboardMode => _activeDashboardMode;
  EcoScoreEvaluation? get lastEcoEvaluation => _lastEcoEvaluation;
  double get latestGForce => ecoDrivingScorer.latestGForce;
  double get latestEcoNeedle => ecoDrivingScorer.ecoNeedlePosition;

  DashboardModeLayout get activeDashboardLayout {
    final existing = _dashboardLayouts[_activeDashboardMode];
    if (existing != null) return existing;
    return dashboardLayoutService.buildDefaultLayout(
      mode: _activeDashboardMode,
      vehicle: activeVehicle,
      specs: activeVehicleSpecs,
      supportedPids: obdEngine.ecuIdentity?.supportedPids ?? const <String>{},
    );
  }
  String? get lastFuelStatusMessage => _lastFuelStatusMessage;
  String? get lastDtcActionMessage => _lastDtcActionMessage;

  VehicleTechnicalSpecs? get activeVehicleSpecs {
    final active = activeVehicle;
    if (active == null) return null;
    return catalogService.findTechnicalSpecsForProfile(active)?.variant.specs;
  }

  LiveTelemetrySnapshot get liveTelemetrySnapshot {
    final live = liveSensors.snapshot;
    if (live != null) return live;
    return liveSensors.buildReferenceSnapshot(
      vehicle: activeVehicle,
      specs: activeVehicleSpecs,
    );
  }

  ObdStatusSnapshot get obdStatus => _obdStatus;
  FuelPriceSet get fuelPrices => _fuelPrices;
  List<VehicleProfile> get vehicles => _vehicles;
  TlFuelLedgerRecord? get activeFuelLedger => _activeFuelLedger;
  AiProjectConfig? get aiConfig => _aiConfig;
  AdapterQualityReport? get activeAdapterQuality =>
      obdEngine.ecuIdentity?.adapterQuality;

  Future<void> saveAiApiKey(String rawKey) async {
    await secureConfig.setApiKey(rawKey);
    _aiConfig = await secureConfig.getProjectConfig();
    notifyListeners();
  }

  Future<void> clearAiApiKey() async {
    await secureConfig.clearApiKey();
    _aiConfig = await secureConfig.getProjectConfig();
    notifyListeners();
  }
  EcuVerificationResult? get pendingEcuVerification => _pendingEcuVerification;
  DtcScanReport? get lastDtcReport => _lastDtcReport;
  List<DtcHistoryRecord> get dtcHistory => _dtcHistory;

  VehicleProfile? get activeVehicle {
    if (_vehicles.isEmpty) return null;
    for (final v in _vehicles) {
      if (v.isActive) return v;
    }
    return _vehicles.first;
  }

  double get activeFuelUnitPriceTl {
    final vehicle = activeVehicle;
    if (vehicle == null) return _fuelPrices.benzinTl;
    return _fuelPrices.priceFor(vehicle.effectiveCostFuelType);
  }

  Future<void> initialize() async {
    if (_initialized) return;

    await secureConfig.initializeAndSeedIfPresent();
    _aiConfig = await secureConfig.getProjectConfig();

    _obdStatusSub = obdEngine.statusStream.listen((snap) {
      _obdStatus = snap;
      if (!snap.isLedGreen) {
        _isScanningDtcs = false;
        _isClearingDtcs = false;
        _wasEngineRunning = false;
        liveSensors.stop(clearSnapshot: false);
        drivingTest.handleConnectionDropped(snap.messageTurkish);
        unawaited(revertSessionOnlyDashboardOverrides());
      } else {
        unawaited(_reloadActiveDtcHistory().then((_) => notifyListeners()));
      }
      notifyListeners();
    });

    _fuelPrices = await fuelPriceService.loadPrices();
    if (offlineDtcCatalog != null) {
      try {
        await offlineDtcCatalog!.open();
      } catch (e) {
        logger.warn('DTC', 'Çevrimdışı FTB/DTC kataloğu açılamadı: $e');
      }
    }
    try {
      final savedOdx = await database.listOdxBundles();
      odxOverlay.loadBundles(savedOdx);
    } catch (e) {
      logger.warn('ODX', 'Kayıtlı ODX/PDX paketleri yüklenemedi: $e');
    }
    await _loadVehicles();
    await _reloadActiveLedger();
    await _reloadActiveDtcHistory();
    await _reloadActiveDriveSessions();
    await reloadDashboardLayouts();

    if (autoCheckUpdatesOnStartup) {
      try {
        _installedAppVersion = await appUpdateService.readInstalledVersion();
        unawaited(appUpdateService.cleanupStaleCacheApks());
      } catch (_) {}
    }

    _initialized = true;
    notifyListeners();
  }

  /// GitHub Releases üzerinden yeni APK sürümü denetler.
  /// `silent == true` (açılış kontrolü) iken internet yoksa veya API erişilemezse
  /// kullanıcıyı hiç rahatsız etmeden sessizce geçer.
  Future<UpdateCheckResult> checkForUpdates({bool silent = true}) async {
    if (_updateState.phase == AppUpdatePhase.downloading ||
        _updateState.phase == AppUpdatePhase.verifyingSha256) {
      return UpdateCheckResult(
        installedVersion: _installedAppVersion,
        availableRelease: _updateState.release,
        reachable: true,
        statusMessageTurkish: 'Güncelleme indirmesi zaten devam ediyor.',
      );
    }

    if (!silent) {
      _updateState = _updateState.copyWith(
        phase: AppUpdatePhase.checking,
        messageTurkish: 'Yeni sürüm kontrol ediliyor...',
      );
      notifyListeners();
    }

    final result = await appUpdateService.checkForUpdate();
    _installedAppVersion = result.installedVersion;

    if (result.hasUpdate) {
      final newTag = result.availableRelease!.tagName;
      if (_updateState.release?.tagName != newTag) {
        _updateBannerDismissed = false;
      }
      _updateState = AppUpdateState(
        phase: AppUpdatePhase.available,
        release: result.availableRelease,
        messageTurkish: result.statusMessageTurkish,
      );
      notifyListeners();
      return result;
    }

    if (!silent) {
      _updateState = AppUpdateState(
        phase: result.reachable ? AppUpdatePhase.upToDate : AppUpdatePhase.error,
        release: null,
        messageTurkish: result.statusMessageTurkish,
      );
      notifyListeners();
    }
    return result;
  }

  void dismissUpdateBanner() {
    if (!_updateBannerDismissed) {
      _updateBannerDismissed = true;
      notifyListeners();
    }
  }

  /// Yeni APK'yı tarayıcı veya Android DownloadManager olmadan doğrudan uygulama içine indirir,
  /// SHA-256 doğrulamasını yapar ve kurulum izni varsa paket yükleyiciyi başlatır.
  Future<void> startInAppUpdateDownload() async {
    final release = _updateState.release;
    if (release == null) return;
    if (_updateState.phase == AppUpdatePhase.downloading ||
        _updateState.phase == AppUpdatePhase.verifyingSha256) {
      return;
    }

    final cancelToken = UpdateCancelToken();
    _activeUpdateCancelToken = cancelToken;
    _updateState = AppUpdateState(
      phase: AppUpdatePhase.downloading,
      release: release,
      receivedBytes: 0,
      totalBytes: release.apkSizeBytes,
      messageTurkish: 'Güncelleme paketi indiriliyor...',
    );
    notifyListeners();

    try {
      final artifact = await appUpdateService.downloadReleaseApk(
        release: release,
        cancelToken: cancelToken,
        onProgress: (received, total, bps) {
          if (cancelToken.isCancelled) return;
          _updateState = _updateState.copyWith(
            phase: AppUpdatePhase.downloading,
            receivedBytes: received,
            totalBytes: total,
            bytesPerSecond: bps,
          );
          notifyListeners();
        },
        onVerifyingSha256: () {
          if (cancelToken.isCancelled) return;
          _updateState = _updateState.copyWith(
            phase: AppUpdatePhase.verifyingSha256,
            messageTurkish: 'SHA-256 güvenlik özeti doğrulanıyor...',
          );
          notifyListeners();
        },
      );

      final canInstall = await appUpdateService.canRequestPackageInstalls();
      if (!canInstall) {
        _updateState = _updateState.copyWith(
          phase: AppUpdatePhase.needsInstallPermission,
          localApkPath: artifact.filePath,
          verifiedSha256: artifact.computedSha256,
          messageTurkish:
              'APK indirildi ve doğrulandı. Kuruluma devam etmek için bu uygulamaya "Bilinmeyen uygulamaları yükle" iznini verin.',
        );
        notifyListeners();
        return;
      }

      _updateState = _updateState.copyWith(
        phase: AppUpdatePhase.readyToInstall,
        localApkPath: artifact.filePath,
        verifiedSha256: artifact.computedSha256,
        messageTurkish: artifact.sha256VerifiedAgainstRemote
            ? 'APK indirildi ve SHA-256 güvenlik özeti doğrulandı. Kurulum başlatılıyor...'
            : 'APK indirildi. Kurulum başlatılıyor...',
      );
      notifyListeners();
      await installDownloadedUpdate();
    } on UpdateCancelledException {
      _updateState = AppUpdateState(
        phase: AppUpdatePhase.cancelled,
        release: release,
        messageTurkish: 'İndirme kullanıcı tarafından iptal edildi.',
      );
      notifyListeners();
    } on UpdateIntegrityException catch (e) {
      _updateState = AppUpdateState(
        phase: AppUpdatePhase.error,
        release: release,
        messageTurkish: e.messageTurkish,
      );
      notifyListeners();
    } catch (e) {
      _updateState = AppUpdateState(
        phase: AppUpdatePhase.error,
        release: release,
        messageTurkish:
            'Güncelleme indirilemedi: ${TurkishErrorFormatter.format(e)}',
      );
      notifyListeners();
    } finally {
      if (identical(_activeUpdateCancelToken, cancelToken)) {
        _activeUpdateCancelToken = null;
      }
    }
  }

  void cancelInAppUpdateDownload() {
    _activeUpdateCancelToken?.cancel();
    _activeUpdateCancelToken = null;
  }

  Future<void> openInstallPermissionSettings() async {
    try {
      await appUpdateService.openUnknownSourcesSettings();
    } catch (e) {
      _updateState = _updateState.copyWith(
        phase: AppUpdatePhase.error,
        messageTurkish:
            'Kurulum izin ayarları açılamadı: ${TurkishErrorFormatter.format(e)}',
      );
      notifyListeners();
    }
  }

  Future<void> installDownloadedUpdate() async {
    final apkPath = _updateState.localApkPath;
    if (apkPath == null || apkPath.isEmpty) {
      await startInAppUpdateDownload();
      return;
    }

    try {
      final canInstall = await appUpdateService.canRequestPackageInstalls();
      if (!canInstall) {
        _updateState = _updateState.copyWith(
          phase: AppUpdatePhase.needsInstallPermission,
          messageTurkish:
              'Kurulum için lütfen önce "Kurulum İznini Aç" butonundan bu uygulamaya izin verin.',
        );
        notifyListeners();
        return;
      }
      _updateState = _updateState.copyWith(
        phase: AppUpdatePhase.installing,
        messageTurkish: 'Android paket yükleyici açılıyor...',
      );
      notifyListeners();
      await appUpdateService.installApk(apkPath);
      _updateState = _updateState.copyWith(
        phase: AppUpdatePhase.readyToInstall,
        messageTurkish:
            'Kurulum ekranı açıldı. İsterseniz yeniden tetikleyebilirsiniz.',
      );
      notifyListeners();
    } catch (e) {
      _updateState = _updateState.copyWith(
        phase: AppUpdatePhase.error,
        messageTurkish:
            'APK kurulumu başlatılamadı: ${TurkishErrorFormatter.format(e)}',
      );
      notifyListeners();
    }
  }

  /// Veritabanındaki kayıtlı araçları yükler; otomatik varsayılan araç tohumlamaz.
  Future<void> _loadVehicles() async {
    final rows = await database.listVehicles();
    _vehicles = rows.map(VehicleProfile.fromRow).toList();
  }

  Future<void> _reloadActiveLedger() async {
    final active = activeVehicle;
    if (active == null) {
      _activeFuelLedger = null;
      return;
    }
    _activeFuelLedger = await fuelCostEngine.loadLedger(active.id);
  }

  Future<void> _reloadActiveDtcHistory() async {
    final active = activeVehicle;
    if (active == null) {
      _dtcHistory = const [];
      return;
    }
    // Demo/simülatör taramaları gerçek araç geçmişine karışmaz; aktif moda göre filtrelenir.
    _dtcHistory = await database.listVehicleDtcHistory(
      active.id,
      isSimulated: isSimulatorActive,
    );
  }

  Future<void> _reloadActiveDriveSessions() async {
    final active = activeVehicle;
    if (active == null) {
      _driveSessions = const <DriveSessionRecord>[];
      return;
    }
    _driveSessions = await database.listDriveSessions(active.id);
  }

  void setLaunchDisclaimerAccepted(bool accepted) {
    _disclaimerAcceptedAtLaunch = accepted;
    notifyListeners();
  }

  /// 5. Kontrol Butonu: Aynalı Görünüm (HUD) modunu açıp kapatır.
  void toggleHudMirror() {
    _hudMirrorEnabled = !_hudMirrorEnabled;
    notifyListeners();
  }

  void setHudMirror(bool enabled) {
    if (_hudMirrorEnabled == enabled) return;
    _hudMirrorEnabled = enabled;
    notifyListeners();
  }

  Future<String> refreshFuelPricesFromInternet() async {
    _fuelRefreshing = true;
    notifyListeners();
    try {
      final result = await fuelPriceService.refreshFromInternet();
      _fuelPrices = result.prices;
      _lastFuelStatusMessage = result.messageTurkish;
      return result.messageTurkish;
    } finally {
      _fuelRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> updateManualFuelPrice({
    required FuelType fuelType,
    required double priceTl,
  }) async {
    _fuelPrices = await fuelPriceService.setManualPrice(
      fuelType: fuelType,
      newPriceTl: priceTl,
    );
    _lastFuelStatusMessage =
        '${fuelType.labelTurkish} fiyatı ${priceTl.toStringAsFixed(2)} TL olarak güncellendi.';
    notifyListeners();
  }

  /// Sürüş tüketimi ekler; önceki TL toplamını asla silmez.
  Future<void> recordDriveFuelSlice({
    required Duration elapsed,
    required double speedKmh,
    required double fuelFlowLitersPerHour,
  }) async {
    final active = activeVehicle;
    if (active == null) return;
    _activeFuelLedger = await fuelCostEngine.recordDriveSlice(
      vehicleId: active.id,
      elapsed: elapsed,
      speedKmh: speedKmh,
      fuelFlowLitersPerHour: fuelFlowLitersPerHour,
      currentFuelPriceTl: activeFuelUnitPriceTl,
    );
    notifyListeners();
  }

  /// Yalnızca kullanıcı açıkça "Sıfırla" butonuna bastığında çalışır.
  Future<void> resetActiveFuelLedger() async {
    final active = activeVehicle;
    if (active == null) return;
    _activeFuelLedger = await fuelCostEngine.resetLedger(active.id);
    notifyListeners();
  }

  /// Canlı sensör izleme döngüsünü başlatır (ekran açıkken aktif, kapandığında durur).
  void startLivePolling() {
    if (!isConnected) return;
    liveSensors.start(
      getVehicle: () => activeVehicle,
      getSpecs: () => activeVehicleSpecs,
      getFuelUnitPriceTl: () => activeFuelUnitPriceTl,
      shouldPausePoll: () =>
          _isScanningDtcs || _isClearingDtcs || _isRunningAdapterTest,
      prepareBeforeFirstTick: _ensureFunctionalObdFiltersRestored,
      onFuelSlice: (elapsed, speedKmh, fuelFlowLph) => recordDriveFuelSlice(
        elapsed: elapsed,
        speedKmh: speedKmh,
        fuelFlowLitersPerHour: fuelFlowLph,
      ),
      onBeforeTick: () => _activeSimulator?.advanceLivePhysicsTick(),
      onUpdated: _handleLiveTelemetryTickUpdated,
    );
    notifyListeners();
  }

  Future<void> _ensureFunctionalObdFiltersRestored() async {
    if (!_needsFunctionalFilterRestore || !isConnected) return;
    _needsFunctionalFilterRestore = false;
    final detailHex =
        activeAdapterCapabilityProfile?.tuning.detailAtstHex ?? '64';
    await obdEngine.restoreFunctionalObdDefaults(detailAtstHex: detailHex);
  }

  void _handleLiveTelemetryTickUpdated() {
    final snap = liveSensors.snapshot;
    if (snap != null) {
      _processTelemetryForDashboard(snap);
    }
    notifyListeners();
  }

  void _processTelemetryForDashboard(LiveTelemetrySnapshot snap) {
    double? rpm;
    double? speed;
    double? throttle;
    double? load;
    for (final item in snap.items) {
      final v = item.value;
      if (v == null) continue;
      switch (item.definition.commandHex) {
        case '010C':
          rpm = v;
        case '010D':
          speed = v;
        case '0111':
          throttle = v;
        case '0104':
          load = v;
      }
    }

    // Kontak kapanma (motor durma) algılaması: Yalnızca Bu Kez düzenlerini sıfırla.
    if (rpm != null && rpm >= 400) {
      _wasEngineRunning = true;
    } else if (_wasEngineRunning && rpm != null && rpm <= 0) {
      _wasEngineRunning = false;
      unawaited(revertSessionOnlyDashboardOverrides());
    }

    final isDiesel = activeVehicle?.fuelType == FuelType.motorin ||
        snap.powertrain == PowertrainCalibrationClass.turboDiesel;
    ecoDrivingScorer.recordTelemetry(
      throttlePct: throttle,
      rpm: rpm,
      speedKmh: speed,
      loadPct: load,
      instantLitersPer100Km: snap.instantLitersPer100Km,
      isDiesel: isDiesel,
      timestamp: snap.timestamp,
    );

    // Sürüş Esnasında Test aktifse canlı sensör örneğini kaydet.
    if (drivingTest.isRunning) {
      final ecoNow = ecoDrivingScorer.evaluateDrive(isDiesel: isDiesel);
      drivingTest.recordTelemetrySnapshot(
        snap,
        currentLedgerTl: activeFuelLedger?.accumulatedTl,
        fallbackBatteryVoltage: obdEngine.ecuIdentity?.batteryVoltage,
        ecoScore: ecoNow.score,
      );
    }

    // Eşik aşan ve Sesli İkaz seçili göstergeler için sesli uyarı tetikle.
    evaluateActiveDashboardGauges(triggerAudio: true);
  }

  // === SÜRÜŞ ESNASINDA TEST & CANLI ANALİZ ASİSTANI ===

  /// Sürüş Esnasında Test oturumunu başlatır ve canlı sensör taramasını güvenceye alır.
  void startDrivingTest() {
    if (!isConnected) return;
    ecoDrivingScorer.reset();
    drivingTest.start(
      initialLedgerTl: activeFuelLedger?.accumulatedTl ?? 0.0,
    );
    if (!isLivePolling) {
      startLivePolling();
    }
    notifyListeners();
  }

  void pauseDrivingTest({bool notify = true, String? reasonTurkish}) {
    drivingTest.pause(notify: notify, reasonTurkish: reasonTurkish);
    if (notify) notifyListeners();
  }

  void resumeDrivingTest() {
    if (!isConnected) return;
    drivingTest.resume();
    if (!isLivePolling) {
      startLivePolling();
    }
    notifyListeners();
  }

  /// Sürüş testini tamamlar, Eko puanı hesaplar ve aktif araç varsa `drive_sessions` tablosuna kaydeder.
  Future<DriveSessionRecord> finishDrivingTest() async {
    final eco = evaluateEcoDrivingScore();
    final active = activeVehicle;
    final record = drivingTest.finish(
      vehicleId: active?.id ?? 'unassigned',
      ecoScore: eco.score,
      currentLedgerTl: activeFuelLedger?.accumulatedTl,
      aiReportJson: _lastAssistantResult != null
          ? jsonEncode(_lastAssistantResult!.toJson())
          : null,
    );
    if (active != null) {
      await database.saveDriveSession(record);
      await _reloadActiveDriveSessions();
    }
    notifyListeners();
    return record;
  }

  void resetDrivingTest() {
    drivingTest.reset();
    notifyListeners();
  }

  /// Canlı telemetri ve aktif arıza kodlarını analiz edip önerileri yeniler.
  Future<AssistantAnalysisResult> requestLiveAssistantAnalysis({
    DateTime? nowOverride,
  }) async {
    _isAssistantBusy = true;
    notifyListeners();
    try {
      final result = await liveAnalysisAssistant.analyzeLiveTelemetry(
        vehicle: activeVehicle,
        telemetry: liveTelemetrySnapshot,
        drivingMetrics: drivingTest.metrics,
        dtcReport: _lastDtcReport,
        serviceDtcs: allServiceDtcs,
        ecoEvaluation: _lastEcoEvaluation,
        batteryVoltageFallback: obdEngine.ecuIdentity?.batteryVoltage,
        isObdConnected: isConnected,
        nowOverride: nowOverride,
      );
      _appendAssistantResult(result);
      return result;
    } finally {
      _isAssistantBusy = false;
      notifyListeners();
    }
  }

  /// Sürüş testi metriklerinden özet rapor çıkarır.
  Future<AssistantAnalysisResult> requestDriveSummaryAnalysis({
    DateTime? nowOverride,
  }) async {
    _isAssistantBusy = true;
    notifyListeners();
    try {
      final result = await liveAnalysisAssistant.generateDriveSummary(
        vehicle: activeVehicle,
        telemetry: liveTelemetrySnapshot,
        drivingMetrics: drivingTest.metrics,
        dtcReport: _lastDtcReport,
        serviceDtcs: allServiceDtcs,
        ecoEvaluation: _lastEcoEvaluation,
        batteryVoltageFallback: obdEngine.ecuIdentity?.batteryVoltage,
        isObdConnected: isConnected,
        nowOverride: nowOverride,
      );
      _appendAssistantResult(result);
      return result;
    } finally {
      _isAssistantBusy = false;
      notifyListeners();
    }
  }

  /// Kullanıcının serbest teşhis sorusunu canlı araç bağlamıyla yanıtlar.
  Future<AssistantAnalysisResult> askLiveAssistantQuestion(
    String question, {
    DateTime? nowOverride,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty) {
      return requestLiveAssistantAnalysis(nowOverride: nowOverride);
    }
    _assistantMessages.add(
      AssistantChatMessage(
        id: 'u_${DateTime.now().microsecondsSinceEpoch}',
        isUser: true,
        text: trimmed,
        timestamp: nowOverride ?? DateTime.now(),
      ),
    );
    _isAssistantBusy = true;
    notifyListeners();
    try {
      final result = await liveAnalysisAssistant.askQuestion(
        question: trimmed,
        vehicle: activeVehicle,
        telemetry: liveTelemetrySnapshot,
        drivingMetrics: drivingTest.metrics,
        dtcReport: _lastDtcReport,
        serviceDtcs: allServiceDtcs,
        ecoEvaluation: _lastEcoEvaluation,
        batteryVoltageFallback: obdEngine.ecuIdentity?.batteryVoltage,
        isObdConnected: isConnected,
        nowOverride: nowOverride,
      );
      _appendAssistantResult(result);
      return result;
    } finally {
      _isAssistantBusy = false;
      notifyListeners();
    }
  }

  void clearAssistantMessages() {
    _assistantMessages.clear();
    _lastAssistantResult = null;
    notifyListeners();
  }

  void _appendAssistantResult(AssistantAnalysisResult result) {
    _lastAssistantResult = result;
    _assistantMessages.add(
      AssistantChatMessage(
        id: 'a_${result.generatedAt.microsecondsSinceEpoch}',
        isUser: false,
        text: result.bodyTurkish,
        timestamp: result.generatedAt,
        source: result.source,
        statusNoteTurkish: result.statusBannerTurkish,
        recommendationsTurkish: result.recommendationsTurkish,
      ),
    );
    if (_assistantMessages.length > 40) {
      _assistantMessages.removeRange(0, _assistantMessages.length - 40);
    }
  }

  /// Aktif araç için kalıcı gösterge düzenlerini SQLite'dan yükler;
  /// kayıtlı olmayan modları aracın sensör/turbo profiline göre otomatik kurar.
  Future<void> reloadDashboardLayouts({bool preserveSessionOverrides = false}) async {
    final active = activeVehicle;
    final specs = activeVehicleSpecs;
    final supportedPids =
        obdEngine.ecuIdentity?.supportedPids ?? const <String>{};

    for (final mode in DashboardMode.values) {
      final current = _dashboardLayouts[mode];
      if (preserveSessionOverrides &&
          current != null &&
          (current.isSessionOnlyOverride || current.hasUnsavedChanges)) {
        continue;
      }
      String? savedJson;
      if (active != null) {
        savedJson = await database.getDashboardConfig(
          vehicleId: active.id,
          mode: mode.storageKey,
        );
      }
      if (savedJson != null && savedJson.isNotEmpty) {
        try {
          _dashboardLayouts[mode] = DashboardModeLayout.decodeJson(
            savedJson,
            fallbackMode: mode,
            isPermanent: true,
          );
          continue;
        } catch (_) {
          // Bozuk JSON varsa araç profiline göre temiz varsayılan üret.
        }
      }
      _dashboardLayouts[mode] = dashboardLayoutService.buildDefaultLayout(
        mode: mode,
        vehicle: active,
        specs: specs,
        supportedPids: supportedPids,
      );
    }
  }

  /// Kontak kapandığında veya OBD bağlantısı kesildiğinde "Yalnızca Bu Kez"
  /// geçici gösterge değişikliklerini kalıcı/varsayılan düzene geri döndürür.
  Future<void> revertSessionOnlyDashboardOverrides() async {
    final hasAnyTemporary = _dashboardLayouts.values.any(
      (l) => l.isSessionOnlyOverride || l.hasUnsavedChanges,
    );
    if (!hasAnyTemporary) return;
    await reloadDashboardLayouts(preserveSessionOverrides: false);
    dashboardAudioDispatcher.reset();
    notifyListeners();
  }

  void selectDashboardMode(DashboardMode mode) {
    if (_activeDashboardMode == mode) return;
    _activeDashboardMode = mode;
    notifyListeners();
  }

  void applyDashboardTemplate(DashboardPowertrainTemplate template) {
    final built = dashboardLayoutService.buildDefaultLayout(
      mode: _activeDashboardMode,
      vehicle: activeVehicle,
      specs: activeVehicleSpecs,
      supportedPids: obdEngine.ecuIdentity?.supportedPids ?? const <String>{},
      template: template,
    );
    _dashboardLayouts[_activeDashboardMode] = built.copyWith(
      hasUnsavedChanges: true,
      isSavedPermanently: false,
    );
    notifyListeners();
  }

  void addDashboardGauges(List<GaugeConfig> configs) {
    if (configs.isEmpty) return;
    final current = activeDashboardLayout;
    final updated = List<GaugeConfig>.from(current.gauges);
    final existingMetrics = updated.map((g) => g.metricKey).toSet();
    var addedAny = false;
    for (final cfg in configs) {
      if (existingMetrics.add(cfg.metricKey)) {
        updated.add(cfg);
        addedAny = true;
      }
    }
    if (!addedAny) return;
    _dashboardLayouts[_activeDashboardMode] = current.copyWith(
      gauges: List.unmodifiable(updated),
      hasUnsavedChanges: true,
    );
    notifyListeners();
  }

  void removeDashboardGauge(String gaugeId) {
    final current = activeDashboardLayout;
    final updated =
        current.gauges.where((g) => g.id != gaugeId).toList(growable: false);
    if (updated.length == current.gauges.length) return;
    _dashboardLayouts[_activeDashboardMode] = current.copyWith(
      gauges: List.unmodifiable(updated),
      hasUnsavedChanges: true,
    );
    notifyListeners();
  }

  void updateDashboardGaugeConfig(GaugeConfig updatedConfig) {
    final current = activeDashboardLayout;
    final updated = current.gauges
        .map((g) => g.id == updatedConfig.id ? updatedConfig : g)
        .toList(growable: false);
    _dashboardLayouts[_activeDashboardMode] = current.copyWith(
      gauges: List.unmodifiable(updated),
      hasUnsavedChanges: true,
    );
    notifyListeners();
  }

  /// "Kaydet" kapsam seçimi:
  /// - permanent = false ("Yalnızca Bu Kez"): Sadece mevcut oturumda tutulur.
  /// - permanent = true  ("Sürekli"): SQLite dashboard_configs tablosuna kalıcı kaydedilir.
  Future<void> saveActiveDashboardLayout({required bool permanent}) async {
    final current = activeDashboardLayout;
    if (permanent) {
      final active = activeVehicle;
      if (active != null) {
        await database.saveDashboardConfig(
          vehicleId: active.id,
          mode: current.mode.storageKey,
          configJson: current.encodeJson(),
        );
      }
      _dashboardLayouts[current.mode] = current.copyWith(
        hasUnsavedChanges: false,
        isSavedPermanently: active != null,
        isSessionOnlyOverride: active == null,
      );
    } else {
      _dashboardLayouts[current.mode] = current.copyWith(
        hasUnsavedChanges: false,
        isSavedPermanently: false,
        isSessionOnlyOverride: true,
      );
    }
    notifyListeners();
  }

  List<AssignableGaugeOption> listAssignableDashboardGauges() {
    return dashboardLayoutService.listAssignableGauges(
      vehicle: activeVehicle,
      specs: activeVehicleSpecs,
      supportedPids: obdEngine.ecuIdentity?.supportedPids ?? const <String>{},
    );
  }

  List<EvaluatedGaugeReading> evaluateActiveDashboardGauges({
    bool triggerAudio = false,
  }) {
    final layout = activeDashboardLayout;
    final snap = liveTelemetrySnapshot;
    final active = activeVehicle;
    final specs = activeVehicleSpecs;
    final accumulatedTl = activeFuelLedger?.accumulatedTl ?? 0.0;

    return layout.gauges.map((cfg) {
      final vals = dashboardLayoutService.resolveLiveMetricValues(
        config: cfg,
        snapshot: snap,
        vehicle: active,
        specs: specs,
        latestGForce: ecoDrivingScorer.latestGForce,
        ecoNeedle: ecoDrivingScorer.ecoNeedlePosition,
        accumulatedTl: accumulatedTl,
      );
      final alert = dashboardAlertEngine.evaluate(
        config: cfg,
        value: vals.primary,
      );
      if (triggerAudio && alert.shouldPlayAudio) {
        unawaited(dashboardAudioDispatcher.triggerIfAllowed(config: cfg));
      }
      return EvaluatedGaugeReading(
        config: cfg,
        primaryValue: vals.primary,
        secondaryValue: vals.secondary,
        alertLevel: alert.level,
        shouldTriggerAudio: alert.shouldPlayAudio,
        ecoNeedlePosition: ecoDrivingScorer.ecoNeedlePosition,
        statusHintTurkish: alert.hintTurkish,
      );
    }).toList(growable: false);
  }

  EcoScoreEvaluation evaluateEcoDrivingScore() {
    final isDiesel = activeVehicle?.fuelType == FuelType.motorin ||
        liveTelemetrySnapshot.powertrain ==
            PowertrainCalibrationClass.turboDiesel;
    _lastEcoEvaluation = ecoDrivingScorer.evaluateDrive(isDiesel: isDiesel);
    notifyListeners();
    return _lastEcoEvaluation!;
  }

  /// Canlı sensör tarama döngüsünü temiz biçimde durdurur.
  void stopLivePolling({bool clearSnapshot = false, bool notify = true}) {
    liveSensors.stop(clearSnapshot: clearSnapshot);
    if (notify) {
      notifyListeners();
    }
  }

  /// Tekil canlı sensör okuma ve TL yakıt maliyet güncelleme turu çalıştırır.
  Future<LiveTelemetrySnapshot?> pollLiveSensorsOnce({
    Duration? elapsedOverride,
  }) async {
    if (!isConnected) return null;
    await _ensureFunctionalObdFiltersRestored();
    _activeSimulator?.advanceLivePhysicsTick();
    final snap = await liveSensors.pollOnce(
      vehicle: activeVehicle,
      specs: activeVehicleSpecs,
      fuelUnitPriceTl: activeFuelUnitPriceTl,
      elapsedOverride: elapsedOverride,
      onFuelSlice: (elapsed, speedKmh, fuelFlowLph) => recordDriveFuelSlice(
        elapsed: elapsed,
        speedKmh: speedKmh,
        fuelFlowLitersPerHour: fuelFlowLph,
      ),
    );
    if (snap != null) {
      _processTelemetryForDashboard(snap);
    }
    notifyListeners();
    return snap;
  }

  /// Simülatör bağlıyken sarı uyarı (⚠️) test senaryolarını tetikler.
  Future<void> setSimulatorAnomalyMode(SimAnomalyMode mode) async {
    _activeSimulator?.setAnomalyMode(mode);
    if (isConnected && !liveSensors.isPollInFlight) {
      await pollLiveSensorsOnce(elapsedOverride: Duration.zero);
    } else {
      notifyListeners();
    }
  }

  /// Aktif aracı değiştirir ve ona ait kalıcı TL sayacını yükler.
  Future<void> selectActiveVehicle(String vehicleId) async {
    liveSensors.stop(clearSnapshot: true);
    liveSensors.resetHistory(clearSnapshot: true);
    final target = _vehicles.firstWhere(
      (v) => v.id == vehicleId,
      orElse: () => throw StateError('Araç bulunamadı.'),
    );
    await database.upsertVehicle(
      id: target.id,
      make: target.make,
      model: target.model,
      year: target.year,
      engineCode: target.engineCode,
      engineName: target.engineName,
      fuelType: target.fuelType.labelTurkish,
      hasLpg: target.hasLpg,
      selectedEcu: target.selectedEcu,
      detectedEcu: target.detectedEcu,
      ecuOptimized: target.ecuOptimized,
      isActive: true,
    );
    _lastDtcReport = null;
    _lastDtcActionMessage = null;
    ecoDrivingScorer.reset();
    dashboardAudioDispatcher.reset();
    _lastEcoEvaluation = null;
    await _loadVehicles();
    await _reloadActiveLedger();
    await _reloadActiveDtcHistory();
    await _reloadActiveDriveSessions();
    await reloadDashboardLayouts();
    notifyListeners();
  }

  Future<void> addVehicle(VehicleProfile profile, {bool makeActive = true}) async {
    await database.upsertVehicle(
      id: profile.id,
      make: profile.make,
      model: profile.model,
      year: profile.year,
      engineCode: profile.engineCode,
      engineName: profile.engineName,
      fuelType: profile.fuelType.labelTurkish,
      hasLpg: profile.hasLpg,
      selectedEcu: profile.selectedEcu,
      detectedEcu: profile.detectedEcu,
      ecuOptimized: profile.ecuOptimized,
      isActive: makeActive,
    );
    if (makeActive) {
      _lastDtcReport = null;
      _lastDtcActionMessage = null;
    }
    await _loadVehicles();
    await _reloadActiveLedger();
    await _reloadActiveDtcHistory();
    await _reloadActiveDriveSessions();
    await reloadDashboardLayouts();
    notifyListeners();
  }

  /// Seçili aracı ve yalnızca o araca ait tüm verileri siler.
  Future<void> removeVehicle(String vehicleId) async {
    final wasActive = activeVehicle?.id == vehicleId;
    if (wasActive) {
      liveSensors.stop(clearSnapshot: true);
      liveSensors.resetHistory(clearSnapshot: true);
      ecoDrivingScorer.reset();
      _lastEcoEvaluation = null;
    }
    await database.deleteVehicleCompletely(vehicleId);
    final rows = await database.listVehicles();
    _vehicles = rows.map(VehicleProfile.fromRow).toList();

    if (wasActive && _vehicles.isNotEmpty) {
      await selectActiveVehicle(_vehicles.first.id);
      return;
    }
    _lastDtcReport = null;
    _lastDtcActionMessage = null;
    await _reloadActiveLedger();
    await _reloadActiveDtcHistory();
    await _reloadActiveDriveSessions();
    await reloadDashboardLayouts();
    notifyListeners();
  }

  /// Bağlı araç ECU'sundan Mod 03, 07, 0A kodlarını, Mod 0101 hazırlık monitörlerini,
  /// Mod 02 Dondurulmuş Kare verisini ve servis düzeyinde UDS 0x19 / KWP2000 0x17-0x18
  /// detaylarını (Hızlı Tarama veya Tam Modül Taraması) okur.
  Future<DtcScanReport> scanActiveVehicleDtcs({bool? fullModuleScan}) async {
    if (!isConnected) {
      throw StateError('OBD adaptörü bağlı değil.');
    }
    final useFull = fullModuleScan ?? _fullModuleScanSelected;
    _isScanningDtcs = true;
    _lastDtcActionMessage = null;
    _lastClearResults = const [];
    final cancelToken = ScanCancellationToken();
    _activeScanCancelToken = cancelToken;
    notifyListeners();
    try {
      _needsFunctionalFilterRestore = true;
      final report = await obdEngine.performFullDiagnosticScan();
      _lastDtcReport = report;
      cancelToken.throwIfCancelled();

      // Katı marka yalıtımlı Çoklu OEM Protokol Stratejisi (3 kademeli: VIN -> Profil -> Evrensel)
      final active = activeVehicle;
      final protocolProfile = activeProtocolProfile;
      final isGm = protocolProfile.useGmSymptomFtb;
      final detectedProtocol =
          obdEngine.ecuIdentity?.protocol ?? ObdProtocol.auto;
      final isDoip = obdEngine.activeDevice?.connectionType ==
          ObdConnectionType.doipEthernet;
      final targets = protocolProfile.selectTargets(
        detectedProtocol: detectedProtocol,
        quickScanOnly: !useFull,
        isDoipConnection: isDoip,
      );
      final effectiveProfile = activeAdapterCapabilityProfile ??
          AdapterCapabilityProfile.syntheticForClass(
            (activeAdapterQuality?.isLikelyClone ?? false)
                ? AdapterHardwareClass.restrictedClone
                : AdapterHardwareClass.pic18FullCommandSet,
          );

      final rawOutcomes = await serviceDiagnosticsEngine.scanModules(
        targets: targets,
        adapterProfile: effectiveProfile,
        protocolProfile: protocolProfile,
        isGmPlatform: isGm,
        extraVerifiedDids: odxOverlay.toVerifiedDidSpecs(),
        cancellationToken: cancelToken,
        sendCommand: (cmd) => obdEngine.sendRawCommand(cmd),
        onProgress: (p) {
          _serviceScanProgress = p;
          notifyListeners();
        },
      );

      // SQLite FTB açıklaması zenginleştirmesi (varsa salt-okunur katalogdan)
      final enrichedOutcomes = <EcuScanOutcome>[];
      for (final o in rawOutcomes) {
        if (o.dtcs.isEmpty || offlineDtcCatalog == null) {
          enrichedOutcomes.add(o);
          continue;
        }
        final enrichedDtcs = <UdsDtcRecord>[];
        for (final d in o.dtcs) {
          if (d.ftbHex != null) {
            final ftb = await offlineDtcCatalog!.lookupFtb(
              d.ftbHex!,
              useGmSymptomTable: isGm,
            );
            enrichedDtcs.add(
              d.copyWith(
                ftbDescriptionTurkish: ftb?.descriptionTurkish,
                isGmSymptomTable: ftb?.isGmSymptomTable ?? isGm,
              ),
            );
          } else {
            enrichedDtcs.add(d);
          }
        }
        enrichedOutcomes.add(
          EcuScanOutcome(
            target: o.target,
            state: o.state,
            messageTurkish: o.messageTurkish,
            protocolSource: o.protocolSource,
            dtcs: List.unmodifiable(enrichedDtcs),
            nrcInfo: o.nrcInfo,
            elapsedMs: o.elapsedMs,
          ),
        );
      }

      // Çelişkili ECU rozeti düzeltmesi (OBD-II geri düşüş uzlaştırması):
      // OBD-II (0100 / 03 / 07 / 0A) yanıtı veren hiçbir ECU, UDS 0x19 zaman aşımına
      // uğradı diye asla "Yanıt Yok / Zaman Aşımı" gösterilmez!
      final obdDtcsByEcu = <String, List<DtcCode>>{};
      for (final d in report.allDtcs) {
        obdDtcsByEcu
            .putIfAbsent(d.ecuAddress.toUpperCase(), () => <DtcCode>[])
            .add(d);
      }
      final respondedObdEcus = <String>{
        ...report.ecuAddresses.map((e) => e.toUpperCase()),
        ...(obdEngine.ecuIdentity?.ecuAddresses.map((e) => e.toUpperCase()) ??
            const Iterable<String>.empty()),
      };

      final reconciledOutcomes = <EcuScanOutcome>[];
      final coveredRxIds = <String>{};
      for (final o in enrichedOutcomes) {
        final rxUpper = o.target.rxId.toUpperCase();
        coveredRxIds.add(rxUpper);
        if (o.state == EcuScanOutcomeState.noResponseTimeout ||
            o.state == EcuScanOutcomeState.unsupportedNrc) {
          final obdForEcu = obdDtcsByEcu[rxUpper];
          if (obdForEcu != null && obdForEcu.isNotEmpty) {
            reconciledOutcomes.add(
              EcuScanOutcome(
                target: o.target,
                state: EcuScanOutcomeState.faultsFound,
                protocolSource: DiagnosticProtocolSource.obd2Standard,
                messageTurkish:
                    '${obdForEcu.length} adet arıza kodu OBD-II üzerinden okundu.',
                elapsedMs: o.elapsedMs,
              ),
            );
            continue;
          }
          if (respondedObdEcus.contains(rxUpper)) {
            reconciledOutcomes.add(
              EcuScanOutcome(
                target: o.target,
                state: EcuScanOutcomeState.verifiedClean,
                protocolSource: DiagnosticProtocolSource.obd2Standard,
                messageTurkish: 'Temiz Doğrulandı (OBD-II — 0 DTC).',
                elapsedMs: o.elapsedMs,
              ),
            );
            continue;
          }
        }
        reconciledOutcomes.add(o);
      }

      // Hızlı taramada OBD-II Mod 03/07/0A üzerinden arıza dönen ek ECU (ör. 7E9 TCM) varsa
      // tutarlı modül rozeti olarak ekle.
      for (final entry in obdDtcsByEcu.entries) {
        if (coveredRxIds.contains(entry.key)) continue;
        final rxAddr = entry.key;
        final label = EcuDirectoryService.formatReadableEcuLabel(rxAddr);
        reconciledOutcomes.add(
          EcuScanOutcome(
            target: EcuTargetDefinition(
              id: 'obd_${rxAddr.toLowerCase()}',
              nameTurkish: label,
              txId: rxAddr == '7E9' ? '7E1' : rxAddr,
              rxId: rxAddr,
            ),
            state: EcuScanOutcomeState.faultsFound,
            protocolSource: DiagnosticProtocolSource.obd2Standard,
            messageTurkish:
                '${entry.value.length} adet arıza kodu OBD-II üzerinden okundu.',
          ),
        );
      }

      _lastServiceOutcomes = List.unmodifiable(reconciledOutcomes);
      await _refreshResolvedDtcKnowledge(
        report: report,
        serviceDtcs: allServiceDtcs,
        isGmPlatform: isGm,
      );

      if (active != null && (report.hasAnyDtc || allServiceDtcs.isNotEmpty)) {
        final freezeJson = report.freezeFrame != null
            ? jsonEncode(report.freezeFrame!.toJsonMap())
            : null;
        final ftbMap = <String, String>{};
        final stMap = <String, int>{};
        final protoMap = <String, String>{};
        final ecuMap = <String, String>{};
        final extMap = <String, String>{};
        for (final d in report.allDtcs) {
          ecuMap.putIfAbsent(d.code, () => d.ecuAddress);
          protoMap.putIfAbsent(d.code, () => 'OBD-II');
        }
        for (final u in allServiceDtcs) {
          if (u.ftbHex != null) ftbMap[u.code] = u.ftbHex!;
          stMap[u.code] = u.statusByte;
          protoMap[u.code] = u.protocolSource.badgeLabel;
          ecuMap[u.code] = u.ecuAddress;
          if (u.extendedData.isNotEmpty) {
            extMap[u.code] = jsonEncode(
              u.extendedData.map((e) => e.toJson()).toList(growable: false),
            );
          }
        }
        // OBD-II Mod 03/07/0A boş olsa bile UDS/KWP alt modüllerinde çıkan arızaları geçmişe kaydet
        final mergedHistoryEntries = <({String code, String status})>[
          ...report.allDtcs.map((d) => (code: d.code, status: d.status.name)),
        ];
        final existingCodes = mergedHistoryEntries.map((e) => e.code).toSet();
        for (final u in allServiceDtcs) {
          if (existingCodes.add(u.code)) {
            mergedHistoryEntries.add(
              (code: u.code, status: u.statusFlags.toLegacyStatus().name),
            );
          }
        }
        await database.recordDtcScanBatch(
          vehicleId: active.id,
          entries: mergedHistoryEntries,
          freezeFrameJson: freezeJson,
          ftbHexByCode: ftbMap,
          statusByteByCode: stMap,
          protocolSourceByCode: protoMap,
          ecuAddressByCode: ecuMap,
          extendedDataJsonByCode: extMap,
          isSimulated: isSimulatorActive,
        );
        await _reloadActiveDtcHistory();
      }
      final totalFound =
          report.hasAnyDtc ? report.totalCount : allServiceDtcs.length;
      _lastDtcActionMessage = totalFound > 0
          ? '$totalFound adet arıza kaydı okundu ve servis detaylarıyla açıklandı.'
          : 'Araç ECU hafızası temiz doğrulandı; aktif veya bekleyen arıza kodu yok.';
      return report;
    } on ScanCancelledException {
      _lastDtcActionMessage = 'Tarama kullanıcı tarafından iptal edildi.';
      return _lastDtcReport ??
          DtcScanReport(
            scannedAt: DateTime.now(),
            activeDtcs: const [],
            pendingDtcs: const [],
            permanentDtcs: const [],
          );
    } catch (e) {
      final errMsg = TurkishErrorFormatter.format(e);
      _lastDtcActionMessage = 'Arıza taraması tamamlanamadı: $errMsg';
      rethrow;
    } finally {
      _isScanningDtcs = false;
      if (identical(_activeScanCancelToken, cancelToken)) {
        _activeScanCancelToken = null;
      }
      notifyListeners();
    }
  }

  /// Kullanıcı güvenlik onayını verdikten sonra:
  /// 1. Gerçek araçta (veya zorunlu devir kontrolünde) RPM > 0 ise silmeyi kesin engeller.
  /// 2. Mod 04 + kilitsiz hedef ECU'larda fiziksel 0x14 FF FF FF gönderip her ECU'nun
  ///    gerçek sonucunu ayrı raporlar (reddedilen modül asla temizlendi gösterilmez).
  Future<bool> clearActiveVehicleDtcs({
    bool parkedIgnitionOnConfirmed = true,
    bool? enforceEngineOffCheck,
  }) async {
    if (!isConnected) {
      throw StateError('OBD adaptörü bağlı değil.');
    }
    _isClearingDtcs = true;
    _lastDtcActionMessage = null;
    _lastClearResults = const [];
    notifyListeners();
    try {
      _needsFunctionalFilterRestore = true;
      final checkRpm = enforceEngineOffCheck ??
          (!isSimulatorActive || requireStrictClearSafetyOnSimulator);
      double? measuredRpm;
      if (checkRpm) {
        final rpmReading = await obdEngine.queryPid(PidDecoder.standardPids['010C']!);
        measuredRpm = rpmReading?.value;
      }

      final auth = ClearAuthorizationToken.issue(
        parkedIgnitionOnConfirmed: parkedIgnitionOnConfirmed,
        measuredRpm: checkRpm ? measuredRpm : 0,
      );

      final mode04Cleared = await obdEngine.clearDtcs(clearAuthorization: auth);

      // Kilitsiz/arıza bulunan fiziksel UDS ECU'larda ayrı ayrı 14 FF FF FF sonucu raporla
      // (DoIP veya alt modül arızalarında Mod 04 desteklenmese bile fiziksel 0x14 denenir).
      final physicalTargets = _lastServiceOutcomes
          .where((o) =>
              o.state == EcuScanOutcomeState.faultsFound &&
              o.protocolSource == DiagnosticProtocolSource.uds0x19)
          .map((o) => o.target)
          .toList(growable: false);
      if (physicalTargets.isNotEmpty) {
        final effectiveProfile = activeAdapterCapabilityProfile ??
            AdapterCapabilityProfile.syntheticForClass(
              AdapterHardwareClass.pic18FullCommandSet,
            );
        _lastClearResults = await serviceDiagnosticsEngine.clearDtcsPhysically(
          targets: physicalTargets,
          authorization: auth,
          adapterProfile: effectiveProfile,
          sendCommand: (cmd) =>
              obdEngine.sendRawCommand(cmd, clearAuthorization: auth),
        );
      }

      final anyPhysicalCleared = _lastClearResults.any((r) => r.cleared);
      final rejectedCount = _lastClearResults.where((r) => !r.cleared).length;
      if (!mode04Cleared && !anyPhysicalCleared) {
        _lastDtcActionMessage = rejectedCount > 0
            ? '$rejectedCount adet modül güvenlik geçidi/koşul nedeniyle arıza silmeyi reddetti (detay aşağıda).'
            : 'ECU arıza silme isteğini kabul etmedi. Kontağın açık ve motorun durgun olduğundan emin olun.';
        return false;
      }

      // Reddedilen (SGW Kilitli vb.) modül varken geçmişi "tümü temizlendi" işaretleme!
      final active = activeVehicle;
      if (active != null && rejectedCount == 0) {
        await database.markVehicleDtcsCleared(
          active.id,
          isSimulated: isSimulatorActive,
        );
      }
      final verifyReport = await obdEngine.performFullDiagnosticScan();
      _lastDtcReport = verifyReport;

      // Temizlenen ECU'ların servis tarama durumlarını güncelle; SGW reddi alanları koru!
      if (_lastClearResults.isNotEmpty) {
        final clearedIds = _lastClearResults
            .where((r) => r.cleared)
            .map((r) => r.target.id)
            .toSet();
        _lastServiceOutcomes = _lastServiceOutcomes.map((o) {
          if (clearedIds.contains(o.target.id)) {
            return EcuScanOutcome(
              target: o.target,
              state: EcuScanOutcomeState.verifiedClean,
              protocolSource: o.protocolSource,
              messageTurkish:
                  'Temiz Doğrulandı — Arıza hafızası temizlendi (0 DTC).',
              dtcs: const [],
              elapsedMs: o.elapsedMs,
            );
          }
          return o;
        }).toList(growable: false);
      } else if (mode04Cleared && !verifyReport.hasAnyDtc) {
        _lastServiceOutcomes = _lastServiceOutcomes.map((o) {
          if (o.state == EcuScanOutcomeState.faultsFound &&
              (o.target.txId == '7E0' ||
                  o.protocolSource == DiagnosticProtocolSource.obd2Standard)) {
            return EcuScanOutcome(
              target: o.target,
              state: EcuScanOutcomeState.verifiedClean,
              protocolSource: o.protocolSource,
              messageTurkish:
                  'Temiz Doğrulandı — Arıza hafızası temizlendi (0 DTC).',
              dtcs: const [],
              elapsedMs: o.elapsedMs,
            );
          }
          return o;
        }).toList(growable: false);
      }
      await _reloadActiveDtcHistory();

      if (rejectedCount > 0) {
        _lastDtcActionMessage =
            'Mod 04 uygulandı; ancak $rejectedCount adet modül güvenlik geçidi/koşul nedeniyle silmeyi reddetti (detay aşağıda).';
      } else {
        _lastDtcActionMessage = verifyReport.permanentDtcs.isNotEmpty
            ? 'Aktif/bekleyen arıza hafızası temizlendi. Kalıcı (${verifyReport.permanentDtcs.length}) kod sürüş döngüsü tamamlanana dek ECUda kalır.'
            : 'Arıza hafızası temizlendi, arıza lambası söndürüldü ve ECU doğrulandı.';
      }
      return true;
    } on EngineRunningClearBlockedException catch (e) {
      _lastDtcActionMessage = e.messageTurkish;
      rethrow;
    } catch (e) {
      final errMsg = TurkishErrorFormatter.format(e);
      _lastDtcActionMessage = 'Arıza silme işlemi başarısız: $errMsg';
      rethrow;
    } finally {
      _isClearingDtcs = false;
      notifyListeners();
    }
  }

  /// Önceden reddedilen ECU geçişini sarı "ECU Optimize Et" uyarısı ile sonradan tetikler.
  Future<void> markActiveVehicleEcuUnoptimized(String detectedEcu) async {
    final active = activeVehicle;
    if (active == null) return;
    await database.upsertVehicle(
      id: active.id,
      make: active.make,
      model: active.model,
      year: active.year,
      engineCode: active.engineCode,
      engineName: active.engineName,
      fuelType: active.fuelType.labelTurkish,
      hasLpg: active.hasLpg,
      selectedEcu: active.selectedEcu,
      detectedEcu: detectedEcu,
      ecuOptimized: false,
      isActive: true,
    );
    await _loadVehicles();
    notifyListeners();
  }

  Future<void> optimizeActiveVehicleEcu() async {
    final active = activeVehicle;
    if (active == null) return;
    final targetEcu = active.detectedEcu ?? active.selectedEcu;

    ObdProtocol targetProtocol = ObdProtocol.auto;
    final matched = catalogService.findTechnicalSpecsForProfile(active);
    if (matched != null) {
      for (final ecu in matched.variant.compatibleEcus) {
        if (ecu.name == targetEcu) {
          targetProtocol = ecu.protocol;
          break;
        }
      }
    }

    if (isConnected) {
      try {
        await obdEngine.switchProtocolAndReconnect(
          targetProtocol: targetProtocol,
        );
      } catch (e) {
        logger.warn('ECU', 'Protokol yeniden bağlantısı uyarısı: $e');
      }
    }

    await database.upsertVehicle(
      id: active.id,
      make: active.make,
      model: active.model,
      year: active.year,
      engineCode: active.engineCode,
      engineName: active.engineName,
      fuelType: active.fuelType.labelTurkish,
      hasLpg: active.hasLpg,
      selectedEcu: targetEcu,
      detectedEcu: targetEcu,
      ecuOptimized: true,
      isActive: true,
    );
    _pendingEcuVerification = null;
    await _loadVehicles();
    notifyListeners();
  }

  /// Canlı bağlantıda daha doğru bir ECU tespit edildiyse kullanıcı onayına sunar.
  Future<void> acceptDetectedEcuSwitch() async {
    final pending = _pendingEcuVerification;
    final active = activeVehicle;
    if (pending == null || pending.detectedEcu == null || active == null) {
      _pendingEcuVerification = null;
      notifyListeners();
      return;
    }

    final target = pending.detectedEcu!;
    _pendingEcuVerification = null;

    if (isConnected) {
      await obdEngine.switchProtocolAndReconnect(
        targetProtocol: target.protocol,
      );
    }

    await database.upsertVehicle(
      id: active.id,
      make: active.make,
      model: active.model,
      year: active.year,
      engineCode: active.engineCode,
      engineName: active.engineName,
      fuelType: active.fuelType.labelTurkish,
      hasLpg: active.hasLpg,
      selectedEcu: target.name,
      detectedEcu: target.name,
      ecuOptimized: true,
      isActive: true,
    );
    await _loadVehicles();
    notifyListeners();
  }

  /// Kullanıcı doğru ECU geçişini reddederse mevcut bağlantıda kesintisiz devam eder
  /// ve sağ üst araç başlığı altında sarı "ECU Optimize Et" seçeneğini açar.
  Future<void> declineDetectedEcuSwitch() async {
    final pending = _pendingEcuVerification;
    _pendingEcuVerification = null;
    if (pending?.detectedEcu != null) {
      await markActiveVehicleEcuUnoptimized(pending!.detectedEcu!.name);
    } else {
      notifyListeners();
    }
  }

  void _evaluateConnectedEcu(EcuIdentity identity) {
    final active = activeVehicle;
    if (active == null) return;
    final verification = ecuVerificationService.verifyConnectedEcu(
      activeVehicle: active,
      connectedIdentity: identity,
    );
    _pendingEcuVerification =
        verification.hasBetterMatch ? verification : null;
  }

  /// Sanal ELM327 Simülatörü veya gerçek Bluetooth/Wi-Fi üzerinden OBD bağlantısı kurar.
  Future<void> connectWithSimulator({
    required VehicleSimArchetype archetype,
    ObdConnectionType channelType = ObdConnectionType.bluetoothClassic,
    bool enableLivePhysicsJitter = true,
    SimAdapterScenario adapterScenario = SimAdapterScenario.standard,
  }) async {
    await _activeSimulator?.dispose();
    _activeSimulator = null;
    clearScanState();
    _activeAdapterCapabilityProfile = null;
    obdEngine.setAdapterCapabilityProfile(null);
    final simProfile = switch (archetype) {
      VehicleSimArchetype.olderAtmosphericGasoline =>
        SimulatedVehicleProfile.olderAtmospheric(),
      VehicleSimArchetype.modernTurboDiesel =>
        SimulatedVehicleProfile.modernTurboDiesel(),
      VehicleSimArchetype.lpgConvertedGasoline =>
        SimulatedVehicleProfile.lpgConverted(),
      VehicleSimArchetype.unstableMidDrive =>
        SimulatedVehicleProfile.unstableConnection(),
    };
    if (adapterScenario != SimAdapterScenario.standard) {
      // Gerçekçi kontak açık / motor kapalı veya seçili test başlangıcı
      simProfile.baseRpm = 0;
      simProfile.baseSpeedKmh = 0;
    }
    final sim = VirtualElm327Simulator(
      profile: simProfile,
      simulatedChannelType: channelType,
      connectDelay: simulatorChunkDelay,
      chunkDelay: simulatorChunkDelay,
      enableLivePhysicsJitter: enableLivePhysicsJitter,
      adapterScenario: adapterScenario,
    );
    _activeSimulator = sim;

    final identity = await obdEngine.connectAndInitialize(
      transport: sim,
      device: ObdDevice(
        id: 'sim-${archetype.name}-${adapterScenario.name}',
        name: adapterScenario == SimAdapterScenario.standard
            ? 'Sanal ELM327 (${channelType.labelTurkish})'
            : adapterScenario.labelTurkish,
        address: 'SIM:${adapterScenario.name.toUpperCase()}',
        connectionType: channelType,
      ),
    );
    if (adapterScenario != SimAdapterScenario.standard) {
      final fastProfiler = AdapterCapabilityProfiler(
        cache: SqliteAdapterProfileCache(database),
        postResetDelay: Duration.zero,
      );
      final profile = await fastProfiler.runFullCapabilityTest(
        adapterKey: 'SIM:${adapterScenario.name.toUpperCase()}',
        sendCommand: (cmd) => obdEngine.sendRawCommand(cmd),
      );
      _activeAdapterCapabilityProfile = profile;
      obdEngine.setAdapterCapabilityProfile(profile);
    }
    _evaluateConnectedEcu(identity);
    await _reloadActiveDtcHistory();
    await reloadDashboardLayouts(preserveSessionOverrides: true);
    notifyListeners();
  }

  Future<void> connectPhysicalDevice(ObdDevice device) async {
    if (_isPhysicalConnectInFlight) {
      throw StateError('OBD bağlantısı zaten kuruluyor, lütfen bekleyin.');
    }
    _isPhysicalConnectInFlight = true;
    // KESİN YALITIM: Fiziksel bağlantı seçildiğinde önceki Demo/Simülatör oturumu ve
    // tüm tarama/DTC/canlı önbelleği anında temizlenir; asla demoya geri düşülmez!
    await _activeSimulator?.dispose();
    _activeSimulator = null;
    clearScanState();
    _activeAdapterCapabilityProfile = null;
    obdEngine.setAdapterCapabilityProfile(null);
    await _reloadActiveDtcHistory();
    notifyListeners();
    try {
      final EcuIdentity identity;
      if (device.connectionType == ObdConnectionType.doipEthernet) {
        _doipTransport ??= DoipObdTransport();
        identity = await obdEngine.connectAndInitialize(
          transport: _doipTransport!,
          device: device,
        );
        // DoIP (ISO 13400) yüksek hızlı Ethernet geçidi: 114 legacy ELM AT komutu gerekmez.
        final doipProfile = AdapterCapabilityProfile.syntheticForClass(
          AdapterHardwareClass.stnGenuine,
          adapterKey: '${device.address}:${device.port}',
        );
        _activeAdapterCapabilityProfile = doipProfile;
        obdEngine.setAdapterCapabilityProfile(doipProfile);
      } else if (device.connectionType == ObdConnectionType.wifi) {
        _wifiTransport ??= WifiObdTransport();
        identity = await obdEngine.connectAndInitialize(
          transport: _wifiTransport!,
          device: device,
        );
      } else {
        _platformTransport ??= PlatformObdTransport();
        identity = await obdEngine.connectAndInitialize(
          transport: _platformTransport!,
          device: device,
        );
      }
      if (device.connectionType != ObdConnectionType.doipEthernet) {
        // MAC/SSID önbellekli hızlı doğrulama: kayıtlıysa 114 komut koşmaz, yalnızca ATI doğrular.
        // İlk kez görülen adaptörde salt-okunur matrisi bir kez çalıştırıp SQLite'a önbellekler.
        try {
          final profile = await adapterCapabilityProfiler.profileOrLoadCached(
            adapterKey: device.address,
            forceFullTest: false,
            sendCommand: (cmd) => obdEngine.sendRawCommand(cmd),
            onProgress: (done, total, cmd) {
              _adapterTestProgress = (done, total, cmd);
              notifyListeners();
            },
          );
          _activeAdapterCapabilityProfile = profile;
          obdEngine.setAdapterCapabilityProfile(profile);
        } catch (e) {
          logger.warn('Adaptör', 'Adaptör yetenek profili önbellek/tarama uyarısı: $e');
        } finally {
          _adapterTestProgress = null;
        }
      }
      _evaluateConnectedEcu(identity);
      await _reloadActiveDtcHistory();
      await reloadDashboardLayouts(preserveSessionOverrides: true);
    } finally {
      _isPhysicalConnectInFlight = false;
      _adapterTestProgress = null;
      notifyListeners();
    }
  }

  Future<List<ObdDevice>> scanPhysicalDevices(
    ObdConnectionType type, {
    String? customWifiHost,
    int? customWifiPort,
  }) async {
    if (type == ObdConnectionType.doipEthernet) {
      final port = customWifiPort ?? DoipProtocol.defaultPort;
      final devices = <ObdDevice>[];
      try {
        final found = await DoipObdTransport.discoverVehicles(port: port);
        for (final ann in found) {
          devices.add(
            ObdDevice(
              id: 'doip-${ann.sourceIp}:${ann.port}-${ann.logicalAddressHex}',
              name: ann.vin.isNotEmpty
                  ? 'DoIP Geçit • ${ann.vin} (0x${ann.logicalAddressHex})'
                  : 'DoIP Geçit (${ann.sourceIp}, 0x${ann.logicalAddressHex})',
              address: ann.sourceIp,
              port: ann.port,
              connectionType: ObdConnectionType.doipEthernet,
              doipLogicalAddress: ann.logicalAddress,
            ),
          );
        }
      } catch (e) {
        logger.warn('DoIP', 'UDP 13400 DoIP araç keşfi uyarısı: $e');
      }
      final host = (customWifiHost ?? '').trim();
      if (host.isNotEmpty && !devices.any((d) => d.address == host && d.port == port)) {
        devices.add(
          ObdDevice(
            id: 'doip-$host:$port',
            name: 'DoIP Ethernet Geçidi ($host:$port)',
            address: host,
            port: port,
            connectionType: ObdConnectionType.doipEthernet,
          ),
        );
      }
      return devices.isEmpty ? const [ObdDevice.defaultDoipGateway] : devices;
    }
    if (type == ObdConnectionType.wifi) {
      final host = (customWifiHost ?? '').trim();
      final port = customWifiPort ?? 35000;
      if (host.isEmpty) {
        return const [ObdDevice.defaultWifiAdapter];
      }
      return [
        ObdDevice(
          id: 'wifi-$host-$port',
          name: 'Wi-Fi OBD-II ($host:$port)',
          address: host,
          port: port,
          connectionType: ObdConnectionType.wifi,
        ),
      ];
    }
    _platformTransport ??= PlatformObdTransport();
    final granted = await _platformTransport!.ensurePermissions();
    if (!granted) {
      throw StateError('Bluetooth tarama izni verilmedi.');
    }
    return _platformTransport!.scanDevices(type);
  }

  Future<void> disconnectObd() async {
    liveSensors.stop(clearSnapshot: false);
    drivingTest.handleConnectionDropped('Kullanıcı bağlantıyı kesti');
    _wasEngineRunning = false;
    await _activeSimulator?.dispose();
    _activeSimulator = null;
    clearScanState();
    _activeAdapterCapabilityProfile = null;
    obdEngine.setAdapterCapabilityProfile(null);
    await obdEngine.disconnect();
    await _reloadActiveDtcHistory();
    await revertSessionOnlyDashboardOverrides();
    notifyListeners();
  }

  @override
  void dispose() {
    _activeUpdateCancelToken?.cancel();
    appUpdateService.dispose();
    drivingTest.removeListener(_onDrivingTestChanged);
    drivingTest.dispose();
    liveSensors.dispose();
    _obdStatusSub?.cancel();
    obdEngine.dispose();
    _activeSimulator?.dispose();
    _platformTransport?.dispose();
    _wifiTransport?.dispose();
    _doipTransport?.dispose();
    if (offlineDtcCatalog != null) {
      unawaited(offlineDtcCatalog!.close());
    }
    super.dispose();
  }
}
