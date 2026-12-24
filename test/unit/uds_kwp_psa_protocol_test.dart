import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/obd/models/adapter_capability_profile.dart';
import 'package:obtik/obd/models/ecu_scan_outcome.dart';
import 'package:obtik/obd/protocol/diagnostic_security_guard.dart';
import 'package:obtik/obd/protocol/ecu_directory_service.dart';
import 'package:obtik/obd/protocol/elm327_framer.dart';
import 'package:obtik/obd/protocol/iso_tp_reassembler.dart';
import 'package:obtik/obd/protocol/isotp_timing_config.dart';
import 'package:obtik/obd/protocol/kwp2000_dtc_decoder.dart';
import 'package:obtik/obd/protocol/scan_cancellation_token.dart';
import 'package:obtik/obd/protocol/service_diagnostics_engine.dart';
import 'package:obtik/obd/protocol/uds_dtc_decoder.dart';

void main() {
  group('ISO-TP >4095B, CAN FD SF, PSA 6xx Başlıkları ve Zamanlayıcılar', () {
    test('CAN FD Single Frame kaçışını (0x00 <LEN>) ve 32-bit First Frame (>4095B) kaçışını çözer', () {
      // CAN FD SF: 0x00 0x0A + 10 bayt veri
      final fdLines = [
        '7E8 00 0A 59 02 FF 04 01 62 89 14 00 00',
      ];
      final fdPayloads = IsoTpReassembler.reassemble(fdLines);
      expect(fdPayloads.length, 1);
      expect(fdPayloads.first.bytes.length, 10);
      expect(fdPayloads.first.bytes.first, 0x59);

      // 32-bit FF kaçışı: 10 00 00 00 10 04 (4100 bayt) -> başlangıç parçası 2 bayt + CF'ler
      final ffHeader = '7E8 10 00 00 00 00 10 59 02';
      final cf1 = '7E8 21 FF 04 01 62 89 14 00';
      final cf2 = '7E8 22 11 2F 01 71 00 09 55';
      final bigPayloads = IsoTpReassembler.reassemble([ffHeader, cf1, cf2]);
      expect(bigPayloads.length, 1);
      expect(bigPayloads.first.bytes.length, 16);
      expect(bigPayloads.first.bytes.sublist(0, 3), [0x59, 0x02, 0xFF]);
    });

    test('PSA 6xx 11-bit CAN başlıklarını (652, 688, 68D) ve 0x55/0xAA/0xFF dolgu temizliğini doğru işler', () {
      final lines = [
        '652100B5902FF900311',
        '652212FDF0087095555',
      ];
      final payloads = IsoTpReassembler.reassemble(lines);
      expect(payloads.length, 1);
      expect(payloads.first.ecuAddress, '652');
      expect(payloads.first.bytes.length, 11);
      expect(payloads.first.bytes.last, 0x09); // Sondaki 0x55 dolgu kesilmiş olmalı
    });

    test('ISO-TP STmin (ms ve µs) ve varsayılan N_As/N_Bs/N_Cr=1000ms çözümlemesi', () {
      const cfg = IsoTpTimingConfig();
      expect(cfg.nAsMs, 1000);
      expect(cfg.nBsMs, 1000);
      expect(cfg.nCrMs, 1000);
      expect(IsoTpTimingConfig.decodeStMinMicros(0x0A), 10000); // 10 ms
      expect(IsoTpTimingConfig.decodeStMinMicros(0xF1), 100); // 100 us
      expect(IsoTpTimingConfig.decodeStMinMicros(0xF9), 900); // 900 us
    });
  });

  group('UdsDtcDecoder — 0x19 (01/02/04/06/0A/15), Bitmask, FTB ve NRC', () {
    test('19 02 çözümlemesi (status & mask) != 0 kuralını uygular (== mask hatası yok)', () {
      // 2 DTC: P0401-62 (status 0x09: testFailed + confirmed) ve C0035-11 (status 0x04: pending)
      final payload = [0x59, 0x02, 0xFF, 0x04, 0x01, 0x62, 0x09, 0x40, 0x35, 0x11, 0x04];

      // Maske 0x08 (confirmed) -> status 0x09 eşleşmeli çünkü (0x09 & 0x08) != 0 (0x09 != 0x08 olsa bile!)
      final confirmedOnly = UdsDtcDecoder.decodeReportDtcByStatusMask(
        payload,
        ecuAddress: '7E8',
        requestedMask: 0x08,
      );
      expect(confirmedOnly.records.length, 1);
      expect(confirmedOnly.records.first.code, 'P0401');
      expect(confirmedOnly.records.first.ftbHex, '62');
      expect(confirmedOnly.records.first.fullCode, 'P0401-62');
      expect(confirmedOnly.records.first.statusFlags.testFailed, isTrue);
      expect(confirmedOnly.records.first.statusFlags.confirmedDtc, isTrue);

      // Maske 0x0C (pending | confirmed) -> her iki DTC de gelmeli
      final both = UdsDtcDecoder.decodeReportDtcByStatusMask(
        payload,
        ecuAddress: '7E8',
        requestedMask: 0x0C,
      );
      expect(both.records.map((r) => r.fullCode).toList(), ['P0401-62', 'C0035-11']);
    });

    test('19 01, 19 04 (bilinen + bilinmeyen ham hex DID) ve 19 06 sıfır halüsinasyonla çözülür', () {
      final countInfo = UdsDtcDecoder.decodeCountByStatusMask(
        [0x59, 0x01, 0xFF, 0x01, 0x00, 0x03],
      );
      expect(countInfo?.dtcCount, 3);
      expect(countInfo?.statusAvailabilityMask, 0xFF);

      // 19 04: 2 DID -> F40C (bilinen RPM: 1A F8 = 1726 RPM) + D123 (bilinmeyen OEM DID -> ham hex!)
      final snap = UdsDtcDecoder.decodeSnapshotByDtc(
        [0x59, 0x04, 0x04, 0x01, 0x62, 0x89, 0x01, 0x02, 0xF4, 0x0C, 0x1A, 0xF8, 0xD1, 0x23, 0xAA, 0xBB],
      );
      expect(snap.length, 1);
      expect(snap.first.recordNumber, 1);
      expect(snap.first.dids.first.didHex, 'F40C');
      expect(snap.first.dids.first.isVerifiedKnown, isTrue);
      expect(snap.first.dids.first.formattedValue, contains('1726'));
      expect(snap.first.dids.last.didHex, 'D123');
      expect(snap.first.dids.last.isVerifiedKnown, isFalse);
      expect(snap.first.dids.last.rawHex, 'AA BB');

      // 19 06: Extended data ham hex + kayıt numarası
      final ext = UdsDtcDecoder.decodeExtendedDataByDtc(
        [0x59, 0x06, 0x04, 0x01, 0x62, 0x89, 0x01, 0x05, 0x02, 0x0A],
      );
      expect(ext.length, 1);
      expect(ext.first.recordNumber, 1);
      expect(ext.first.rawHex, '05 02 0A');
    });

    test('NRC 0x78 ResponsePending ve SGW/SFD (0x33/0x34/0x22) doğru sınıflandırılır', () {
      final nrc78 = UdsDtcDecoder.tryDecodeNegativeResponse([0x7F, 0x19, 0x78]);
      expect(nrc78?.isResponsePending, isTrue);

      for (final sgwCode in [0x33, 0x34, 0x22]) {
        final nrc = UdsDtcDecoder.tryDecodeNegativeResponse([0x7F, 0x14, sgwCode]);
        expect(nrc?.isSecurityGatewayLock, isTrue);
        expect(nrc?.messageTurkish, isNotEmpty);
      }
    });
  });

  group('Kwp2000DtcDecoder — 0x57 / 0x58 3-Bayt Ayrımı ve PSA Dolgu (Padding) Koruması', () {
    test('58 yanıtını 3 baytlık (2B DTC + 1B KWP Status) çözer ve 0x00/0x55/0xAA/0xFF dolgusunu DTC saymaz', () {
      // count=2, 2 gerçek kayıt + sonda 0x55, 0xAA, 0xFF, 0x00 dolguları
      final payload58 = [
        0x58, 0x02,
        0x14, 0x00, 0x60, // P1400
        0x04, 0x01, 0xE0, // P0401
        0x55, 0x55, 0x55, // PSA padding
        0xAA, 0xAA, 0xAA, // padding
        0xFF, 0xFF, 0xFF, // padding
        0x00, 0x00, 0x00, // padding
      ];
      final res58 = Kwp2000DtcDecoder.decodeResponse(
        payload58,
        ecuAddress: '688',
      );
      expect(res58.protocolSource, DiagnosticProtocolSource.kwp2000_0x18);
      expect(res58.records.map((r) => r.code).toList(), ['P1400', 'P0401']);
      expect(res58.records.first.statusByte, 0x60);

      // count=5 ama sonda 3 tane padding varsa yine de padding kayıtları elenmeli
      final inflatedCount = [
        0x57, 0x04,
        0x01, 0x71, 0x60, // P0171
        0x55, 0x55, 0x55,
        0xAA, 0xAA, 0xAA,
        0xFF, 0xFF, 0xFF,
      ];
      final res57 = Kwp2000DtcDecoder.decodeResponse(
        inflatedCount,
        ecuAddress: '688',
      );
      expect(res57.protocolSource, DiagnosticProtocolSource.kwp2000_0x17);
      expect(res57.records.map((r) => r.code).toList(), ['P0171']);
    });
  });

  group('EcuDirectoryService & ServiceDiagnosticsEngine — PSA ATFC, KWP-over-CAN, ATST ve İptal', () {
    test('VIN WMI tahmini PSA (VF7/VF3) tanır; bilinmeyen araçta 11-bit kör tarama yapmaz', () {
      expect(EcuDirectoryService.guessBrandFromVin('VF7LC9HBXJS123456'), 'PSA');
      expect(EcuDirectoryService.guessBrandFromVin('WVWZZZ1JZ4W001234'), 'VAG');

      final psaTargets = EcuDirectoryService.targetsForVehicle(
        brand: 'Citroën',
        vin: 'VF7LC9HBXJS123456',
      );
      expect(psaTargets.any((e) => e.txId == '752' && e.rxId == '652' && e.requiresManualFlowControl), isTrue);
      expect(psaTargets.any((e) => e.txId == '6A8' && e.rxId == '688' && e.requiresManualFlowControl), isTrue);

      final unknownTargets = EcuDirectoryService.targetsForVehicle(brand: null, vin: null);
      // Yalnızca güvenli 7E0-7E7 çekirdeği
      expect(unknownTargets.length, lessThanOrEqualTo(8));
      expect(unknownTargets.every((e) => e.txId.startsWith('7E')), isTrue);
    });

    test('RX != TX+8 PSA modülünde otomatik ATFC SM 1 uygular, bitişte ATFC SM 0 + ATCRA + ATSH 7DF temizler, 10 03 göndermez', () async {
      final commands = <String>[];
      final engine = ServiceDiagnosticsEngine();
      final pic18Profile = AdapterCapabilityProfile.syntheticForClass(
        AdapterHardwareClass.pic18FullCommandSet,
      );

      final outcome = await engine.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'psa_bsi',
          nameTurkish: 'BSI Gövde Kontrol',
          txId: '752',
          rxId: '652',
          platformTag: 'PSA CAN2004/2010',
        ),
        adapterProfile: pic18Profile,
        sendCommand: (cmd) async {
          commands.add(cmd);
          if (cmd.startsWith('AT')) {
            return const ElmFrame(rawText: 'OK', lines: ['OK'], status: ElmFrameStatus.ok);
          }
          if (cmd == '1901FF') {
            return const ElmFrame(rawText: '652 06 59 01 FF 01 00 01', lines: ['652 06 59 01 FF 01 00 01'], status: ElmFrameStatus.ok);
          }
          if (cmd == '1902FF') {
            return const ElmFrame(
              rawText: '652 10 0B 59 02 FF 90 03 11\r652 21 2F DF 00 87 09 55 55',
              lines: ['652 10 0B 59 02 FF 90 03 11', '652 21 2F DF 00 87 09 55 55'],
              status: ElmFrameStatus.ok,
            );
          }
          if (cmd.startsWith('1904') || cmd.startsWith('1906')) {
            return const ElmFrame(rawText: 'NO DATA', lines: [], status: ElmFrameStatus.noData);
          }
          return const ElmFrame(rawText: 'NO DATA', lines: [], status: ElmFrameStatus.noData);
        },
      );

      expect(outcome.state, EcuScanOutcomeState.faultsFound);
      expect(outcome.dtcs.map((d) => d.fullCode).toList(), ['B1003-11', 'U1F00-87']);
      expect(commands, containsAllInOrder(['ATSH 752', 'ATCRA 652', 'ATFC SH 752', 'ATFC SD 30 00 00', 'ATFC SM 1']));
      // Temizlik zorunlu
      expect(commands, containsAllInOrder(['ATFC SM 0', 'ATCRA', 'ATSH 7DF']));
      // Zararsız keşif: 10 03 kesinlikle gönderilmemiş olmalı
      expect(commands.any((c) => c.replaceAll(' ', '') == '1003'), isFalse);
    });

    test('restrictedClone adaptörde RX != TX+8 modülünde bozuk okuma yerine AdapterLimitation döner', () async {
      final engine = ServiceDiagnosticsEngine();
      final cloneProfile = AdapterCapabilityProfile.syntheticForClass(
        AdapterHardwareClass.restrictedClone,
      );

      final outcome = await engine.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'psa_bsi',
          nameTurkish: 'BSI Gövde Kontrol',
          txId: '752',
          rxId: '652',
          platformTag: 'PSA CAN2004/2010',
        ),
        adapterProfile: cloneProfile,
        sendCommand: (_) async => const ElmFrame(rawText: '?', lines: [], status: ElmFrameStatus.unknownCommand),
      );

      expect(outcome.state, EcuScanOutcomeState.adapterLimitation);
      expect(outcome.messageTurkish, contains('manuel akış kontrolü'));
    });

    test('Senaryo D: UDS 0x19 -> NRC 0x11 dönen PSA CAN modülünde otomatik KWP2000 18/17 yedeğine düşer', () async {
      final engine = ServiceDiagnosticsEngine();
      final pic18Profile = AdapterCapabilityProfile.syntheticForClass(
        AdapterHardwareClass.pic18FullCommandSet,
      );

      final outcome = await engine.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'psa_ecm_kwp',
          nameTurkish: 'PSA Motor (KWP-CAN)',
          txId: '6A8',
          rxId: '688',
          platformTag: 'PSA CAN2004',
        ),
        adapterProfile: pic18Profile,
        sendCommand: (cmd) async {
          if (cmd.startsWith('AT')) {
            return const ElmFrame(rawText: 'OK', lines: ['OK'], status: ElmFrameStatus.ok);
          }
          if (cmd.startsWith('19')) {
            return const ElmFrame(rawText: '688 03 7F 19 11', lines: ['688 03 7F 19 11'], status: ElmFrameStatus.ok);
          }
          if (cmd == '1802FF00') {
            return const ElmFrame(
              rawText: '688 10 08 58 02 14 00 60 04\r688 21 01 E0 55 55 55 55 55',
              lines: ['688 10 08 58 02 14 00 60 04', '688 21 01 E0 55 55 55 55 55'],
              status: ElmFrameStatus.ok,
            );
          }
          return const ElmFrame(rawText: 'NO DATA', lines: [], status: ElmFrameStatus.noData);
        },
      );

      expect(outcome.state, EcuScanOutcomeState.faultsFound);
      expect(outcome.protocolSource, DiagnosticProtocolSource.kwp2000_0x18);
      expect(outcome.dtcs.map((d) => d.code).toList(), ['P1400', 'P0401']);
    });

    test('Yanıt vermeyen modül asla VerifiedClean değil NoResponseTimeout döner; iptal temiz sonlandırır', () async {
      final engine = ServiceDiagnosticsEngine();
      final token = ScanCancellationToken();

      final noResp = await engine.scanSingleEcu(
        target: const EcuTargetDefinition(
          id: 'psa_abs',
          nameTurkish: 'ABS/ESP',
          txId: '6AD',
          rxId: '68D',
        ),
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(AdapterHardwareClass.stnGenuine),
        cancellationToken: token,
        sendCommand: (cmd) async {
          if (cmd.startsWith('AT')) {
            return const ElmFrame(rawText: 'OK', lines: ['OK'], status: ElmFrameStatus.ok);
          }
          return const ElmFrame(rawText: 'NO DATA', lines: [], status: ElmFrameStatus.noData);
        },
      );
      expect(noResp.state, EcuScanOutcomeState.noResponseTimeout);
      expect(noResp.state, isNot(EcuScanOutcomeState.verifiedClean));

      // Fiziksel 0x14 silme: SGW 7F 14 33 reddedilen ECU asla "temizlendi" gösterilemez
      final clearToken = ClearAuthorizationToken.issue(
        parkedIgnitionOnConfirmed: true,
        measuredRpm: 0,
      );
      var activeTx = '7DF';
      final clearResults = await engine.clearDtcsPhysically(
        targets: const [
          EcuTargetDefinition(id: 'ecm', nameTurkish: 'Motor ECU', txId: '7E0', rxId: '7E8'),
          EcuTargetDefinition(id: 'sgw_bcm', nameTurkish: 'BCM', txId: '760', rxId: '768'),
        ],
        authorization: clearToken,
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(AdapterHardwareClass.stnGenuine),
        sendCommand: (cmd) async {
          if (cmd.startsWith('ATSH ')) {
            activeTx = cmd.substring(5).trim();
            return const ElmFrame(rawText: 'OK', lines: ['OK'], status: ElmFrameStatus.ok);
          }
          if (cmd.startsWith('AT')) {
            return const ElmFrame(rawText: 'OK', lines: ['OK'], status: ElmFrameStatus.ok);
          }
          if (cmd == '14FFFFFF') {
            if (activeTx == '7E0') {
              return const ElmFrame(rawText: '7E8 01 54', lines: ['7E8 01 54'], status: ElmFrameStatus.ok);
            }
            return const ElmFrame(rawText: '768 03 7F 14 33', lines: ['768 03 7F 14 33'], status: ElmFrameStatus.ok);
          }
          return const ElmFrame(rawText: 'NO DATA', lines: [], status: ElmFrameStatus.noData);
        },
      );
      expect(clearResults.length, 2);
      expect(clearResults[0].cleared, isTrue);
      expect(clearResults[1].cleared, isFalse);
      expect(clearResults[1].nrcCode, 0x33);
      expect(clearResults[1].statusLabelTurkish, contains('SGW'));
    });

    test('NRC 0x78 ResponsePending ara yanıtı hata sayılmaz, nihai 59 02 cevabını çözer', () async {
      final engine = ServiceDiagnosticsEngine();
      final outcome = await engine.scanSingleEcu(
        target: const EcuTargetDefinition(id: 'ecm', nameTurkish: 'Motor', txId: '7E0', rxId: '7E8'),
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(AdapterHardwareClass.pic18FullCommandSet),
        readSnapshotsAndExtended: false,
        sendCommand: (cmd) async {
          if (cmd.startsWith('AT')) {
            return const ElmFrame(rawText: 'OK', lines: ['OK'], status: ElmFrameStatus.ok);
          }
          if (cmd == '1901FF') {
            return const ElmFrame(rawText: '7E8 06 59 01 FF 01 00 01', lines: ['7E8 06 59 01 FF 01 00 01'], status: ElmFrameStatus.ok);
          }
          if (cmd == '1902FF') {
            return const ElmFrame(
              rawText: '7E8 03 7F 19 78\r7E8 07 59 02 FF 04 01 62 89',
              lines: ['7E8 03 7F 19 78', '7E8 07 59 02 FF 04 01 62 89'],
              status: ElmFrameStatus.ok,
            );
          }
          return const ElmFrame(rawText: 'NO DATA', lines: [], status: ElmFrameStatus.noData);
        },
      );
      expect(outcome.state, EcuScanOutcomeState.faultsFound);
      expect(outcome.dtcs.map((d) => d.fullCode).toList(), ['P0401-62']);
    });

    test('Bozuk veya 59 02 olmayan (örn. 41 0C / kesik 7F 19) yanıtta ASLA verifiedClean (Temiz) döndürülmez', () async {
      final malformed = UdsDtcDecoder.decodeReportDtcByStatusMask(
        const [0x41, 0x0C, 0x00, 0x00],
        ecuAddress: '7E8',
      );
      expect(malformed.isValidPositiveResponse, isFalse);

      final engine = ServiceDiagnosticsEngine();
      final outcome = await engine.scanSingleEcu(
        target: const EcuTargetDefinition(id: 'ecm', nameTurkish: 'Motor', txId: '7E0', rxId: '7E8'),
        adapterProfile: AdapterCapabilityProfile.syntheticForClass(AdapterHardwareClass.pic18FullCommandSet),
        readSnapshotsAndExtended: false,
        sendCommand: (cmd) async {
          if (cmd.startsWith('AT')) {
            return const ElmFrame(rawText: 'OK', lines: ['OK'], status: ElmFrameStatus.ok);
          }
          if (cmd == '1901FF') {
            return const ElmFrame(rawText: '7E8 06 59 01 FF 01 00 00', lines: ['7E8 06 59 01 FF 01 00 00'], status: ElmFrameStatus.ok);
          }
          if (cmd == '1902FF') {
            return const ElmFrame(rawText: '7E8 04 41 0C 00 00', lines: ['7E8 04 41 0C 00 00'], status: ElmFrameStatus.ok);
          }
          return const ElmFrame(rawText: 'NO DATA', lines: [], status: ElmFrameStatus.noData);
        },
      );
      expect(outcome.state, isNot(EcuScanOutcomeState.verifiedClean));
      expect(outcome.state, EcuScanOutcomeState.unsupportedNrc);
    });
  });
}
