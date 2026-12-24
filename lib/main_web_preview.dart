import 'package:flutter/material.dart';

import 'app/app_theme.dart';
import 'app/obtik_app.dart';
import 'app/obtik_controller.dart';
import 'core/config/app_environment.dart';
import 'core/config/secure_config_service.dart';
import 'core/logging/diagnostic_logger.dart';
import 'core/storage/local_database.dart';
import 'features/dtc/services/offline_dtc_catalog_repository.dart';
import 'features/fuel/fuel_price_service.dart';
import 'features/obd_connect/adapter_capability_report_sheet.dart';
import 'features/obd_connect/diagnostic_console_sheet.dart';
import 'features/vehicles/vehicle_profile.dart';
import 'obd/models/obd_connection_type.dart';
import 'obd/simulator/simulated_vehicle_profile.dart';
import 'obd/simulator/virtual_elm327_simulator.dart';

/// Obtik Gerçek Flutter Web Önizleme Giriş Noktası (`flutter build web -t lib/main_web_preview.dart`).
///
/// Mobil üretim `main.dart` dosyasını hiç değiştirmeden gerçek Obtik arayüzünü
/// bellek içi `LocalDatabase`, çevrimdışı FTB/OEM kataloğu ve `VirtualElm327Simulator`
/// (Senaryo A / B / C / D) ile tarayıcıda canlı çalıştırır.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final logger = DiagnosticLogger();
  final database = LocalDatabase();
  final offlineCatalog = OfflineDtcCatalogRepository();
  await offlineCatalog.open();

  final controller = ObtikController(
    database: database,
    secureConfig: SecureConfigService(
      store: InMemorySecureKeyValueStore(),
      environment: const AppEnvironment(),
    ),
    logger: logger,
    offlineDtcCatalog: offlineCatalog,
    simulatorChunkDelay: Duration.zero,
    autoStartLivePolling: false,
  );
  await controller.initialize();

  // PSA (Citroën) test aracı öntanımlı eklenir; Tam Modül Taraması doğrudan PSA alt modüllerini hedefler.
  if (controller.vehicles.isEmpty) {
    await controller.addVehicle(
      const VehicleProfile(
        id: 'web-preview-psa-c4',
        make: 'Citroën',
        model: 'C4 II 1.6 BlueHDi',
        year: 2016,
        engineCode: 'BHZ',
        engineName: '1.6 BlueHDi 120 BG (PSA)',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Bosch EDC17C60 (PSA CAN2010)',
      ),
      makeActive: true,
    );
  }

  // Açılışta Senaryo A hazır başlar (kullanıcı üst çubuktan veya Bağlan penceresinden tek tıkla değiştirebilir).
  await controller.connectWithSimulator(
    archetype: VehicleSimArchetype.modernTurboDiesel,
    channelType: ObdConnectionType.bluetoothClassic,
    enableLivePhysicsJitter: false,
    adapterScenario: SimAdapterScenario.scenarioAPic18Psa,
  );

  runApp(_ObtikWebPreviewShell(controller: controller));
}

class _ObtikWebPreviewShell extends StatefulWidget {
  const _ObtikWebPreviewShell({required this.controller});

  final ObtikController controller;

  @override
  State<_ObtikWebPreviewShell> createState() =>
      _ObtikWebPreviewShellState();
}

class _ObtikWebPreviewShellState extends State<_ObtikWebPreviewShell> {
  bool _switching = false;
  bool _engineRunning = false;
  bool _showBar = true;

  Future<void> _activateScenario(SimAdapterScenario scenario) async {
    if (_switching) return;
    setState(() => _switching = true);
    try {
      await widget.controller.connectWithSimulator(
        archetype: VehicleSimArchetype.modernTurboDiesel,
        channelType: ObdConnectionType.bluetoothClassic,
        enableLivePhysicsJitter: false,
        adapterScenario: scenario,
      );
      _engineRunning = false;
      widget.controller.setSimulatorEngineRpm(0);
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  void _toggleEngineRpm() {
    setState(() {
      _engineRunning = !_engineRunning;
      widget.controller.setSimulatorEngineRpm(_engineRunning ? 850 : 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Obtik: OBD & Araç Arıza Teşhis — Canlı Web Önizleme',
      debugShowCheckedModeBanner: false,
      theme: ObtikTheme.buildDarkTheme(),
      home: Builder(
        builder: (shellContext) {
          return Column(
            children: [
              _buildPreviewBar(shellContext),
              Expanded(
                child: ObtikApp(
                  controller: widget.controller,
                  showLaunchDisclaimer: false,
                  enableSplash: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPreviewBar(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final active = widget.controller.activeSimulatorScenario;
        if (!_showBar) {
          return Material(
            color: const Color(0xFF0A1426),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _showBar = true),
                icon: const Icon(Icons.tune_rounded, size: 15),
                label: const Text('Web Senaryo Çubuğunu Göster', style: TextStyle(fontSize: 11.5)),
              ),
            ),
          );
        }

        return Material(
          color: const Color(0xFF0A1426),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFF1F3459), width: 1),
              ),
            ),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.science_rounded, size: 16, color: ObtikTheme.electricCyan),
                const Text(
                  'Canlı Simülasyon:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: ObtikTheme.electricCyan,
                  ),
                ),
                _scenarioChip('A: PIC18+PSA+SGW', SimAdapterScenario.scenarioAPic18Psa, active),
                _scenarioChip('B: Klon v2.1', SimAdapterScenario.scenarioBCloneV21, active),
                _scenarioChip('C: STN2120', SimAdapterScenario.scenarioCStn2120, active),
                _scenarioChip('D: PSA KWP2000', SimAdapterScenario.scenarioDPsaKwpCan, active),
                FilterChip(
                  selected: _engineRunning,
                  visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
                  label: Text(
                    _engineRunning ? 'Motor: 850 RPM (Silme Engelli)' : 'Kontak Açık: 0 RPM',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  selectedColor: ObtikTheme.criticalRed.withValues(alpha: 0.35),
                  onSelected: widget.controller.isConnected ? (_) => _toggleEngineRpm() : null,
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  onPressed: () => AdapterCapabilityReportSheet.show(
                    context,
                    controller: widget.controller,
                  ),
                  icon: const Icon(Icons.verified_user_outlined, size: 14),
                  label: const Text('Adaptör Raporu', style: TextStyle(fontSize: 11.5)),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  onPressed: () => DiagnosticConsoleSheet.show(
                    context,
                    controller: widget.controller,
                  ),
                  icon: const Icon(Icons.terminal_rounded, size: 14),
                  label: const Text('TX/RX Konsol', style: TextStyle(fontSize: 11.5)),
                ),
                if (_switching)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                IconButton(
                  tooltip: 'Çubuğu gizle',
                  visualDensity: VisualDensity.compact,
                  iconSize: 16,
                  onPressed: () => setState(() => _showBar = false),
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _scenarioChip(
    String label,
    SimAdapterScenario scenario,
    SimAdapterScenario active,
  ) {
    return ChoiceChip(
      selected: active == scenario && widget.controller.isConnected,
      visualDensity: const VisualDensity(horizontal: -2, vertical: -3),
      label: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
      onSelected: _switching ? null : (_) => _activateScenario(scenario),
    );
  }
}
