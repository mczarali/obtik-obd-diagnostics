import 'uds_dtc_models.dart';

/// Sessiz hata yutma yasağı: Her ECU tarama sonucu bu 7 açık durumdan biriyle modellenir.
enum EcuScanOutcomeState {
  verifiedClean('Temiz Doğrulandı (0 DTC)'),
  faultsFound('Arıza Bulundu'),
  noResponseTimeout('Yanıt Yok / Zaman Aşımı'),
  unsupportedNrc('Desteklenmiyor (NRC)'),
  securityGatewayLocked('SGW / SFD Kilitli'),
  adapterLimitation('Adaptör Sınırı'),
  secondaryBusRequired('İkincil Veri Yolu / Özel Adaptör Gerekli');

  const EcuScanOutcomeState(this.labelTurkish);
  final String labelTurkish;
}

/// Standart tek hatlı HS-CAN ELM327 adaptörünün doğrudan erişemediği ikincil araç veri yolları.
enum SecondaryBusType {
  none(''),
  msCan125k('MS-CAN 125k destekli adaptör gerekir'),
  swCanPin1('SW-CAN (Pin 1) destekli adaptör gerekir'),
  fcaLowSpeedAdapter('Düşük hızlı CAN / renkli adaptör kablosu gerekir');

  const SecondaryBusType(this.defaultHintTurkish);
  final String defaultHintTurkish;
}

/// Arıza kodunun okunduğu protokol katmanı rozeti.
enum DiagnosticProtocolSource {
  uds0x19('UDS 0x19'),
  kwp2000_0x18('KWP2000 0x18'),
  kwp2000_0x17('KWP2000 0x17'),
  obd2Standard('OBD-II');

  const DiagnosticProtocolSource(this.badgeLabel);
  final String badgeLabel;
}

/// Bağlantı ve servis tarama durum makinesi evreleri.
enum DiagnosticScanPhase {
  disconnected('Bağlı Değil'),
  connecting('Bağlanılıyor'),
  adapterInit('Adaptör Başlatılıyor'),
  discoveringEcus('ECU Modülleri Keşfediliyor'),
  readingDetails('Arıza Detayları Okunuyor'),
  idle('Hazır'),
  cancelled('İptal Edildi'),
  error('Hata');

  const DiagnosticScanPhase(this.labelTurkish);
  final String labelTurkish;
}

/// Tek bir fiziksel ECU modülünün 11-bit veya 29-bit CAN tarama hedefi tanımı.
class EcuTargetDefinition {
  const EcuTargetDefinition({
    required this.id,
    required this.nameTurkish,
    required this.txId,
    required this.rxId,
    this.platformTag = 'Standart CAN',
    this.preferKwpFallback = false,
    this.secondaryBus = SecondaryBusType.none,
    this.secondaryBusHintTurkish,
  });

  final String id;
  final String nameTurkish;
  final String txId;
  final String rxId;
  final String platformTag;
  final bool preferKwpFallback;
  final SecondaryBusType secondaryBus;
  final String? secondaryBusHintTurkish;

  /// 29-bit ISO 15765-2 fiziksel CAN hedefi mi (ör. `18DA10F1` -> `18DAF110`)?
  bool get is29Bit => txId.length > 3 || rxId.length > 3;

  /// 29-bit CAN öncelik baytı (`ATCP 18`).
  String get can29PriorityHex =>
      txId.length >= 8 ? txId.substring(0, 2).toUpperCase() : '18';

  /// 29-bit ELM327 6 haneli başlık (`ATSH DA10F1`).
  String get can29Header6Hex =>
      txId.length >= 8 ? txId.substring(2, 8).toUpperCase() : txId.toUpperCase();

  /// İkincil veri yolu (MS-CAN / SW-CAN / renkli kablo) gerektiren modül mü?
  bool get requiresSecondaryBus => secondaryBus != SecondaryBusType.none;

  String get effectiveSecondaryBusHint =>
      secondaryBusHintTurkish ?? secondaryBus.defaultHintTurkish;

  /// 11-bit standart OBD-II CAN çifti (`RX == TX + 8`) dışındaki OEM/PSA modülleri
  /// ELM327 v1.4 manuel akış kontrolü (`ATFC SH/SD/SM 1`) gerektirir.
  /// 29-bit standart ISO 15765-2 çiftleri (`18DA<TA>F1` <-> `18DAF1<TA>`)
  /// ELM327'de otomatik akış kontrolü veya `ATFC` ile desteklenir.
  bool get requiresManualFlowControl {
    if (is29Bit) {
      // Standart 29-bit fiziksel adreslemede (18DA<TA><SA> <-> 18DA<SA><TA>)
      // çapraz olmayan özel çiftler manuel FC gerektirir.
      if (txId.length == 8 && rxId.length == 8) {
        final txUpper = txId.toUpperCase();
        final rxUpper = rxId.toUpperCase();
        final expectedRx =
            '${txUpper.substring(0, 4)}${txUpper.substring(6, 8)}${txUpper.substring(4, 6)}';
        return rxUpper != expectedRx;
      }
      return false;
    }
    final tx = int.tryParse(txId, radix: 16);
    final rx = int.tryParse(rxId, radix: 16);
    if (tx == null || rx == null) return false;
    return rx != (tx + 8);
  }
}

/// Tek bir ECU modülünün açık tarama sonucu (asla sessiz boş liste yok).
class EcuScanOutcome {
  const EcuScanOutcome({
    required this.target,
    required this.state,
    required this.messageTurkish,
    this.protocolSource,
    this.dtcs = const <UdsDtcRecord>[],
    this.nrcInfo,
    this.elapsedMs = 0,
  });

  final EcuTargetDefinition target;
  final EcuScanOutcomeState state;
  final String messageTurkish;
  final DiagnosticProtocolSource? protocolSource;
  final List<UdsDtcRecord> dtcs;
  final UdsNrcInfo? nrcInfo;
  final int elapsedMs;

  bool get hasFaults => state == EcuScanOutcomeState.faultsFound && dtcs.isNotEmpty;
}

/// Fiziksel adreslemeli 0x14 FF FF FF silme işleminin tekil ECU sonucu.
class EcuClearResult {
  const EcuClearResult({
    required this.target,
    required this.cleared,
    required this.statusLabelTurkish,
    required this.detailTurkish,
    this.nrcCode,
  });

  final EcuTargetDefinition target;
  final bool cleared;
  final String statusLabelTurkish;
  final String detailTurkish;
  final int? nrcCode;
}
