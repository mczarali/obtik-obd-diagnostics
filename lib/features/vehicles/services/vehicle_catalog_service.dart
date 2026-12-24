import '../data/tr_vehicle_catalog_data.dart';
import '../models/vehicle_catalog_models.dart';
import '../vehicle_profile.dart';

/// Türkiye vasıta kataloğu arama, filtreleme ve teknik veri çözümleme servisi.
class VehicleCatalogService {
  const VehicleCatalogService({this._catalog});

  final List<CatalogModelEntry>? _catalog;
  List<CatalogModelEntry> get catalog => _catalog ?? TrVehicleCatalogData.entries;

  /// Türkçe ve Avrupa araç markası karakterlerini aksansız küçük harfe normalleştirir (citroen -> Citroën, skoda -> Škoda).
  static String normalizeTurkish(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Š', 's')
        .replaceAll('š', 's')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c')
        .replaceAll('É', 'e')
        .replaceAll('é', 'e')
        .replaceAll('È', 'e')
        .replaceAll('è', 'e')
        .replaceAll('Ê', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('ë', 'e')
        .replaceAll('Ä', 'a')
        .replaceAll('ä', 'a')
        .replaceAll('Á', 'a')
        .replaceAll('á', 'a')
        .replaceAll('ò', 'o')
        .replaceAll('ß', 'ss')
        .toLowerCase()
        .trim();
  }

  /// Tüm katalogdaki benzersiz marka listesini alfabetik döner.
  List<String> listAllMakes({String query = ''}) {
    final normQ = normalizeTurkish(query);
    final makes = <String>{};
    for (final entry in catalog) {
      if (normQ.isEmpty || matchesQuery(entry, normQ)) {
        makes.add(entry.make);
      }
    }
    final sorted = makes.toList()..sort();
    return sorted;
  }

  /// Seçili marka (veya arama metni) için modelleri A-Z sıralı döner.
  List<CatalogModelEntry> listModels({String? make, String query = ''}) {
    final normQ = normalizeTurkish(query);
    final normMake = make == null ? null : normalizeTurkish(make);

    final list = catalog.where((entry) {
      if (normMake != null && normalizeTurkish(entry.make) != normMake) {
        return false;
      }
      if (normQ.isEmpty) return true;
      return matchesQuery(entry, normQ);
    }).toList();
    list.sort(
      (a, b) => normalizeTurkish(a.model).compareTo(normalizeTurkish(b.model)),
    );
    return list;
  }

  bool matchesQuery(CatalogModelEntry entry, String normalizedQuery) {
    final tokens = normalizedQuery
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return true;

    final searchable = normalizeTurkish(
      '${entry.make} ${entry.model} ${entry.vehicleClassTurkish} '
      '${entry.variants.map((v) => '${v.engineName} ${v.engineCode}').join(' ')}',
    );
    return tokens.every(searchable.contains);
  }

  /// "Bilmiyorum" seçildiğinde Türkiye pazarında en olası ECU'yu 2 sn içinde otomatik belirler.
  Future<EcuOption> resolveMostProbableTurkishEcu(
    CatalogEngineVariant variant, {
    Duration simulatedDecisionDelay = const Duration(milliseconds: 450),
  }) async {
    if (simulatedDecisionDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDecisionDelay);
    }
    return variant.mostProbableTurkishEcu;
  }

  /// Kayıtlı bir araç profili için katalogdaki eşleşen fabrika teknik özelliklerini bulur.
  ({CatalogModelEntry model, CatalogEngineVariant variant})?
      findTechnicalSpecsForProfile(VehicleProfile profile) {
    final normMake = normalizeTurkish(profile.make);
    final normModel = normalizeTurkish(profile.model);
    final normEngine = normalizeTurkish(profile.engineName);
    final normCode = normalizeTurkish(profile.engineCode);

    CatalogModelEntry? matchedEntry;
    for (final entry in catalog) {
      if (normalizeTurkish(entry.make) != normMake) continue;
      final entryModel = normalizeTurkish(entry.model);
      if (entryModel == normModel ||
          entryModel.contains(normModel) ||
          normModel.contains(entryModel)) {
        matchedEntry = entry;
        if (entryModel == normModel) break;
      }
    }
    if (matchedEntry == null || matchedEntry.variants.isEmpty) return null;

    bool matchesNameOrCode(CatalogEngineVariant v) {
      final vCode = normalizeTurkish(v.engineCode);
      final vName = normalizeTurkish(v.engineName);
      return vCode == normCode ||
          vName == normEngine ||
          vName.contains(normEngine) ||
          normEngine.contains(vName);
    }

    // 1. Öncelik: Hem motor kodu/adı hem üretim yılı uyuşan seçenek
    for (final v in matchedEntry.variants) {
      if (v.supportsYear(profile.year) && matchesNameOrCode(v)) {
        return (model: matchedEntry, variant: v);
      }
    }
    // 2. Öncelik: Motor kodu/adı uyuşan seçenek
    for (final v in matchedEntry.variants) {
      if (matchesNameOrCode(v)) {
        return (model: matchedEntry, variant: v);
      }
    }
    // 3. Öncelik: Aynı yıl ve yakıt türüne sahip seçenek
    for (final v in matchedEntry.variants) {
      if (v.supportsYear(profile.year) && v.fuelType == profile.fuelType) {
        return (model: matchedEntry, variant: v);
      }
    }
    return (model: matchedEntry, variant: matchedEntry.variants.first);
  }
}
