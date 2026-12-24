import '../models/pid_definition.dart';
import '../models/readiness_status.dart';
import 'dtc_decoder.dart';
import 'iso_tp_reassembler.dart';
import 'pid_decoder.dart';

/// Mod 01 PID 01 (MIL ve Emisyon Hazırlık Monitörleri) ile
/// Mod 02 (Dondurulmuş Kare / Freeze Frame) yüklerini çözümler.
class ReadinessAndFreezeDecoder {
  static const List<String> _sparkMonitorNames = [
    'Katalitik Konvertör',
    'Isıtmalı Katalizör',
    'Buharlaşma Sistemi (EVAP)',
    'İkincil Hava Sistemi',
    'Klima Soğutucu Monitörü',
    'Oksijen (Lambda) Sensörü',
    'Oksijen Sensörü Isıtıcısı',
    'EGR / VVT Sistemi',
  ];

  static const List<String> _dieselMonitorNames = [
    'NMHC Katalizör (DOC)',
    'NOx / SCR Son İşlem',
    'Yedek İzleme Kanalı',
    'Takviye (Turbo) Basınç Sistemi',
    'Yedek Emisyon Kanalı',
    'Egzoz Gazı Sensörü',
    'Dizel Partikül Filtresi (DPF)',
    'EGR ve/veya VVT Sistemi',
  ];

  /// Mod 01 PID 01 (41 01 A B C D) yanıtını çözümler.
  static ImReadinessReport? decodeReadiness0101(EcuPayload payload) {
    final bytes = payload.bytes;
    if (bytes.length < 6 || bytes[0] != 0x41 || bytes[1] != 0x01) {
      return null;
    }

    final byteA = bytes[2];
    final byteB = bytes[3];
    final byteC = bytes[4];
    final byteD = bytes[5];

    final milOn = (byteA & 0x80) != 0;
    final dtcCount = byteA & 0x7F;
    final isDiesel = (byteB & 0x08) != 0;

    final monitors = <ReadinessMonitorItem>[
      ReadinessMonitorItem(
        nameTurkish: 'Tekleme (Misfire) İzleme',
        supported: (byteB & 0x01) != 0,
        completed: (byteB & 0x01) != 0 && (byteB & 0x10) == 0,
        isContinuous: true,
      ),
      ReadinessMonitorItem(
        nameTurkish: 'Yakıt Sistemi İzleme',
        supported: (byteB & 0x02) != 0,
        completed: (byteB & 0x02) != 0 && (byteB & 0x20) == 0,
        isContinuous: true,
      ),
      ReadinessMonitorItem(
        nameTurkish: 'Kapsamlı Bileşenler',
        supported: (byteB & 0x04) != 0,
        completed: (byteB & 0x04) != 0 && (byteB & 0x40) == 0,
        isContinuous: true,
      ),
    ];

    final names = isDiesel ? _dieselMonitorNames : _sparkMonitorNames;
    for (var bit = 0; bit < 8; bit++) {
      final mask = 1 << bit;
      final supported = (byteC & mask) != 0;
      if (!supported) continue;
      final incomplete = (byteD & mask) != 0;
      monitors.add(
        ReadinessMonitorItem(
          nameTurkish: names[bit],
          supported: true,
          completed: !incomplete,
          isContinuous: false,
        ),
      );
    }

    return ImReadinessReport(
      milOn: milOn,
      confirmedDtcCount: dtcCount,
      isCompressionIgnition: isDiesel,
      monitors: monitors,
      ecuAddress: payload.ecuAddress,
    );
  }

  /// Mod 02 PID 02 (`42 02 <FrameNo> <HI> <LO>`) yanıtından arıza tetik kodunu çözer.
  static String? decodeFreezeFrameTriggerDtc(EcuPayload payload) {
    final bytes = payload.bytes;
    if (bytes.length < 4 || bytes[0] != 0x42 || bytes[1] != 0x02) {
      return null;
    }
    // Standart SAE J1979 42 02 00 <HI> <LO>, bazı eski ECU'lar 42 02 <HI> <LO> döner.
    final hiIdx = bytes.length >= 5 ? 3 : 2;
    final hi = bytes[hiIdx];
    final lo = bytes[hiIdx + 1];
    if (hi == 0x00 && lo == 0x00) return null;
    return DtcDecoder.decodeTwoBytes(hi, lo);
  }

  /// Mod 02 PID değerini (`42 <PID> <FrameNo> <A> [B...]`) standart PID tanımıyla çözer.
  static double? decodeFreezeFrameMetric(
    EcuPayload payload,
    PidDefinition standardMode01Def,
  ) {
    final bytes = payload.bytes;
    final expectedPid = int.parse(standardMode01Def.pidHex, radix: 16);
    if (bytes.length < 3 || bytes[0] != 0x42 || bytes[1] != expectedPid) {
      return null;
    }

    // Frame byte'ını (index 2) atlayarak Mod 01 düzenine (41 <PID> <A>...) çevir.
    final dataStart = bytes.length - 3 >= standardMode01Def.minBytes ? 3 : 2;
    final normalized = EcuPayload(
      ecuAddress: payload.ecuAddress,
      bytes: [0x41, expectedPid, ...bytes.sublist(dataStart)],
    );
    return PidDecoder.decodePidPayload(normalized, standardMode01Def)?.value;
  }
}
