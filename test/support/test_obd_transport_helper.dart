import 'package:obtik/app/obtik_controller.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';

import 'simulated_vehicle_profile.dart';
import 'virtual_elm327_simulator.dart';

export 'simulated_vehicle_profile.dart';
export 'virtual_elm327_simulator.dart';

/// Yalnızca çevrimdışı otomatik testler (`test/`) için `ObdTransport` test sahtesi
/// enjeksiyon yardımcısı. Üretim `lib/` koduna ve APK'ya asla dahil edilmez.
Future<VirtualElm327Simulator> connectTestObdDevice(
  ObtikController controller, {
  required VehicleSimArchetype archetype,
  ObdConnectionType channelType = ObdConnectionType.bluetoothClassic,
  bool enableLivePhysicsJitter = false,
  SimAdapterScenario adapterScenario = SimAdapterScenario.standard,
  double? initialRpmOverride,
}) async {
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
  if (initialRpmOverride != null) {
    simProfile.baseRpm = initialRpmOverride;
    if (initialRpmOverride == 0) simProfile.baseSpeedKmh = 0;
  } else if (adapterScenario != SimAdapterScenario.standard) {
    simProfile.baseRpm = 0;
    simProfile.baseSpeedKmh = 0;
  }
  final sim = VirtualElm327Simulator(
    profile: simProfile,
    simulatedChannelType: channelType,
    connectDelay: Duration.zero,
    chunkDelay: Duration.zero,
    enableLivePhysicsJitter: enableLivePhysicsJitter,
    adapterScenario: adapterScenario,
  );
  await controller.connectWithTransport(
    transport: sim,
    device: ObdDevice(
      id: 'test-obd-${archetype.name}-${adapterScenario.name}',
      name: 'Test OBD (${channelType.labelTurkish})',
      address: '00:11:22:33:44:55',
      connectionType: channelType,
    ),
    onBeforeLiveTick: sim.advanceLivePhysicsTick,
    runCapabilityProfile: adapterScenario != SimAdapterScenario.standard,
  );
  return sim;
}
