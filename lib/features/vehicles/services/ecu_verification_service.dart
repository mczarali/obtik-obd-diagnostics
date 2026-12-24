import '../../../obd/models/ecu_identity.dart';
import '../models/vehicle_catalog_models.dart';
import '../vehicle_profile.dart';
import 'vehicle_catalog_service.dart';

/// Canlı OBD-II el sıkışmasından dönen VIN / CALID / Protokol / ECU Adresi bilgisiyle
/// seçili aracın gerçek takılı ECU donanımını doğrulayan servis.
class EcuVerificationResult {
  const EcuVerificationResult({
    required this.hasBetterMatch,
    required this.detectedEcu,
    required this.reasonTurkish,
  });

  final bool hasBetterMatch;
  final EcuOption? detectedEcu;
  final String reasonTurkish;
}

class EcuVerificationService {
  const EcuVerificationService({
    this.catalogService = const VehicleCatalogService(),
  });

  final VehicleCatalogService catalogService;

  /// OBD bağlantısı kurulduğunda okunan EcuIdentity ile seçili aracın ECU'sunu kıyaslar.
  EcuVerificationResult verifyConnectedEcu({
    required VehicleProfile activeVehicle,
    required EcuIdentity connectedIdentity,
  }) {
    final matched = catalogService.findTechnicalSpecsForProfile(activeVehicle);
    if (matched == null) {
      return const EcuVerificationResult(
        hasBetterMatch: false,
        detectedEcu: null,
        reasonTurkish: 'Araç kataloğu eşleşmesi bulunamadı; mevcut bağlantı sürdürülüyor.',
      );
    }

    final candidates = matched.variant.compatibleEcus;
    if (candidates.isEmpty) {
      return const EcuVerificationResult(
        hasBetterMatch: false,
        detectedEcu: null,
        reasonTurkish: 'Alternatif ECU adayı tanımlı değil.',
      );
    }

    final calId = (connectedIdentity.calibrationId ?? '').toUpperCase();
    EcuOption? bestCandidate;
    var bestScore = -1;

    for (final candidate in candidates) {
      var score = 0;

      // 1. Kalibrasyon Kimliği (CALID) ön eki eşleşmesi en güçlü kanıttır
      for (final prefix in candidate.calIdPrefixes) {
        if (calId.isNotEmpty && calId.contains(prefix.toUpperCase())) {
          score += 100;
          break;
        }
      }

      // 2. Protokol uyumu
      if (candidate.protocol == connectedIdentity.protocol) {
        score += 30;
      }

      // 3. ECU donanım adresi uyumu (ör. 7E8 vs 18DAF110 vs 10)
      if (connectedIdentity.ecuAddresses.contains(candidate.ecuAddress)) {
        score += 20;
      }

      if (score > bestScore) {
        bestScore = score;
        bestCandidate = candidate;
      }
    }

    if (bestCandidate == null || bestScore < 30) {
      return const EcuVerificationResult(
        hasBetterMatch: false,
        detectedEcu: null,
        reasonTurkish: 'Seçili ECU mevcut bağlantıyla uyumlu görünüyor.',
      );
    }

    final currentSelectedNorm = activeVehicle.selectedEcu.toLowerCase();
    final detectedNorm = bestCandidate.name.toLowerCase();
    final isAlreadyExact = currentSelectedNorm == detectedNorm ||
        bestCandidate.calIdPrefixes.any(
          (p) => currentSelectedNorm.contains(p.toLowerCase()),
        );

    if (isAlreadyExact) {
      return EcuVerificationResult(
        hasBetterMatch: false,
        detectedEcu: bestCandidate,
        reasonTurkish: 'Doğru ECU (${bestCandidate.name}) zaten seçili.',
      );
    }

    return EcuVerificationResult(
      hasBetterMatch: true,
      detectedEcu: bestCandidate,
      reasonTurkish:
          'Kalibrasyon kimliği (${calId.isEmpty ? connectedIdentity.primaryEcuAddress : calId}) ile ${bestCandidate.name} tespit edildi.',
    );
  }
}
