import '../models/ecu_scan_outcome.dart';
import '../models/uds_dtc_models.dart';
import 'dtc_decoder.dart';

/// KWP2000 (ISO 14230 / PSA KWP2000-over-CAN) arıza okuma sonucu.
class Kwp2000DtcResult {
  const Kwp2000DtcResult({
    required this.protocolSource,
    required this.reportedCount,
    required this.records,
  });

  final DiagnosticProtocolSource protocolSource;
  final int reportedCount;
  final List<UdsDtcRecord> records;
}

/// KWP2000 `0x17` (yanıt `0x57`) ve `0x18` (yanıt `0x58`) ayrı 3-baytlık kayıt ayrıştırıcısı.
///
/// KRİTİK FARK:
/// - UDS `0x59 0x02` her DTC'yi 4 bayt (2B DTC + 1B FTB + 1B Status) kodlar.
/// - KWP2000 `0x57`/`0x58` her DTC'yi **3 bayt (2B DTC + 1B KWP Status)** kodlar.
/// - PSA ECU'larının çerçeve sonuna eklediği `0x00`, `0x55`, `0xAA`, `0xFF` dolgu baytları
///   `count` baytı + gerçek ISO-TP payload uzunluğu + dolgu filtresi ile kesinlikle elenir.
class Kwp2000DtcDecoder {
  const Kwp2000DtcDecoder._();

  static const Set<int> _paddingBytes = {0x00, 0x55, 0xAA, 0xFF};

  static bool _isPaddingTriplet(int hi, int lo, int st) {
    if (hi == 0x00 && lo == 0x00) return true;
    if (hi == lo && lo == st && _paddingBytes.contains(hi)) return true;
    return false;
  }

  /// `0x57` (ReadStatusOfDTC) veya `0x58` (ReadDTCByStatus) yanıtını 3-baytlık kayıtlarla çözer.
  static Kwp2000DtcResult decodeResponse(
    List<int> bytes, {
    required String ecuAddress,
  }) {
    if (bytes.length < 2 || (bytes[0] != 0x57 && bytes[0] != 0x58)) {
      return const Kwp2000DtcResult(
        protocolSource: DiagnosticProtocolSource.kwp2000_0x18,
        reportedCount: 0,
        records: [],
      );
    }

    final source = bytes[0] == 0x57
        ? DiagnosticProtocolSource.kwp2000_0x17
        : DiagnosticProtocolSource.kwp2000_0x18;
    final reportedCount = bytes[1] & 0xFF;

    // Gerçek payload uzunluğundan sığabilecek maksimum 3-bayt kayıt sayısı
    final maxRecordsByPayload = (bytes.length - 2) ~/ 3;
    final effectiveLimit = reportedCount < maxRecordsByPayload
        ? reportedCount
        : maxRecordsByPayload;

    final records = <UdsDtcRecord>[];
    final seen = <String>{};

    for (var idx = 0; idx < effectiveLimit; idx++) {
      final base = 2 + (idx * 3);
      final hi = bytes[base] & 0xFF;
      final lo = bytes[base + 1] & 0xFF;
      final kwpStatus = bytes[base + 2] & 0xFF;

      // PSA/OEM çerçeve sonu dolgu baytlarını (0x00, 0x55, 0xAA, 0xFF) asla DTC sayma
      if (_isPaddingTriplet(hi, lo, kwpStatus)) {
        continue;
      }

      final code = DtcDecoder.decodeTwoBytes(hi, lo);
      final dedupKey = '$ecuAddress:$code:$kwpStatus';
      if (!seen.add(dedupKey)) continue;

      records.add(
        UdsDtcRecord(
          code: code,
          ecuAddress: ecuAddress,
          protocolSource: source,
          statusByte: kwpStatus,
          rawDtcBytes: [hi, lo],
        ),
      );
    }

    return Kwp2000DtcResult(
      protocolSource: source,
      reportedCount: reportedCount,
      records: List.unmodifiable(records),
    );
  }
}
