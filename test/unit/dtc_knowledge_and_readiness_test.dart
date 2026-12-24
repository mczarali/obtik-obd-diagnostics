import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/logging/diagnostic_logger.dart';
import 'package:obtik/core/storage/local_database.dart';
import 'package:obtik/features/dtc/models/dtc_detail.dart';
import 'package:obtik/features/dtc/services/dtc_knowledge_service.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/services/vehicle_catalog_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/dtc_code.dart';
import 'package:obtik/obd/models/obd_connection_type.dart';
import 'package:obtik/obd/models/obd_device.dart';
import 'package:obtik/obd/models/obd_protocol.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/protocol/iso_tp_reassembler.dart';
import 'package:obtik/obd/protocol/obd_protocol_engine.dart';
import 'package:obtik/obd/protocol/pid_decoder.dart';
import 'package:obtik/obd/protocol/readiness_and_freeze_decoder.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../support/test_obd_transport_helper.dart';
void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('ReadinessAndFreezeDecoder Birim Testleri', () {
    test('Mod 0101 MIL ve Dizel / Benzin emisyon monitörlerini doğru çözer', () {
      // MIL ON (0x82 = MIL + 2 aktif DTC), Dizel (0x08 | 0x07 = 0x0F),
      // Destekli C=0xEB (NMHC, NOx, Boost, Egzoz, DPF, EGR), Hazır olmayan D=0xC0 (DPF + EGR)
      final dieselReport = ReadinessAndFreezeDecoder.decodeReadiness0101(
        const EcuPayload(
          ecuAddress: '7E8',
          bytes: [0x41, 0x01, 0x82, 0x0F, 0xEB, 0xC0],
        ),
      );
      expect(dieselReport, isNotNull);
      expect(dieselReport!.milOn, isTrue);
      expect(dieselReport.confirmedDtcCount, 2);
      expect(dieselReport.isCompressionIgnition, isTrue);
      expect(dieselReport.isInspectionReady, isFalse);
      expect(dieselReport.notReadyCount, 2);
      expect(
        dieselReport.supportedMonitors.map((m) => m.nameTurkish),
        contains('Dizel Partikül Filtresi (DPF)'),
      );

      // Temiz benzinli araç: MIL OFF (0x00), Spark (0x07), tüm destekli monitörler hazır (D=0x00)
      final cleanSparkReport = ReadinessAndFreezeDecoder.decodeReadiness0101(
        const EcuPayload(
          ecuAddress: '7E8',
          bytes: [0x41, 0x01, 0x00, 0x07, 0x65, 0x00],
        ),
      );
      expect(cleanSparkReport, isNotNull);
      expect(cleanSparkReport!.milOn, isFalse);
      expect(cleanSparkReport.isCompressionIgnition, isFalse);
      expect(cleanSparkReport.isInspectionReady, isTrue);
      expect(cleanSparkReport.notReadyCount, 0);
    });

    test('Mod 02 Dondurulmuş Kare tetik kodu ve metrik değerlerini doğru çözer', () {
      final trigger = ReadinessAndFreezeDecoder.decodeFreezeFrameTriggerDtc(
        const EcuPayload(ecuAddress: '7E8', bytes: [0x42, 0x02, 0x00, 0x14, 0x00]),
      );
      expect(trigger, 'P1400');

      final emptyTrigger = ReadinessAndFreezeDecoder.decodeFreezeFrameTriggerDtc(
        const EcuPayload(ecuAddress: '7E8', bytes: [0x42, 0x02, 0x00, 0x00, 0x00]),
      );
      expect(emptyTrigger, isNull);

      // RPM = 2480 -> raw = 9920 = 0x26C0
      final rpm = ReadinessAndFreezeDecoder.decodeFreezeFrameMetric(
        const EcuPayload(ecuAddress: '7E8', bytes: [0x42, 0x0C, 0x00, 0x26, 0xC0]),
        PidDecoder.standardPids['010C']!,
      );
      expect(rpm, closeTo(2480, 0.5));

      // Coolant = 91 C -> 131 = 0x83
      final coolant = ReadinessAndFreezeDecoder.decodeFreezeFrameMetric(
        const EcuPayload(ecuAddress: '7E8', bytes: [0x42, 0x05, 0x00, 0x83]),
        PidDecoder.standardPids['0105']!,
      );
      expect(coolant, closeTo(91, 0.1));

      // Rail pressure = 820 bar -> raw = 8200 = 0x2008
      final rail = ReadinessAndFreezeDecoder.decodeFreezeFrameMetric(
        const EcuPayload(ecuAddress: '7E8', bytes: [0x42, 0x23, 0x00, 0x20, 0x08]),
        PidDecoder.standardPids['0123']!,
      );
      expect(rail, closeTo(820, 1));
    });
  });

  group('DtcKnowledgeService Türkçe Rehber ve Sıfır-API Çözümleme', () {
    const knowledge = DtcKnowledgeService();

    test('Türkiye kodlarını LPG ve Dizel bağlamıyla çözer', () {
      expect(knowledge.dictionarySize, greaterThanOrEqualTo(60));

      const lpgLinea = VehicleProfile(
        id: 'linea-lpg',
        make: 'Fiat',
        model: 'Linea',
        year: 2014,
        engineCode: '350A1000',
        engineName: '1.4 Fire',
        fuelType: FuelType.benzin,
        hasLpg: true,
        selectedEcu: 'Marelli',
      );
      final p0171 = knowledge.resolve('p0171', vehicle: lpgLinea);
      expect(p0171.isExactDatabaseMatch, isTrue);
      expect(p0171.titleTurkish, contains('Fakir'));
      expect(p0171.resolveVehicleNote(lpgLinea), contains('LPG'));

      const dieselC4 = VehicleProfile(
        id: 'c4-hdi',
        make: 'Citroën',
        model: 'C4',
        year: 2016,
        engineCode: 'DV6FD',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Bosch EDC17C60',
      );
      final p1400 = knowledge.resolve('P1400', vehicle: dieselC4);
      expect(p1400.isExactDatabaseMatch, isTrue);
      expect(p1400.resolveVehicleNote(dieselC4), contains('hortum'));

      // Türkçe karakter duyarsız arama
      final dpfMatches = knowledge.searchDictionary('partikul');
      expect(dpfMatches.map((e) => e.code), containsAll(['P2002', 'P2463']));
    });

    test('Sözlük dışı üretici/CAN kodlarını deterministik J2012 kurallarıyla açıklar', () {
      const vw = VehicleProfile(
        id: 'vw-golf',
        make: 'Volkswagen',
        model: 'Golf',
        year: 2018,
        engineCode: 'CZDA',
        engineName: '1.4 TSI',
        fuelType: FuelType.benzin,
        hasLpg: false,
        selectedEcu: 'Bosch MED17',
      );
      final p1298 = knowledge.resolve('P1298', vehicle: vw);
      expect(p1298.isExactDatabaseMatch, isFalse);
      expect(p1298.plainSummaryTurkish, contains('Volkswagen üreticiye özel'));
      expect(p1298.systemTurkish, contains('Yakıt ve Hava'));

      final u1100 = knowledge.resolve('U1100', vehicle: vw);
      expect(u1100.severity, DtcSeverity.critical);
      expect(u1100.systemTurkish, contains('CAN-Bus'));

      final c1405 = knowledge.resolve('C1405');
      expect(c1405.systemTurkish, contains('ABS/ESP'));
    });
  });

  group('LocalDatabase DTC Geçmişi ve İzolasyon Testleri', () {
    test('Tarama kaydı mükerrer üretmez, kalıcı kodu silmez, araç bazlı izoledir', () async {
      final db = LocalDatabase(
        databaseFactoryOverride: databaseFactoryFfiNoIsolate,
        customPath: inMemoryDatabasePath,
      );
      addTearDown(db.close);

      await db.upsertVehicle(
        id: 'v-a',
        make: 'Fiat',
        model: 'Egea',
        year: 2021,
        engineCode: '55280444',
        engineName: '1.6 Multijet',
        fuelType: 'Motorin',
        hasLpg: false,
        selectedEcu: 'EDC17C69',
        isActive: true,
      );
      await db.upsertVehicle(
        id: 'v-b',
        make: 'Honda',
        model: 'Civic',
        year: 2019,
        engineCode: 'R16B1',
        engineName: '1.6 i-VTEC',
        fuelType: 'Benzin',
        hasLpg: true,
        selectedEcu: 'Keihin',
      );

      await db.recordDtcScanBatch(
        vehicleId: 'v-a',
        entries: const [
          (code: 'P1400', status: 'active'),
          (code: 'P0299', status: 'pending'),
          (code: 'P2002', status: 'permanent'),
        ],
        freezeFrameJson: jsonEncode({'triggerDtcCode': 'P1400', 'rpm': 2400}),
      );
      // İkinci tarama aynı açık satırları çoğaltmamalı
      await db.recordDtcScanBatch(
        vehicleId: 'v-a',
        entries: const [(code: 'P1400', status: 'active')],
      );
      await db.recordDtcScanBatch(
        vehicleId: 'v-b',
        entries: const [(code: 'P0171', status: 'active')],
      );

      final historyA = await db.listVehicleDtcHistory('v-a');
      expect(historyA.length, 3);

      await db.markVehicleDtcsCleared('v-a');
      final afterClearA = await db.listVehicleDtcHistory('v-a');
      final p1400 = afterClearA.firstWhere((e) => e.code == 'P1400');
      final p0299 = afterClearA.firstWhere((e) => e.code == 'P0299');
      final p2002 = afterClearA.firstWhere((e) => e.code == 'P2002');
      expect(p1400.clearedAt, isNotNull);
      expect(p0299.clearedAt, isNotNull);
      expect(p2002.clearedAt, isNull); // Permanent kod temizlenmiş sayılmaz!

      // v-b geçmişi korunur; v-b silinince v-a geçmişi etkilenmez
      expect((await db.listVehicleDtcHistory('v-b')).length, 1);
      await db.deleteVehicleCompletely('v-b');
      expect((await db.listVehicleDtcHistory('v-b')), isEmpty);
      expect((await db.listVehicleDtcHistory('v-a')).length, 3);
    });
  });

  group('Sanal ELM327 Faz 4 Entegrasyon Testleri', () {
    test('Tam tarama (Mod 03/07/0A + 0101 + Mod 02) ve Mod 04 güvenli silme doğrulaması',
        () async {
      final engine = ObdProtocolEngine(logger: DiagnosticLogger());
      final customProfile = SimulatedVehicleProfile(
        archetype: VehicleSimArchetype.modernTurboDiesel,
        protocol: ObdProtocol.iso15765Can11Bit500,
        primaryEcuAddress: '7E8',
        vin: 'VF7LC9HBXJS123456',
        calibrationId: 'EDC17C60-96921401',
        batteryVoltage: 14.0,
        supportedPids: const {'0104', '0105', '010B', '010C', '010D', '0123'},
        initialActiveDtcs: const [
          DtcCode(code: 'P1400', status: DtcStatus.active, ecuAddress: '7E8'),
        ],
        initialPendingDtcs: const [
          DtcCode(code: 'P0299', status: DtcStatus.pending, ecuAddress: '7E8'),
        ],
        initialPermanentDtcs: const [
          DtcCode(code: 'P2002', status: DtcStatus.permanent, ecuAddress: '7E8'),
        ],
        isDieselCycle: true,
        supportedMonitorsMask: 0xEB,
        incompleteMonitorsMask: 0x40,
        baseRpm: 820,
        baseSpeedKmh: 0,
        coolantTempC: 89,
        intakeTempC: 35,
        ambientTempC: 20,
        throttlePct: 12,
        mafGramsPerSec: 9.2,
        mapKpa: 102,
        stftPct: 0,
        ltftPct: 0,
        railPressureBar: 310,
        freezeFrameRpm: 2520,
        freezeFrameSpeedKmh: 104,
        freezeFrameCoolantC: 92,
        freezeFrameLoadPct: 79,
        freezeFrameMapKpa: 185,
        freezeFrameRailBar: 880,
      );

      final sim = VirtualElm327Simulator(
        profile: customProfile,
        simulatedChannelType: ObdConnectionType.ble,
        chunkDelay: Duration.zero,
      );

      await engine.connectAndInitialize(
        transport: sim,
        device: const ObdDevice(
          id: 'sim-p4',
          name: 'Sim Faz 4',
          address: '00:11:22:33:44:77',
          connectionType: ObdConnectionType.ble,
        ),
      );

      final before = await engine.performFullDiagnosticScan();
      expect(before.activeDtcs.map((d) => d.code), ['P1400']);
      expect(before.pendingDtcs.map((d) => d.code), ['P0299']);
      expect(before.permanentDtcs.map((d) => d.code), ['P2002']);
      expect(before.readiness?.milOn, isTrue);
      expect(before.readiness?.isCompressionIgnition, isTrue);
      expect(before.freezeFrame?.triggerDtcCode, 'P1400');
      expect(before.freezeFrame?.rpm, closeTo(2520, 1));
      expect(before.freezeFrame?.speedKmh, closeTo(104, 1));
      expect(before.freezeFrame?.railPressureBar, closeTo(880, 1));

      expect(
        await engine.clearDtcs(
          clearAuthorization: ClearAuthorizationToken.issue(
            parkedIgnitionOnConfirmed: true,
            measuredRpm: 0,
          ),
        ),
        isTrue,
      );

      final after = await engine.performFullDiagnosticScan();
      expect(after.activeDtcs, isEmpty);
      expect(after.pendingDtcs, isEmpty);
      expect(after.permanentDtcs.map((d) => d.code), ['P2002']);
      expect(after.readiness?.milOn, isFalse);
      expect(after.freezeFrame, isNull);
      expect(after.readiness?.isInspectionReady, isFalse); // Sıfırlanan monitörler henüz bitmedi

      await engine.dispose();
      await sim.dispose();
    });

    test('resolveVehicleNote LPG/Motorin sızıntısı yapmaz ve normalizeTurkish aksanları çözer', () {
      final petrolNoLpg = VehicleProfile(
        id: 'p1',
        make: 'Fiat',
        model: 'Egea',
        year: 2021,
        engineCode: '350A',
        engineName: '1.4 Fire',
        fuelType: FuelType.benzin,
        hasLpg: false,
        selectedEcu: 'Marelli',
      );
      const entryWithNotes = DtcKnowledgeEntry(
        code: 'P0171',
        titleTurkish: 'Fakir Karışım',
        plainSummaryTurkish: 'Açıklama',
        systemTurkish: 'Yakıt',
        severity: DtcSeverity.moderate,
        canDriveSafely: true,
        drivingAdviceTurkish: 'Sakin kullanımla kontrol edin',
        commonCausesTurkish: ['Vakum kaçağı'],
        recommendedChecksTurkish: ['Hortum kontrolü'],
        lpgContextNoteTurkish: 'LPG ayarı gerekir',
        dieselContextNoteTurkish: 'Dizel notu',
      );

      expect(entryWithNotes.resolveVehicleNote(null), isNull);
      expect(entryWithNotes.resolveVehicleNote(petrolNoLpg), isNull);
      expect(
        entryWithNotes.resolveVehicleNote(
          petrolNoLpg.copyWith(hasLpg: true),
        ),
        'LPG ayarı gerekir',
      );
      expect(
        entryWithNotes.resolveVehicleNote(
          petrolNoLpg.copyWith(fuelType: FuelType.motorin),
        ),
        'Dizel notu',
      );

      expect(
        VehicleCatalogService.normalizeTurkish('Škoda Mégane'),
        'skoda megane',
      );
    });
  });
}
