/// Araç ve adaptör donanımı için salt-okunur teşhis güvenlik kapısı.
///
/// Değişmez Yasalar (AGENTS.md):
/// - İzinli salt-okunur OBD-II: 0x01, 0x02, 0x03, 0x07, 0x09, 0x0A
/// - İzinli salt-okunur UDS: 0x19, 0x22, 0x3E
/// - İzinli salt-okunur KWP2000: 0x17, 0x18
/// - Yasaklı UDS yazma/kodlama/flash/reset: 0x11, 0x2E, 0x2F, 0x31, 0x34, 0x36, 0x37, 0x3D
/// - Yasaklı keşif oturumu: 0x10 0x03 (ExtendedDiagnosticSession otomatik gönderilmez)
/// - Yasaklı adaptör EEPROM yazma: ATPP xx SV yy / ATPP xx ON / ATPP xx OFF
/// - Kilitli silme (0x04 / 0x14): Yalnızca ClearAuthorizationToken + RPM == 0 ile.
class DiagnosticSecurityException implements Exception {
  const DiagnosticSecurityException(this.messageTurkish, {this.blockedCommand});

  final String messageTurkish;
  final String? blockedCommand;

  @override
  String toString() => 'DiagnosticSecurityException: $messageTurkish';
}

/// Motor çalışırken (RPM > 0) arıza silme girişimini engelleyen özel güvenlik istisnası.
class EngineRunningClearBlockedException extends DiagnosticSecurityException {
  const EngineRunningClearBlockedException({required this.measuredRpm})
      : super(
          'Arıza silmek için motoru durdurup kontağı açık konuma getirin '
          '(Algılanan devir: $measuredRpm RPM).',
        );

  final double measuredRpm;
}

/// Çift aşamalı onay ve motor kapalı (RPM == 0) kontrolünden geçmiş silme yetkisi.
class ClearAuthorizationToken {
  ClearAuthorizationToken._({
    required this.issuedAt,
    required this.measuredRpm,
  });

  final DateTime issuedAt;
  final double? measuredRpm;

  /// Kullanıcı fiziksel güvenlik onayını verdiğinde ve motor çalışmıyorsa yetki üretir.
  static ClearAuthorizationToken issue({
    required bool parkedIgnitionOnConfirmed,
    double? measuredRpm,
  }) {
    if (!parkedIgnitionOnConfirmed) {
      throw const DiagnosticSecurityException(
        'Arıza silme için "Araç park halinde, motor kapalı, kontak açık" onayı zorunludur.',
      );
    }
    if (measuredRpm != null && measuredRpm > 0) {
      throw EngineRunningClearBlockedException(measuredRpm: measuredRpm);
    }
    return ClearAuthorizationToken._(
      issuedAt: DateTime.now(),
      measuredRpm: measuredRpm,
    );
  }
}

/// Tüm AT/ST/OBD/UDS/KWP komutlarını donanıma iletilmeden önce doğrulayan bekçi.
class DiagnosticSecurityGuard {
  const DiagnosticSecurityGuard._();

  /// İzinli salt-okunur teşhis servis SID'leri.
  static const Set<int> readOnlyAllowedSids = {
    0x01, 0x02, 0x03, 0x06, 0x07, 0x09, 0x0A, // OBD-II (salt-okunur)
    0x17, 0x18, // KWP2000 (ISO 14230 / PSA KWP-over-CAN)
    0x19, 0x22, 0x3E, // UDS (ISO 14229)
  };

  /// Kesin yasaklı UDS yazma / kodlama / flash / reset SID'leri.
  static const Set<int> forbiddenWriteSids = {
    0x11, // ECUReset
    0x27, // SecurityAccess
    0x28, // CommunicationControl
    0x29, // Authentication
    0x2E, // WriteDataByIdentifier
    0x2F, // InputOutputControlByIdentifier
    0x31, // RoutineControl
    0x34, // RequestDownload
    0x35, // RequestUpload
    0x36, // TransferData
    0x37, // RequestTransferExit
    0x38, // RequestFileTransfer
    0x3D, // WriteMemoryByAddress
    0x85, // ControlDTCSetting
  };

  static final RegExp _eepromWriteRegex = RegExp(
    r'^ATPP[0-9A-F]{2}(SV[0-9A-F]{2}|ON|OFF)$',
    caseSensitive: false,
  );

  static final RegExp _pureHexRegex = RegExp(r'^[0-9A-F]+$');

  /// Komutun salt-okunur kurallara (veya yetkili silme istisnasına) uyduğunu doğrular.
  static void assertAllowedCommand(
    String rawCommand, {
    ClearAuthorizationToken? clearAuthorization,
  }) {
    final compact = rawCommand.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (compact.isEmpty) {
      throw const DiagnosticSecurityException('Boş teşhis komutu gönderilemez.');
    }

    // 1. Adaptör AT / ST komutları
    if (compact.startsWith('AT')) {
      if (_eepromWriteRegex.hasMatch(compact)) {
        throw DiagnosticSecurityException(
          'Adaptör EEPROM yazma komutu ($rawCommand) kesinlikle yasaktır. '
          'Yalnızca salt-okunur ATPPS sorgusu izinlidir.',
          blockedCommand: rawCommand,
        );
      }
      // ATPP ile başlayan ve salt-okunur ATPPS olmayan her şeyi engelle
      if (compact.startsWith('ATPP') && compact != 'ATPPS') {
        throw DiagnosticSecurityException(
          'Bilinmeyen/yazma amaçlı ATPP komutu ($rawCommand) engellendi.',
          blockedCommand: rawCommand,
        );
      }
      // ATCV (EEPROM ADC voltaj kalibrasyonu) ve AT@3 (OTP cihaz kimliği yazma) yasak
      if (compact.startsWith('ATCV') || compact.startsWith('AT@3')) {
        throw DiagnosticSecurityException(
          'Adaptör EEPROM/kalibrasyon yazma komutu ($rawCommand) kesinlikle yasaktır.',
          blockedCommand: rawCommand,
        );
      }
      return;
    }

    if (compact.startsWith('ST')) {
      // STN EEPROM / kalıcı yazma komutları varsa engelle; salt-okunur STI/STDI/STVR/STPX/STF izinli
      if (compact.startsWith('STSBR') || compact.startsWith('STWBR')) {
        throw DiagnosticSecurityException(
          'Kalıcı STN baud/EEPROM yazma komutu ($rawCommand) engellendi.',
          blockedCommand: rawCommand,
        );
      }
      return;
    }

    // 2. Hex teşhis yükü (OBD-II / UDS / KWP2000)
    if (compact.length < 2 || compact.length.isOdd || !_pureHexRegex.hasMatch(compact)) {
      throw DiagnosticSecurityException(
        'Geçersiz hex teşhis komutu: $rawCommand',
        blockedCommand: rawCommand,
      );
    }

    final sid = int.parse(compact.substring(0, 2), radix: 16);
    final sub = compact.length >= 4
        ? int.parse(compact.substring(2, 4), radix: 16)
        : null;

    assertAllowedServiceBytes(
      [sid, ?sub],
      rawLabel: rawCommand,
      clearAuthorization: clearAuthorization,
    );
  }

  /// Ham bayt dizisi (DoIP veya CAN ISO-TP) için SID güvenlik doğrulaması yapar.
  static void assertAllowedServiceBytes(
    List<int> bytes, {
    String? rawLabel,
    ClearAuthorizationToken? clearAuthorization,
  }) {
    if (bytes.isEmpty) {
      throw const DiagnosticSecurityException('Boş servis bayt dizisi gönderilemez.');
    }
    final sid = bytes[0] & 0xFF;
    final sub = bytes.length >= 2 ? (bytes[1] & 0xFF) : null;

    if (forbiddenWriteSids.contains(sid)) {
      throw DiagnosticSecurityException(
        'Yasaklı UDS yazma/kodlama/flash/reset servisi engellendi: '
        'SID 0x${sid.toRadixString(16).toUpperCase().padLeft(2, '0')}.',
        blockedCommand: rawLabel,
      );
    }

    // Keşifte otomatik 10 03 (ExtendedDiagnosticSession) yasak
    if (sid == 0x10) {
      throw DiagnosticSecurityException(
        'Otomatik tanı oturumu değiştirme komutu (0x10 ${sub?.toRadixString(16).toUpperCase() ?? ''}) '
        'zararsız keşif yasası gereği engellendi.',
        blockedCommand: rawLabel,
      );
    }

    // Kilitli silme servisleri: OBD-II 0x04 veya UDS 0x14
    if (sid == 0x04 || sid == 0x14) {
      if (clearAuthorization == null) {
        throw DiagnosticSecurityException(
          'Arıza silme servisi (0x${sid.toRadixString(16).toUpperCase().padLeft(2, '0')}) '
          'çift aşamalı kullanıcı güvenlik onayı olmadan gönderilemez.',
          blockedCommand: rawLabel,
        );
      }
      if (clearAuthorization.measuredRpm != null &&
          clearAuthorization.measuredRpm! > 0) {
        throw EngineRunningClearBlockedException(
          measuredRpm: clearAuthorization.measuredRpm!,
        );
      }
      return;
    }

    if (!readOnlyAllowedSids.contains(sid)) {
      throw DiagnosticSecurityException(
        'İzin listesinde olmayan teşhis servisi engellendi: '
        'SID 0x${sid.toRadixString(16).toUpperCase().padLeft(2, '0')}.',
        blockedCommand: rawLabel,
      );
    }
  }
}
