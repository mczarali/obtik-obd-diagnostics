import '../../../obd/models/obd_protocol.dart';
import '../models/vehicle_catalog_models.dart';

/// Türkiye pazarındaki araç markalarına göre doğrulanmış ECU tanımları kütüphanesi.
class TrEcuLibrary {
  // PSA (Citroën / Peugeot / Opel yeni nesil)
  static const boschEdc17C60 = EcuOption(
    id: 'psa-edc17c60',
    name: 'Bosch EDC17C60 (BlueHDi / Dizel)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C60', '9692', '9816'],
    marketProbabilityWeight: 0.65,
    notesTurkish: '2015 sonrası Euro 6 PSA 1.6/1.5 dizel motorlarda en yaygın ECU.',
  );
  static const boschEdc16C34 = EcuOption(
    id: 'psa-edc16c34',
    name: 'Bosch EDC16C34 (HDi)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC16C34', '9653', '9664'],
    marketProbabilityWeight: 0.45,
    notesTurkish: '2004–2012 arası Euro 4 1.4/1.6 HDi motorlarda yaygın.',
  );
  static const siemensSid807 = EcuOption(
    id: 'psa-sid807',
    name: 'Siemens / Continental SID807',
    manufacturer: 'Continental',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['SID807', '9676'],
    marketProbabilityWeight: 0.35,
    notesTurkish: '2011–2015 arası 1.6 e-HDi / TDCi motorlarda kullanılır.',
  );
  static const valeoV46 = EcuOption(
    id: 'psa-valeov46',
    name: 'Valeo V46.11 / VD46 (PureTech / VTi)',
    manufacturer: 'Valeo',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['V46', 'VD46', '9809'],
    marketProbabilityWeight: 0.7,
  );
  static const boschMe745 = EcuOption(
    id: 'psa-me745',
    name: 'Bosch ME7.4.5 / ME7.4.4 (Benzin)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso14230KwpFast,
    calIdPrefixes: ['ME745', 'ME744'],
    marketProbabilityWeight: 0.6,
  );

  // Fiat / Tofaş / Alfa / Jeep
  static const marelliIaw5Sf8 = EcuOption(
    id: 'fiat-iaw5sf8',
    name: 'Magneti Marelli IAW 5SF8 / 5SF9',
    manufacturer: 'Magneti Marelli',
    protocol: ObdProtocol.iso15765Can29Bit500,
    calIdPrefixes: ['IAW5SF8', 'IAW5SF9', '5SF'],
    ecuAddress: '18DAF110',
    marketProbabilityWeight: 0.72,
    notesTurkish: 'Fiat 1.4 Fire / 1.2 benzinli Türkiye araçlarında en yaygın ECU.',
  );
  static const boschMe7910 = EcuOption(
    id: 'fiat-me7910',
    name: 'Bosch ME7.9.10 / ME17.3.0 (Fire / T-Jet)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can29Bit500,
    calIdPrefixes: ['ME7910', 'ME1730', '0261S'],
    ecuAddress: '18DAF110',
    marketProbabilityWeight: 0.5,
  );
  static const marelliMjd6F3 = EcuOption(
    id: 'fiat-mjd6f3',
    name: 'Magneti Marelli MJD 6F3 / 8F2 (Multijet)',
    manufacturer: 'Magneti Marelli',
    protocol: ObdProtocol.iso15765Can29Bit500,
    calIdPrefixes: ['MJD6F3', 'MJD8F2', 'MJD8F3', '552'],
    ecuAddress: '18DAF110',
    marketProbabilityWeight: 0.78,
    notesTurkish: '1.3 Multijet ve 1.6 Multijet motorlarda ana ECU.',
  );
  static const boschEdc17C69 = EcuOption(
    id: 'fiat-edc17c69',
    name: 'Bosch EDC17C69 (1.6 / 2.0 Multijet II)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can29Bit500,
    calIdPrefixes: ['EDC17C69', 'EDC16C39'],
    ecuAddress: '18DAF110',
    marketProbabilityWeight: 0.68,
  );

  // Renault / Dacia
  static const continentalEms3125 = EcuOption(
    id: 'renault-ems3125',
    name: 'Continental EMS3125 / EMS3120',
    manufacturer: 'Continental',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EMS3125', 'EMS3120', 'EMS3132'],
    marketProbabilityWeight: 0.74,
  );
  static const siemensSid307 = EcuOption(
    id: 'renault-sid307',
    name: 'Continental / Siemens SID307 / SID310 (dCi)',
    manufacturer: 'Continental',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['SID307', 'SID310', 'SID305', 'DCM34'],
    marketProbabilityWeight: 0.70,
  );
  static const boschEdc17C84 = EcuOption(
    id: 'renault-edc17c84',
    name: 'Bosch EDC17C84 / MD1CS006 (Blue dCi)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C84', 'MD1CS006'],
    marketProbabilityWeight: 0.55,
  );

  // VAG (VW / Audi / Seat / Skoda)
  static const boschMed17 = EcuOption(
    id: 'vag-med17',
    name: 'Bosch MED17.5 / MG1CS011 (TSI)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['MED17', 'MG1CS', '04E', '06J'],
    marketProbabilityWeight: 0.70,
  );
  static const simosLegacy = EcuOption(
    id: 'vag-simos',
    name: 'Siemens Simos 7.1 / Marelli 7GV (MPI / FSI)',
    manufacturer: 'Siemens',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['06A906', '03C906', 'SIMOS'],
    marketProbabilityWeight: 0.65,
  );
  static const boschEdc17C46 = EcuOption(
    id: 'vag-edc17c46',
    name: 'Bosch EDC17C46 / EDC17C64 / Delphi DCM6.2 (TDI)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C46', 'EDC17C64', 'DCM6', '04L906', '03L906'],
    marketProbabilityWeight: 0.72,
  );

  // Ford
  static const fordEms2204 = EcuOption(
    id: 'ford-ems2204',
    name: 'Continental EMS2204 / Bosch MED17 (Ti-VCT / EcoBoost)',
    manufacturer: 'Continental',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EMS22', 'EMS25', 'MED17'],
    marketProbabilityWeight: 0.68,
  );
  static const fordSid206 = EcuOption(
    id: 'ford-sid206',
    name: 'Siemens SID206 / SID807 / Bosch EDC17 (TDCi)',
    manufacturer: 'Siemens',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['SID206', 'SID807', 'EDC17', 'DCM6'],
    marketProbabilityWeight: 0.66,
  );

  // Opel / Chevrolet
  static const acDelcoE83 = EcuOption(
    id: 'gm-e83',
    name: 'ACDelco E83 / E78 / Bosch ME7.6.2',
    manufacturer: 'ACDelco',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['E83', 'E78', 'ME762', '555'],
    marketProbabilityWeight: 0.68,
  );
  static const gmEdc17C59 = EcuOption(
    id: 'gm-edc17c59',
    name: 'Bosch EDC17C59 / Denso (CDTi)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C59', 'EDC17C19', 'DENSO'],
    marketProbabilityWeight: 0.65,
  );

  // Hyundai / Kia
  static const keficoMe17911 = EcuOption(
    id: 'hk-me17911',
    name: 'Bosch / Kefico ME17.9.11 / MEG17.9.21',
    manufacturer: 'Kefico',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['ME17911', 'MEG179', '39110'],
    marketProbabilityWeight: 0.75,
  );
  static const hkEdc17C08 = EcuOption(
    id: 'hk-edc17c08',
    name: 'Bosch EDC17C08 / EDC17C57 (CRDi)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C08', 'EDC17C57', '39100'],
    marketProbabilityWeight: 0.72,
  );

  // Toyota / Suzuki / Mazda / Nissan
  static const densoGasoline = EcuOption(
    id: 'jp-denso-gas',
    name: 'Denso EFI / VVT-i',
    manufacturer: 'Denso',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['89661', 'DENSO'],
    marketProbabilityWeight: 0.76,
  );
  static const boschEdc17C73 = EcuOption(
    id: 'jp-edc17c73',
    name: 'Bosch EDC17C73 / Denso D-4D (Dizel)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C73', '89661', '1ND'],
    marketProbabilityWeight: 0.64,
  );

  // Honda
  static const keihinPgmFi = EcuOption(
    id: 'honda-keihin',
    name: 'Keihin PGM-FI (i-VTEC / VTEC Turbo)',
    manufacturer: 'Keihin',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['37805', 'KEIHIN'],
    marketProbabilityWeight: 0.80,
    notesTurkish: 'Honda benzinli motorlarda termostat hedefi ~88°C olarak çalışır.',
  );

  // BMW / Mercedes / Volvo
  static const bmwMevd17 = EcuOption(
    id: 'bmw-mevd17',
    name: 'Bosch MEVD17.2 / DME MG1 (TwinPower / Valvetronic)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['MEVD17', 'DME', 'MSD8'],
    marketProbabilityWeight: 0.74,
    notesTurkish: 'Haritalı termostat nedeniyle normal sürüşte 105–112°C arası çalışır.',
  );
  static const bmwEdc17 = EcuOption(
    id: 'bmw-edc17',
    name: 'Bosch EDC17C50 / DDE7 (Dizel)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C50', 'DDE7', 'DDE8'],
    marketProbabilityWeight: 0.70,
  );
  static const mercedesMed40 = EcuOption(
    id: 'mb-med40',
    name: 'Bosch MED40 / SIM271 (CGI / Kompressor)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['MED40', 'SIM271', '27490'],
    marketProbabilityWeight: 0.70,
  );
  static const mercedesCrd3 = EcuOption(
    id: 'mb-crd3',
    name: 'Delphi CRD3 / Bosch EDC17CP46 (CDI)',
    manufacturer: 'Delphi',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['CRD3', 'CRD2', 'EDC17CP'],
    marketProbabilityWeight: 0.68,
  );

  // Eski Nesil ISO 9141-2 / KWP2000 / Tofaş
  static const legacyIso9141 = EcuOption(
    id: 'legacy-iso9141',
    name: 'Klasik Bosch / Siemens (ISO 9141-2 / KWP2000)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso9141_2,
    calIdPrefixes: ['06A906', 'IAW4', 'SIM4', 'SIRIUS'],
    ecuAddress: '10',
    marketProbabilityWeight: 0.55,
  );
  static const tofasMarelli = EcuOption(
    id: 'tofas-iaw',
    name: 'Magneti Marelli IAW 1G7 / SPI / Bosch Motronic',
    manufacturer: 'Magneti Marelli',
    protocol: ObdProtocol.iso9141_2,
    calIdPrefixes: ['IAW1G7', 'IAW49F', 'M154'],
    ecuAddress: '10',
    marketProbabilityWeight: 0.80,
    notesTurkish: 'Enjeksiyonlu Tofaş (1.6 i.e.) ve erken Fiat/Lada serilerinde kullanılır.',
  );

  // Japon / Asya / Çin / Premium Ek ECU'lar
  static const mitsubishiEcu = EcuOption(
    id: 'mitsu-melco',
    name: 'Mitsubishi Electric (Melco) / Denso',
    manufacturer: 'Mitsubishi',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['1860', 'MELCO', 'E6T'],
    marketProbabilityWeight: 0.72,
  );
  static const subaruDenso = EcuOption(
    id: 'subaru-denso',
    name: 'Denso Boxer EFI / Dizel',
    manufacturer: 'Denso',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['22611', 'SUBARU'],
    marketProbabilityWeight: 0.76,
  );
  static const porscheVagMg1 = EcuOption(
    id: 'porsche-mg1',
    name: 'Bosch MG1CS002 / MED17 / SDI (Porsche & VAG)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['MG1CS', 'SDI', 'MED17'],
    marketProbabilityWeight: 0.75,
  );
  static const jlrBosch = EcuOption(
    id: 'jlr-bosch',
    name: 'Bosch MED17 / EDC17CP55 (Land Rover / Jaguar)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['MED17', 'EDC17CP55', 'DPLA'],
    marketProbabilityWeight: 0.72,
  );
  static const cheryChinaEcu = EcuOption(
    id: 'china-uaes',
    name: 'Bosch MED17.8.10 / MG1UA008 (Chery / MG / DFSK / SWM)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['UAES', 'MG1UA', 'MED178'],
    marketProbabilityWeight: 0.78,
  );
  static const commercialDieselEdc17 = EcuOption(
    id: 'com-edc17',
    name: 'Bosch EDC17C49 / EDC17CP52 (Ticari / Pick-up Dizel)',
    manufacturer: 'Bosch',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['EDC17C49', 'EDC17CP52', '5801'],
    marketProbabilityWeight: 0.74,
  );

  // Elektrikli / Hibrit VCU
  static const evVcuController = EcuOption(
    id: 'ev-vcu',
    name: 'Yüksek Voltaj VCU / BMS Güç Kontrol Ünitesi',
    manufacturer: 'VCU',
    protocol: ObdProtocol.iso15765Can11Bit500,
    calIdPrefixes: ['VCU', 'BMS', 'HYB'],
    marketProbabilityWeight: 0.85,
  );
}
