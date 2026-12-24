import 'package:flutter_test/flutter_test.dart';
import 'package:obtik/features/fuel/fuel_price_service.dart';
import 'package:obtik/features/vehicles/services/ecu_verification_service.dart';
import 'package:obtik/features/vehicles/services/vehicle_catalog_service.dart';
import 'package:obtik/features/vehicles/vehicle_profile.dart';
import 'package:obtik/obd/models/ecu_identity.dart';
import 'package:obtik/obd/models/obd_protocol.dart';

void main() {
  const catalog = VehicleCatalogService();
  const ecuVerifier = EcuVerificationService(catalogService: catalog);

  group('VehicleCatalogService Türkiye Araç Kataloğu Testleri', () {
    test('Türkçe aksan duyarsız arama ve marka/sınıf kapsamını doğrular', () {
      final makes = catalog.listAllMakes();
      expect(makes.length, greaterThanOrEqualTo(45));
      expect(catalog.catalog.length, greaterThanOrEqualTo(150));

      expect(catalog.listAllMakes(query: 'citroen'), contains('Citroën'));
      expect(catalog.listAllMakes(query: 'tofas'), contains('Tofaş'));
      expect(catalog.listModels(query: 'doblo').first.model, 'Doblò');
      expect(catalog.listModels(query: 'togg').first.make, 'Togg');
      expect(
        catalog.listModels(make: 'Volkswagen').map((m) => m.model),
        containsAll(['Polo', 'Golf', 'Bora', 'Jetta', 'Passat', 'Tiguan', 'Caddy']),
      );
      expect(
        catalog.listModels(make: 'Opel').map((m) => m.model),
        containsAll(['Corsa', 'Astra', 'Vectra', 'Insignia', 'Mokka', 'Grandland']),
      );

      final fiatModels = catalog.listModels(make: 'Fiat');
      expect(
        fiatModels.any((m) => m.vehicleClassTurkish == 'Hafif Ticari'),
        isTrue,
      );
      expect(
        fiatModels.any((m) => m.vehicleClassTurkish == 'Binek Otomobil'),
        isTrue,
      );
    });

    test('"Bilmiyorum" seçeneği 2 saniye altında en olası Türkiye ECU seçimini yapar',
        () async {
      final linea = catalog.listModels(make: 'Fiat', query: 'Linea').first;
      final fire14 =
          linea.variants.firstWhere((v) => v.engineName.contains('1.4 Fire'));

      final sw = Stopwatch()..start();
      final ecu = await catalog.resolveMostProbableTurkishEcu(
        fire14,
        simulatedDecisionDelay: const Duration(milliseconds: 250),
      );
      sw.stop();

      expect(sw.elapsedMilliseconds, lessThan(2000));
      expect(ecu.name, contains('IAW 5SF8'));
    });

    test('Marka/model bazlı teknik özellikler (Civic 88°C vs BMW 108°C) doğru döner',
        () {
      const civic = VehicleProfile(
        id: 'civic-1',
        make: 'Honda',
        model: 'Civic',
        year: 2019,
        engineCode: 'R16B1',
        engineName: '1.6 i-VTEC (Eco)',
        fuelType: FuelType.benzin,
        hasLpg: true,
        selectedEcu: 'Keihin PGM-FI',
      );
      const bmw = VehicleProfile(
        id: 'bmw-1',
        make: 'BMW',
        model: '3 Serisi',
        year: 2020,
        engineCode: 'B48B20',
        engineName: '320i',
        fuelType: FuelType.benzin,
        hasLpg: false,
        selectedEcu: 'Bosch MEVD17.2',
      );

      final civicSpecs = catalog.findTechnicalSpecsForProfile(civic);
      final bmwSpecs = catalog.findTechnicalSpecsForProfile(bmw);

      expect(civicSpecs?.variant.specs.recommendedCoolantTempC, 88);
      expect(bmwSpecs?.variant.specs.recommendedCoolantTempC, 108);
    });
  });

  group('EcuVerificationService Canlı ECU Doğrulama Testleri', () {
    test('CALID eşleşmesiyle yanlış seçilen ECU için doğru öneri üretir', () {
      const mismatchedC4 = VehicleProfile(
        id: 'c4-mismatch',
        make: 'Citroën',
        model: 'C4',
        year: 2016,
        engineCode: 'DV6FD',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Siemens / Continental SID807',
      );

      const liveIdentity = EcuIdentity(
        protocol: ObdProtocol.iso15765Can11Bit500,
        adapterVersion: 'ELM327 v1.5',
        ecuAddresses: ['7E8', '7E9'],
        supportedPids: {'0105', '010C'},
        vin: 'VF7LC9HBXJS123456',
        calibrationId: 'EDC17C60-96921401',
      );

      final res = ecuVerifier.verifyConnectedEcu(
        activeVehicle: mismatchedC4,
        connectedIdentity: liveIdentity,
      );
      expect(res.hasBetterMatch, isTrue);
      expect(res.detectedEcu?.name, contains('EDC17C60'));
    });

    test('Doğru ECU seçiliyse gereksiz geçiş uyarısı üretmez', () {
      const exactC4 = VehicleProfile(
        id: 'c4-exact',
        make: 'Citroën',
        model: 'C4',
        year: 2016,
        engineCode: 'DV6FD',
        engineName: '1.6 HDi',
        fuelType: FuelType.motorin,
        hasLpg: false,
        selectedEcu: 'Bosch EDC17C60 (BlueHDi / Dizel)',
      );

      const liveIdentity = EcuIdentity(
        protocol: ObdProtocol.iso15765Can11Bit500,
        adapterVersion: 'ELM327 v1.5',
        ecuAddresses: ['7E8'],
        supportedPids: {'0105', '010C'},
        calibrationId: 'EDC17C60-96921401',
      );

      final res = ecuVerifier.verifyConnectedEcu(
        activeVehicle: exactC4,
        connectedIdentity: liveIdentity,
      );
      expect(res.hasBetterMatch, isFalse);
    });
  });

  group('Genişletilmiş Türkiye Araç Kataloğu Kapsam Testleri', () {
    test(
        '50+ marka, 410+ ayrıştırılmış model, sıfır "/" ayracı ve gerçekçi veriler',
        () {
      const service = VehicleCatalogService();
      final makes = service.listAllMakes();
      expect(makes.length, greaterThanOrEqualTo(50));
      expect(
        makes,
        containsAll([
          'Tofaş',
          'Fiat',
          'Volkswagen',
          'Ford',
          'Opel',
          'Renault',
          'Chevrolet',
          'Dodge',
          'Infiniti',
          'Proton',
          'Tata',
          'Geely',
          'Rover',
          'Saab',
          'KGM (SsangYong)',
        ]),
      );

      for (final make in makes) {
        expect(make.contains('/'), isFalse, reason: 'Markada "/" olmamalı: $make');
      }

      final allModels = [
        for (final make in makes) ...service.listModels(make: make),
      ];
      expect(allModels.length, greaterThanOrEqualTo(410));
      expect(allModels.map((e) => e.id).toSet().length, allModels.length);

      for (final model in allModels) {
        expect(
          model.model.contains('/'),
          isFalse,
          reason: 'Model adında "/" olmamalı: ${model.make} ${model.model}',
        );
        expect(
          model.variants,
          isNotEmpty,
          reason: '${model.make} ${model.model} varyantsız',
        );
        expect(
          model.variants.map((v) => v.id).toSet().length,
          model.variants.length,
          reason: '${model.id} içinde yinelenen varyant ID var',
        );

        for (final v in model.variants) {
          expect(
            v.engineName.contains('/'),
            isFalse,
            reason:
                'Motor seçeneğinde "/" olmamalı (ayrı sunulmalı): ${model.make} ${model.model} -> ${v.engineName}',
          );
          expect(
            v.minYear,
            lessThanOrEqualTo(v.maxYear),
            reason: '${model.id} / ${v.id} yıl aralığı geçersiz',
          );
          expect(v.minYear, greaterThanOrEqualTo(1970));
          expect(v.maxYear, lessThanOrEqualTo(2030));
          expect(
            v.specs.horsepowerHp,
            inInclusiveRange(25, 1150),
            reason: '${model.id} / ${v.id} beygir gücü aralık dışı',
          );
          expect(
            v.specs.torkNm,
            inInclusiveRange(45, 1550),
            reason: '${model.id} / ${v.id} tork aralık dışı',
          );
          if (v.fuelType == FuelType.elektrik) {
            expect(v.specs.displacementCc, 0);
          } else {
            expect(
              v.specs.displacementCc,
              inInclusiveRange(600, 7000),
              reason: '${model.id} / ${v.id} silindir hacmi aralık dışı',
            );
            expect(v.specs.fuelTankLiters, greaterThan(20));
          }
          expect(v.specs.recommendedCoolantTempC, inInclusiveRange(35, 115));
          expect(
            v.compatibleEcus,
            isNotEmpty,
            reason: '${model.id} / ${v.id} ECU boş',
          );
        }
      }
    });

    test('Chevrolet Lacetti 1.6 dahil kritik Türkiye motor ayrıştırmaları tamdır',
        () {
      const service = VehicleCatalogService();

      final lacetti =
          service.listModels(make: 'Chevrolet', query: 'Lacetti').first;
      expect(
        lacetti.variants.map((v) => v.engineName),
        containsAll(['1.4 16V', '1.6 16V', '1.8 16V', '2.0 TCDi']),
      );
      final lacetti16 =
          lacetti.variants.firstWhere((v) => v.engineName == '1.6 16V');
      expect(lacetti16.engineCode, 'F16D3');
      expect(lacetti16.specs.displacementCc, 1598);
      expect(lacetti16.specs.horsepowerHp, 109);

      final c4 = service.listModels(make: 'Citroën', query: 'C4').firstWhere(
            (m) => m.model == 'C4',
          );
      expect(
        c4.variants.map((v) => v.engineName),
        containsAll(['1.6 HDi', '1.5 BlueHDi']),
      );

      final megane = service.listModels(make: 'Renault', query: 'Megane').first;
      expect(
        megane.variants.map((v) => v.engineName),
        containsAll(['1.5 dCi', '1.5 Blue dCi', '1.6 dCi', '1.3 TCe']),
      );

      final peugeotModels =
          service.listModels(make: 'Peugeot').map((m) => m.model).toList();
      expect(peugeotModels, containsAll(['407', '508', 'Partner Tepee', 'Partner Van']));
    });
  });
}
