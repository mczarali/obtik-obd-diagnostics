import 'dtc_code.dart';
import 'freeze_frame_snapshot.dart';
import 'readiness_status.dart';

/// Tek bir tam OBD-II arıza tarama oturumunun birleşik sonucu.
class DtcScanReport {
  const DtcScanReport({
    required this.scannedAt,
    required this.activeDtcs,
    required this.pendingDtcs,
    required this.permanentDtcs,
    this.ecuAddresses = const [],
    this.readiness,
    this.freezeFrame,
  });

  final DateTime scannedAt;
  final List<DtcCode> activeDtcs;
  final List<DtcCode> pendingDtcs;
  final List<DtcCode> permanentDtcs;
  final List<String> ecuAddresses;
  final ImReadinessReport? readiness;
  final FreezeFrameSnapshot? freezeFrame;

  List<DtcCode> get allDtcs => [
        ...activeDtcs,
        ...pendingDtcs,
        ...permanentDtcs,
      ];

  int get totalCount =>
      activeDtcs.length + pendingDtcs.length + permanentDtcs.length;

  bool get hasAnyDtc => totalCount > 0;

  /// Mod 04 komutu yalnızca Aktif (Mod 03) ve Bekleyen (Mod 07) kodları siler;
  /// Kalıcı (Mod 0A) kodlar ancak gerçek onarım ve sürüş döngüsü sonrası silinir.
  bool get hasClearableDtcs =>
      activeDtcs.isNotEmpty || pendingDtcs.isNotEmpty;
}
