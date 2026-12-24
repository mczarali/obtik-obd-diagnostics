import '../models/mode06_test_result.dart';
import 'iso_tp_reassembler.dart';

/// Mod 06 (SAE J1979 On-Board Monitoring) CAN yanıtlarını
/// insan tarafından okunabilir Türkçe bileşen test sonuçlarına dönüştürür.
class Mode06Decoder {
  static String _describeMonitor(int mid, int tid) {
    if (mid == 0x01 || mid == 0x02) {
      return 'O2 Sensör Testi (MID ${_hex2(mid)} / TID ${_hex2(tid)})';
    }
    if (mid == 0x21) {
      return 'Katalizör Verimlilik Monitörü (Banka 1)';
    }
    if (mid == 0x31) {
      return 'EGR / VVT Akış Testi';
    }
    if (mid >= 0x3A && mid <= 0x3D) {
      return 'EVAP Buharlaşma Sızdırmazlık Testi';
    }
    if (mid >= 0xA2 && mid <= 0xAF) {
      final cyl = mid - 0xA1;
      return 'Silindir $cyl Tekleme (Misfire) Sayacı';
    }
    if (mid == 0xA1) {
      return 'Genel Motor Tekleme İzleme';
    }
    return 'Bileşen İzleme Testi (MID ${_hex2(mid)} / TID ${_hex2(tid)})';
  }

  /// `46 <MID> <TID> <UAS> <ValHi> <ValLo> <MinHi> <MinLo> <MaxHi> <MaxLo>`
  /// (9 veri baytı + 0x46 = 10+ baytlık bloklar) yapısını çözümler.
  static List<Mode06TestResult> decodePayload(EcuPayload payload) {
    final bytes = payload.bytes;
    if (bytes.length < 10 || bytes[0] != 0x46) {
      return const <Mode06TestResult>[];
    }

    final results = <Mode06TestResult>[];
    var offset = 1;
    while (offset + 8 < bytes.length) {
      final mid = bytes[offset];
      final tid = bytes[offset + 1];
      final uas = bytes[offset + 2];
      final rawVal = (bytes[offset + 3] << 8) | bytes[offset + 4];
      final rawMin = (bytes[offset + 5] << 8) | bytes[offset + 6];
      final rawMax = (bytes[offset + 7] << 8) | bytes[offset + 8];
      offset += 9;

      final (scale, unit) = _unitAndScale(uas);
      final value = rawVal * scale;
      final minLimit = rawMin * scale;
      final maxLimit = rawMax * scale;
      final passed = value >= minLimit && value <= maxLimit;

      results.add(
        Mode06TestResult(
          ecuAddress: payload.ecuAddress,
          monitorIdHex: _hex2(mid),
          testIdHex: _hex2(tid),
          nameTurkish: _describeMonitor(mid, tid),
          value: value,
          minLimit: minLimit,
          maxLimit: maxLimit,
          unit: unit,
          passed: passed,
        ),
      );
    }

    return results;
  }

  static (double, String) _unitAndScale(int uas) {
    switch (uas) {
      case 0x0A:
        return (0.122, 'mV');
      case 0x10:
        return (1.0, 'ms');
      case 0x24:
        return (1.0, 'adet');
      case 0x29:
        return (0.01, 'kPa');
      case 0x30:
        return (0.01, '%');
      default:
        return (1.0, 'birim');
    }
  }

  static String _hex2(int b) =>
      (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase();
}
