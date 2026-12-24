import 'dtc_code.dart';
import 'ecu_scan_outcome.dart';

/// ISO 14229-1 8-bit UDS DTC durum baytı bayrak dökümü.
class UdsDtcStatusFlags {
  const UdsDtcStatusFlags(this.rawByte);

  final int rawByte;

  bool get testFailed => (rawByte & 0x01) != 0;
  bool get testFailedThisOperationCycle => (rawByte & 0x02) != 0;
  bool get pendingDtc => (rawByte & 0x04) != 0;
  bool get confirmedDtc => (rawByte & 0x08) != 0;
  bool get testNotCompletedSinceLastClear => (rawByte & 0x10) != 0;
  bool get testFailedSinceLastClear => (rawByte & 0x20) != 0;
  bool get testNotCompletedThisOperationCycle => (rawByte & 0x40) != 0;
  bool get warningIndicatorRequested => (rawByte & 0x80) != 0;

  /// Zorunlu maske kuralı: kesinlikle (status & mask) != 0.
  bool matchesMask(int mask) => (rawByte & mask) != 0;

  String get hexString =>
      '0x${(rawByte & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase()}';

  DtcStatus toLegacyStatus() {
    if (confirmedDtc || testFailed || warningIndicatorRequested) {
      return DtcStatus.active;
    }
    if (pendingDtc || testFailedThisOperationCycle) {
      return DtcStatus.pending;
    }
    return DtcStatus.permanent;
  }

  /// Açılır detay görünümü için aktif durum bitlerinin Türkçe listesi.
  List<String> activeLabelsTurkish() {
    final labels = <String>[];
    if (testFailed) labels.add('Test Şu An Başarısız (Bit 0)');
    if (testFailedThisOperationCycle) labels.add('Bu Döngüde Başarısız (Bit 1)');
    if (pendingDtc) labels.add('Bekleyen Arıza (Bit 2)');
    if (confirmedDtc) labels.add('Onaylanmış Arıza (Bit 3)');
    if (testNotCompletedSinceLastClear) labels.add('Silme Sonrası Test Tamamlanmadı (Bit 4)');
    if (testFailedSinceLastClear) labels.add('Silme Sonrası Arıza Görüldü (Bit 5)');
    if (testNotCompletedThisOperationCycle) labels.add('Bu Döngüde Test Tamamlanmadı (Bit 6)');
    if (warningIndicatorRequested) labels.add('Arıza Lambası (MIL) Aktif (Bit 7)');
    return labels;
  }
}

/// 19 04 Snapshot içindeki tek bir DID okuması.
/// Doğrulanmış tanımı olmayan üretici DID'leri asla tahmin edilmez; ham hex gösterilir.
class UdsDidReading {
  const UdsDidReading({
    required this.didHex,
    required this.rawBytes,
    this.labelTurkish,
    this.formattedValue,
    this.isVerifiedKnown = false,
  });

  final String didHex;
  final List<int> rawBytes;
  final String? labelTurkish;
  final String? formattedValue;
  final bool isVerifiedKnown;

  String get rawHex => rawBytes
      .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');

  Map<String, Object?> toJson() => {
        'didHex': didHex,
        'rawHex': rawHex,
        'verified': isVerifiedKnown,
        if (labelTurkish != null) 'labelTurkish': labelTurkish,
        if (formattedValue != null) 'formattedValue': formattedValue,
      };
}

/// 19 04 Snapshot (Dondurulmuş Kare) kaydı.
class UdsSnapshotRecord {
  const UdsSnapshotRecord({
    required this.recordNumber,
    required this.dids,
    required this.rawPayloadBytes,
  });

  final int recordNumber;
  final List<UdsDidReading> dids;
  final List<int> rawPayloadBytes;

  String get rawHex => rawPayloadBytes
      .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');

  Map<String, Object?> toJson() => {
        'recordNumber': recordNumber,
        'rawHex': rawHex,
        'dids': dids.map((d) => d.toJson()).toList(growable: false),
      };
}

/// 19 06 Extended Data (Genişletilmiş Sayaç / Ortam) kaydı.
class UdsExtendedDataRecord {
  const UdsExtendedDataRecord({
    required this.recordNumber,
    required this.rawBytes,
    this.decodedSummaryTurkish,
  });

  final int recordNumber;
  final List<int> rawBytes;
  final String? decodedSummaryTurkish;

  String get rawHex => rawBytes
      .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');

  Map<String, Object?> toJson() => {
        'recordNumber': recordNumber,
        'rawHex': rawHex,
        if (decodedSummaryTurkish != null)
          'decodedSummaryTurkish': decodedSummaryTurkish,
      };
}

/// 19 01 (reportNumberOfDTCByStatusMask) yanıt özeti.
class UdsDtcCountInfo {
  const UdsDtcCountInfo({
    required this.statusAvailabilityMask,
    required this.dtcFormatIdentifier,
    required this.dtcCount,
  });

  final int statusAvailabilityMask;
  final int dtcFormatIdentifier;
  final int dtcCount;
}

/// UDS 0x7F negatif yanıt çözümlemesi.
class UdsNrcInfo {
  const UdsNrcInfo({
    required this.rejectedSid,
    required this.nrcCode,
    required this.codeName,
    required this.messageTurkish,
  });

  final int rejectedSid;
  final int nrcCode;
  final String codeName;
  final String messageTurkish;

  bool get isResponsePending => nrcCode == 0x78;
  bool get isSecurityGatewayLock =>
      nrcCode == 0x33 || nrcCode == 0x34 || nrcCode == 0x22;
  bool get isServiceUnsupported => nrcCode == 0x11;

  String get nrcHex =>
      '0x${(nrcCode & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase()}';
}

/// Servis düzeyinde çözümlenmiş tek bir DTC kaydı (UDS 3B+Status, KWP 2B+Status veya OBD-II).
class UdsDtcRecord {
  const UdsDtcRecord({
    required this.code,
    required this.ecuAddress,
    required this.protocolSource,
    required this.statusByte,
    required this.rawDtcBytes,
    this.ftbHex,
    this.ftbDescriptionTurkish,
    this.isGmSymptomTable = false,
    this.snapshots = const <UdsSnapshotRecord>[],
    this.extendedData = const <UdsExtendedDataRecord>[],
  });

  final String code;
  final String ecuAddress;
  final DiagnosticProtocolSource protocolSource;
  final int statusByte;
  final List<int> rawDtcBytes;
  final String? ftbHex;
  final String? ftbDescriptionTurkish;
  final bool isGmSymptomTable;
  final List<UdsSnapshotRecord> snapshots;
  final List<UdsExtendedDataRecord> extendedData;

  UdsDtcStatusFlags get statusFlags => UdsDtcStatusFlags(statusByte);

  String get fullCode =>
      (ftbHex != null && ftbHex!.isNotEmpty) ? '$code-$ftbHex' : code;

  String get rawDtcHex => rawDtcBytes
      .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');

  DtcCode toLegacyDtcCode() => DtcCode(
        code: code,
        status: statusFlags.toLegacyStatus(),
        ecuAddress: ecuAddress,
      );

  UdsDtcRecord copyWith({
    String? ftbDescriptionTurkish,
    bool? isGmSymptomTable,
    List<UdsSnapshotRecord>? snapshots,
    List<UdsExtendedDataRecord>? extendedData,
  }) {
    return UdsDtcRecord(
      code: code,
      ecuAddress: ecuAddress,
      protocolSource: protocolSource,
      statusByte: statusByte,
      rawDtcBytes: rawDtcBytes,
      ftbHex: ftbHex,
      ftbDescriptionTurkish:
          ftbDescriptionTurkish ?? this.ftbDescriptionTurkish,
      isGmSymptomTable: isGmSymptomTable ?? this.isGmSymptomTable,
      snapshots: snapshots ?? this.snapshots,
      extendedData: extendedData ?? this.extendedData,
    );
  }
}
