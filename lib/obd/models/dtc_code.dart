/// Arıza kodu durumu (Mod 03: Aktif, Mod 07: Bekleyen, Mod 0A: Kalıcı).
enum DtcStatus {
  active('Aktif Arıza'),
  pending('Bekleyen Arıza'),
  permanent('Kalıcı Arıza');

  const DtcStatus(this.labelTurkish);
  final String labelTurkish;
}

/// Çözümlenmiş OBD-II arıza kodu kaydı.
class DtcCode {
  const DtcCode({
    required this.code,
    required this.status,
    this.ecuAddress = '7E8',
  });

  final String code;
  final DtcStatus status;
  final String ecuAddress;

  String get systemCategoryTurkish {
    if (code.isEmpty) return 'Bilinmeyen Sistem';
    switch (code[0]) {
      case 'P':
        return 'Motor ve Güç Aktarma Sistemi';
      case 'C':
        return 'Şasi ve Fren (ABS/ESP) Sistemi';
      case 'B':
        return 'Gövde ve Güvenlik (Hava Yastığı) Sistemi';
      case 'U':
        return 'Ağ ve CAN-Bus Haberleşme Sistemi';
      default:
        return 'Diğer Sistem';
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DtcCode &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          status == other.status &&
          ecuAddress == other.ecuAddress;

  @override
  int get hashCode => Object.hash(code, status, ecuAddress);
}
