import '../models/dtc_code.dart';
import '../models/obd_protocol.dart';
import 'iso_tp_reassembler.dart';

/// SAE J2012 standardına göre Mod 03 (Aktif), Mod 07 (Bekleyen) ve Mod 0A (Kalıcı)
/// arıza kodlarını hem CAN hem de ISO 9141 / KWP2000 çerçevelerinden çözer.
class DtcDecoder {
  static const List<String> _prefixes = ['P', 'C', 'B', 'U'];

  /// Birleştirilmiş ECU yükünden arıza kodlarını çıkarır.
  static List<DtcCode> decodePayload(
    EcuPayload payload, {
    required DtcStatus status,
    required ObdProtocol protocol,
  }) {
    final bytes = payload.bytes;
    if (bytes.isEmpty) return const [];

    final expectedModeByte = switch (status) {
      DtcStatus.active => 0x43,
      DtcStatus.pending => 0x47,
      DtcStatus.permanent => 0x4A,
    };

    if (bytes[0] != expectedModeByte) return const [];
    if (bytes.length < 2) return const [];

    final rest = bytes.sublist(1);
    final isCan = _isCanProtocol(protocol) || payload.ecuAddress.startsWith('7');

    // ISO 15765-4 CAN yanıtları: 43 <DTC Sayısı> <H1> <L1> <H2> <L2>...
    // Bazı ECU'lar çerçeve sonuna 0x00 doldurup rest.length'i çift yapabilir;
    // bu nedenle tek/çift uzunluk yerine CAN sayım baytı tutarlılığına bakılır.
    final hasCanCountByte = isCan &&
        rest.isNotEmpty &&
        rest[0] <= ((rest.length - 1) ~/ 2) &&
        rest[0] <= 12;
    final dataStartIndex = hasCanCountByte ? 1 : 0;
    final expectedCount =
        dataStartIndex == 1 ? rest[0] : (rest.length ~/ 2);

    final decoded = <DtcCode>[];
    for (var i = dataStartIndex;
        i + 1 < rest.length && decoded.length < expectedCount;
        i += 2) {
      final hi = rest[i];
      final lo = rest[i + 1];
      if (hi == 0x00 && lo == 0x00) continue; // Dolgu (padding) sıfırlarını atla

      final code = decodeTwoBytes(hi, lo);
      decoded.add(
        DtcCode(
          code: code,
          status: status,
          ecuAddress: payload.ecuAddress,
        ),
      );
    }

    return decoded;
  }

  /// İki baytlık ham J2012 verisini (ör. 0x14, 0x00) P1400 koduna dönüştürür.
  static String decodeTwoBytes(int hi, int lo) {
    final prefixIdx = (hi & 0xC0) >> 6;
    final prefix = _prefixes[prefixIdx];
    final d1 = (hi & 0x30) >> 4;
    final d2 = hi & 0x0F;
    final d3 = (lo & 0xF0) >> 4;
    final d4 = lo & 0x0F;

    return '$prefix'
        '${d1.toRadixString(16).toUpperCase()}'
        '${d2.toRadixString(16).toUpperCase()}'
        '${d3.toRadixString(16).toUpperCase()}'
        '${d4.toRadixString(16).toUpperCase()}';
  }

  static bool _isCanProtocol(ObdProtocol protocol) {
    switch (protocol) {
      case ObdProtocol.iso15765Can11Bit500:
      case ObdProtocol.iso15765Can29Bit500:
      case ObdProtocol.iso15765Can11Bit250:
      case ObdProtocol.iso15765Can29Bit250:
      case ObdProtocol.auto:
        return true;
      case ObdProtocol.saeJ1850Pwm:
      case ObdProtocol.saeJ1850Vpw:
      case ObdProtocol.iso9141_2:
      case ObdProtocol.iso14230Kwp5Baud:
      case ObdProtocol.iso14230KwpFast:
        return false;
    }
  }
}
