import '../models/ecu_scan_outcome.dart';
import '../models/obd_protocol.dart';

/// Fiziksel CAN / DoIP adresleme katmanı.
enum CanAddressingMode {
  can11Bit('11-bit CAN'),
  can29Bit('29-bit CAN'),
  doipEthernet('DoIP (ISO 13400)'),
  legacyKwpIso('KWP / ISO 9141');

  const CanAddressingMode(this.labelTurkish);
  final String labelTurkish;
}

/// Bir markaya ait salt-okunur arıza okuma geri düşüş adımı.
enum DiagnosticFallbackStep {
  uds0x19('UDS 0x19'),
  kwp2000_0x18('KWP2000 0x18'),
  kwp2000_0x17('KWP2000 0x17'),
  obd2Standard('OBD-II');

  const DiagnosticFallbackStep(this.labelTurkish);
  final String labelTurkish;
}

/// 3. bayt FTB / semptom çözümleme tablosu seçimi.
enum FtbInterpretationMode {
  saeJ2012Da('SAE J2012-DA FTB'),
  gmSymptomByte('GM Semptom FTB');

  const FtbInterpretationMode(this.labelTurkish);
  final String labelTurkish;
}

/// Katı marka yalıtımlı tek bir OEM teşhis protokol stratejisi profili.
class OemProtocolProfile {
  const OemProtocolProfile({
    required this.id,
    required this.oemKey,
    required this.displayNameTurkish,
    required this.primaryCanMode,
    required this.supportedCanModes,
    required this.fallbackChain,
    required this.ftbMode,
    required this.targets,
    this.supportsSecurityGateway = false,
    this.securityGatewayLabelTurkish,
    this.prefersDoip = false,
  });

  final String id;
  final String oemKey;
  final String displayNameTurkish;
  final CanAddressingMode primaryCanMode;
  final List<CanAddressingMode> supportedCanModes;
  final List<DiagnosticFallbackStep> fallbackChain;
  final FtbInterpretationMode ftbMode;
  final List<EcuTargetDefinition> targets;
  final bool supportsSecurityGateway;
  final String? securityGatewayLabelTurkish;
  final bool prefersDoip;

  bool get useGmSymptomFtb => ftbMode == FtbInterpretationMode.gmSymptomByte;

  bool get allowsKwp0x18 =>
      fallbackChain.contains(DiagnosticFallbackStep.kwp2000_0x18);

  bool get allowsKwp0x17 =>
      fallbackChain.contains(DiagnosticFallbackStep.kwp2000_0x17);

  /// Katı marka yalıtımı: yalnızca bu profilin izin verdiği KWP2000 komutları döner.
  /// PSA / Renault dışındaki hiçbir markada `17FF00` asla gönderilmez!
  List<String> get allowedKwpCommands => <String>[
        if (allowsKwp0x18) ...const <String>['1802FF00', '1800FF00'],
        if (allowsKwp0x17) '17FF00',
      ];

  /// Algılanan fiziksel CAN bit uzunluğuna (`ATDPN` 6/8 -> 11-bit, 7/9 -> 29-bit)
  /// ve Hızlı/Tam Tarama seçimine göre yalnızca uyumlu ECU hedeflerini filtreler.
  List<EcuTargetDefinition> selectTargets({
    required ObdProtocol detectedProtocol,
    required bool quickScanOnly,
    bool isDoipConnection = false,
  }) {
    final List<EcuTargetDefinition> filtered;
    if (detectedProtocol.isCan29Bit) {
      final only29 = targets.where((t) => t.is29Bit).toList(growable: false);
      filtered = only29.isNotEmpty
          ? only29
          : OemProtocolProfileRegistry.standard29BitCoreTargets;
    } else if (detectedProtocol.isCan11Bit) {
      final only11 = targets.where((t) => !t.is29Bit).toList(growable: false);
      filtered = only11.isNotEmpty
          ? only11
          : OemProtocolProfileRegistry.standard11BitCoreTargets;
    } else if (isDoipConnection) {
      final only11 = targets.where((t) => !t.is29Bit).toList(growable: false);
      filtered = only11.isNotEmpty ? only11 : targets;
    } else {
      // Protokol henüz otomatikse profilin birincil CAN bit uzunluğunu seç.
      final want29 = primaryCanMode == CanAddressingMode.can29Bit;
      final preferred =
          targets.where((t) => t.is29Bit == want29).toList(growable: false);
      filtered = preferred.isNotEmpty ? preferred : targets;
    }

    if (!quickScanOnly) {
      return List.unmodifiable(filtered);
    }
    // Hızlı tarama: yalnızca birincil Motor (ECM) modülü (11-bit 7E0 veya 29-bit 18DA10F1)
    for (final t in filtered) {
      if (t.txId == '7E0' || t.txId == '18DA10F1') {
        return List.unmodifiable(<EcuTargetDefinition>[t]);
      }
    }
    return List.unmodifiable(<EcuTargetDefinition>[filtered.first]);
  }

  /// UI üst şeridinde şeffaf tek satırlık protokol profili etiketi üretir.
  String formatUiBanner({
    ObdProtocol detectedProtocol = ObdProtocol.auto,
    bool isDoipConnection = false,
  }) {
    final busLabel = isDoipConnection
        ? CanAddressingMode.doipEthernet.labelTurkish
        : (detectedProtocol.isCan29Bit
            ? CanAddressingMode.can29Bit.labelTurkish
            : (detectedProtocol.isCan11Bit
                ? CanAddressingMode.can11Bit.labelTurkish
                : primaryCanMode.labelTurkish));
    final protoLabel = useGmSymptomFtb
        ? ftbMode.labelTurkish
        : fallbackChain.first.labelTurkish;
    return 'Profil: $displayNameTurkish • $busLabel • $protoLabel';
  }
}

/// 10 üretici profili + evrensel güvenli çekirdek için veri tabanlı kayıt defteri.
///
/// KATI YALITIM KURALI: Hiçbir markada başka bir markanın (ör. PSA'nın) özel CAN ID'leri
/// veya KWP2000 `17 FF 00` komutları tetiklenmez.
class OemProtocolProfileRegistry {
  const OemProtocolProfileRegistry._();

  static const List<EcuTargetDefinition> standard11BitCoreTargets = [
    EcuTargetDefinition(
      id: 'std_ecm',
      nameTurkish: 'Motor Kontrol Ünitesi (ECM)',
      txId: '7E0',
      rxId: '7E8',
    ),
    EcuTargetDefinition(
      id: 'std_tcm',
      nameTurkish: 'Şanzıman Kontrol Ünitesi (TCM)',
      txId: '7E1',
      rxId: '7E9',
    ),
    EcuTargetDefinition(
      id: 'std_ecu2',
      nameTurkish: 'Yardımcı Güç Aktarma Modülü #2',
      txId: '7E2',
      rxId: '7EA',
    ),
    EcuTargetDefinition(
      id: 'std_ecu3',
      nameTurkish: 'Yardımcı Güç Aktarma Modülü #3',
      txId: '7E3',
      rxId: '7EB',
    ),
    EcuTargetDefinition(
      id: 'std_ecu4',
      nameTurkish: 'Yardımcı Güç Aktarma Modülü #4',
      txId: '7E4',
      rxId: '7EC',
    ),
    EcuTargetDefinition(
      id: 'std_ecu5',
      nameTurkish: 'Yardımcı Güç Aktarma Modülü #5',
      txId: '7E5',
      rxId: '7ED',
    ),
  ];

  static const List<EcuTargetDefinition> standard29BitCoreTargets = [
    EcuTargetDefinition(
      id: 'std29_ecm',
      nameTurkish: 'Motor Kontrol Ünitesi (ECM)',
      txId: '18DA10F1',
      rxId: '18DAF110',
      platformTag: 'Standart 29-bit CAN',
    ),
    EcuTargetDefinition(
      id: 'std29_tcm',
      nameTurkish: 'Şanzıman Kontrol Ünitesi (TCM)',
      txId: '18DA18F1',
      rxId: '18DAF118',
      platformTag: 'Standart 29-bit CAN',
    ),
  ];

  // 1. PSA (Citroën / Peugeot / DS / Stellantis-Opel)
  static const OemProtocolProfile psa = OemProtocolProfile(
    id: 'psa',
    oemKey: 'PSA',
    displayNameTurkish: 'PSA / Stellantis (Citroën • Peugeot • DS • Yeni Opel)',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [CanAddressingMode.can11Bit],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.kwp2000_0x17,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    targets: [
      EcuTargetDefinition(
        id: 'psa_ecm_std',
        nameTurkish: 'Motor Kontrol Ünitesi (ECM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'PSA CAN2010',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_tcm_std',
        nameTurkish: 'Şanzıman Kontrol Ünitesi (TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'PSA CAN2010',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_bsi',
        nameTurkish: 'PSA BSI (Gövde Kontrol Ünitesi)',
        txId: '752',
        rxId: '652',
        platformTag: 'PSA CAN2004/2010',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_ecm_can2004',
        nameTurkish: 'PSA Motor (EDC16 / SID807 Alt Hat)',
        txId: '6A8',
        rxId: '688',
        platformTag: 'PSA CAN2004',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_tcm_can2004',
        nameTurkish: 'PSA Şanzıman (BMP6 / AL4 Alt Hat)',
        txId: '6A9',
        rxId: '689',
        platformTag: 'PSA CAN2004',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_abs_esp',
        nameTurkish: 'PSA ABS / ESP Fren Sistemi',
        txId: '6AD',
        rxId: '68D',
        platformTag: 'PSA CAN2004/2010',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_airbag',
        nameTurkish: 'PSA Hava Yastığı (Airbag)',
        txId: '6AF',
        rxId: '68F',
        platformTag: 'PSA CAN2004/2010',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_dae',
        nameTurkish: 'PSA Elektrikli Direksiyon (DAE)',
        txId: '6B5',
        rxId: '695',
        platformTag: 'PSA CAN2004/2010',
        preferKwpFallback: true,
      ),
      EcuTargetDefinition(
        id: 'psa_dpf_fap',
        nameTurkish: 'PSA DPF / FAP Katkı Pompası',
        txId: '6B2',
        rxId: '692',
        platformTag: 'PSA CAN2004/2010',
        preferKwpFallback: true,
      ),
    ],
  );

  // 2. Opel — GM / GMLAN Dönemi (Astra H/J/K, Corsa D/E, Insignia A vb.)
  static const OemProtocolProfile opelGm = OemProtocolProfile(
    id: 'opel_gm',
    oemKey: 'GM',
    displayNameTurkish: 'Opel (GM / GMLAN)',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [CanAddressingMode.can11Bit],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.gmSymptomByte,
    targets: [
      EcuTargetDefinition(
        id: 'gm_ecm',
        nameTurkish: 'GM / Opel Motor (ECM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'GMLAN HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'gm_tcm',
        nameTurkish: 'GM / Opel Şanzıman (TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'GMLAN HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'gm_abs',
        nameTurkish: 'GM / Opel ABS / EBCM',
        txId: '243',
        rxId: '543',
        platformTag: 'GMLAN HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'gm_eps',
        nameTurkish: 'GM / Opel Elektrikli Direksiyon (EPS)',
        txId: '244',
        rxId: '544',
        platformTag: 'GMLAN HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'gm_bcm',
        nameTurkish: 'GM / Opel Gövde Kontrol (BCM)',
        txId: '241',
        rxId: '541',
        platformTag: 'GMLAN SW-CAN',
        secondaryBus: SecondaryBusType.swCanPin1,
        secondaryBusHintTurkish:
            'SW-CAN (Pin 1) destekli adaptör gerekir — standart ELM327 yalnızca HS-CAN modüllerini okuyabilir.',
      ),
      EcuTargetDefinition(
        id: 'gm_ipc',
        nameTurkish: 'GM / Opel Gösterge Paneli (IPC)',
        txId: '247',
        rxId: '547',
        platformTag: 'GMLAN SW-CAN',
        secondaryBus: SecondaryBusType.swCanPin1,
      ),
      EcuTargetDefinition(
        id: 'gm_airbag',
        nameTurkish: 'GM / Opel Hava Yastığı (SDM)',
        txId: '245',
        rxId: '545',
        platformTag: 'GMLAN SW-CAN',
        secondaryBus: SecondaryBusType.swCanPin1,
      ),
    ],
  );

  // 3. Fiat / Tofaş / FCA (Alfa Romeo / Jeep) — 29-bit CAN + 11-bit + SGW
  static const OemProtocolProfile fiatFca = OemProtocolProfile(
    id: 'fiat_fca',
    oemKey: 'FIAT',
    displayNameTurkish: 'Fiat / Tofaş / FCA',
    primaryCanMode: CanAddressingMode.can29Bit,
    supportedCanModes: [CanAddressingMode.can29Bit, CanAddressingMode.can11Bit],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    supportsSecurityGateway: true,
    securityGatewayLabelTurkish: 'FCA SGW (2018+ Güvenlik Geçidi)',
    targets: [
      // 29-bit FCA fiziksel modüller
      EcuTargetDefinition(
        id: 'fca29_ecm',
        nameTurkish: 'Fiat / FCA Motor (ECM)',
        txId: '18DA10F1',
        rxId: '18DAF110',
        platformTag: 'FCA 29-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'fca29_tcm',
        nameTurkish: 'Fiat / FCA Şanzıman (TCM)',
        txId: '18DA18F1',
        rxId: '18DAF118',
        platformTag: 'FCA 29-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'fca29_abs',
        nameTurkish: 'Fiat / FCA ABS / ESP',
        txId: '18DA28F1',
        rxId: '18DAF128',
        platformTag: 'FCA 29-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'fca29_bcm',
        nameTurkish: 'Fiat / FCA Gövde Bilgisayarı (BCM)',
        txId: '18DA40F1',
        rxId: '18DAF140',
        platformTag: 'FCA 29-bit CAN',
        secondaryBus: SecondaryBusType.fcaLowSpeedAdapter,
        secondaryBusHintTurkish:
            'Düşük hızlı CAN / sarı (A3) adaptör kablosu gerekir.',
      ),
      EcuTargetDefinition(
        id: 'fca29_ipc',
        nameTurkish: 'Fiat / FCA Gösterge Paneli (IPC)',
        txId: '18DA60F1',
        rxId: '18DAF160',
        platformTag: 'FCA 29-bit CAN',
        secondaryBus: SecondaryBusType.fcaLowSpeedAdapter,
        secondaryBusHintTurkish:
            'Düşük hızlı CAN / sarı (A3) adaptör kablosu gerekir.',
      ),
      // 11-bit Fiat/FCA standart + alt modül yedeği
      EcuTargetDefinition(
        id: 'fca11_ecm',
        nameTurkish: 'Fiat Motor (ECM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'Fiat 11-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'fca11_tcm',
        nameTurkish: 'Fiat Şanzıman (TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'Fiat 11-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'fca11_abs',
        nameTurkish: 'Fiat ABS / ESP',
        txId: '743',
        rxId: '74B',
        platformTag: 'Fiat 11-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'fca11_bcm',
        nameTurkish: 'Fiat Gövde Bilgisayarı (BCM)',
        txId: '742',
        rxId: '74A',
        platformTag: 'Fiat 11-bit CAN',
        secondaryBus: SecondaryBusType.fcaLowSpeedAdapter,
      ),
      EcuTargetDefinition(
        id: 'fca11_airbag',
        nameTurkish: 'Fiat Hava Yastığı',
        txId: '744',
        rxId: '74C',
        platformTag: 'Fiat 11-bit CAN',
        secondaryBus: SecondaryBusType.fcaLowSpeedAdapter,
      ),
    ],
  );

  // 4. Ford — 11-bit HS-CAN + MS-CAN (SecondaryBusRequired)
  static const OemProtocolProfile ford = OemProtocolProfile(
    id: 'ford',
    oemKey: 'FORD',
    displayNameTurkish: 'Ford (HS-CAN / MS-CAN)',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [CanAddressingMode.can11Bit],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    targets: [
      EcuTargetDefinition(
        id: 'ford_pcm',
        nameTurkish: 'Ford Motor Kontrol (PCM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'Ford HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'ford_tcm',
        nameTurkish: 'Ford Şanzıman (TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'Ford HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'ford_abs',
        nameTurkish: 'Ford ABS / ESP',
        txId: '760',
        rxId: '768',
        platformTag: 'Ford HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'ford_rcm',
        nameTurkish: 'Ford Hava Yastığı (RCM)',
        txId: '737',
        rxId: '73F',
        platformTag: 'Ford HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'ford_pscm',
        nameTurkish: 'Ford Elektrikli Direksiyon (PSCM)',
        txId: '730',
        rxId: '738',
        platformTag: 'Ford HS-CAN',
      ),
      EcuTargetDefinition(
        id: 'ford_bcm',
        nameTurkish: 'Ford Gövde Kontrol (BCM)',
        txId: '726',
        rxId: '72E',
        platformTag: 'Ford MS-CAN',
        secondaryBus: SecondaryBusType.msCan125k,
        secondaryBusHintTurkish:
            'MS-CAN 125k destekli adaptör gerekir (ör. OBDLink EX/MX+ veya HS/MS anahtarlı adaptör).',
      ),
      EcuTargetDefinition(
        id: 'ford_ipc',
        nameTurkish: 'Ford Gösterge Paneli (IPC)',
        txId: '720',
        rxId: '728',
        platformTag: 'Ford MS-CAN',
        secondaryBus: SecondaryBusType.msCan125k,
      ),
      EcuTargetDefinition(
        id: 'ford_hvac',
        nameTurkish: 'Ford Klima Kontrol (HVAC)',
        txId: '733',
        rxId: '73B',
        platformTag: 'Ford MS-CAN',
        secondaryBus: SecondaryBusType.msCan125k,
      ),
    ],
  );

  // 5. Honda / Acura — 29-bit CAN öncelikli + 11-bit yedek
  static const OemProtocolProfile honda = OemProtocolProfile(
    id: 'honda',
    oemKey: 'HONDA',
    displayNameTurkish: 'Honda / Acura',
    primaryCanMode: CanAddressingMode.can29Bit,
    supportedCanModes: [
      CanAddressingMode.can29Bit,
      CanAddressingMode.can11Bit,
      CanAddressingMode.legacyKwpIso,
    ],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    targets: [
      EcuTargetDefinition(
        id: 'honda29_ecm',
        nameTurkish: 'Honda Motor (ECM / PGM-FI)',
        txId: '18DA10F1',
        rxId: '18DAF110',
        platformTag: 'Honda 29-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'honda29_tcm',
        nameTurkish: 'Honda Şanzıman (TCM)',
        txId: '18DA11F1',
        rxId: '18DAF111',
        platformTag: 'Honda 29-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'honda29_vsa',
        nameTurkish: 'Honda VSA / ABS Fren Sistemi',
        txId: '18DA28F1',
        rxId: '18DAF128',
        platformTag: 'Honda 29-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'honda29_srs',
        nameTurkish: 'Honda SRS Hava Yastığı',
        txId: '18DA58F1',
        rxId: '18DAF158',
        platformTag: 'Honda 29-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'honda29_eps',
        nameTurkish: 'Honda Elektrikli Direksiyon (EPS)',
        txId: '18DA30F1',
        rxId: '18DAF130',
        platformTag: 'Honda 29-bit CAN',
      ),
      // 11-bit yedek
      EcuTargetDefinition(
        id: 'honda11_ecm',
        nameTurkish: 'Honda Motor (ECM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'Honda 11-bit CAN',
      ),
      EcuTargetDefinition(
        id: 'honda11_tcm',
        nameTurkish: 'Honda Şanzıman (TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'Honda 11-bit CAN',
      ),
    ],
  );

  // 6. VAG (VW / Audi / Škoda / Seat / Cupra)
  static const OemProtocolProfile vag = OemProtocolProfile(
    id: 'vag',
    oemKey: 'VAG',
    displayNameTurkish: 'VAG (VW • Audi • Škoda • Seat)',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [
      CanAddressingMode.can11Bit,
      CanAddressingMode.doipEthernet,
    ],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    supportsSecurityGateway: true,
    securityGatewayLabelTurkish: 'VAG SFD / SFD2 Güvenlik Koruması',
    targets: [
      EcuTargetDefinition(
        id: 'vag_ecm',
        nameTurkish: 'VAG Motor Kontrol (01)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'VAG MQB/PQ',
      ),
      EcuTargetDefinition(
        id: 'vag_tcm',
        nameTurkish: 'VAG Şanzıman / DSG (02)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'VAG MQB/PQ',
      ),
      EcuTargetDefinition(
        id: 'vag_gateway',
        nameTurkish: 'VAG CAN Gateway (19)',
        txId: '710',
        rxId: '77A',
        platformTag: 'VAG MQB/PQ',
      ),
      EcuTargetDefinition(
        id: 'vag_abs',
        nameTurkish: 'VAG ABS / ESP (03)',
        txId: '713',
        rxId: '77D',
        platformTag: 'VAG MQB/PQ',
      ),
      EcuTargetDefinition(
        id: 'vag_ipc',
        nameTurkish: 'VAG Gösterge Paneli (17)',
        txId: '714',
        rxId: '77E',
        platformTag: 'VAG MQB/PQ',
      ),
      EcuTargetDefinition(
        id: 'vag_airbag',
        nameTurkish: 'VAG Hava Yastığı (15)',
        txId: '715',
        rxId: '77F',
        platformTag: 'VAG MQB/PQ',
      ),
      EcuTargetDefinition(
        id: 'vag_bcm',
        nameTurkish: 'VAG Gövde Kontrol / BCM (09)',
        txId: '70E',
        rxId: '778',
        platformTag: 'VAG MQB/PQ',
      ),
    ],
  );

  // 7. Renault / Dacia
  static const OemProtocolProfile renault = OemProtocolProfile(
    id: 'renault',
    oemKey: 'RENAULT',
    displayNameTurkish: 'Renault / Dacia',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [CanAddressingMode.can11Bit],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.kwp2000_0x17,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    supportsSecurityGateway: true,
    securityGatewayLabelTurkish: 'Renault SGW Güvenlik Geçidi',
    targets: [
      EcuTargetDefinition(
        id: 'ren_ecm',
        nameTurkish: 'Renault Motor (ECM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'Renault CAN',
      ),
      EcuTargetDefinition(
        id: 'ren_tcm',
        nameTurkish: 'Renault Şanzıman (EDC / TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'Renault CAN',
      ),
      EcuTargetDefinition(
        id: 'ren_abs',
        nameTurkish: 'Renault ABS / ESP',
        txId: '740',
        rxId: '760',
        platformTag: 'Renault CAN',
      ),
      EcuTargetDefinition(
        id: 'ren_uch',
        nameTurkish: 'Renault UCH / BCM',
        txId: '745',
        rxId: '765',
        platformTag: 'Renault CAN',
      ),
      EcuTargetDefinition(
        id: 'ren_airbag',
        nameTurkish: 'Renault Hava Yastığı',
        txId: '752',
        rxId: '772',
        platformTag: 'Renault CAN',
      ),
    ],
  );

  // 8. Toyota / Lexus
  static const OemProtocolProfile toyota = OemProtocolProfile(
    id: 'toyota',
    oemKey: 'TOYOTA',
    displayNameTurkish: 'Toyota / Lexus',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [CanAddressingMode.can11Bit],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    targets: [
      EcuTargetDefinition(
        id: 'toy_ecm',
        nameTurkish: 'Toyota Motor / Hibrit (ECM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'Toyota CAN',
      ),
      EcuTargetDefinition(
        id: 'toy_tcm',
        nameTurkish: 'Toyota Şanzıman (TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'Toyota CAN',
      ),
      EcuTargetDefinition(
        id: 'toy_abs',
        nameTurkish: 'Toyota ABS / VSC',
        txId: '7B0',
        rxId: '7B8',
        platformTag: 'Toyota CAN',
      ),
      EcuTargetDefinition(
        id: 'toy_ipc',
        nameTurkish: 'Toyota Gösterge Paneli',
        txId: '7C0',
        rxId: '7C8',
        platformTag: 'Toyota CAN',
      ),
      EcuTargetDefinition(
        id: 'toy_airbag',
        nameTurkish: 'Toyota SRS Hava Yastığı',
        txId: '780',
        rxId: '788',
        platformTag: 'Toyota CAN',
      ),
      EcuTargetDefinition(
        id: 'toy_bcm',
        nameTurkish: 'Toyota Gövde Kontrol',
        txId: '750',
        rxId: '758',
        platformTag: 'Toyota CAN',
      ),
    ],
  );

  // 9. Hyundai / Kia
  static const OemProtocolProfile hyundaiKia = OemProtocolProfile(
    id: 'hyundai_kia',
    oemKey: 'HYUNDAI',
    displayNameTurkish: 'Hyundai / Kia',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [CanAddressingMode.can11Bit],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.kwp2000_0x18,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    targets: [
      EcuTargetDefinition(
        id: 'hyu_ecm',
        nameTurkish: 'Hyundai / Kia Motor (ECM)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'Hyundai/Kia CAN',
      ),
      EcuTargetDefinition(
        id: 'hyu_tcm',
        nameTurkish: 'Hyundai / Kia Şanzıman (TCM)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'Hyundai/Kia CAN',
      ),
      EcuTargetDefinition(
        id: 'hyu_abs',
        nameTurkish: 'Hyundai / Kia ABS / ESP',
        txId: '7D1',
        rxId: '7D9',
        platformTag: 'Hyundai/Kia CAN',
      ),
      EcuTargetDefinition(
        id: 'hyu_airbag',
        nameTurkish: 'Hyundai / Kia Hava Yastığı',
        txId: '7D2',
        rxId: '7DA',
        platformTag: 'Hyundai/Kia CAN',
      ),
      EcuTargetDefinition(
        id: 'hyu_ipc',
        nameTurkish: 'Hyundai / Kia Gösterge Paneli',
        txId: '7C6',
        rxId: '7CE',
        platformTag: 'Hyundai/Kia CAN',
      ),
    ],
  );

  // 10. BMW / Mercedes-Benz — 11-bit CAN + DoIP (ISO 13400) öncelikli
  static const OemProtocolProfile bmwMercedes = OemProtocolProfile(
    id: 'bmw_mercedes',
    oemKey: 'BMW_MB',
    displayNameTurkish: 'BMW / Mercedes-Benz',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [
      CanAddressingMode.doipEthernet,
      CanAddressingMode.can11Bit,
    ],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    prefersDoip: true,
    targets: [
      EcuTargetDefinition(
        id: 'bm_ecm',
        nameTurkish: 'Motor Kontrol Ünitesi (DME / CDI)',
        txId: '7E0',
        rxId: '7E8',
        platformTag: 'BMW/MB CAN / DoIP',
      ),
      EcuTargetDefinition(
        id: 'bm_tcm',
        nameTurkish: 'Şanzıman Kontrol Ünitesi (EGS / VGS)',
        txId: '7E1',
        rxId: '7E9',
        platformTag: 'BMW/MB CAN / DoIP',
      ),
      EcuTargetDefinition(
        id: 'bm_abs',
        nameTurkish: 'DSC / ESP Fren Sistemi',
        txId: '7E2',
        rxId: '7EA',
        platformTag: 'BMW/MB CAN / DoIP',
      ),
    ],
  );

  // 11. Evrensel Güvenli Çekirdek (Marka/VIN yoksa)
  static const OemProtocolProfile universal = OemProtocolProfile(
    id: 'universal',
    oemKey: 'GENERIC',
    displayNameTurkish: 'Evrensel Standart OBD/UDS',
    primaryCanMode: CanAddressingMode.can11Bit,
    supportedCanModes: [
      CanAddressingMode.can11Bit,
      CanAddressingMode.can29Bit,
    ],
    fallbackChain: [
      DiagnosticFallbackStep.uds0x19,
      DiagnosticFallbackStep.obd2Standard,
    ],
    ftbMode: FtbInterpretationMode.saeJ2012Da,
    targets: [
      ...standard11BitCoreTargets,
      ...standard29BitCoreTargets,
    ],
  );

  static const List<OemProtocolProfile> allProfiles = [
    psa,
    opelGm,
    fiatFca,
    ford,
    honda,
    vag,
    renault,
    toyota,
    hyundaiKia,
    bmwMercedes,
    universal,
  ];

  static const List<String> _opelStellantisModels = [
    'CORSA F',
    'CORSA-E',
    'ASTRA L',
    'CROSSLAND',
    'GRANDLAND',
    'MOKKA B',
    'MOKKA-E',
    'COMBO E',
    'COMBO LIFE',
    'ZAFIRA LIFE',
    'VIVARO C',
  ];

  static const List<String> _opelGmModels = [
    'ASTRA G',
    'ASTRA H',
    'ASTRA J',
    'ASTRA K',
    'CORSA C',
    'CORSA D',
    'CORSA E',
    'INSIGNIA A',
    'INSIGNIA B',
    'VECTRA',
    'MERIVA',
    'MOKKA X',
    'ZAFIRA B',
    'ZAFIRA C',
    'ADAM',
    'KARL',
  ];

  /// 3 Kademeli Otomatik Araç/Platform Tanıma:
  /// 1) VIN WMI (09 02 veya UDS 22 F1 90)
  /// 2) VehicleCatalogService kullanıcı araç profili (marka + model + yıl; Opel iki-dönem ayrımı dahil)
  /// 3) Evrensel güvenli çekirdek (`7DF`/`18DB33F1` + `7E0–7E7`, sıfır OEM varsayımı)
  static OemProtocolProfile resolve({
    String? vin,
    String? brand,
    String? model,
    int? year,
  }) {
    // 1. Öncelik: VIN WMI tabanlı kesin üretici/platform tanıma
    final vinProfile = _resolveFromVinWmi(
      vin: vin,
      brandHint: brand,
      modelHint: model,
      yearHint: year,
    );
    if (vinProfile != null) return vinProfile;

    // 2. Öncelik: Kullanıcı araç profili (Opel iki-dönem ayrımı dahil)
    final normBrand = _normalizeBrandUpper(brand);
    if (normBrand != null) {
      if (normBrand.contains('OPEL') || normBrand.contains('VAUXHALL')) {
        return isOpelStellantisEra(
          vin: vin,
          model: model,
          year: year,
        )
            ? psa
            : opelGm;
      }
      if (normBrand.contains('CHEVROLET') ||
          normBrand.contains('CADILLAC') ||
          normBrand.contains('BUICK') ||
          normBrand.contains('GMC') ||
          normBrand == 'GM') {
        return opelGm;
      }
      if (normBrand.contains('CITRO') ||
          normBrand.contains('PEUGEOT') ||
          normBrand == 'DS' ||
          normBrand.startsWith('DS ') ||
          normBrand == 'PSA' ||
          normBrand.contains('STELLANTIS')) {
        return psa;
      }
      if (normBrand.contains('FIAT') ||
          normBrand.contains('TOFA') ||
          normBrand.contains('ALFA') ||
          normBrand.contains('JEEP') ||
          normBrand.contains('LANCIA') ||
          normBrand == 'FCA') {
        return fiatFca;
      }
      if (normBrand.contains('FORD')) return ford;
      if (normBrand.contains('HONDA') || normBrand.contains('ACURA')) {
        return honda;
      }
      if (normBrand.contains('VOLKSWAGEN') ||
          normBrand.contains('VW') ||
          normBrand.contains('AUDI') ||
          normBrand.contains('SKODA') ||
          normBrand.contains('SEAT') ||
          normBrand.contains('CUPRA') ||
          normBrand == 'VAG') {
        return vag;
      }
      if (normBrand.contains('RENAULT') || normBrand.contains('DACIA')) {
        return renault;
      }
      if (normBrand.contains('TOYOTA') || normBrand.contains('LEXUS')) {
        return toyota;
      }
      if (normBrand.contains('HYUNDAI') || normBrand.contains('KIA')) {
        return hyundaiKia;
      }
      if (normBrand.contains('BMW') ||
          normBrand.contains('MINI') ||
          normBrand.contains('MERCEDES')) {
        return bmwMercedes;
      }
    }

    // 3. Güvenli varsayılan: Evrensel standart çekirdek
    return universal;
  }

  /// Opel aracın Stellantis/PSA (EMP2/CMP) dönemi mi yoksa GM/GMLAN dönemi mi olduğunu ayırt eder.
  static bool isOpelStellantisEra({
    String? vin,
    String? model,
    int? year,
  }) {
    final cleanVin = vin?.trim().toUpperCase() ?? '';
    if (cleanVin.length >= 3) {
      final wmi = cleanVin.substring(0, 3);
      if (wmi == 'VXK' ||
          wmi == 'VR3' ||
          wmi == 'VR7' ||
          wmi == 'VF3' ||
          wmi == 'VF7') {
        return true;
      }
      if (wmi == 'W0L') {
        return false;
      }
      // W0V geçiş dönemi: model ve yıla bak (2018-2020 Crossland/Grandland Stellantis, Astra K GM!)
    }

    final normModel = (model ?? '').trim().toUpperCase();
    for (final s in _opelStellantisModels) {
      if (normModel.contains(s)) return true;
    }
    for (final g in _opelGmModels) {
      if (normModel.contains(g)) return false;
    }

    // Model belirsizse 2020+ Stellantis, 2019 ve öncesi GM kabul edilir.
    if (year != null && year >= 2020) {
      return true;
    }
    return false;
  }

  static OemProtocolProfile? _resolveFromVinWmi({
    String? vin,
    String? brandHint,
    String? modelHint,
    int? yearHint,
  }) {
    final clean = vin?.trim().toUpperCase() ?? '';
    if (clean.length < 3) return null;
    final wmi = clean.substring(0, 3);

    // PSA / Stellantis (Citroën, Peugeot, DS, Stellantis-Opel VXK)
    if (wmi == 'VF7' ||
        wmi == 'VF3' ||
        wmi == 'VR3' ||
        wmi == 'VR7' ||
        wmi == 'VS7' ||
        wmi == 'VXK') {
      return psa;
    }
    // Opel GM vs W0V geçiş WMI
    if (wmi == 'W0L' || wmi == 'KL1' || wmi.startsWith('1G')) {
      return opelGm;
    }
    if (wmi == 'W0V') {
      return isOpelStellantisEra(
        vin: clean,
        model: modelHint,
        year: yearHint,
      )
          ? psa
          : opelGm;
    }
    // Fiat / Tofaş / FCA
    if (wmi == 'ZFA' ||
        wmi == 'NM4' ||
        wmi == 'ZAR' ||
        wmi == 'ZLA' ||
        wmi == '1C4' ||
        wmi == 'ZAC') {
      return fiatFca;
    }
    // Ford
    if (wmi == 'WF0' ||
        wmi == 'NM0' ||
        wmi == '1FA' ||
        wmi == '1FM' ||
        wmi == '1FT') {
      return ford;
    }
    // Honda / Acura
    if (wmi == 'JHM' ||
        wmi == 'SHH' ||
        wmi == 'SHS' ||
        wmi == 'NLA' ||
        wmi == '1HG' ||
        wmi == '2HG' ||
        wmi == '5J6' ||
        wmi == 'JH4' ||
        wmi == '19U') {
      return honda;
    }
    // VAG
    if (wmi == 'WVW' ||
        wmi == 'WV1' ||
        wmi == 'WV2' ||
        wmi == 'WAU' ||
        wmi == 'WUA' ||
        wmi == 'TMB' ||
        wmi == 'VSS') {
      return vag;
    }
    // Renault / Dacia
    if (wmi == 'VF1' || wmi == 'UU1' || wmi == 'VF6') {
      return renault;
    }
    // Toyota / Lexus
    if (wmi == 'JTD' ||
        wmi == 'JTE' ||
        wmi == 'NMT' ||
        wmi == 'SB1' ||
        wmi == 'JTJ') {
      return toyota;
    }
    // Hyundai / Kia
    if (wmi == 'KMH' ||
        wmi == 'NLH' ||
        wmi == 'TMA' ||
        wmi == 'U5Y' ||
        wmi == 'KNA' ||
        wmi == 'KND') {
      return hyundaiKia;
    }
    // BMW / Mini / Mercedes-Benz
    if (wmi == 'WBA' ||
        wmi == 'WBS' ||
        wmi == 'WBY' ||
        wmi == 'WMW' ||
        wmi == 'WDB' ||
        wmi == 'WDD' ||
        wmi == 'WDC' ||
        wmi == 'W1K' ||
        wmi == 'W1N') {
      return bmwMercedes;
    }
    return null;
  }

  static String? _normalizeBrandUpper(String? brand) {
    if (brand == null || brand.trim().isEmpty) return null;
    return brand
        .trim()
        .replaceAll('İ', 'I')
        .replaceAll('ı', 'I')
        .replaceAll('Ş', 'S')
        .replaceAll('ş', 'S')
        .replaceAll('Š', 'S')
        .replaceAll('š', 'S')
        .replaceAll('Ö', 'O')
        .replaceAll('ö', 'O')
        .replaceAll('Ü', 'U')
        .replaceAll('ü', 'U')
        .replaceAll('Ç', 'C')
        .replaceAll('ç', 'C')
        .replaceAll('Ë', 'E')
        .replaceAll('ë', 'E')
        .toUpperCase();
  }
}
