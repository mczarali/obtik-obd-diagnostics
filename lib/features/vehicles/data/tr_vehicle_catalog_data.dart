import '../models/vehicle_catalog_models.dart';
import 'catalog_asia_us_tr_ev.dart';
import 'catalog_germany_vag_uk.dart';
import 'catalog_tr_italy_france.dart';

/// Türkiye vasıta pazarı binek, SUV ve hafif ticari tam araç kataloğu.
class TrVehicleCatalogData {
  static final List<CatalogModelEntry> entries = List.unmodifiable([
    ...CatalogTrItalyFrance.entries,
    ...CatalogGermanyVagUk.entries,
    ...CatalogAsiaUsTrEv.entries,
  ]);
}
