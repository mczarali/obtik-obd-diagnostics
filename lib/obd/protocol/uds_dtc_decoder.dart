import '../models/ecu_scan_outcome.dart';
import '../models/uds_dtc_models.dart';
import 'dtc_decoder.dart';

/// 19 02 / 19 0A / 19 15 ayrıştırma sonucu.
class UdsDtcListResult {
  const UdsDtcListResult({
    required this.statusAvailabilityMask,
    required this.records,
    this.isValidPositiveResponse = true,
  });

  final int statusAvailabilityMask;
  final List<UdsDtcRecord> records;
  final bool isValidPositiveResponse;
}

/// Doğrulanmış DID tanımlayıcısı (sıfır halüsinasyon: listede olmayan DID ham hex kalır).
class VerifiedDidSpec {
  const VerifiedDidSpec({
    required this.didHex,
    required this.labelTurkish,
    required this.byteLength,
    required this.formatter,
  });

  final String didHex;
  final String labelTurkish;
  final int byteLength;
  final String Function(List<int> rawBytes) formatter;
}

/// ISO 14229-1 UDS 0x19 (01/02/04/06/0A/15) 3-bayt DTC + FTB + 8-bit durum +
/// Snapshot + Extended Data + NRC (0x78, SGW 0x33/0x34/0x22) çözümleyicisi.
class UdsDtcDecoder {
  const UdsDtcDecoder._();

  /// Standart OBD-II eşdeğeri doğrulanmış UDS Snapshot DID tanımları.
  /// Bu listede (veya SQLite/ODX kataloğunda) bulunmayan üretici DID'leri
  /// kesinlikle tahmin edilmez, ham hex olarak sunulur.
  static final Map<String, VerifiedDidSpec> standardVerifiedDids = {
    'F405': VerifiedDidSpec(
      didHex: 'F405',
      labelTurkish: 'Motor Soğutma Suyu',
      byteLength: 1,
      formatter: (b) => '${b[0] - 40} °C',
    ),
    'F40C': VerifiedDidSpec(
      didHex: 'F40C',
      labelTurkish: 'Motor Devri',
      byteLength: 2,
      formatter: (b) => '${(((b[0] << 8) | b[1]) / 4).round()} RPM',
    ),
    'F40D': VerifiedDidSpec(
      didHex: 'F40D',
      labelTurkish: 'Araç Hızı',
      byteLength: 1,
      formatter: (b) => '${b[0]} km/s',
    ),
    'F442': VerifiedDidSpec(
      didHex: 'F442',
      labelTurkish: 'Kontrol Modülü Voltajı',
      byteLength: 2,
      formatter: (b) =>
          '${(((b[0] << 8) | b[1]) / 1000.0).toStringAsFixed(2)} V',
    ),
    'F404': VerifiedDidSpec(
      didHex: 'F404',
      labelTurkish: 'Hesaplanan Motor Yükü',
      byteLength: 1,
      formatter: (b) => '%${((b[0] * 100) / 255).round()}',
    ),
    'F40B': VerifiedDidSpec(
      didHex: 'F40B',
      labelTurkish: 'Emme Manifoldu Basıncı (MAP)',
      byteLength: 1,
      formatter: (b) => '${b[0]} kPa',
    ),
  };

  /// UDS `7F <SID> <NRC>` negatif yanıtını ayrıştırır ve Türkçe teşhis mesajına çevirir.
  static UdsNrcInfo? tryDecodeNegativeResponse(List<int> bytes) {
    if (bytes.length < 3 || bytes[0] != 0x7F) return null;
    final rejectedSid = bytes[1] & 0xFF;
    final nrc = bytes[2] & 0xFF;

    final (name, msgTr) = switch (nrc) {
      0x11 => (
          'serviceNotSupported',
          'Modül bu UDS servisini desteklemiyor (NRC 0x11).',
        ),
      0x12 => (
          'subFunctionNotSupported',
          'İstenen alt fonksiyon bu ECU tarafından desteklenmiyor (NRC 0x12).',
        ),
      0x13 => (
          'incorrectMessageLengthOrInvalidFormat',
          'İstek uzunluğu veya biçimi ECU tarafından geçersiz sayıldı (NRC 0x13).',
        ),
      0x22 => (
          'conditionsNotCorrect',
          'Güvenlik Geçidi veya ECU koşulları uygun değil (kontak/motor durumu veya geçit kilidi — NRC 0x22).',
        ),
      0x31 => (
          'requestOutOfRange',
          'İstenen kayıt veya veri tanımlayıcısı kapsam dışı (NRC 0x31).',
        ),
      0x33 => (
          'securityAccessDenied',
          'Güvenlik Geçidi (SGW/SFD) tespit edildi: Arıza detayları salt-okunur okundu, yazma/silme yetki gerektirir (NRC 0x33).',
        ),
      0x34 => (
          'authenticationRequired',
          'Güvenlik Geçidi (SFD2/SGW) kimlik doğrulaması gerekli: Yazma/silme yetki gerektirir (NRC 0x34).',
        ),
      0x78 => (
          'requestCorrectlyReceivedResponsePending',
          'ECU veriyi hazırlıyor, P2* süresince yanıt bekleniyor (NRC 0x78).',
        ),
      0x7E => (
          'subFunctionNotSupportedInActiveSession',
          'Alt fonksiyon varsayılan oturumda desteklenmiyor (NRC 0x7E).',
        ),
      0x7F => (
          'serviceNotSupportedInActiveSession',
          'Servis varsayılan oturumda desteklenmiyor (NRC 0x7F).',
        ),
      _ => (
          'nrc_0x${nrc.toRadixString(16).toUpperCase().padLeft(2, '0')}',
          'ECU negatif yanıt döndü (NRC 0x${nrc.toRadixString(16).toUpperCase().padLeft(2, '0')}).',
        ),
    };

    return UdsNrcInfo(
      rejectedSid: rejectedSid,
      nrcCode: nrc,
      codeName: name,
      messageTurkish: msgTr,
    );
  }

  /// `19 01 <mask>` yanıtını çözer: `59 01 <availMask> <formatId> <countHi> <countLo>`
  static UdsDtcCountInfo? decodeCountByStatusMask(List<int> bytes) {
    if (bytes.length < 6 || bytes[0] != 0x59 || bytes[1] != 0x01) {
      return null;
    }
    return UdsDtcCountInfo(
      statusAvailabilityMask: bytes[2] & 0xFF,
      dtcFormatIdentifier: bytes[3] & 0xFF,
      dtcCount: ((bytes[4] & 0xFF) << 8) | (bytes[5] & 0xFF),
    );
  }

  /// `19 02` / `19 0A` / `19 15` yanıtını çözer:
  /// `59 <subFn> <availMask> [<dtcHi> <dtcMid> <ftb> <status>]...`
  ///
  /// KRİTİK KURAL: Durum filtresi kesinlikle `(status & requestedMask) != 0` ile çalışır.
  static UdsDtcListResult decodeReportDtcByStatusMask(
    List<int> bytes, {
    required String ecuAddress,
    int requestedMask = 0xFF,
    bool isGmPlatform = false,
  }) {
    if (bytes.length < 3 ||
        bytes[0] != 0x59 ||
        (bytes[1] != 0x02 && bytes[1] != 0x0A && bytes[1] != 0x15)) {
      return const UdsDtcListResult(
        statusAvailabilityMask: 0,
        records: [],
        isValidPositiveResponse: false,
      );
    }

    final availMask = bytes[2] & 0xFF;
    final records = <UdsDtcRecord>[];
    final seen = <String>{};

    for (var i = 3; i + 3 < bytes.length; i += 4) {
      final b0 = bytes[i] & 0xFF;
      final b1 = bytes[i + 1] & 0xFF;
      final ftb = bytes[i + 2] & 0xFF;
      final status = bytes[i + 3] & 0xFF;

      // Boş/dolgu kayıt koruması (00 00 00 00, 55 55 55 55, AA AA AA AA, FF FF FF FF)
      if ((b0 == 0x00 && b1 == 0x00 && ftb == 0x00) ||
          (b0 == 0x55 && b1 == 0x55 && ftb == 0x55 && status == 0x55) ||
          (b0 == 0xAA && b1 == 0xAA && ftb == 0xAA && status == 0xAA) ||
          (b0 == 0xFF && b1 == 0xFF && ftb == 0xFF && status == 0xFF)) {
        continue;
      }

      // 19 0A (desteklenen tüm DTC'ler) durumunda maske kontrolü opsiyoneldir,
      // 19 02 ve 19 15'te kesinlikle (status & requestedMask) != 0 uygulanır.
      if (bytes[1] != 0x0A && (status & requestedMask) == 0) {
        continue;
      }

      final code = DtcDecoder.decodeTwoBytes(b0, b1);
      final ftbHex = ftb.toRadixString(16).padLeft(2, '0').toUpperCase();
      final dedupKey = '$ecuAddress:$code-$ftbHex:$status';
      if (!seen.add(dedupKey)) continue;

      records.add(
        UdsDtcRecord(
          code: code,
          ftbHex: ftbHex,
          ecuAddress: ecuAddress,
          protocolSource: DiagnosticProtocolSource.uds0x19,
          statusByte: status,
          rawDtcBytes: [b0, b1, ftb],
          isGmSymptomTable: isGmPlatform,
        ),
      );
    }

    return UdsDtcListResult(
      statusAvailabilityMask: availMask,
      records: List.unmodifiable(records),
    );
  }

  /// `19 04 <DTC 3B> FF` Snapshot yanıtını sıfır halüsinasyonla çözer.
  /// Bilinen DID'ler çözümlenir; bilinmeyen OEM DID'leri ham hex olarak korunur.
  static List<UdsSnapshotRecord> decodeSnapshotByDtc(
    List<int> bytes, {
    Map<String, VerifiedDidSpec>? extraVerifiedDids,
  }) {
    // 59 04 <DTC 3B> <status> [<recNum> <didCount> ...]
    if (bytes.length < 8 || bytes[0] != 0x59 || bytes[1] != 0x04) {
      return const [];
    }

    final verifiedCatalog = {
      ...standardVerifiedDids,
      ...?extraVerifiedDids,
    };

    final snapshots = <UdsSnapshotRecord>[];
    var offset = 6; // 59 04 b0 b1 b2 status sonrası

    while (offset + 1 < bytes.length) {
      final recNum = bytes[offset] & 0xFF;
      final numDids = bytes[offset + 1] & 0xFF;
      final recStart = offset;
      offset += 2;

      if (numDids == 0) {
        snapshots.add(
          UdsSnapshotRecord(
            recordNumber: recNum,
            dids: const [],
            rawPayloadBytes: bytes.sublist(recStart, offset),
          ),
        );
        continue;
      }

      final dids = <UdsDidReading>[];
      var unknownEncountered = false;

      for (var d = 0; d < numDids && offset + 1 < bytes.length; d++) {
        final didHex =
            '${(bytes[offset] & 0xFF).toRadixString(16).padLeft(2, '0')}'
                    '${(bytes[offset + 1] & 0xFF).toRadixString(16).padLeft(2, '0')}'
                .toUpperCase();
        offset += 2;

        final spec = verifiedCatalog[didHex];
        if (spec != null && offset + spec.byteLength <= bytes.length) {
          final valBytes = bytes.sublist(offset, offset + spec.byteLength);
          offset += spec.byteLength;
          dids.add(
            UdsDidReading(
              didHex: didHex,
              rawBytes: valBytes,
              labelTurkish: spec.labelTurkish,
              formattedValue: spec.formatter(valBytes),
              isVerifiedKnown: true,
            ),
          );
        } else {
          // Bilinmeyen üretici DID'inin uzunluğu ODX olmadan bilinemez:
          // Kalan baytları tahmin etmeden şeffaf ham hex olarak kaydet ve döngüyü güvenli kapat.
          final remaining = bytes.sublist(offset);
          offset = bytes.length;
          dids.add(
            UdsDidReading(
              didHex: didHex,
              rawBytes: remaining,
              labelTurkish: 'Üreticiye Özel DID (0x$didHex — Ham Veri)',
              isVerifiedKnown: false,
            ),
          );
          unknownEncountered = true;
          break;
        }
      }

      snapshots.add(
        UdsSnapshotRecord(
          recordNumber: recNum,
          dids: List.unmodifiable(dids),
          rawPayloadBytes: bytes.sublist(recStart, offset),
        ),
      );
      if (unknownEncountered) break;
    }

    return List.unmodifiable(snapshots);
  }

  /// `19 06 <DTC 3B> FF` Extended Data (sayaç / yaşlandırma) yanıtını sıfır halüsinasyonla çözer.
  static List<UdsExtendedDataRecord> decodeExtendedDataByDtc(List<int> bytes) {
    // 59 06 <DTC 3B> <status> <recNum> <data...>
    if (bytes.length < 7 || bytes[0] != 0x59 || bytes[1] != 0x06) {
      return const [];
    }
    final recNum = bytes[6] & 0xFF;
    final payload = bytes.length > 7 ? bytes.sublist(7) : const <int>[];
    return [
      UdsExtendedDataRecord(
        recordNumber: recNum,
        rawBytes: payload,
      ),
    ];
  }
}
