import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/logging/diagnostic_logger.dart';
import '../../core/storage/local_database.dart';

/// Desteklenen Türkiye araç yakıt/enerji türleri.
enum FuelType {
  benzin('Benzin'),
  motorin('Motorin'),
  lpg('LPG'),
  hibrit('Hibrit'),
  elektrik('Elektrik');

  const FuelType(this.labelTurkish);
  final String labelTurkish;

  /// Pompa yakıt fiyat tablosunda listelenen ana türler.
  static const List<FuelType> pumpTypes = [benzin, motorin, lpg];

  static FuelType fromLabel(String raw) {
    final norm = raw.trim().toLowerCase();
    if (norm.contains('motorin') || norm.contains('dizel')) {
      return FuelType.motorin;
    }
    if (norm.contains('lpg') || norm.contains('otogaz')) {
      return FuelType.lpg;
    }
    if (norm.contains('hibrit') || norm.contains('hybrid')) {
      return FuelType.hibrit;
    }
    if (norm.contains('elektrik')) {
      return FuelType.elektrik;
    }
    return FuelType.benzin;
  }
}

/// Akaryakıt fiyat anlık görüntüsü.
class FuelPriceSet {
  const FuelPriceSet({
    required this.benzinTl,
    required this.motorinTl,
    required this.lpgTl,
    required this.updatedAt,
    this.isManualBenzin = false,
    this.isManualMotorin = false,
    this.isManualLpg = false,
    this.sourceNoteTurkish = 'Varsayılan Yerel Önbellek',
  });

  final double benzinTl;
  final double motorinTl;
  final double lpgTl;
  final DateTime updatedAt;
  final bool isManualBenzin;
  final bool isManualMotorin;
  final bool isManualLpg;
  final String sourceNoteTurkish;

  static final FuelPriceSet defaults = FuelPriceSet(
    benzinTl: 44.85,
    motorinTl: 45.20,
    lpgTl: 23.60,
    updatedAt: DateTime(2026, 12, 1),
    sourceNoteTurkish: 'Başlangıç Referans Fiyatları',
  );

  double priceFor(FuelType type) {
    switch (type) {
      case FuelType.benzin:
      case FuelType.hibrit:
        return benzinTl;
      case FuelType.motorin:
        return motorinTl;
      case FuelType.lpg:
        return lpgTl;
      case FuelType.elektrik:
        return 0.0;
    }
  }

  bool isManualFor(FuelType type) {
    switch (type) {
      case FuelType.benzin:
      case FuelType.hibrit:
        return isManualBenzin;
      case FuelType.motorin:
        return isManualMotorin;
      case FuelType.lpg:
        return isManualLpg;
      case FuelType.elektrik:
        return false;
    }
  }

  FuelPriceSet copyWith({
    double? benzinTl,
    double? motorinTl,
    double? lpgTl,
    DateTime? updatedAt,
    bool? isManualBenzin,
    bool? isManualMotorin,
    bool? isManualLpg,
    String? sourceNoteTurkish,
  }) {
    return FuelPriceSet(
      benzinTl: benzinTl ?? this.benzinTl,
      motorinTl: motorinTl ?? this.motorinTl,
      lpgTl: lpgTl ?? this.lpgTl,
      updatedAt: updatedAt ?? this.updatedAt,
      isManualBenzin: isManualBenzin ?? this.isManualBenzin,
      isManualMotorin: isManualMotorin ?? this.isManualMotorin,
      isManualLpg: isManualLpg ?? this.isManualLpg,
      sourceNoteTurkish: sourceNoteTurkish ?? this.sourceNoteTurkish,
    );
  }
}

/// İnternet üzerinden güncel Türkiye akaryakıt pompa fiyatlarını çeken,
/// yerel SQLite önbelleğine yazan ve kullanıcı manuel fiyat ezmesini destekleyen servis.
class FuelPriceService {
  FuelPriceService({
    required this._database,
    required this._logger,
    http.Client? httpClient,
    List<Uri>? endpoints,
  })  : _httpClient = httpClient ?? http.Client(),
        _endpoints = endpoints ??
            [
              Uri.parse('https://ucuzyakitbul.com.tr/api/prices/national'),
              Uri.parse('https://api.apibir.com/v1/fuel/prices?city=istanbul'),
            ];

  final LocalDatabase _database;
  final DiagnosticLogger _logger;
  final http.Client _httpClient;
  final List<Uri> _endpoints;

  /// Yerel veritabanından kayıtlı akaryakıt fiyatlarını yükler; yoksa başlangıç değerlerini yazar.
  Future<FuelPriceSet> loadPrices() async {
    final rows = await _database.listFuelPrices();
    if (rows.isEmpty) {
      final def = FuelPriceSet.defaults;
      await _persistSet(def);
      return def;
    }

    var current = FuelPriceSet.defaults;
    DateTime latestUpdate = current.updatedAt;
    for (final row in rows) {
      final type = FuelType.fromLabel(row['fuel_type'] as String? ?? '');
      final price = (row['price_per_liter'] as num?)?.toDouble();
      final manual = ((row['is_manual_override'] as int?) ?? 0) == 1;
      final updated = DateTime.tryParse(row['updated_at'] as String? ?? '');
      if (updated != null && updated.isAfter(latestUpdate)) {
        latestUpdate = updated;
      }
      if (price == null || price <= 0) continue;

      switch (type) {
        case FuelType.benzin:
          current = current.copyWith(
            benzinTl: price,
            isManualBenzin: manual,
          );
        case FuelType.motorin:
          current = current.copyWith(
            motorinTl: price,
            isManualMotorin: manual,
          );
        case FuelType.lpg:
          current = current.copyWith(
            lpgTl: price,
            isManualLpg: manual,
          );
        case FuelType.hibrit:
          current = current.copyWith(
            benzinTl: price,
            isManualBenzin: manual,
          );
        case FuelType.elektrik:
          break;
      }
    }

    return current.copyWith(
      updatedAt: latestUpdate,
      sourceNoteTurkish: 'Yerel Kayıtlı Fiyatlar',
    );
  }

  /// "Güncelle" butonuna basıldığında internet üzerinden güncel Türkiye yakıt fiyatlarını çeker.
  /// Ağ erişilemezse mevcut yerel/manuel fiyatları kaybetmeden açıklayıcı Türkçe durum döner.
  Future<({FuelPriceSet prices, bool fetchedFromNetwork, String messageTurkish})>
      refreshFromInternet() async {
    final existing = await loadPrices();

    for (final uri in _endpoints) {
      try {
        final response = await _httpClient
            .get(uri, headers: const {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 6));

        if (response.statusCode != 200) continue;
        final decodedBody = utf8.decode(response.bodyBytes, allowMalformed: true);
        final parsed = parseFuelPricesJson(decodedBody);
        if (parsed == null) continue;

        final updated = FuelPriceSet(
          benzinTl: parsed.benzinTl,
          motorinTl: parsed.motorinTl,
          lpgTl: parsed.lpgTl,
          updatedAt: DateTime.now(),
          isManualBenzin: false,
          isManualMotorin: false,
          isManualLpg: false,
          sourceNoteTurkish: 'İnternetten Güncellendi',
        );
        await _persistSet(updated);
        _logger.info('Yakıt', 'Akaryakıt fiyatları internetten güncellendi.');
        return (
          prices: updated,
          fetchedFromNetwork: true,
          messageTurkish: 'Güncel akaryakıt fiyatları başarıyla güncellendi.',
        );
      } catch (e) {
        _logger.warn('Yakıt', 'Fiyat kaynağına ulaşılamadı ($uri): $e');
      }
    }

    return (
      prices: existing,
      fetchedFromNetwork: false,
      messageTurkish:
          'İnternet fiyat servisine ulaşılamadı; kayıtlı yerel fiyatlar korundu. Dilerseniz fiyata dokunarak elle girebilirsiniz.',
    );
  }

  /// Kullanıcının doğrudan yakıt alanına dokunarak manuel pompa fiyatı girmesini kaydeder.
  Future<FuelPriceSet> setManualPrice({
    required FuelType fuelType,
    required double newPriceTl,
  }) async {
    if (newPriceTl <= 0 || newPriceTl > 500) {
      throw ArgumentError('Lütfen 0 ile 500 TL arasında geçerli bir litre fiyatı girin.');
    }
    final current = await loadPrices();
    final now = DateTime.now();

    final storageFuelType =
        fuelType == FuelType.hibrit ? FuelType.benzin : fuelType;
    await _database.upsertFuelPrice(
      fuelType: storageFuelType.labelTurkish,
      pricePerLiter: newPriceTl,
      isManualOverride: true,
    );

    switch (fuelType) {
      case FuelType.benzin:
      case FuelType.hibrit:
      case FuelType.elektrik:
        return current.copyWith(
          benzinTl: newPriceTl,
          isManualBenzin: true,
          updatedAt: now,
          sourceNoteTurkish: 'Kullanıcı Tarafından Güncellendi',
        );
      case FuelType.motorin:
        return current.copyWith(
          motorinTl: newPriceTl,
          isManualMotorin: true,
          updatedAt: now,
          sourceNoteTurkish: 'Kullanıcı Tarafından Güncellendi',
        );
      case FuelType.lpg:
        return current.copyWith(
          lpgTl: newPriceTl,
          isManualLpg: true,
          updatedAt: now,
          sourceNoteTurkish: 'Kullanıcı Tarafından Güncellendi',
        );
    }
  }

  /// Farklı JSON yanıt biçimlerinden Benzin / Motorin / LPG değerlerini esnek ayrıştırır.
  static ({double benzinTl, double motorinTl, double lpgTl})?
      parseFuelPricesJson(String body) {
    final dynamic decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return null;

    var target = decoded;
    if (decoded['data'] is List && (decoded['data'] as List).isNotEmpty) {
      final first = (decoded['data'] as List).first;
      if (first is Map<String, dynamic>) {
        target = first['prices'] is Map<String, dynamic>
            ? first['prices'] as Map<String, dynamic>
            : first;
      }
    } else if (decoded['data'] is Map<String, dynamic>) {
      target = decoded['data'] as Map<String, dynamic>;
    } else if (decoded['prices'] is Map<String, dynamic>) {
      target = decoded['prices'] as Map<String, dynamic>;
    }

    double? readNumber(List<String> keys) {
      for (final k in keys) {
        final v = target[k];
        if (v is num && v > 0) return v.toDouble();
        if (v is String) {
          final parsed = double.tryParse(v.replaceAll(',', '.').trim());
          if (parsed != null && parsed > 0) return parsed;
        }
      }
      return null;
    }

    final benzin = readNumber(['benzin', 'gasoline', 'kursunsuz', 'petrol']);
    final motorin = readNumber(['motorin', 'diesel', 'dizel']);
    final lpg = readNumber(['lpg', 'autogas', 'otogaz']);

    if (benzin == null || motorin == null || lpg == null) return null;
    return (benzinTl: benzin, motorinTl: motorin, lpgTl: lpg);
  }

  Future<void> _persistSet(FuelPriceSet set) async {
    await _database.upsertFuelPrice(
      fuelType: FuelType.benzin.labelTurkish,
      pricePerLiter: set.benzinTl,
      isManualOverride: set.isManualBenzin,
    );
    await _database.upsertFuelPrice(
      fuelType: FuelType.motorin.labelTurkish,
      pricePerLiter: set.motorinTl,
      isManualOverride: set.isManualMotorin,
    );
    await _database.upsertFuelPrice(
      fuelType: FuelType.lpg.labelTurkish,
      pricePerLiter: set.lpgTl,
      isManualOverride: set.isManualLpg,
    );
  }
}
