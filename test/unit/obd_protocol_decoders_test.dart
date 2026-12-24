import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/core/logging/turkish_error_formatter.dart';
import 'package:obtik/obd/models/dtc_code.dart';
import 'package:obtik/obd/models/obd_protocol.dart';
import 'package:obtik/obd/models/pid_definition.dart';
import 'package:obtik/obd/protocol/dtc_decoder.dart';
import 'package:obtik/obd/protocol/elm327_framer.dart';
import 'package:obtik/obd/protocol/iso_tp_reassembler.dart';
import 'package:obtik/obd/protocol/mode06_decoder.dart';
import 'package:obtik/obd/protocol/pid_decoder.dart';

void main() {
  group('PID Formül ve Çözümleyici Testleri', () {
    test('Standart PID formüllerini doğru hesaplar', () {
      expect(PidDecoder.standardPids['010C']!.evaluate([0x1A, 0xF8]), closeTo(1726.0, 0.01));
      expect(PidDecoder.standardPids['0105']!.evaluate([0x80]), closeTo(88.0, 0.01));
      expect(PidDecoder.standardPids['0106']!.evaluate([140]), closeTo(9.375, 0.01));
      expect(PidDecoder.standardPids['0110']!.evaluate([0x04, 0xB0]), closeTo(12.0, 0.01));
      expect(PidDecoder.standardPids['0123']!.evaluate([0x1A, 0x90]), closeTo(680.0, 0.01));
      expect(PidDecoder.standardPids['0178']!.evaluate([0x01, 0x12, 0x2A]), closeTo(425.0, 0.1));
    });

    test('Güvenli formül motoru geçersiz ifadelerde hata fırlatır', () {
      expect(() => PidFormulaEvaluator.evaluate('', [1]), throwsFormatException);
      expect(() => PidFormulaEvaluator.evaluate('A + Z', [1]), throwsFormatException);
      expect(PidFormulaEvaluator.evaluate('A / 0', [10]), 0.0);
    });

    test('Desteklenen PID bit maskesi doğru çözülür', () {
      final supported = PidDecoder.parseSupportedPidsBitmap(
        0x00,
        [0x41, 0x00, 0xBE, 0x1F, 0xA8, 0x13],
      );
      expect(supported.contains('0101'), isTrue);
      expect(supported.contains('0105'), isTrue);
      expect(supported.contains('010C'), isTrue);
      expect(supported.contains('0120'), isTrue);
    });
  });

  group('ELM327 Çerçeveleyici ve ISO-TP Birleştirici', () {
    test('Parçalanmış BLE/SPP bayt akışını ve yankıları temizler', () {
      final framer = Elm327Framer();
      final part1 = ascii.encode('010C\rSEARC');
      final part2 = ascii.encode('HING...\r7E8 04 41 ');
      final part3 = ascii.encode('0C 1A F8\r>');

      expect(framer.feed(part1, lastSentCommand: '010C'), isEmpty);
      expect(framer.feed(part2, lastSentCommand: '010C'), isEmpty);
      final frames = framer.feed(part3, lastSentCommand: '010C');

      expect(frames.length, 1);
      expect(frames.first.status, ElmFrameStatus.ok);
      expect(frames.first.lines, ['7E8 04 41 0C 1A F8']);
    });

    test('Hata durumlarını doğru sınıflandırır', () {
      final framer = Elm327Framer();
      expect(
        framer.feed(ascii.encode('NO DATA\r>')).first.status,
        ElmFrameStatus.noData,
      );
      expect(
        framer.feed(ascii.encode('BUFFER FULL\r>')).first.status,
        ElmFrameStatus.bufferFull,
      );
      expect(
        framer.feed(ascii.encode('BUS INIT: ...ERROR\r>')).first.status,
        ElmFrameStatus.busInitError,
      );
      expect(
        framer.feed(ascii.encode('CAN ERROR\r>')).first.status,
        ElmFrameStatus.canError,
      );
    });

    test('16+ çerçeve sarmalanmalı çoklu ISO-TP CAN mesajını eksiksiz birleştirir',
        () {
      // 116 baytlık yapay çoklu çerçeve (First Frame + 16 ardışık çerçeve)
      final lines = <String>[
        '7E8 10 74 49 04 01 41 42 43',
      ];
      for (var i = 1; i <= 16; i++) {
        final seqHex = (0x20 | (i & 0x0F)).toRadixString(16).toUpperCase();
        lines.add('7E8 $seqHex 44 45 46 47 48 49 4A');
      }
      final payloads = IsoTpReassembler.reassemble(lines);
      expect(payloads.length, 1);
      expect(payloads.first.bytes.length, 116);
    });

    test('ISO 9141-2 başlıklı çerçeveden sağlama toplamını temizler', () {
      final payloads = IsoTpReassembler.reassemble(['486B10410C1AF87D']);
      expect(payloads.length, 1);
      expect(payloads.first.ecuAddress, '10');
      expect(payloads.first.bytes, [0x41, 0x0C, 0x1A, 0xF8]);
    });
  });

  group('DTC Arıza Kodu Çözümleyici', () {
    test('CAN ve ISO 9141-2 arıza kodlarını P/C/B/U sınıflarıyla doğru çözer',
        () {
      final canPayloads = IsoTpReassembler.reassemble([
        '7E8 10 0B 43 04 14 00 40 35',
        '7E8 21 90 00 C1 00',
      ]);
      final canDtcs = DtcDecoder.decodePayload(
        canPayloads.first,
        status: DtcStatus.active,
        protocol: ObdProtocol.iso15765Can11Bit500,
      );
      expect(
        canDtcs.map((d) => d.code).toList(),
        ['P1400', 'C0035', 'B1000', 'U0100'],
      );

      final legacyPayloads = IsoTpReassembler.reassemble([
        '486B1043013500000000A1',
      ]);
      final legacyDtcs = DtcDecoder.decodePayload(
        legacyPayloads.first,
        status: DtcStatus.active,
        protocol: ObdProtocol.iso9141_2,
      );
      expect(legacyDtcs.map((d) => d.code).toList(), ['P0135']);
    });

    test('Çift uzunluklu CAN dolgulu DTC, sırasız ISO-TP, Mod 06, 8 yeni PID, 0906/090A ve Türkçe hatalar',
        () {
      // 1. Çift uzunluklu dolgulu CAN DTC (43 01 01 71 00 -> P0171)
      final paddedCan = DtcDecoder.decodePayload(
        const EcuPayload(
          ecuAddress: '7E8',
          bytes: [0x43, 0x01, 0x01, 0x71, 0x00],
        ),
        status: DtcStatus.active,
        protocol: ObdProtocol.iso15765Can11Bit500,
      );
      expect(paddedCan.map((d) => d.code).toList(), ['P0171']);

      // 2. Sırasız ISO-TP Consecutive Frame + Flow Control (0x30) atlama
      final reordered = IsoTpReassembler.reassemble([
        '7E8 10 0E 49 04 01 41 42 43',
        '7E8 30 00 00',
        '7E8 22 4A 4B',
        '7E8 21 44 45 46 47 48 49',
      ]);
      expect(reordered.length, 1);
      expect(reordered.first.bytes.length, 14);
      expect(ascii.decode(reordered.first.bytes.sublist(3)), 'ABCDEFGHIJK');

      // 3. Mod 06 test çözümleme (geçti, sınırda ve kaldı)
      final m06Pass = Mode06Decoder.decodePayload(
        const EcuPayload(
          ecuAddress: '7E8',
          bytes: [0x46, 0xA2, 0x0C, 0x24, 0x00, 0x02, 0x00, 0x00, 0x00, 0x14],
        ),
      );
      expect(m06Pass.length, 1);
      expect(m06Pass.first.passed, isTrue);
      expect(m06Pass.first.isMarginal, isTrue);
      final m06Fail = Mode06Decoder.decodePayload(
        const EcuPayload(
          ecuAddress: '7E8',
          bytes: [0x46, 0x21, 0x80, 0x30, 0x00, 0x10, 0x00, 0x32, 0x00, 0x64],
        ),
      );
      expect(m06Fail.first.passed, isFalse);

      // 4. 8 yeni standart PID
      expect(PidDecoder.standardPids['0103']!.evaluate([0x02]), 2.0);
      expect(PidDecoder.standardPids['011F']!.evaluate([0x03, 0x84]), 900.0);
      expect(PidDecoder.standardPids['0121']!.evaluate([0x00, 0x2A]), 42.0);
      expect(PidDecoder.standardPids['0131']!.evaluate([0x04, 0xD2]), 1234.0);
      expect(PidDecoder.standardPids['013C']!.evaluate([0x17, 0x70]), closeTo(560.0, 0.1));
      expect(PidDecoder.standardPids['0144']!.evaluate([0x80, 0x00]), closeTo(1.0, 0.01));
      expect(PidDecoder.standardPids['0149']!.evaluate([0xFF]), closeTo(100.0, 0.1));
      expect(PidDecoder.standardPids['014A']!.evaluate([0x80]), closeTo(50.2, 0.1));

      // 5. Mod 09 0906 CVN ve 090A ECU adı
      expect(
        PidDecoder.decodeCvnFromMode09([0x49, 0x06, 0x01, 0xA4, 0xC8, 0x19, 0x7E]),
        'A4C8197E',
      );
      expect(
        PidDecoder.decodeEcuNameFromMode09([
          0x49, 0x0A, 0x01, ...ascii.encode('ECM-EngineControl'),
        ]),
        'ECM-EngineControl',
      );

      // 6. ElmFrameStatus & TurkishErrorFormatter
      expect(ElmFrameStatus.noData.labelTurkish, contains('Veri Yok'));
      final fmt = TurkishErrorFormatter.format(
        PlatformException(code: 'CONNECT_TIMEOUT', message: 'timeout'),
      );
      expect(
        fmt,
        anyOf(contains('zaman aşımı'), contains('süresi doldu')),
      );
    });
  });
}
