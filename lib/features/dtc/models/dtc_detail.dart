import '../../../obd/protocol/ecu_directory_service.dart';
import '../../vehicles/vehicle_profile.dart';

/// Arıza kodunun müdahale aciliyeti seviyesi.
enum DtcSeverity {
  critical('Kritik Öncelik'),
  moderate('Orta Öncelik'),
  advisory('Bilgi / Takip');

  const DtcSeverity(this.labelTurkish);
  final String labelTurkish;
}

/// Tek bir arıza kodu için sadeleştirilmiş ve Türkiye pazarına uyarlanmış Türkçe bilgi kaydı.
class DtcKnowledgeEntry {
  const DtcKnowledgeEntry({
    required this.code,
    required this.titleTurkish,
    required this.plainSummaryTurkish,
    required this.systemTurkish,
    required this.severity,
    required this.canDriveSafely,
    required this.drivingAdviceTurkish,
    required this.commonCausesTurkish,
    required this.recommendedChecksTurkish,
    this.lpgContextNoteTurkish,
    this.dieselContextNoteTurkish,
    this.isExactDatabaseMatch = true,
    this.ftbHex,
    this.ftbDescriptionTurkish,
    this.isGmSymptomTable = false,
  });

  final String code;
  final String titleTurkish;
  final String plainSummaryTurkish;
  final String systemTurkish;
  final DtcSeverity severity;
  final bool canDriveSafely;
  final String drivingAdviceTurkish;
  final List<String> commonCausesTurkish;
  final List<String> recommendedChecksTurkish;
  final String? lpgContextNoteTurkish;
  final String? dieselContextNoteTurkish;
  final bool isExactDatabaseMatch;
  final String? ftbHex;
  final String? ftbDescriptionTurkish;
  final bool isGmSymptomTable;

  /// Seçili aracın yakıt, model yılı (Euro 3/4/5/6) ve arızayı bildiren ECU/sistem
  /// kategorisine göre uygun ek bağlam notunu döner.
  /// - Şanzıman (`7E9`), ABS, BSI gibi motor dışı modüllerde veya akü/voltaj (`P0560-P0563`),
  ///   şanzıman (`P07xx-P09xx`) arızalarında DPF/kızdırma/LPG motor notu ASLA gösterilmez.
  String? resolveVehicleNote(
    VehicleProfile? vehicle, {
    String? ecuAddress,
  }) {
    if (vehicle == null) {
      return null;
    }
    if (_isNonEngineFaultOrEcu(code: code, ecuAddress: ecuAddress)) {
      return null;
    }

    String? rawNote;
    if (vehicle.hasLpg && lpgContextNoteTurkish != null) {
      rawNote = lpgContextNoteTurkish;
    } else if (vehicle.fuelType.labelTurkish == 'Motorin' &&
        dieselContextNoteTurkish != null) {
      rawNote = dieselContextNoteTurkish;
    }
    if (rawNote == null) return null;
    return _adaptEuroStandardText(rawNote, vehicle.year);
  }

  static bool _isNonEngineFaultOrEcu({
    required String code,
    String? ecuAddress,
  }) {
    if (EcuDirectoryService.isNonEngineSubsystemEcu(ecuAddress)) {
      return true;
    }
    final upper = code.trim().toUpperCase();
    if (upper.isEmpty) return false;
    // Gövde (B), Şasi (C), Ağ (U) kodlarında dizel DPF/kızdırma/LPG motor notu anlamsızdır.
    if (!upper.startsWith('P')) return true;
    // Sistem voltajı / akü / şarj kodları (P0560..P0563)
    if (upper == 'P0560' ||
        upper == 'P0561' ||
        upper == 'P0562' ||
        upper == 'P0563') {
      return true;
    }
    // Şanzıman ve aktarma kodları (P07xx, P08xx, P09xx)
    if (upper.length >= 3 &&
        (upper[2] == '7' || upper[2] == '8' || upper[2] == '9')) {
      return true;
    }
    return false;
  }

  /// Model yılına göre sabit "Euro 5/6" ibaresini doğru Euro sınıfına (Euro 3/4/5/6) uyarlar.
  static String _adaptEuroStandardText(String text, int year) {
    if (!text.contains('Euro 5/6')) return text;
    final euroLabel = year <= 2005
        ? 'Euro 3'
        : (year <= 2010
            ? 'Euro 4'
            : (year <= 2014 ? 'Euro 5' : 'Euro 6'));
    return text.replaceAll('Euro 5/6', euroLabel);
  }

  DtcKnowledgeEntry copyWith({
    String? titleTurkish,
    String? plainSummaryTurkish,
    String? drivingAdviceTurkish,
    List<String>? commonCausesTurkish,
    List<String>? recommendedChecksTurkish,
    String? ftbHex,
    String? ftbDescriptionTurkish,
    bool? isGmSymptomTable,
  }) {
    return DtcKnowledgeEntry(
      code: code,
      titleTurkish: titleTurkish ?? this.titleTurkish,
      plainSummaryTurkish: plainSummaryTurkish ?? this.plainSummaryTurkish,
      systemTurkish: systemTurkish,
      severity: severity,
      canDriveSafely: canDriveSafely,
      drivingAdviceTurkish: drivingAdviceTurkish ?? this.drivingAdviceTurkish,
      commonCausesTurkish: commonCausesTurkish ?? this.commonCausesTurkish,
      recommendedChecksTurkish:
          recommendedChecksTurkish ?? this.recommendedChecksTurkish,
      lpgContextNoteTurkish: lpgContextNoteTurkish,
      dieselContextNoteTurkish: dieselContextNoteTurkish,
      isExactDatabaseMatch: isExactDatabaseMatch,
      ftbHex: ftbHex ?? this.ftbHex,
      ftbDescriptionTurkish:
          ftbDescriptionTurkish ?? this.ftbDescriptionTurkish,
      isGmSymptomTable: isGmSymptomTable ?? this.isGmSymptomTable,
    );
  }
}
