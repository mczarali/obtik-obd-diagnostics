import 'package:obtik/obd/models/dtc_code.dart';
import 'package:obtik/obd/models/obd_protocol.dart';

/// Sanal ELM327 simülatörünün desteklediği fiziksel araç profilleri.
enum VehicleSimArchetype {
  olderAtmosphericGasoline('Eski Atmosferik Benzinli (ISO 9141-2)'),
  modernTurboDiesel('Modern Turbo Dizel (CAN 11-bit + Çoklu ECU)'),
  lpgConvertedGasoline('LPG Dönüşümlü Benzinli (CAN 29-bit)'),
  unstableMidDrive('Kararsız / Ani Bağlantı Kopma Testi');

  const VehicleSimArchetype(this.labelTurkish);
  final String labelTurkish;
}

/// Simülatör tarafından kullanılan sanal araç sensör ve arıza profili.
class SimulatedVehicleProfile {
  SimulatedVehicleProfile({
    required this.archetype,
    required this.protocol,
    required this.primaryEcuAddress,
    this.secondaryEcuAddress,
    required this.vin,
    required this.calibrationId,
    required this.batteryVoltage,
    required this.supportedPids,
    required this.initialActiveDtcs,
    required this.initialPendingDtcs,
    this.initialPermanentDtcs = const [],
    this.isDieselCycle = false,
    this.supportedMonitorsMask = 0xEF,
    this.incompleteMonitorsMask = 0x00,
    required this.baseRpm,
    required this.baseSpeedKmh,
    required this.coolantTempC,
    required this.intakeTempC,
    required this.ambientTempC,
    required this.throttlePct,
    required this.mafGramsPerSec,
    required this.mapKpa,
    required this.stftPct,
    required this.ltftPct,
    this.oilTempC,
    this.egtC,
    this.railPressureBar,
    this.fuelFlowLph = 4.2,
    this.freezeFrameRpm = 2420,
    this.freezeFrameSpeedKmh = 94,
    this.freezeFrameCoolantC = 92,
    this.freezeFrameLoadPct = 71,
    this.freezeFrameMapKpa,
    this.freezeFrameRailBar,
    this.freezeFrameStftPct,
    this.freezeFrameLtftPct,
  });

  final VehicleSimArchetype archetype;
  final ObdProtocol protocol;
  final String primaryEcuAddress;
  final String? secondaryEcuAddress;
  final String vin;
  final String calibrationId;
  final Set<String> supportedPids;
  final List<DtcCode> initialActiveDtcs;
  final List<DtcCode> initialPendingDtcs;
  final List<DtcCode> initialPermanentDtcs;
  final bool isDieselCycle;
  final int supportedMonitorsMask;
  final int incompleteMonitorsMask;

  double batteryVoltage;
  double baseRpm;
  double baseSpeedKmh;
  double coolantTempC;
  double intakeTempC;
  double ambientTempC;
  double throttlePct;
  double mafGramsPerSec;
  double mapKpa;
  double stftPct;
  double ltftPct;
  double? oilTempC;
  double? egtC;
  double? railPressureBar;
  double fuelFlowLph;
  double freezeFrameRpm;
  double freezeFrameSpeedKmh;
  double freezeFrameCoolantC;
  double freezeFrameLoadPct;
  double? freezeFrameMapKpa;
  double? freezeFrameRailBar;
  double? freezeFrameStftPct;
  double? freezeFrameLtftPct;

  factory SimulatedVehicleProfile.olderAtmospheric() {
    return SimulatedVehicleProfile(
      archetype: VehicleSimArchetype.olderAtmosphericGasoline,
      protocol: ObdProtocol.iso9141_2,
      primaryEcuAddress: '10',
      vin: 'WVWZZZ1JZ4W001234',
      calibrationId: '06A906033DM-1001',
      batteryVoltage: 12.6,
      supportedPids: const {
        '0104', '0105', '0106', '0107', '010C', '010D', '010F',
        '0110', '0111', '0114', '0120', '0133', '0140', '0142', '0146',
      },
      initialActiveDtcs: const [],
      initialPendingDtcs: const [
        DtcCode(code: 'P0135', status: DtcStatus.pending, ecuAddress: '10'),
      ],
      supportedMonitorsMask: 0x65,
      incompleteMonitorsMask: 0x20,
      baseRpm: 840,
      baseSpeedKmh: 0,
      coolantTempC: 88,
      intakeTempC: 34,
      ambientTempC: 22,
      throttlePct: 12.5,
      mafGramsPerSec: 3.1,
      mapKpa: 36,
      stftPct: 1.5,
      ltftPct: -0.8,
      fuelFlowLph: 1.1,
    );
  }

  factory SimulatedVehicleProfile.modernTurboDiesel() {
    return SimulatedVehicleProfile(
      archetype: VehicleSimArchetype.modernTurboDiesel,
      protocol: ObdProtocol.iso15765Can11Bit500,
      primaryEcuAddress: '7E8',
      secondaryEcuAddress: '7E9',
      vin: 'VF7LC9HBXJS123456',
      calibrationId: 'EDC17C60-96921401',
      batteryVoltage: 14.1,
      supportedPids: const {
        '0103', '0104', '0105', '010B', '010C', '010D', '010F', '0110',
        '0111', '011F', '0120', '0121', '0123', '012C', '012F', '0131',
        '0133', '0140', '0142', '0146', '0149', '014A', '015C', '015E',
        '0160', '0178',
      },
      initialActiveDtcs: const [
        DtcCode(code: 'P1400', status: DtcStatus.active, ecuAddress: '7E8'),
        DtcCode(code: 'P0401', status: DtcStatus.active, ecuAddress: '7E8'),
      ],
      initialPendingDtcs: const [
        DtcCode(code: 'P0299', status: DtcStatus.pending, ecuAddress: '7E8'),
      ],
      isDieselCycle: true,
      supportedMonitorsMask: 0xEB,
      incompleteMonitorsMask: 0xC0,
      baseRpm: 2150,
      baseSpeedKmh: 84,
      coolantTempC: 90,
      intakeTempC: 41,
      ambientTempC: 24,
      throttlePct: 38.0,
      mafGramsPerSec: 46.5,
      mapKpa: 190,
      stftPct: 0.0,
      ltftPct: 0.0,
      oilTempC: 97,
      egtC: 425,
      railPressureBar: 680,
      fuelFlowLph: 5.4,
      freezeFrameRpm: 2480,
      freezeFrameSpeedKmh: 98,
      freezeFrameCoolantC: 91,
      freezeFrameLoadPct: 76,
      freezeFrameMapKpa: 148,
      freezeFrameRailBar: 820,
    );
  }

  factory SimulatedVehicleProfile.lpgConverted() {
    return SimulatedVehicleProfile(
      archetype: VehicleSimArchetype.lpgConvertedGasoline,
      protocol: ObdProtocol.iso15765Can29Bit500,
      primaryEcuAddress: '18DAF110',
      vin: 'ZFA19800004321987',
      calibrationId: 'IAW5SF8-LPG2014',
      batteryVoltage: 13.8,
      supportedPids: const {
        '0103', '0104', '0105', '0106', '0107', '010B', '010C', '010D',
        '010F', '0110', '0111', '0114', '011F', '0120', '0121', '0123',
        '0131', '0133', '013C', '0140', '0142', '0144', '0146', '0149',
        '014A', '015E',
      },
      initialActiveDtcs: const [
        DtcCode(
          code: 'P0171',
          status: DtcStatus.active,
          ecuAddress: '18DAF110',
        ),
      ],
      initialPendingDtcs: const [],
      supportedMonitorsMask: 0xE5,
      incompleteMonitorsMask: 0x20,
      baseRpm: 2600,
      baseSpeedKmh: 92,
      coolantTempC: 93,
      intakeTempC: 46,
      ambientTempC: 25,
      throttlePct: 31.0,
      mafGramsPerSec: 18.4,
      mapKpa: 64,
      stftPct: 8.6,
      ltftPct: 9.4,
      fuelFlowLph: 7.2,
      freezeFrameRpm: 2850,
      freezeFrameSpeedKmh: 105,
      freezeFrameCoolantC: 93,
      freezeFrameLoadPct: 58,
      freezeFrameMapKpa: 66,
      freezeFrameStftPct: 16.4,
      freezeFrameLtftPct: 18.8,
    );
  }

  factory SimulatedVehicleProfile.unstableConnection() {
    final base = SimulatedVehicleProfile.modernTurboDiesel();
    return SimulatedVehicleProfile(
      archetype: VehicleSimArchetype.unstableMidDrive,
      protocol: base.protocol,
      primaryEcuAddress: base.primaryEcuAddress,
      vin: base.vin,
      calibrationId: base.calibrationId,
      batteryVoltage: 11.4,
      supportedPids: base.supportedPids,
      initialActiveDtcs: base.initialActiveDtcs,
      initialPendingDtcs: base.initialPendingDtcs,
      isDieselCycle: base.isDieselCycle,
      supportedMonitorsMask: base.supportedMonitorsMask,
      incompleteMonitorsMask: base.incompleteMonitorsMask,
      baseRpm: 1800,
      baseSpeedKmh: 60,
      coolantTempC: 109,
      intakeTempC: 52,
      ambientTempC: 30,
      throttlePct: 24,
      mafGramsPerSec: 32,
      mapKpa: 155,
      stftPct: 4.0,
      ltftPct: 3.0,
      oilTempC: 112,
      egtC: 510,
      railPressureBar: 540,
      fuelFlowLph: 6.1,
      freezeFrameRpm: 1900,
      freezeFrameSpeedKmh: 62,
      freezeFrameCoolantC: 108,
      freezeFrameLoadPct: 68,
      freezeFrameMapKpa: 150,
      freezeFrameRailBar: 540,
    );
  }
}
