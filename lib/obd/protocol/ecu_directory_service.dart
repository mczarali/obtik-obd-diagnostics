import '../models/ecu_scan_outcome.dart';
import '../models/obd_protocol.dart';
import 'oem_protocol_profile.dart';

/// Marka ve VIN WMI tabanlı güvenli, veri güdümlü salt-okunur ECU adres rehberi.
///
/// KURAL: Tüm marka stratejileri katı yalıtımlı `OemProtocolProfileRegistry` üzerinden
/// çözümlenir; marka belirlenemezse asla kör 11-bit/29-bit tarama yapılmaz.
class EcuDirectoryService {
  const EcuDirectoryService._();

  static const List<EcuTargetDefinition> standardCoreTargets =
      OemProtocolProfileRegistry.standard11BitCoreTargets;

  static List<EcuTargetDefinition> get psaPlatformTargets =>
      OemProtocolProfileRegistry.psa.targets;

  /// VIN ilk 3 karakterinden (WMI) araç marka grubunu tahmin eder.
  static String? guessBrandFromVin(String? vin) {
    final profile = OemProtocolProfileRegistry.resolve(vin: vin);
    if (profile.id == OemProtocolProfileRegistry.universal.id) return null;
    return profile.oemKey;
  }

  /// Marka adını katalog anahtarına normalleştirir.
  static String? normalizeBrandKey(String? brand) {
    final profile = OemProtocolProfileRegistry.resolve(brand: brand);
    if (profile.id == OemProtocolProfileRegistry.universal.id) return null;
    return profile.oemKey;
  }

  /// Araç eski GM/GMLAN platformu mu (GM FTB semptom tablosu için)?
  static bool isGmPlatform({
    String? brand,
    String? model,
    String? vin,
    int? year,
  }) {
    final profile = OemProtocolProfileRegistry.resolve(
      vin: vin,
      brand: brand,
      model: model,
      year: year,
    );
    return profile.useGmSymptomFtb;
  }

  /// Aktif araç/VIN için tam `OemProtocolProfile` stratejisini çözer.
  static OemProtocolProfile resolveProfile({
    String? vin,
    String? brand,
    String? model,
    int? year,
  }) {
    return OemProtocolProfileRegistry.resolve(
      vin: vin,
      brand: brand,
      model: model,
      year: year,
    );
  }

  /// Verilen araç profili/VIN ve algılanan CAN bit uzunluğu için güvenli tarama hedeflerini döner.
  static List<EcuTargetDefinition> targetsForVehicle({
    String? brand,
    String? model,
    String? vin,
    int? year,
    ObdProtocol detectedProtocol = ObdProtocol.auto,
    bool quickScanOnly = false,
    bool isDoipConnection = false,
  }) {
    final profile = OemProtocolProfileRegistry.resolve(
      vin: vin,
      brand: brand,
      model: model,
      year: year,
    );
    return profile.selectTargets(
      detectedProtocol: detectedProtocol,
      quickScanOnly: quickScanOnly,
      isDoipConnection: isDoipConnection,
    );
  }

  /// Ham ECU adresini (`7E8`, `7E9`, `18DAF110`, `652`, `68D` vb.) kullanıcı dostu
  /// okunabilir Türkçe etikete çevirir (ör. `7E8 • Motor (ECM)`).
  static String formatReadableEcuLabel(String rawEcuAddress) {
    final addr = rawEcuAddress.trim().toUpperCase();
    if (addr.isEmpty) return 'ECU';
    final name = switch (addr) {
      '7E8' || '18DAF110' || '688' => 'Motor (ECM)',
      '7E9' || '18DAF118' || '18DAF111' || '689' => 'Şanzıman (TCM)',
      '7EA' => 'Güç Aktarma #2',
      '7EB' => 'Güç Aktarma #3',
      '652' || '541' || '74A' || '72E' || '778' || '765' || '758' || '18DAF140' =>
        'BSI / Gövde (BCM)',
      '68D' || '543' || '74B' || '768' || '77D' || '760' || '7B8' || '7D9' || '18DAF128' =>
        'ABS / ESP',
      '68F' || '545' || '74C' || '73F' || '77F' || '772' || '788' || '7DA' || '18DAF158' =>
        'Hava Yastığı (SRS)',
      '695' || '544' || '738' || '18DAF130' => 'Elektrikli Direksiyon (EPS)',
      '692' => 'DPF / FAP Katkı',
      '77A' => 'CAN Gateway',
      '77E' || '728' || '547' || '7C8' || '7CE' || '18DAF160' => 'Gösterge Paneli (IPC)',
      '73B' => 'Klima (HVAC)',
      _ => null,
    };
    return name != null ? '$addr • $name' : 'ECU: $addr';
  }

  /// Verilen ECU adresi motor/egzoz/yakıt dışında bir alt modül mü (ör. TCM/ABS/BSI/Airbag)?
  static bool isNonEngineSubsystemEcu(String? rawEcuAddress) {
    if (rawEcuAddress == null || rawEcuAddress.trim().isEmpty) return false;
    final addr = rawEcuAddress.trim().toUpperCase();
    // Motor ECU adresleri: 7E8, 18DAF110, 688, 692 (DPF), ISO 10/11
    const engineAddresses = {'7E8', '18DAF110', '688', '692', '10', '11'};
    return !engineAddresses.contains(addr);
  }
}
