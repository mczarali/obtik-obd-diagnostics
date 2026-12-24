import '../models/vehicle_catalog_models.dart';
import 'catalog_builders.dart';
import 'tr_ecu_library.dart';

/// Asya, Japonya, Kore, Çin, Türkiye yerli EV ve ABD markalarının
/// her model ve motor seçeneği ayrı listelenmiş Türkiye pazarı kataloğu.
class CatalogAsiaUsTrEv {
  static final List<CatalogModelEntry> entries = [
    // ======================= TOGG =======================
    CatalogBuilders.model('togg-t10x', 'Togg', 'T10X', 'SUV / Crossover', [
      CatalogBuilders.elektrik('V1 Standart Menzil (52.4 kWh)', 'TOGG-STD', 2023, 2026, 218, 350, 4599, 1886, 1676, 192, 1974, 42, '235/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('V1 Uzun Menzil (88.5 kWh)', 'TOGG-EDM', 2023, 2026, 218, 350, 4599, 1886, 1676, 192, 2126, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('V2 Uzun Menzil (88.5 kWh)', 'TOGG-V2LR', 2023, 2026, 218, 350, 4599, 1886, 1676, 192, 2135, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('V2 AWD Çift Motor (435 BG)', 'TOGG-AWD', 2025, 2026, 435, 700, 4599, 1886, 1676, 192, 2245, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('togg-t10f', 'Togg', 'T10F', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Standart Menzil RWD (52.4 kWh)', 'TOGG-T10F-STD', 2025, 2026, 218, 350, 4830, 1881, 1560, 155, 1980, 42, '235/45 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Uzun Menzil RWD (88.5 kWh)', 'TOGG-T10F-LR', 2025, 2026, 218, 350, 4830, 1881, 1560, 155, 2095, 42, '235/45 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('AWD Çift Motor (435 BG)', 'TOGG-T10F-AWD', 2025, 2026, 435, 700, 4830, 1881, 1560, 155, 2210, 42, '245/40 R20', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),

    // ======================= TOYOTA & LEXUS =======================
    CatalogBuilders.model('toyota-corolla', 'Toyota', 'Corolla', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.33 Dual VVT-i', '1NR-FE', 2009, 2018, 1329, 99, 128, 55, 4620, 1775, 1465, 145, 1210, 45, 420, '0W-20', 3.6, 88, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.4 VVT-i', '4ZZ-FE', 2002, 2009, 1398, 97, 130, 55, 4390, 1710, 1475, 150, 1185, 45, 410, '5W-30', 3.7, 88, '195/60 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.5 Dynamic Force (Dream)', 'M15A-FKS', 2021, 2026, 1490, 125, 153, 50, 4630, 1780, 1435, 135, 1255, 48, 440, '0W-16', 3.8, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.6 VVT-i', '3ZZ-FE', 2002, 2007, 1598, 110, 150, 55, 4390, 1710, 1475, 150, 1220, 48, 430, '5W-30', 3.7, 88, '195/60 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.6 Valvematic', '1ZR-FAE', 2007, 2021, 1598, 132, 160, 55, 4620, 1775, 1465, 140, 1280, 48, 440, '0W-20', 4.2, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.4 D-4D', '1ND-TV', 2004, 2018, 1364, 90, 205, 55, 4620, 1775, 1465, 145, 1275, 60, 540, '5W-30', 4.3, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.hibrit('1.8 Hybrid', '2ZR-FXE', 2019, 2026, 1798, 140, 142, 43, 4630, 1780, 1435, 135, 1385, 45, 380, '0W-16', 4.2, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-yaris', 'Toyota', 'Yaris', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 VVT-i', '1KR-FE', 2000, 2024, 998, 69, 95, 42, 3945, 1695, 1510, 135, 985, 45, 400, '0W-20', 3.1, 88, '175/65 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.3 VVT-i', '2SZ-FE', 2000, 2011, 1298, 87, 122, 42, 3750, 1695, 1530, 140, 1020, 45, 410, '5W-30', 3.4, 88, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.33 Dual VVT-i', '1NR-FE-YRS', 2009, 2017, 1329, 99, 125, 42, 3885, 1695, 1510, 140, 1045, 45, 420, '0W-20', 3.6, 88, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.5 Dynamic Force', 'M15A-FKS-YRS', 2017, 2024, 1490, 125, 153, 42, 3940, 1745, 1500, 135, 1085, 45, 430, '0W-16', 3.7, 88, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.4 D-4D', '1ND-YRS', 2004, 2016, 1364, 90, 205, 42, 3885, 1695, 1510, 140, 1115, 60, 520, '5W-30', 4.3, 88, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.hibrit('1.5 Hybrid', 'M15A-FXE', 2014, 2026, 1490, 116, 120, 36, 3940, 1745, 1500, 135, 1165, 45, 380, '0W-16', 3.6, 88, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-auris', 'Toyota', 'Auris', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.33 Dual VVT-i', '1NR-AUR', 2009, 2018, 1329, 99, 128, 50, 4275, 1760, 1475, 140, 1190, 48, 430, '0W-20', 3.6, 88, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.6 VVT-i', '1ZR-FE-AUR', 2007, 2010, 1598, 124, 157, 55, 4220, 1760, 1515, 140, 1245, 48, 440, '5W-30', 4.2, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.6 Valvematic', '1ZR-AUR', 2009, 2018, 1598, 132, 160, 50, 4275, 1760, 1475, 140, 1265, 50, 450, '0W-20', 4.2, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.4 D-4D', '1ND-AUR', 2007, 2018, 1364, 90, 205, 50, 4275, 1760, 1475, 140, 1270, 60, 540, '5W-30', 4.3, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.hibrit('1.8 Hybrid', '2ZR-AUR', 2013, 2018, 1798, 136, 142, 45, 4275, 1760, 1475, 140, 1360, 45, 380, '0W-20', 4.2, 88, '215/45 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-avensis', 'Toyota', 'Avensis', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 VVT-i', '3ZZ-AVN', 2000, 2009, 1598, 110, 150, 60, 4645, 1760, 1480, 140, 1325, 55, 480, '5W-30', 4.2, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.6 Valvematic', '1ZR-AVN', 2009, 2018, 1598, 132, 160, 60, 4710, 1810, 1480, 140, 1380, 55, 490, '0W-20', 4.2, 88, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.8 Valvematic', '2ZR-AVN', 2003, 2018, 1798, 147, 180, 60, 4710, 1810, 1480, 140, 1405, 55, 500, '0W-20', 4.2, 88, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('2.0 Valvematic', '3ZR-AVN', 2003, 2018, 1987, 152, 196, 60, 4710, 1810, 1480, 140, 1435, 60, 520, '0W-20', 4.2, 88, '215/55 R17', 2.4, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.6 D-4D', '1WW-AVN', 2015, 2018, 1598, 112, 270, 60, 4750, 1810, 1480, 140, 1445, 65, 600, '5W-30', 5.0, 89, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('2.0 D-4D', '1AD-FTV-AVN', 2006, 2015, 1998, 126, 310, 60, 4710, 1810, 1480, 140, 1495, 70, 640, '5W-30', 5.9, 89, '215/55 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('toyota-camry', 'Toyota', 'Camry', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.4 VVT-i', '2AZ-FE', 2002, 2011, 2362, 167, 224, 70, 4815, 1820, 1480, 150, 1495, 65, 580, '5W-30', 4.3, 88, '215/60 R16', 2.3, 2.3, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.hibrit('2.5 Hybrid', 'A25A-FXS', 2019, 2026, 2487, 218, 221, 50, 4885, 1840, 1445, 145, 1640, 55, 460, '0W-16', 4.5, 88, '235/45 R18', 2.4, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-chr', 'Toyota', 'C-HR', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 Turbo', '8NR-FTS', 2016, 2021, 1197, 116, 185, 50, 4390, 1795, 1565, 160, 1345, 60, 540, '0W-20', 3.9, 89, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline], turbo: true),
      CatalogBuilders.hibrit('1.8 Hybrid', '2ZR-CHR', 2016, 2026, 1798, 140, 142, 43, 4390, 1795, 1555, 155, 1420, 45, 380, '0W-16', 4.2, 88, '225/50 R18', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
      CatalogBuilders.hibrit('2.0 Plug-in Hybrid', 'M20A-FXS-CHR', 2024, 2026, 1987, 223, 190, 43, 4362, 1832, 1558, 155, 1720, 48, 420, '0W-16', 4.3, 88, '225/50 R19', 2.4, 2.3, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-corolla-cross', 'Toyota', 'Corolla Cross', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.8 Hybrid', '2ZR-CC', 2022, 2026, 1798, 140, 142, 36, 4460, 1825, 1620, 160, 1435, 45, 380, '0W-16', 4.2, 88, '225/50 R18', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-yaris-cross', 'Toyota', 'Yaris Cross', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 Dynamic Force', 'M15A-YCR', 2022, 2026, 1490, 125, 153, 42, 4180, 1765, 1595, 170, 1190, 48, 430, '0W-16', 3.7, 88, '205/65 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.hibrit('1.5 Hybrid', 'M15A-HYB', 2022, 2026, 1490, 116, 120, 36, 4180, 1765, 1595, 170, 1250, 45, 380, '0W-16', 3.6, 88, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-rav4', 'Toyota', 'RAV4', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 VVT-i AWD', '3ZR-RAV', 2004, 2018, 1987, 152, 195, 60, 4605, 1845, 1675, 190, 1580, 60, 540, '0W-20', 4.2, 89, '225/65 R17', 2.3, 2.3, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('2.2 D-4D AWD', '2AD-FTV-RAV', 2006, 2015, 2231, 150, 340, 60, 4570, 1845, 1675, 185, 1685, 72, 650, '5W-30', 5.9, 89, '225/65 R17', 2.3, 2.3, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.hibrit('2.5 Hybrid AWD-i', 'A25A-RAV', 2019, 2026, 2487, 222, 221, 55, 4600, 1855, 1685, 190, 1730, 55, 460, '0W-16', 4.5, 88, '225/60 R18', 2.4, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('toyota-hilux', 'Toyota', 'Hilux', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 D-4D', '2KD-FTV', 2005, 2015, 2494, 144, 343, 80, 5260, 1835, 1860, 222, 1935, 80, 720, '5W-30', 6.9, 89, '255/70 R15', 2.4, 2.5, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('3.0 D-4D', '1KD-FTV', 2007, 2015, 2982, 171, 360, 80, 5260, 1835, 1860, 222, 1995, 85, 760, '5W-30', 7.0, 89, '265/65 R17', 2.4, 2.5, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('2.4 D-4D', '2GD-FTV', 2015, 2026, 2393, 150, 400, 80, 5325, 1855, 1815, 227, 2110, 80, 720, '0W-30', 7.5, 89, '265/65 R17', 2.4, 2.5, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('2.8 D-4D AWD', '1GD-FTV-HLX', 2020, 2026, 2755, 204, 500, 80, 5325, 1900, 1815, 227, 2180, 85, 760, '0W-30', 7.5, 89, '265/60 R18', 2.4, 2.6, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('toyota-proace', 'Toyota', 'Proace City', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.2 Turbo', 'EB2ADTD-PRO', 2020, 2024, 1199, 110, 205, 53, 4403, 1848, 1844, 155, 1340, 60, 540, '0W-20', 3.5, 92, '205/60 R16', 2.4, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.5 D', 'DV5RC-PRO', 2020, 2026, 1499, 130, 300, 50, 4403, 1848, 1844, 155, 1410, 70, 680, '0W-20', 4.0, 90, '205/60 R16', 2.4, 2.6, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('toyota-landcruiser', 'Toyota', 'Land Cruiser Prado', 'SUV / Crossover', [
      CatalogBuilders.dizel('3.0 D-4D AWD', '1KD-LC', 2005, 2015, 2982, 190, 420, 87, 4760, 1885, 1845, 215, 2230, 95, 820, '5W-30', 7.3, 89, '265/60 R18', 2.4, 2.5, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('2.8 D-4D AWD', '1GD-FTV', 2015, 2026, 2755, 204, 500, 87, 4925, 1980, 1935, 215, 2320, 95, 840, '0W-30', 7.7, 89, '265/60 R18', 2.4, 2.5, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.benzin('4.0 V6 VVT-i', '1GR-FE', 2005, 2016, 3956, 282, 385, 87, 4760, 1885, 1845, 215, 2140, 80, 700, '5W-30', 6.2, 89, '265/65 R17', 2.3, 2.4, [TrEcuLibrary.densoGasoline]),
    ]),

    // ======================= LEXUS (TEKiL MODELLER) =======================
    CatalogBuilders.model('lexus-ct200h', 'Lexus', 'CT 200h', 'Binek Otomobil', [
      CatalogBuilders.hibrit('1.8 Hybrid', '2ZR-FXE-CT', 2011, 2020, 1798, 136, 142, 45, 4350, 1765, 1455, 140, 1410, 45, 380, '0W-20', 4.2, 88, '215/45 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('lexus-is', 'Lexus', 'IS', 'Binek Otomobil', [
      CatalogBuilders.benzin('200t Turbo', '8AR-FTS-IS', 2015, 2019, 1998, 245, 350, 66, 4665, 1810, 1430, 135, 1620, 65, 580, '0W-20', 4.9, 89, '225/45 R17', 2.4, 2.4, [TrEcuLibrary.densoGasoline], turbo: true),
      CatalogBuilders.hibrit('300h Hybrid', '2AR-FSE-IS', 2014, 2020, 2494, 223, 221, 66, 4680, 1810, 1430, 135, 1695, 55, 460, '0W-20', 4.5, 88, '225/45 R17', 2.4, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('lexus-es', 'Lexus', 'ES', 'Binek Otomobil', [
      CatalogBuilders.hibrit('300h Hybrid', 'A25A-ES', 2019, 2026, 2487, 218, 221, 50, 4975, 1865, 1445, 145, 1680, 55, 460, '0W-16', 4.5, 88, '235/45 R18', 2.4, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('lexus-ux', 'Lexus', 'UX', 'SUV / Crossover', [
      CatalogBuilders.hibrit('250h Hybrid', 'M20A-UX', 2019, 2026, 1987, 184, 190, 43, 4495, 1840, 1540, 160, 1540, 50, 420, '0W-16', 4.3, 88, '225/50 R18', 2.4, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('300e Elektrik (72.8 kWh)', 'LEX-UX300E', 2021, 2026, 204, 300, 4495, 1840, 1545, 160, 1785, 42, '225/50 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('lexus-nx', 'Lexus', 'NX', 'SUV / Crossover', [
      CatalogBuilders.hibrit('300h Hybrid AWD', '2AR-NX', 2015, 2021, 2494, 197, 210, 56, 4640, 1845, 1645, 185, 1785, 60, 500, '0W-20', 4.5, 88, '225/60 R18', 2.4, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
      CatalogBuilders.hibrit('350h Hybrid AWD', 'A25A-LEX', 2022, 2026, 2487, 244, 239, 55, 4660, 1865, 1660, 185, 1825, 60, 500, '0W-16', 4.5, 88, '235/50 R20', 2.4, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
      CatalogBuilders.hibrit('450h+ Plug-in Hybrid', 'A25A-PHEV', 2022, 2026, 2487, 309, 270, 55, 4660, 1865, 1660, 185, 1990, 60, 500, '0W-16', 4.5, 88, '235/50 R20', 2.5, 2.5, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('lexus-rx', 'Lexus', 'RX', 'SUV / Crossover', [
      CatalogBuilders.hibrit('350h Hybrid AWD', 'A25A-RX', 2023, 2026, 2487, 250, 239, 65, 4890, 1920, 1695, 190, 2040, 65, 540, '0W-16', 4.5, 88, '235/50 R21', 2.5, 2.5, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
      CatalogBuilders.hibrit('450h+ Plug-in Hybrid', 'A25A-RXP', 2023, 2026, 2487, 309, 270, 55, 4890, 1920, 1695, 190, 2180, 65, 540, '0W-16', 4.5, 88, '235/50 R21', 2.5, 2.5, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
      CatalogBuilders.hibrit('500h Turbo Hybrid', 'T24A-RX', 2023, 2026, 2393, 371, 550, 65, 4890, 1920, 1695, 190, 2130, 70, 580, '0W-20', 5.3, 89, '235/50 R21', 2.5, 2.5, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),

    // ======================= HONDA =======================
    CatalogBuilders.model('honda-civic', 'Honda', 'Civic', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 i-VTEC', 'L13Z1', 2006, 2016, 1339, 100, 127, 50, 4270, 1765, 1460, 145, 1185, 45, 410, '0W-20', 3.6, 88, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.6 i-VTEC (Eco Elegance)', 'R16B1', 2001, 2022, 1597, 125, 152, 50, 4648, 1799, 1416, 135, 1260, 48, 430, '0W-20', 3.7, 88, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.8 i-VTEC', 'R18A2', 2006, 2012, 1799, 140, 174, 50, 4545, 1755, 1435, 140, 1285, 48, 440, '0W-20', 3.8, 88, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.5 VTEC Turbo', 'L15BG', 2017, 2026, 1498, 182, 240, 47, 4677, 1802, 1415, 134, 1370, 52, 480, '0W-20', 3.5, 90, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.keihinPgmFi], turbo: true),
      CatalogBuilders.dizel('1.6 i-DTEC', 'N16A1', 2013, 2021, 1597, 120, 300, 46, 4648, 1799, 1416, 135, 1390, 62, 580, '0W-30', 4.7, 88, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.hibrit('2.0 e:HEV Hybrid', 'LFC-CIV', 2023, 2026, 1993, 184, 315, 40, 4551, 1802, 1408, 134, 1517, 45, 380, '0W-20', 4.0, 86, '235/40 R18', 2.4, 2.3, [TrEcuLibrary.keihinPgmFi, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('honda-city', 'Honda', 'City', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 i-DSI', 'L13A-CTY', 2006, 2011, 1339, 83, 119, 42, 4390, 1690, 1485, 155, 1085, 45, 400, '5W-30', 3.6, 88, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.4 i-VTEC', 'L13Z-CTY', 2009, 2014, 1339, 100, 127, 42, 4395, 1695, 1480, 155, 1105, 45, 410, '0W-20', 3.6, 88, '185/55 R16', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.5 i-VTEC', 'L15Z', 2021, 2026, 1498, 121, 145, 40, 4553, 1748, 1467, 145, 1165, 45, 420, '0W-20', 3.6, 88, '185/55 R16', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi]),
    ]),
    CatalogBuilders.model('honda-jazz', 'Honda', 'Jazz', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 i-DSI', 'L13A', 2003, 2008, 1339, 83, 119, 42, 3845, 1675, 1525, 145, 1045, 42, 380, '5W-30', 3.6, 88, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.4 i-VTEC', 'L13Z-JZZ', 2009, 2015, 1339, 100, 127, 42, 3900, 1695, 1525, 145, 1070, 42, 380, '0W-20', 3.6, 88, '185/55 R16', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.3 i-VTEC', 'L13B-JZZ', 2015, 2020, 1318, 102, 123, 40, 3995, 1694, 1550, 145, 1090, 45, 400, '0W-20', 3.6, 88, '185/55 R16', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.hibrit('1.5 e:HEV Crosstar Hybrid', 'LEB-JZZ', 2021, 2026, 1498, 122, 253, 40, 4090, 1725, 1556, 152, 1250, 45, 380, '0W-20', 3.4, 87, '185/60 R16', 2.2, 2.1, [TrEcuLibrary.keihinPgmFi, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('honda-accord', 'Honda', 'Accord', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 i-VTEC', 'K20A', 2003, 2015, 1998, 156, 192, 65, 4726, 1840, 1440, 140, 1480, 60, 520, '0W-20', 4.2, 88, '225/50 R17', 2.3, 2.2, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('2.4 i-VTEC', 'K24Z3', 2003, 2013, 2354, 201, 234, 65, 4726, 1840, 1440, 140, 1545, 60, 540, '0W-20', 4.5, 88, '225/50 R17', 2.3, 2.2, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.5 VTEC Turbo', 'L15BE-ACC', 2021, 2024, 1498, 190, 260, 56, 4901, 1862, 1450, 138, 1495, 60, 540, '0W-20', 3.7, 90, '235/45 R18', 2.3, 2.3, [TrEcuLibrary.keihinPgmFi], turbo: true),
      CatalogBuilders.dizel('2.2 i-DTEC', 'N22B', 2004, 2015, 2199, 150, 350, 65, 4726, 1840, 1440, 140, 1580, 74, 680, '0W-30', 5.5, 88, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('honda-hrv', 'Honda', 'HR-V', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 i-VTEC', 'L15B', 2015, 2021, 1498, 130, 155, 50, 4334, 1772, 1605, 170, 1310, 52, 470, '0W-20', 3.7, 88, '215/55 R17', 2.2, 2.2, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.dizel('1.6 i-DTEC', 'N16A3', 2015, 2020, 1597, 120, 300, 50, 4294, 1772, 1605, 170, 1390, 65, 600, '0W-30', 4.7, 88, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.hibrit('1.5 e:HEV Hybrid', 'LEB-HRV', 2022, 2026, 1498, 131, 253, 40, 4340, 1790, 1582, 188, 1380, 48, 410, '0W-20', 3.5, 87, '225/50 R18', 2.3, 2.2, [TrEcuLibrary.keihinPgmFi, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('honda-crv', 'Honda', 'CR-V', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 i-VTEC AWD', 'R20A9', 2002, 2018, 1997, 155, 192, 58, 4570, 1820, 1685, 185, 1545, 60, 520, '0W-20', 4.0, 88, '225/65 R17', 2.3, 2.3, [TrEcuLibrary.keihinPgmFi]),
      CatalogBuilders.benzin('1.5 VTEC Turbo AWD', 'L15BE', 2019, 2024, 1498, 193, 243, 57, 4600, 1855, 1689, 208, 1615, 60, 540, '0W-20', 3.7, 90, '235/60 R18', 2.3, 2.3, [TrEcuLibrary.keihinPgmFi], turbo: true),
      CatalogBuilders.dizel('2.2 i-DTEC AWD', 'N22B-CRV', 2007, 2014, 2199, 150, 350, 58, 4570, 1820, 1685, 185, 1720, 74, 680, '0W-30', 5.5, 88, '225/65 R17', 2.3, 2.3, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('1.6 i-DTEC AWD', 'N16A4', 2014, 2018, 1597, 160, 350, 58, 4605, 1820, 1685, 185, 1660, 70, 640, '0W-30', 4.7, 88, '225/60 R18', 2.3, 2.3, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.hibrit('2.0 e:HEV Hybrid', 'LFC-CRV', 2020, 2026, 1993, 184, 335, 57, 4706, 1866, 1684, 190, 1795, 55, 460, '0W-20', 4.0, 86, '235/60 R18', 2.4, 2.4, [TrEcuLibrary.keihinPgmFi, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('honda-zrv', 'Honda', 'ZR-V', 'SUV / Crossover', [
      CatalogBuilders.hibrit('2.0 e:HEV Hybrid', 'LFC-ZRV', 2023, 2026, 1993, 184, 315, 57, 4568, 1840, 1620, 180, 1639, 50, 420, '0W-20', 4.0, 86, '225/55 R18', 2.4, 2.3, [TrEcuLibrary.keihinPgmFi, TrEcuLibrary.evVcuController]),
    ]),

    // ======================= HYUNDAI =======================
    CatalogBuilders.model('hyundai-i10', 'Hyundai', 'i10', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 MPI', 'G3LA-I10', 2014, 2026, 998, 67, 96, 36, 3670, 1680, 1480, 149, 933, 45, 400, '5W-30', 3.0, 90, '175/65 R14', 2.3, 2.3, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.1 MPI', 'G4HG-I10', 2008, 2013, 1086, 69, 99, 35, 3565, 1595, 1540, 149, 925, 42, 380, '5W-30', 3.1, 90, '175/60 R14', 2.2, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.2 MPI', 'G4LA-I10', 2012, 2026, 1197, 84, 118, 36, 3670, 1680, 1480, 149, 960, 45, 400, '5W-30', 3.5, 90, '185/55 R15', 2.3, 2.3, [TrEcuLibrary.keficoMe17911]),
    ]),
    CatalogBuilders.model('hyundai-i20', 'Hyundai', 'i20', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 MPI', 'G4LA-12', 2009, 2024, 1197, 84, 118, 45, 4040, 1775, 1450, 140, 1065, 50, 440, '5W-30', 3.5, 90, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.4 MPI', 'G4LC-I20', 2012, 2026, 1368, 100, 134, 45, 4040, 1775, 1450, 140, 1105, 50, 460, '5W-30', 3.6, 90, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.0 T-GDI', 'G3LC', 2016, 2026, 998, 100, 172, 40, 4040, 1775, 1450, 140, 1140, 55, 500, '0W-20', 3.6, 91, '205/45 R17', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.4 CRDi', 'D4FC', 2010, 2019, 1396, 90, 240, 50, 4035, 1734, 1474, 140, 1195, 65, 600, '5W-30', 5.3, 90, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-i30', 'Hyundai', 'i30', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 CVVT', 'G4FA-I30', 2008, 2015, 1396, 109, 137, 53, 4300, 1780, 1470, 140, 1230, 52, 470, '5W-30', 3.3, 90, '195/65 R15', 2.2, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.4 T-GDI', 'G4LD-I30', 2017, 2021, 1353, 140, 242, 50, 4340, 1795, 1455, 140, 1295, 60, 540, '0W-30', 4.2, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.benzin('1.5 T-GDI MHEV', 'G4LH-I30', 2021, 2026, 1482, 160, 253, 50, 4340, 1795, 1455, 140, 1345, 60, 560, '0W-20', 4.2, 92, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.benzin('1.6 GDI', 'G4FD', 2012, 2017, 1591, 135, 164, 53, 4300, 1780, 1470, 140, 1265, 55, 500, '5W-30', 3.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FB-I30', 2008, 2022, 1582, 136, 300, 50, 4340, 1795, 1455, 140, 1375, 68, 620, '5W-30', 5.3, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-accent', 'Hyundai', 'Accent Milenyum', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 LX', 'G4EA-MLN', 1999, 2003, 1341, 86, 117, 45, 4235, 1670, 1395, 155, 1015, 45, 410, '10W-40', 3.3, 90, '175/70 R13', 2.1, 2.1, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.5 GLS', 'G4EC-ACC', 1999, 2003, 1495, 102, 133, 45, 4235, 1670, 1395, 155, 1045, 48, 430, '10W-40', 3.3, 90, '175/70 R13', 2.1, 2.1, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('hyundai-accent-admire', 'Hyundai', 'Accent Admire', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 MPI', 'G4EA-ADM', 2003, 2006, 1341, 86, 117, 45, 4260, 1680, 1395, 155, 1025, 45, 410, '10W-40', 3.3, 90, '175/70 R13', 2.1, 2.1, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.6 16V', 'G4ED-ADM', 2003, 2006, 1599, 105, 143, 45, 4260, 1680, 1395, 155, 1065, 50, 440, '5W-30', 3.3, 90, '185/60 R14', 2.2, 2.1, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.5 CRDi', 'D3EA-ACC', 2003, 2006, 1493, 82, 184, 45, 4260, 1680, 1395, 155, 1125, 65, 560, '5W-40', 4.8, 90, '185/60 R14', 2.2, 2.1, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-accent-era', 'Hyundai', 'Accent Era', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Team', 'G4EE-ERA', 2006, 2012, 1399, 97, 125, 45, 4280, 1695, 1470, 155, 1095, 48, 430, '5W-30', 3.3, 90, '185/65 R14', 2.2, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.6 CVVT', 'G4ED-ERA', 2006, 2012, 1599, 112, 146, 45, 4280, 1695, 1470, 155, 1120, 50, 450, '5W-30', 3.3, 90, '195/55 R15', 2.2, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.5 CRDi VGT', 'D4FA-ERA', 2006, 2012, 1493, 110, 235, 45, 4280, 1695, 1470, 155, 1205, 68, 600, '5W-30', 5.3, 90, '185/65 R14', 2.2, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-accent-blue', 'Hyundai', 'Accent Blue', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 D-CVVT Mode', 'G4LC-BLU', 2011, 2020, 1368, 100, 134, 43, 4370, 1705, 1457, 147, 1125, 48, 440, '5W-30', 3.6, 90, '195/50 R16', 2.2, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FB', 2011, 2020, 1582, 136, 300, 43, 4370, 1705, 1457, 147, 1230, 68, 620, '5W-30', 5.3, 90, '195/50 R16', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-elantra', 'Hyundai', 'Elantra', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'G4FG', 2004, 2026, 1598, 123, 154, 47, 4675, 1825, 1430, 140, 1255, 52, 480, '0W-20', 3.8, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FB-ELN', 2016, 2020, 1582, 136, 300, 50, 4570, 1800, 1450, 140, 1365, 68, 620, '5W-30', 5.3, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-getz', 'Hyundai', 'Getz', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 GLS', 'G4EA-GTZ', 2003, 2007, 1341, 82, 117, 45, 3810, 1665, 1490, 150, 995, 45, 400, '10W-40', 3.3, 90, '175/65 R14', 2.1, 2.1, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.4 DOHC', 'G4EE', 2005, 2011, 1399, 97, 126, 45, 3825, 1665, 1490, 150, 1020, 45, 410, '5W-30', 3.3, 90, '175/65 R14', 2.1, 2.1, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.5 CRDi', 'D4FA', 2004, 2011, 1493, 88, 215, 45, 3825, 1665, 1490, 150, 1130, 65, 580, '5W-30', 5.3, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-bayon', 'Hyundai', 'Bayon', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.4 MPI', 'G4FL-BYN', 2021, 2026, 1368, 100, 134, 40, 4180, 1775, 1500, 165, 1120, 50, 460, '0W-20', 3.6, 90, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.0 T-GDI', 'G3LE-BYN', 2021, 2026, 998, 100, 172, 40, 4180, 1775, 1500, 165, 1145, 55, 500, '0W-20', 3.6, 91, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
    ]),
    CatalogBuilders.model('hyundai-kona', 'Hyundai', 'Kona', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 T-GDI', 'G3LC-KNA', 2018, 2025, 998, 120, 172, 50, 4205, 1800, 1565, 170, 1265, 55, 500, '0W-20', 3.6, 91, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.benzin('1.6 T-GDI', 'G4FJ-KNA', 2018, 2026, 1598, 198, 265, 47, 4350, 1825, 1585, 170, 1410, 60, 550, '0W-20', 4.5, 92, '215/55 R18', 2.4, 2.3, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FE-KNA', 2018, 2023, 1598, 136, 320, 50, 4205, 1800, 1565, 170, 1415, 70, 640, '5W-30', 4.9, 90, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.hibrit('1.6 GDI Hybrid', 'G4LE-KNA', 2020, 2026, 1580, 141, 265, 38, 4350, 1825, 1580, 170, 1455, 45, 380, '0W-16', 3.8, 88, '215/55 R18', 2.4, 2.3, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Kona Elektrik (65.4 kWh)', 'HYU-KONA-EV', 2020, 2026, 218, 255, 4355, 1825, 1575, 165, 1775, 42, '215/60 R17', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('hyundai-tucson', 'Hyundai', 'Tucson', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 GDI', 'G4FD-TCS', 2015, 2021, 1591, 132, 161, 62, 4480, 1850, 1650, 172, 1415, 60, 540, '5W-30', 3.6, 90, '225/60 R17', 2.4, 2.4, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.6 T-GDI', 'G4FP', 2015, 2026, 1598, 177, 265, 54, 4500, 1865, 1650, 170, 1510, 60, 560, '0W-20', 4.5, 92, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FE', 2018, 2026, 1598, 136, 320, 54, 4500, 1865, 1650, 170, 1565, 70, 660, '5W-30', 4.9, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.0 CRDi AWD', 'D4HA-TCS', 2005, 2021, 1995, 185, 400, 62, 4480, 1850, 1650, 172, 1690, 80, 740, '5W-30', 7.6, 90, '245/45 R19', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.hibrit('1.6 T-GDI Hybrid', 'G4FT-HYB', 2022, 2026, 1598, 230, 350, 52, 4500, 1865, 1650, 170, 1685, 55, 460, '0W-20', 4.5, 88, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('hyundai-ix35', 'Hyundai', 'ix35', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 GDI', 'G4FD-IX35', 2010, 2016, 1591, 135, 165, 58, 4410, 1820, 1660, 170, 1390, 60, 540, '5W-30', 3.6, 90, '225/60 R17', 2.3, 2.3, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('2.0 GDI', 'G4NC-IX35', 2010, 2015, 1999, 166, 205, 58, 4410, 1820, 1660, 170, 1450, 60, 550, '5W-30', 4.0, 90, '225/55 R18', 2.3, 2.3, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('2.0 CRDi AWD', 'D4HA-IX35', 2010, 2015, 1995, 184, 392, 58, 4410, 1820, 1660, 170, 1665, 80, 740, '5W-30', 8.0, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('hyundai-santafe', 'Hyundai', 'Santa Fe', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.2 CRDi AWD', 'D4HB-SNF', 2006, 2023, 2199, 200, 440, 67, 4785, 1900, 1710, 185, 1920, 90, 800, '5W-30', 6.7, 90, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.hibrit('1.6 T-GDI Hybrid AWD', 'G4FT-SNF', 2021, 2026, 1598, 230, 350, 67, 4830, 1900, 1770, 177, 1965, 60, 500, '0W-20', 4.8, 88, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('hyundai-ioniq5', 'Hyundai', 'IONIQ 5', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Standart Menzil RWD (58 kWh)', 'HYU-IQ5-STD', 2022, 2026, 170, 350, 4635, 1890, 1605, 160, 1905, 42, '235/55 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Uzun Menzil AWD (77.4 kWh)', 'HYU-IQ5', 2022, 2026, 325, 605, 4635, 1890, 1605, 160, 2110, 42, '255/45 R20', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('hyundai-ioniq6', 'Hyundai', 'IONIQ 6', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Standart Menzil RWD (53 kWh)', 'HYU-IQ6-STD', 2023, 2026, 151, 350, 4855, 1880, 1495, 141, 1850, 42, '225/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Uzun Menzil AWD (77.4 kWh)', 'HYU-IQ6-LR', 2023, 2026, 325, 605, 4855, 1880, 1495, 141, 2095, 42, '245/40 R20', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('hyundai-staria', 'Hyundai', 'Staria', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 CRDi', 'D4HE', 2022, 2026, 2199, 177, 430, 75, 5253, 1997, 1990, 186, 2245, 90, 820, '0W-30', 6.3, 90, '235/55 R18', 2.7, 2.8, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.hibrit('1.6 T-GDI Hybrid', 'G4FT-STR', 2024, 2026, 1598, 225, 367, 65, 5253, 1997, 1990, 186, 2210, 60, 500, '0W-20', 4.8, 88, '235/55 R18', 2.7, 2.8, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('hyundai-h100', 'Hyundai', 'H-100', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 TCI', 'D4BH-H100', 2004, 2012, 2476, 94, 225, 65, 4795, 1740, 1965, 180, 1780, 90, 780, '10W-40', 6.5, 90, '195/70 R15', 3.0, 3.2, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.5 CRDi', 'D4CB-H100', 2012, 2025, 2497, 130, 255, 65, 4850, 1740, 1970, 180, 1845, 90, 800, '5W-30', 7.4, 90, '195/70 R15', 3.0, 3.2, [TrEcuLibrary.hkEdc17C08]),
    ]),

    // ======================= KIA =======================
    CatalogBuilders.model('kia-picanto', 'Kia', 'Picanto', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 MPI', 'G3LA-PIC', 2005, 2026, 998, 67, 96, 35, 3595, 1595, 1485, 141, 935, 45, 400, '5W-30', 3.0, 90, '175/65 R14', 2.3, 2.3, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.2 MPI', 'G4LA-PIC', 2011, 2026, 1197, 84, 122, 35, 3595, 1595, 1485, 141, 965, 45, 410, '5W-30', 3.5, 90, '185/55 R15', 2.3, 2.3, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.1 CRDi', 'D3FA-PIC', 2006, 2011, 1120, 75, 153, 35, 3495, 1595, 1480, 145, 1020, 60, 520, '5W-30', 4.2, 90, '165/60 R14', 2.2, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kia-rio', 'Kia', 'Rio', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.25 MPI', 'G4LA-KIA', 2012, 2024, 1248, 84, 122, 45, 4065, 1725, 1450, 140, 1090, 48, 430, '5W-30', 3.5, 90, '185/65 R15', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.4 MPI', 'G4LC-RIO', 2006, 2024, 1368, 100, 133, 45, 4065, 1725, 1450, 140, 1125, 50, 450, '5W-30', 3.6, 90, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.0 T-GDI', 'G3LC-RIO', 2017, 2024, 998, 100, 172, 45, 4065, 1725, 1450, 140, 1160, 55, 500, '0W-20', 3.6, 91, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.4 CRDi', 'D4FC-KIA', 2012, 2019, 1396, 90, 240, 43, 4045, 1720, 1455, 140, 1195, 65, 580, '5W-30', 5.3, 90, '185/65 R15', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('1.5 CRDi', 'D4FA-KIA', 2006, 2011, 1493, 110, 235, 45, 3990, 1695, 1470, 150, 1185, 68, 600, '5W-30', 5.3, 90, '185/65 R14', 2.2, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kia-stonic', 'Kia', 'Stonic', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.25 MPI', 'G4LA-STN', 2018, 2021, 1248, 84, 122, 45, 4140, 1760, 1520, 183, 1145, 48, 430, '5W-30', 3.5, 90, '185/65 R15', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.4 MPI', 'G4LC-STN', 2018, 2026, 1368, 100, 134, 45, 4140, 1760, 1520, 183, 1165, 50, 460, '5W-30', 3.6, 90, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.0 T-GDI', 'G3LC-STN', 2018, 2026, 998, 100, 172, 45, 4140, 1760, 1520, 183, 1185, 55, 500, '0W-20', 3.6, 91, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
    ]),
    CatalogBuilders.model('kia-ceed', 'Kia', 'Ceed', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 T-GDI', 'G3LC-CEE', 2019, 2025, 998, 120, 172, 50, 4310, 1800, 1447, 140, 1260, 55, 500, '0W-20', 3.6, 91, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.benzin('1.4 T-GDI', 'G4LD-CEE', 2018, 2021, 1353, 140, 242, 50, 4310, 1800, 1447, 140, 1295, 60, 540, '0W-30', 4.2, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.benzin('1.5 T-GDI MHEV', 'G4LH-CEE', 2021, 2026, 1482, 160, 253, 50, 4310, 1800, 1447, 140, 1335, 60, 560, '0W-20', 4.2, 92, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.benzin('1.6 GDI', 'G4FD-CEE', 2012, 2018, 1591, 135, 164, 53, 4310, 1780, 1470, 140, 1270, 55, 500, '5W-30', 3.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FE-CEE', 2007, 2024, 1598, 136, 320, 50, 4310, 1800, 1447, 140, 1360, 70, 640, '5W-30', 4.9, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kia-xceed', 'Kia', 'XCeed', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 T-GDI MHEV', 'G4LH-XCD', 2021, 2026, 1482, 160, 253, 50, 4395, 1826, 1495, 172, 1370, 60, 560, '0W-20', 4.2, 92, '235/45 R18', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FE-XCD', 2020, 2024, 1598, 136, 320, 50, 4395, 1826, 1495, 172, 1425, 70, 640, '5W-30', 4.9, 90, '235/45 R18', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kia-cerato', 'Kia', 'Cerato', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'G4FG-CRT', 2004, 2023, 1591, 128, 155, 50, 4560, 1780, 1445, 140, 1245, 52, 470, '5W-30', 3.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FB-CRT', 2006, 2021, 1582, 136, 300, 50, 4560, 1780, 1445, 140, 1345, 68, 620, '5W-30', 5.3, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kia-sportage', 'Kia', 'Sportage', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 GDI', 'G4FD-SPT', 2011, 2021, 1591, 132, 161, 62, 4480, 1855, 1645, 172, 1435, 60, 540, '5W-30', 3.6, 90, '225/60 R17', 2.4, 2.4, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.6 T-GDI', 'G4FJ', 2016, 2026, 1598, 177, 265, 54, 4515, 1865, 1645, 170, 1515, 60, 560, '0W-20', 4.5, 92, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.6 CRDi', 'D4FE-SPT', 2018, 2026, 1598, 136, 320, 54, 4515, 1865, 1645, 170, 1565, 70, 660, '5W-30', 4.9, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.0 CRDi AWD', 'D4HA-SPT', 2005, 2020, 1995, 185, 400, 58, 4440, 1855, 1645, 172, 1695, 80, 740, '5W-30', 7.6, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.hibrit('1.6 T-GDI Hybrid AWD', 'G4LE-HYB', 2022, 2026, 1598, 230, 350, 52, 4515, 1865, 1650, 170, 1715, 55, 460, '0W-20', 4.5, 88, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('kia-sorento', 'Kia', 'Sorento', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.5 CRDi AWD', 'D4CB-SRT', 2003, 2010, 2497, 170, 392, 80, 4590, 1885, 1725, 200, 2045, 90, 800, '5W-30', 8.2, 90, '245/70 R16', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.2 CRDi AWD', 'D4HB-SRT', 2010, 2022, 2199, 200, 440, 67, 4810, 1900, 1700, 180, 1930, 90, 800, '5W-30', 6.7, 90, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.hibrit('1.6 T-GDI Hybrid AWD', 'G4FP-SRT', 2021, 2026, 1598, 230, 350, 67, 4815, 1900, 1695, 176, 1940, 55, 460, '0W-20', 4.8, 88, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('kia-niro', 'Kia', 'Niro', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.6 GDI Hybrid', 'G4LE-NRO', 2017, 2026, 1580, 141, 265, 42, 4420, 1825, 1545, 160, 1474, 45, 380, '0W-16', 3.8, 88, '205/60 R16', 2.5, 2.5, [TrEcuLibrary.keficoMe17911, TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Niro EV (64.8 kWh)', 'KIA-NIRO-EV', 2020, 2026, 204, 255, 4420, 1825, 1570, 155, 1757, 42, '215/55 R17', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('kia-ev6', 'Kia', 'EV6', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Standart Menzil RWD (58 kWh)', 'KIA-EV6-STD', 2022, 2026, 170, 350, 4680, 1880, 1550, 160, 1915, 42, '235/55 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Long Range RWD (77.4 kWh)', 'KIA-EV6-LR', 2022, 2026, 229, 350, 4680, 1880, 1550, 160, 1985, 42, '235/55 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('GT-Line AWD (77.4 kWh)', 'KIA-EV6', 2022, 2026, 325, 605, 4695, 1890, 1545, 160, 2110, 42, '255/45 R20', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('kia-ev9', 'Kia', 'EV9', 'SUV / Crossover', [
      CatalogBuilders.elektrik('GT-Line AWD (99.8 kWh)', 'KIA-EV9', 2024, 2026, 384, 700, 5015, 1980, 1780, 177, 2674, 42, '285/45 R21', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('kia-bongo', 'Kia', 'Bongo', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 CRDi', 'D4CB', 2007, 2026, 2497, 130, 255, 65, 5125, 1740, 1970, 180, 1810, 90, 800, '5W-30', 7.4, 90, '195/70 R15', 3.2, 3.4, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kia-k2500', 'Kia', 'K2500', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 CRDi', 'D4CB-K25', 2007, 2022, 2497, 130, 255, 65, 5125, 1740, 1970, 180, 1805, 90, 800, '5W-30', 7.4, 90, '195/70 R15', 3.2, 3.4, [TrEcuLibrary.hkEdc17C08]),
    ]),

    // ======================= NISSAN =======================
    CatalogBuilders.model('nissan-qashqai', 'Nissan', 'Qashqai', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 Visia (Atmosferik)', 'HR16DE-QQ', 2007, 2013, 1598, 115, 156, 65, 4330, 1780, 1615, 188, 1297, 60, 540, '5W-30', 4.3, 88, '215/65 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.2 DIG-T', 'HRA2DDT-QQ', 2014, 2018, 1197, 115, 190, 55, 4377, 1806, 1590, 180, 1340, 60, 550, '5W-30', 4.6, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline, TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.3 DIG-T', 'HR13DDT', 2019, 2026, 1332, 158, 270, 55, 4425, 1835, 1625, 180, 1405, 62, 580, '5W-30', 5.4, 90, '235/55 R18', 2.3, 2.3, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.densoGasoline], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-QQ15', 2007, 2021, 1461, 110, 260, 55, 4394, 1806, 1590, 180, 1385, 70, 640, '5W-30', 4.5, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.6 dCi', 'R9M-QQ16', 2012, 2018, 1598, 130, 320, 55, 4377, 1806, 1590, 180, 1465, 70, 660, '5W-30', 5.5, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.hibrit('1.5 e-POWER', 'KR15-EPW', 2023, 2026, 1497, 190, 330, 55, 4425, 1835, 1625, 180, 1612, 60, 520, '0W-20', 4.7, 88, '235/55 R18', 2.4, 2.3, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('nissan-juke', 'Nissan', 'Juke', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 Visia', 'HR16DE-JKE', 2011, 2019, 1598, 117, 158, 46, 4135, 1765, 1565, 180, 1215, 52, 480, '5W-30', 4.3, 88, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.2 DIG-T', 'HRA2DDT-JKE', 2014, 2019, 1197, 115, 190, 46, 4135, 1765, 1565, 180, 1236, 60, 540, '5W-30', 4.6, 90, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.0 DIG-T', 'HR10DDT', 2020, 2026, 999, 114, 200, 46, 4210, 1800, 1595, 172, 1212, 55, 500, '5W-30', 4.1, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-JK', 2011, 2019, 1461, 110, 260, 46, 4135, 1765, 1565, 180, 1285, 68, 620, '5W-30', 4.5, 90, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.siemensSid307]),
    ]),
    CatalogBuilders.model('nissan-xtrail', 'Nissan', 'X-Trail', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.3 DIG-T', 'HR13-XTR', 2019, 2022, 1332, 158, 270, 60, 4690, 1820, 1710, 210, 1525, 62, 580, '5W-30', 5.4, 90, '225/65 R17', 2.4, 2.3, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.6 dCi AWD', 'R9M-XTR', 2014, 2019, 1598, 130, 320, 60, 4640, 1820, 1710, 210, 1615, 70, 660, '5W-30', 5.5, 90, '225/60 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.7 dCi', 'R9N-XTR', 2019, 2022, 1749, 150, 340, 60, 4690, 1820, 1710, 210, 1660, 70, 660, '5W-30', 5.6, 90, '225/60 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('2.0 dCi AWD', 'M9R-XTR', 2007, 2014, 1995, 150, 320, 65, 4635, 1790, 1700, 200, 1675, 75, 680, '5W-30', 7.4, 90, '215/60 R17', 2.3, 2.3, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.hibrit('1.5 e-POWER e-4ORCE', 'KR15-XTR', 2023, 2026, 1497, 213, 525, 55, 4680, 1840, 1725, 205, 1908, 60, 520, '0W-20', 4.7, 88, '235/55 R19', 2.5, 2.4, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('nissan-micra', 'Nissan', 'Micra', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 MPI', 'HR12DE', 2003, 2016, 1198, 80, 110, 41, 3825, 1665, 1525, 140, 945, 45, 400, '5W-30', 3.4, 88, '175/60 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.0 IG-T', 'HR10DET-MCR', 2017, 2024, 999, 92, 160, 41, 3999, 1743, 1455, 135, 1085, 50, 460, '5W-30', 4.1, 90, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-MCR', 2004, 2018, 1461, 90, 200, 41, 3999, 1743, 1455, 135, 1135, 62, 560, '5W-30', 4.5, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.siemensSid307]),
    ]),
    CatalogBuilders.model('nissan-note', 'Nissan', 'Note', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 16V', 'CR14DE', 2006, 2013, 1386, 88, 128, 46, 4083, 1691, 1550, 150, 1092, 48, 430, '5W-30', 3.4, 88, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.6 16V', 'HR16DE-NTE', 2006, 2013, 1598, 110, 153, 46, 4083, 1691, 1550, 150, 1110, 50, 450, '5W-30', 4.3, 88, '185/55 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.2 DIG-S', 'HR12DDR-NTE', 2013, 2017, 1198, 98, 147, 41, 4100, 1695, 1530, 145, 1095, 50, 460, '5W-30', 3.6, 88, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-NTE', 2006, 2017, 1461, 90, 200, 41, 4100, 1695, 1530, 145, 1165, 65, 580, '5W-30', 4.5, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.siemensSid307]),
    ]),
    CatalogBuilders.model('nissan-primera', 'Nissan', 'Primera', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'QG16DE', 2000, 2007, 1597, 109, 145, 62, 4567, 1760, 1482, 145, 1295, 55, 480, '5W-40', 3.0, 88, '205/60 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('2.0 16V', 'QR20DE', 2002, 2007, 1998, 140, 192, 62, 4567, 1760, 1482, 145, 1365, 60, 520, '5W-30', 3.9, 88, '205/60 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
    ]),
    CatalogBuilders.model('nissan-almera', 'Nissan', 'Almera', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 16V', 'QG15DE', 2000, 2007, 1497, 98, 136, 60, 4436, 1706, 1448, 145, 1185, 52, 460, '5W-40', 2.9, 88, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.8 16V', 'QG18DE', 2000, 2007, 1769, 116, 158, 60, 4436, 1706, 1448, 145, 1225, 55, 480, '5W-30', 3.0, 88, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
    ]),
    CatalogBuilders.model('nissan-pulsar', 'Nissan', 'Pulsar', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 DIG-T', 'HRA2DDT-PLS', 2015, 2018, 1197, 115, 190, 46, 4387, 1768, 1520, 140, 1265, 60, 540, '5W-30', 4.6, 90, '205/50 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-PLS', 2015, 2018, 1461, 110, 260, 46, 4387, 1768, 1520, 140, 1345, 68, 620, '5W-30', 4.5, 90, '195/60 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid307]),
    ]),
    CatalogBuilders.model('nissan-navara', 'Nissan', 'Navara', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 dCi AWD', 'YD25DDTi', 2006, 2015, 2488, 190, 450, 80, 5296, 1850, 1785, 225, 2110, 85, 760, '5W-30', 6.9, 89, '255/65 R17', 2.4, 2.5, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('2.3 dCi AWD', 'YS23DDTT', 2016, 2023, 2299, 190, 450, 73, 5330, 1850, 1810, 223, 2090, 80, 720, '5W-30', 7.2, 89, '255/60 R18', 2.4, 2.5, [TrEcuLibrary.boschEdc17C84]),
    ]),

    // ======================= MAZDA =======================
    CatalogBuilders.model('mazda-3', 'Mazda', 'Mazda3', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MZR', 'Z6-MZ3', 2004, 2013, 1598, 105, 145, 55, 4580, 1755, 1470, 140, 1235, 52, 460, '5W-30', 3.9, 88, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.5 Skyactiv-G', 'P5-VPS', 2014, 2025, 1496, 120, 150, 51, 4580, 1795, 1450, 140, 1280, 55, 500, '0W-20', 4.2, 88, '205/60 R16', 2.3, 2.3, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.6 MZ-CD', 'Y6-MZ3', 2007, 2013, 1560, 115, 270, 55, 4580, 1755, 1470, 140, 1345, 70, 620, '5W-30', 3.8, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.5 Skyactiv-D', 'S5-DPTS', 2016, 2020, 1499, 105, 270, 51, 4580, 1795, 1450, 140, 1355, 70, 640, '0W-30', 5.1, 89, '205/60 R16', 2.3, 2.3, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('mazda-2', 'Mazda', 'Mazda2', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 MZR', 'ZJ-MZ2', 2007, 2014, 1349, 84, 121, 42, 3900, 1695, 1475, 145, 995, 45, 400, '5W-30', 3.9, 88, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.5 Skyactiv-G', 'P5-MZ2', 2015, 2022, 1496, 90, 148, 44, 4060, 1695, 1495, 143, 1050, 48, 430, '0W-20', 4.2, 88, '185/60 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.5 Skyactiv-D', 'S5-MZ2', 2015, 2019, 1499, 105, 220, 44, 4060, 1695, 1495, 143, 1140, 62, 560, '0W-30', 5.1, 89, '185/60 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('mazda-6', 'Mazda', 'Mazda6', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 MZR', 'LF-MZ6', 2004, 2012, 1999, 147, 184, 64, 4755, 1795, 1440, 145, 1410, 60, 520, '5W-30', 4.3, 88, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('2.0 Skyactiv-G', 'PE-VPS', 2013, 2021, 1998, 165, 213, 62, 4870, 1840, 1450, 145, 1455, 65, 580, '0W-20', 4.5, 88, '225/55 R17', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('2.2 Skyactiv-D', 'SH-VPTS', 2013, 2021, 2191, 175, 420, 62, 4870, 1840, 1450, 145, 1565, 75, 680, '0W-30', 5.1, 89, '225/45 R19', 2.4, 2.3, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('mazda-cx3', 'Mazda', 'CX-3', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 Skyactiv-G AWD', 'PE-CX3', 2015, 2022, 1998, 150, 204, 48, 4275, 1765, 1535, 155, 1345, 60, 540, '0W-20', 4.5, 88, '215/50 R18', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.5 Skyactiv-D', 'S5-CX3', 2015, 2019, 1499, 105, 270, 48, 4275, 1765, 1535, 155, 1315, 70, 640, '0W-30', 5.1, 89, '215/50 R18', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
      CatalogBuilders.dizel('1.8 Skyactiv-D', 'S8-CX3', 2018, 2021, 1759, 115, 270, 48, 4275, 1765, 1535, 155, 1350, 70, 640, '0W-30', 5.1, 89, '215/50 R18', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('mazda-cx5', 'Mazda', 'CX-5', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 Skyactiv-G AWD', 'PE-CX5', 2012, 2025, 1998, 165, 213, 56, 4575, 1845, 1680, 192, 1545, 65, 580, '0W-20', 4.5, 88, '225/55 R19', 2.4, 2.4, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('2.2 Skyactiv-D AWD', 'SH-CX5', 2012, 2022, 2191, 175, 420, 58, 4550, 1840, 1680, 192, 1690, 75, 680, '0W-30', 5.1, 89, '225/55 R19', 2.4, 2.4, [TrEcuLibrary.boschEdc17C73]),
    ]),
    CatalogBuilders.model('mazda-mx5', 'Mazda', 'MX-5', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 Skyactiv-G', 'P5-MX5', 2015, 2025, 1496, 132, 152, 45, 3915, 1735, 1225, 135, 1050, 48, 420, '0W-20', 4.2, 88, '195/50 R16', 2.0, 2.0, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('2.0 Skyactiv-G', 'PE-MX5', 2006, 2025, 1998, 184, 205, 45, 3915, 1735, 1225, 135, 1095, 52, 460, '0W-20', 4.3, 88, '205/45 R17', 2.0, 2.0, [TrEcuLibrary.densoGasoline]),
    ]),

    // ======================= MITSUBISHI =======================
    CatalogBuilders.model('mitsubishi-l200', 'Mitsubishi', 'L200', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 DI-D', '4D56-L200', 2006, 2015, 2477, 136, 314, 75, 5000, 1800, 1780, 205, 1920, 85, 740, '5W-30', 6.4, 89, '245/70 R16', 2.3, 2.5, [TrEcuLibrary.mitsubishiEcu]),
      CatalogBuilders.dizel('2.4 DI-D', '4N15', 2015, 2025, 2442, 181, 430, 75, 5225, 1815, 1780, 205, 1985, 85, 760, '5W-30', 7.3, 89, '265/60 R18', 2.3, 2.5, [TrEcuLibrary.mitsubishiEcu]),
    ]),
    CatalogBuilders.model('mitsubishi-lancer', 'Mitsubishi', 'Lancer', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 MIVEC', '4A91-LNC', 2008, 2013, 1499, 109, 143, 59, 4570, 1760, 1490, 145, 1220, 55, 480, '5W-30', 4.2, 88, '205/60 R16', 2.2, 2.2, [TrEcuLibrary.mitsubishiEcu]),
      CatalogBuilders.benzin('1.6 MIVEC', '4A92', 2004, 2017, 1590, 117, 154, 59, 4570, 1760, 1490, 145, 1245, 55, 480, '5W-30', 4.2, 88, '205/60 R16', 2.2, 2.2, [TrEcuLibrary.mitsubishiEcu]),
    ]),
    CatalogBuilders.model('mitsubishi-colt', 'Mitsubishi', 'Colt', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 MIVEC', '4A90-CLT', 2005, 2013, 1332, 95, 125, 47, 3940, 1695, 1550, 145, 985, 45, 400, '5W-30', 4.0, 88, '195/50 R15', 2.2, 2.1, [TrEcuLibrary.mitsubishiEcu]),
      CatalogBuilders.benzin('1.5 DI-D', 'OM639-CLT', 2005, 2010, 1493, 95, 210, 47, 3870, 1695, 1550, 145, 1085, 62, 540, '5W-30', 5.0, 89, '195/50 R15', 2.2, 2.1, [TrEcuLibrary.mitsubishiEcu]),
    ]),
    CatalogBuilders.model('mitsubishi-spacestar', 'Mitsubishi', 'Space Star', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 MIVEC', '3A92-STR', 2014, 2024, 1193, 80, 106, 35, 3845, 1665, 1505, 150, 875, 45, 390, '0W-20', 3.0, 88, '175/55 R15', 2.3, 2.2, [TrEcuLibrary.mitsubishiEcu]),
    ]),
    CatalogBuilders.model('mitsubishi-asx', 'Mitsubishi', 'ASX', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 MIVEC', '4A92-ASX', 2010, 2021, 1590, 117, 154, 63, 4365, 1810, 1640, 180, 1345, 55, 500, '5W-30', 4.2, 88, '215/65 R16', 2.3, 2.3, [TrEcuLibrary.mitsubishiEcu]),
      CatalogBuilders.dizel('1.6 DI-D', '9HD-ASX', 2015, 2020, 1560, 114, 270, 60, 4355, 1810, 1640, 180, 1425, 68, 620, '0W-30', 3.8, 90, '215/60 R17', 2.3, 2.3, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.mitsubishiEcu]),
      CatalogBuilders.dizel('1.8 DI-D AWD', '4N13-ASX', 2010, 2015, 1798, 150, 300, 60, 4295, 1770, 1625, 180, 1525, 75, 680, '0W-30', 5.3, 89, '215/60 R17', 2.3, 2.3, [TrEcuLibrary.mitsubishiEcu]),
    ]),
    CatalogBuilders.model('mitsubishi-eclipse', 'Mitsubishi', 'Eclipse Cross', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 Turbo MIVEC AWD', '4B40-ECP', 2018, 2024, 1499, 163, 250, 60, 4405, 1805, 1685, 183, 1520, 60, 540, '0W-20', 4.3, 90, '225/55 R18', 2.4, 2.3, [TrEcuLibrary.mitsubishiEcu], turbo: true),
      CatalogBuilders.dizel('2.2 DI-D AWD', '4N14-ECP', 2019, 2021, 2268, 148, 388, 60, 4405, 1805, 1685, 183, 1645, 75, 680, '0W-30', 6.5, 89, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.mitsubishiEcu]),
    ]),
    CatalogBuilders.model('mitsubishi-outlander', 'Mitsubishi', 'Outlander', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 MIVEC AWD', '4J11-OUT', 2013, 2021, 1998, 150, 195, 60, 4695, 1810, 1710, 190, 1580, 65, 560, '0W-20', 4.3, 89, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.mitsubishiEcu]),
      CatalogBuilders.hibrit('2.4 PHEV AWD', '4B12-OUT', 2019, 2022, 2360, 224, 300, 45, 4695, 1800, 1710, 190, 1880, 60, 500, '0W-20', 4.3, 88, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.mitsubishiEcu, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('2.2 DI-D AWD', '4N14-OUT', 2012, 2019, 2268, 150, 380, 60, 4695, 1800, 1680, 190, 1720, 80, 720, '0W-30', 6.5, 89, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.mitsubishiEcu]),
    ]),

    // ======================= SUZUKI =======================
    CatalogBuilders.model('suzuki-vitara', 'Suzuki', 'Vitara', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 VVT', 'M16A-VTR', 2015, 2019, 1586, 120, 156, 47, 4175, 1775, 1610, 185, 1185, 50, 440, '0W-20', 3.9, 88, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.4 Boosterjet', 'K14C-VTR', 2016, 2020, 1373, 140, 220, 47, 4175, 1775, 1610, 185, 1245, 55, 490, '5W-30', 3.3, 90, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.densoGasoline], turbo: true),
      CatalogBuilders.benzin('1.4 Boosterjet MHEV', 'K14D', 2020, 2026, 1373, 129, 235, 47, 4175, 1775, 1610, 185, 1265, 55, 500, '0W-20', 3.3, 90, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.densoGasoline], turbo: true),
      CatalogBuilders.hibrit('1.5 Strong Hybrid', 'K15C-VTR', 2022, 2026, 1462, 115, 138, 47, 4175, 1775, 1610, 185, 1320, 45, 380, '0W-16', 3.6, 88, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('suzuki-grand-vitara', 'Suzuki', 'Grand Vitara', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 VVT', 'M16A-GV', 2005, 2012, 1586, 106, 145, 55, 4005, 1810, 1695, 200, 1395, 55, 480, '5W-30', 4.2, 88, '225/70 R16', 2.2, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('2.0 VVT AWD', 'J20A-GV', 2005, 2012, 1995, 140, 183, 66, 4470, 1810, 1695, 200, 1545, 60, 520, '5W-30', 4.9, 89, '225/65 R17', 2.2, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.dizel('1.9 DDiS AWD', 'F9Q-GV', 2006, 2014, 1870, 129, 300, 66, 4500, 1810, 1695, 200, 1645, 74, 680, '5W-30', 5.1, 90, '225/65 R17', 2.3, 2.3, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('suzuki-scross', 'Suzuki', 'S-Cross', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 VVT', 'M16A-SCR', 2014, 2017, 1586, 120, 156, 47, 4300, 1765, 1585, 180, 1205, 50, 440, '0W-20', 3.9, 88, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.4 Boosterjet MHEV', 'K14D-SCR', 2017, 2026, 1373, 129, 235, 47, 4300, 1785, 1585, 175, 1285, 55, 500, '0W-20', 3.3, 90, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.densoGasoline], turbo: true),
      CatalogBuilders.hibrit('1.5 Strong Hybrid', 'K15C-SCR', 2022, 2026, 1462, 115, 138, 47, 4300, 1785, 1585, 175, 1365, 45, 380, '0W-16', 3.6, 88, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.densoGasoline, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('suzuki-jimny', 'Suzuki', 'Jimny', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.3 VVT 4x4', 'M13A-JMN', 2005, 2018, 1328, 85, 110, 40, 3675, 1600, 1705, 190, 1090, 45, 400, '5W-30', 4.0, 88, '205/70 R15', 1.8, 2.0, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.5 VVT AllGrip', 'K15B-JMN', 2019, 2025, 1462, 102, 130, 40, 3645, 1645, 1720, 210, 1135, 48, 420, '0W-20', 3.6, 88, '195/80 R15', 1.8, 2.0, [TrEcuLibrary.densoGasoline]),
    ]),
    CatalogBuilders.model('suzuki-swift', 'Suzuki', 'Swift', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 VVT', 'M13A-SWF', 2005, 2010, 1328, 92, 116, 45, 3760, 1690, 1500, 140, 995, 45, 400, '5W-30', 4.0, 88, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.2 Dualjet', 'K12C-SWF', 2011, 2019, 1242, 90, 120, 37, 3840, 1735, 1495, 120, 940, 45, 400, '0W-16', 3.3, 88, '185/55 R16', 2.3, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.2 Dualjet Hibrit', 'K12D', 2020, 2026, 1197, 83, 107, 37, 3845, 1735, 1495, 120, 955, 45, 400, '0W-16', 3.3, 88, '185/55 R16', 2.3, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.0 Boosterjet', 'K10C-SWF', 2018, 2021, 998, 112, 170, 37, 3840, 1735, 1495, 120, 975, 48, 440, '5W-30', 3.3, 90, '185/55 R16', 2.3, 2.1, [TrEcuLibrary.densoGasoline], turbo: true),
    ]),
    CatalogBuilders.model('suzuki-baleno', 'Suzuki', 'Baleno', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 Dualjet', 'K12C-BLN', 2016, 2021, 1242, 90, 120, 37, 3995, 1745, 1470, 120, 950, 45, 400, '0W-20', 3.3, 88, '185/55 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.0 Boosterjet', 'K10C-BLN', 2016, 2020, 998, 112, 170, 37, 3995, 1745, 1470, 120, 985, 48, 440, '5W-30', 3.3, 90, '185/55 R16', 2.2, 2.1, [TrEcuLibrary.densoGasoline], turbo: true),
    ]),

    // ======================= SUBARU =======================
    CatalogBuilders.model('subaru-xv', 'Subaru', 'XV', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6i Boxer AWD', 'FB16', 2012, 2023, 1600, 114, 150, 63, 4465, 1800, 1595, 220, 1445, 55, 490, '0W-20', 4.8, 89, '225/60 R17', 2.3, 2.2, [TrEcuLibrary.subaruDenso]),
      CatalogBuilders.hibrit('2.0i e-BOXER AWD', 'FB20-XV-HYB', 2020, 2023, 1995, 150, 194, 48, 4485, 1800, 1615, 220, 1568, 55, 480, '0W-20', 4.8, 89, '225/55 R18', 2.4, 2.3, [TrEcuLibrary.subaruDenso, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('subaru-crosstrek', 'Subaru', 'Crosstrek', 'SUV / Crossover', [
      CatalogBuilders.hibrit('2.0i e-BOXER AWD', 'FB20-CTK', 2024, 2026, 1995, 136, 182, 48, 4495, 1800, 1600, 220, 1595, 55, 480, '0W-16', 4.8, 89, '225/55 R18', 2.4, 2.3, [TrEcuLibrary.subaruDenso, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('subaru-forester', 'Subaru', 'Forester', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0i Boxer AWD', 'FB20-FOR', 2005, 2019, 1995, 150, 198, 60, 4610, 1795, 1735, 220, 1545, 60, 520, '0W-20', 4.8, 89, '225/60 R17', 2.3, 2.2, [TrEcuLibrary.subaruDenso]),
      CatalogBuilders.benzin('2.0 XT Turbo AWD', 'FA20F-FOR', 2013, 2018, 1998, 240, 350, 60, 4610, 1795, 1735, 220, 1630, 65, 560, '5W-30', 5.1, 91, '225/55 R18', 2.3, 2.3, [TrEcuLibrary.subaruDenso], turbo: true),
      CatalogBuilders.hibrit('2.0i e-BOXER AWD', 'FB20-FOR-HYB', 2020, 2026, 1995, 150, 194, 48, 4640, 1815, 1730, 220, 1665, 60, 500, '0W-20', 4.8, 89, '225/55 R18', 2.4, 2.3, [TrEcuLibrary.subaruDenso, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('2.0 Boxer Dizel', 'EE20', 2009, 2018, 1998, 147, 350, 60, 4595, 1795, 1735, 220, 1615, 75, 680, '5W-30', 5.5, 90, '225/60 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C73, TrEcuLibrary.subaruDenso]),
    ]),
    CatalogBuilders.model('subaru-impreza', 'Subaru', 'Impreza', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5R AWD', 'EL15-IMP', 2007, 2011, 1498, 107, 142, 60, 4415, 1740, 1475, 155, 1345, 52, 460, '5W-30', 4.2, 88, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.subaruDenso]),
      CatalogBuilders.benzin('1.6i Boxer AWD', 'FB16-IMP', 2012, 2020, 1600, 114, 150, 50, 4460, 1775, 1480, 145, 1365, 55, 480, '0W-20', 4.8, 89, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.subaruDenso]),
      CatalogBuilders.benzin('2.0R AWD', 'EJ204-IMP', 2005, 2011, 1994, 150, 196, 60, 4415, 1740, 1475, 155, 1385, 58, 500, '5W-30', 4.5, 89, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.subaruDenso]),
      CatalogBuilders.benzin('2.5 WRX STI AWD', 'EJ257-IMP', 2006, 2019, 2457, 300, 407, 60, 4595, 1795, 1475, 135, 1510, 60, 540, '5W-40', 4.3, 92, '245/40 R18', 2.4, 2.3, [TrEcuLibrary.subaruDenso], turbo: true),
    ]),
    CatalogBuilders.model('subaru-levorg', 'Subaru', 'Levorg', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 DIT Turbo AWD', 'FB16F-LVG', 2015, 2020, 1600, 170, 250, 60, 4690, 1780, 1490, 135, 1551, 60, 540, '0W-20', 4.9, 91, '225/45 R18', 2.3, 2.2, [TrEcuLibrary.subaruDenso], turbo: true),
    ]),

    // ======================= DAIHATSU & ISUZU (TEKiL MODELLER) =======================
    CatalogBuilders.model('daihatsu-terios', 'Daihatsu', 'Terios', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.3 DVVT 4x4', 'K3-VE-TRS', 2003, 2008, 1298, 86, 120, 50, 4055, 1695, 1740, 200, 1145, 45, 390, '5W-30', 3.4, 88, '215/65 R16', 2.1, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.5 DVVT 4x4', '3SZ-VE', 2006, 2012, 1495, 105, 140, 50, 4055, 1695, 1740, 200, 1190, 48, 420, '5W-30', 3.6, 88, '215/65 R16', 2.1, 2.1, [TrEcuLibrary.densoGasoline]),
    ]),
    CatalogBuilders.model('daihatsu-sirion', 'Daihatsu', 'Sirion', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 VVT-i', '1KR-SRN', 2005, 2011, 998, 70, 94, 40, 3600, 1665, 1550, 150, 895, 42, 360, '5W-30', 3.1, 88, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
      CatalogBuilders.benzin('1.3 DVVT', 'K3-VE-SRN', 2005, 2011, 1298, 87, 120, 40, 3600, 1665, 1550, 150, 940, 45, 390, '5W-30', 3.4, 88, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
    ]),
    CatalogBuilders.model('daihatsu-cuore', 'Daihatsu', 'Cuore', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 VVT-i', '1KR-CUR', 2003, 2011, 998, 70, 94, 36, 3460, 1475, 1530, 145, 795, 40, 350, '5W-30', 3.1, 88, '155/65 R14', 2.2, 2.1, [TrEcuLibrary.densoGasoline]),
    ]),
    CatalogBuilders.model('isuzu-dmax', 'Isuzu', 'D-Max', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 TD', '4JK1-TC', 2007, 2017, 2499, 163, 400, 76, 5295, 1860, 1795, 225, 1940, 85, 750, '5W-30', 7.0, 89, '255/65 R17', 2.3, 2.6, [TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('3.0 TD', '4JJ1-TC', 2007, 2012, 2999, 163, 360, 76, 5030, 1800, 1735, 215, 1890, 90, 780, '10W-30', 7.0, 89, '245/70 R16', 2.3, 2.6, [TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('1.9 Ddi', 'RZ4E', 2017, 2026, 1898, 163, 360, 76, 5265, 1870, 1790, 235, 1985, 85, 760, '5W-30', 6.5, 89, '265/60 R18', 2.4, 2.6, [TrEcuLibrary.commercialDieselEdc17]),
    ]),
    CatalogBuilders.model('isuzu-nseries', 'Isuzu', 'N-Series', 'Hafif Ticari', [
      CatalogBuilders.dizel('3.0 D Turbo (NPR)', '4JJ1-NPR', 2008, 2026, 2999, 150, 375, 100, 5985, 2040, 2265, 210, 2850, 105, 850, '10W-40', 8.5, 90, '215/75 R17.5', 5.5, 5.5, [TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('5.2 D Turbo (NQR)', '4HK1-NQR', 2008, 2026, 5193, 190, 513, 140, 6635, 2115, 2320, 220, 3450, 110, 900, '15W-40', 13.0, 90, '215/75 R17.5', 6.0, 6.0, [TrEcuLibrary.commercialDieselEdc17]),
    ]),

    // ======================= CHEVROLET (LACETTi 1.6 DAHİL TAM LİSTE) =======================
    CatalogBuilders.model('chevrolet-lacetti', 'Chevrolet', 'Lacetti', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 16V', 'F14D3', 2004, 2011, 1399, 95, 131, 60, 4295, 1725, 1445, 150, 1185, 55, 480, '5W-30', 3.75, 92, '195/55 R15', 2.2, 2.2, [TrEcuLibrary.acDelcoE83, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V', 'F16D3', 2004, 2011, 1598, 109, 150, 60, 4500, 1725, 1445, 150, 1215, 55, 500, '5W-30', 3.75, 92, '195/55 R15', 2.2, 2.2, [TrEcuLibrary.acDelcoE83, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.8 16V', 'T18SED', 2004, 2010, 1796, 122, 165, 60, 4500, 1725, 1445, 150, 1265, 60, 540, '5W-30', 4.0, 92, '195/55 R15', 2.2, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.dizel('2.0 TCDi', 'Z20S-LCT', 2007, 2011, 1991, 121, 280, 60, 4500, 1725, 1445, 150, 1365, 72, 660, '5W-30', 6.2, 91, '195/55 R15', 2.3, 2.2, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('chevrolet-cruze', 'Chevrolet', 'Cruze', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V Ecotec', 'F16D4', 2009, 2015, 1598, 124, 154, 60, 4597, 1788, 1477, 140, 1345, 60, 540, '5W-30', 4.5, 98, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.4 Turbo', 'A14NET-CRZ', 2012, 2015, 1364, 140, 200, 60, 4597, 1788, 1477, 140, 1360, 60, 550, '5W-30', 4.0, 102, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.dizel('2.0 VCDi', 'Z20S1', 2009, 2015, 1998, 163, 360, 60, 4597, 1788, 1477, 140, 1475, 75, 680, '5W-30', 5.4, 92, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('chevrolet-aveo', 'Chevrolet', 'Aveo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 16V', 'B12D1-AVO', 2008, 2015, 1229, 86, 115, 46, 4039, 1735, 1517, 145, 1140, 50, 440, '5W-30', 4.0, 95, '195/65 R15', 2.3, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.4 16V', 'A14XER-CHV', 2006, 2015, 1398, 100, 130, 46, 4399, 1735, 1517, 145, 1165, 55, 480, '5W-30', 4.0, 98, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.dizel('1.3 D', 'A13DTE-CHV', 2011, 2015, 1248, 95, 210, 46, 4039, 1735, 1517, 145, 1235, 65, 600, '5W-30', 3.5, 91, '195/65 R15', 2.3, 2.2, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('chevrolet-kalos', 'Chevrolet', 'Kalos', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 SE', 'B12S1-KLS', 2004, 2008, 1150, 72, 104, 45, 3880, 1670, 1495, 150, 980, 45, 400, '5W-30', 3.2, 90, '175/70 R13', 2.1, 2.1, [TrEcuLibrary.acDelcoE83, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.4 8V', 'F14S3-KLS', 2004, 2007, 1399, 83, 123, 45, 3880, 1670, 1495, 150, 1015, 48, 430, '5W-30', 3.7, 90, '185/60 R14', 2.2, 2.1, [TrEcuLibrary.acDelcoE83, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.4 16V', 'F14D3-KLS', 2004, 2008, 1399, 94, 130, 45, 4235, 1670, 1495, 150, 1045, 50, 450, '5W-30', 3.75, 92, '185/60 R14', 2.2, 2.1, [TrEcuLibrary.acDelcoE83, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('chevrolet-spark', 'Chevrolet', 'Spark', 'Binek Otomobil', [
      CatalogBuilders.benzin('0.8 S', 'F8CV-SPK', 2006, 2010, 796, 52, 71, 35, 3495, 1495, 1500, 140, 795, 35, 330, '5W-30', 2.7, 90, '155/65 R13', 2.1, 2.1, [TrEcuLibrary.acDelcoE83, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.0 16V', 'B10D1-SPK', 2010, 2015, 995, 68, 93, 35, 3640, 1597, 1522, 135, 939, 45, 400, '5W-30', 3.7, 92, '155/70 R14', 2.2, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.2 16V', 'B12D1-SPK', 2010, 2015, 1206, 82, 111, 35, 3640, 1597, 1522, 135, 965, 45, 420, '5W-30', 3.7, 92, '165/65 R14', 2.2, 2.2, [TrEcuLibrary.acDelcoE83]),
    ]),
    CatalogBuilders.model('chevrolet-captiva', 'Chevrolet', 'Captiva', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.0 VCDi AWD', 'Z20S-CPT', 2007, 2011, 1991, 150, 320, 65, 4635, 1850, 1755, 200, 1875, 85, 780, '5W-30', 6.2, 92, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.gmEdc17C59]),
      CatalogBuilders.dizel('2.0 D 163 BG', 'Z20D1-CPT', 2011, 2015, 1998, 163, 360, 65, 4673, 1849, 1756, 200, 1915, 85, 780, '5W-30', 5.6, 92, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.gmEdc17C59]),
      CatalogBuilders.dizel('2.2 VCDi AWD', 'Z22D1-CPT', 2011, 2015, 2231, 184, 400, 65, 4673, 1849, 1756, 200, 1955, 85, 800, '5W-30', 5.6, 92, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('chevrolet-trax', 'Chevrolet', 'Trax', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 16V', 'F16D4-TRX', 2013, 2015, 1598, 115, 155, 53, 4248, 1776, 1674, 158, 1345, 60, 540, '5W-30', 4.5, 96, '205/70 R16', 2.3, 2.3, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.4 Turbo AWD', 'A14NET-TRX', 2013, 2015, 1364, 140, 200, 53, 4248, 1776, 1674, 158, 1410, 65, 580, '5W-30', 4.0, 102, '215/55 R18', 2.4, 2.3, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.dizel('1.7 CDTi', 'A17DTS-TRX', 2013, 2015, 1686, 130, 300, 53, 4248, 1776, 1674, 158, 1445, 70, 640, '5W-30', 5.4, 91, '215/55 R18', 2.4, 2.3, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('chevrolet-epica', 'Chevrolet', 'Epica', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 R6 24V', 'X20D1-EPC', 2007, 2011, 1993, 143, 195, 65, 4805, 1810, 1450, 145, 1485, 65, 580, '5W-30', 6.4, 92, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.dizel('2.0 VCDi', 'Z20S-EPC', 2007, 2011, 1991, 150, 320, 65, 4805, 1810, 1450, 145, 1565, 75, 680, '5W-30', 6.2, 92, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.gmEdc17C59]),
    ]),

    // ======================= JEEP & CHRYSLER =======================
    CatalogBuilders.model('jeep-renegade', 'Jeep', 'Renegade', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.4 MultiAir', '55263624-RNG', 2015, 2019, 1368, 140, 230, 48, 4236, 1805, 1667, 175, 1395, 62, 560, '0W-30', 3.5, 92, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.benzin('1.0 T3 Turbo', '55282151-RNG', 2019, 2023, 999, 120, 190, 48, 4236, 1805, 1667, 175, 1345, 60, 540, '0W-20', 3.3, 92, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.benzin('1.3 T4 Turbo', '55282328', 2019, 2024, 1332, 150, 270, 48, 4236, 1805, 1667, 175, 1420, 62, 560, '0W-30', 4.5, 92, '225/55 R18', 2.4, 2.3, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.6 Multijet II', '55260384-JP', 2015, 2023, 1598, 130, 320, 48, 4236, 1805, 1667, 175, 1465, 70, 640, '0W-20', 4.8, 90, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.hibrit('1.5 e-Hybrid', '46347812-RNG', 2022, 2025, 1469, 130, 240, 48, 4236, 1805, 1667, 175, 1475, 60, 540, '0W-20', 4.2, 90, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('jeep-compass', 'Jeep', 'Compass', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.4 MultiAir', '55263624-CMP', 2017, 2021, 1368, 140, 230, 60, 4404, 1874, 1629, 198, 1525, 65, 580, '0W-30', 3.5, 92, '225/60 R17', 2.4, 2.3, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.hibrit('1.5 e-Hybrid', '46347812-JEP', 2022, 2026, 1469, 130, 240, 55, 4404, 1874, 1629, 198, 1575, 65, 580, '0W-20', 4.2, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
      CatalogBuilders.hibrit('1.3 T4 PHEV 4xe', '55282328-4XE', 2021, 2026, 1332, 240, 270, 36.5, 4404, 1874, 1639, 201, 1935, 65, 580, '0W-20', 4.5, 90, '235/45 R19', 2.5, 2.5, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('1.6 Multijet II', '55260384-CMP', 2017, 2022, 1598, 130, 320, 60, 4394, 1819, 1629, 198, 1545, 70, 660, '0W-20', 4.8, 90, '225/60 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.dizel('2.0 Multijet II AWD', '55263088-CMP', 2017, 2021, 1956, 170, 380, 60, 4394, 1819, 1644, 215, 1685, 74, 680, '0W-30', 4.9, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('jeep-avenger', 'Jeep', 'Avenger', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 Turbo', 'EB2ADTD-AVG', 2024, 2026, 1199, 100, 205, 44, 4084, 1776, 1528, 200, 1180, 60, 540, '0W-20', 3.5, 92, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.hibrit('1.2 e-Hybrid', 'EB2-AVG-HYB', 2024, 2026, 1199, 100, 205, 44, 4084, 1776, 1528, 200, 1280, 60, 540, '0W-20', 3.5, 90, '215/55 R18', 2.3, 2.2, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Avenger EV (54 kWh)', 'JEP-AVG-EV', 2023, 2026, 156, 260, 4084, 1776, 1528, 200, 1520, 42, '215/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('jeep-cherokee', 'Jeep', 'Grand Cherokee', 'SUV / Crossover', [
      CatalogBuilders.dizel('3.0 CRD V6 AWD', 'EXF-GCH', 2011, 2021, 2987, 250, 570, 93, 4828, 1943, 1792, 218, 2403, 95, 850, '5W-30', 8.0, 92, '265/50 R20', 2.5, 2.5, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.hibrit('2.0 T4 PHEV 4xe', 'EC8-GCH-4XE', 2022, 2026, 1995, 380, 637, 72, 4914, 1968, 1799, 214, 2520, 75, 650, '5W-30', 4.7, 90, '265/50 R20', 2.5, 2.5, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('jeep-wrangler', 'Jeep', 'Wrangler', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.8 CRD AWD', 'ENS-WRN', 2007, 2018, 2777, 200, 460, 70, 4751, 1877, 1800, 250, 2095, 85, 760, '5W-30', 6.6, 90, '255/70 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.dizel('2.2 Multijet II AWD', '55284064-WRN', 2019, 2021, 2184, 200, 450, 81, 4882, 1894, 1838, 252, 2140, 80, 720, '0W-20', 4.9, 90, '255/70 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.hibrit('2.0 Turbo 4xe PHEV', 'EC8-WRN-4XE', 2021, 2026, 1995, 380, 637, 65, 4882, 1894, 1838, 253, 2320, 70, 600, '5W-30', 4.7, 90, '255/70 R18', 2.5, 2.5, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('chrysler-300c', 'Chrysler', '300C', 'Binek Otomobil', [
      CatalogBuilders.dizel('3.0 CRD V6', 'OM642-300C', 2005, 2015, 2987, 218, 510, 72, 5015, 1880, 1475, 140, 1915, 95, 850, '5W-30', 9.5, 91, '225/60 R18', 2.3, 2.3, [TrEcuLibrary.mercedesCrd3]),
    ]),

    // ======================= KGM (SSANGYONG) =======================
    CatalogBuilders.model('kgm-torres', 'KGM (SsangYong)', 'Torres', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 T-GDI', 'G15DTF', 2023, 2026, 1497, 163, 280, 50, 4700, 1890, 1720, 195, 1528, 65, 580, '0W-30', 4.5, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.elektrik('Torres EVX (73.4 kWh)', 'KGM-EVX', 2024, 2026, 207, 339, 4715, 1890, 1725, 175, 1915, 42, '225/60 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('kgm-tivoli', 'KGM (SsangYong)', 'Tivoli', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 MPI', 'G16DF-TVL', 2015, 2020, 1597, 128, 160, 47, 4225, 1810, 1613, 167, 1300, 55, 490, '5W-30', 4.2, 90, '215/45 R18', 2.3, 2.2, [TrEcuLibrary.keficoMe17911]),
      CatalogBuilders.benzin('1.5 T-GDI', 'G15DTF-TVL', 2020, 2025, 1497, 163, 280, 50, 4225, 1810, 1613, 167, 1345, 60, 540, '0W-30', 4.5, 90, '215/50 R18', 2.3, 2.2, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.6 e-XDi', 'D16DTF-TVL', 2015, 2023, 1597, 115, 300, 47, 4225, 1810, 1613, 167, 1395, 70, 640, '5W-30', 5.0, 90, '215/45 R18', 2.4, 2.3, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kgm-korando', 'KGM (SsangYong)', 'Korando', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 T-GDI', 'G15DTF-KRN', 2020, 2025, 1497, 163, 280, 50, 4450, 1870, 1620, 182, 1485, 65, 580, '0W-30', 4.5, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.keficoMe17911], turbo: true),
      CatalogBuilders.dizel('1.6 e-XDi', 'D16DTF-KRN', 2019, 2024, 1597, 136, 324, 50, 4450, 1870, 1620, 182, 1550, 72, 660, '5W-30', 5.0, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.0 e-XDi AWD', 'D20DTF-KRN', 2011, 2016, 1998, 175, 360, 57, 4410, 1830, 1710, 180, 1672, 75, 680, '5W-30', 6.0, 90, '225/55 R18', 2.3, 2.3, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.2 e-XDi AWD', 'D22DTF-KRN', 2015, 2019, 2157, 178, 400, 57, 4410, 1830, 1710, 180, 1705, 80, 720, '5W-30', 6.2, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kgm-kyron', 'KGM (SsangYong)', 'Kyron', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.0 Xdi AWD', 'D20DT-KYR', 2007, 2014, 1998, 141, 310, 75, 4660, 1880, 1755, 205, 1945, 90, 800, '5W-30', 7.5, 90, '255/60 R18', 2.3, 2.3, [TrEcuLibrary.hkEdc17C08, TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('kgm-rexton', 'KGM (SsangYong)', 'Rexton', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.7 Xdi AWD', 'D27DT-RXT', 2007, 2013, 2696, 165, 340, 78, 4720, 1870, 1830, 206, 2050, 90, 800, '5W-30', 7.5, 90, '255/60 R18', 2.4, 2.4, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('2.0 e-XDi AWD', 'D20DTR-RXT', 2013, 2017, 1998, 155, 360, 78, 4755, 1900, 1840, 210, 2010, 90, 800, '5W-30', 6.5, 90, '255/60 R18', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.2 e-XDi AWD', 'D22DTF', 2018, 2026, 2157, 202, 441, 70, 4850, 1960, 1825, 224, 2130, 90, 820, '5W-30', 6.2, 90, '255/50 R20', 2.4, 2.4, [TrEcuLibrary.hkEdc17C08]),
    ]),
    CatalogBuilders.model('kgm-musso-grand', 'KGM (SsangYong)', 'Musso Grand', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 e-XDi 4x2', 'D22DTR-4X2', 2019, 2026, 2157, 202, 400, 75, 5405, 1950, 1885, 220, 2070, 90, 800, '5W-30', 6.2, 90, '255/60 R18', 2.4, 2.6, [TrEcuLibrary.hkEdc17C08]),
      CatalogBuilders.dizel('2.2 e-XDi 4x4', 'D22DTR-4X4', 2019, 2026, 2157, 202, 441, 75, 5405, 1950, 1885, 220, 2180, 90, 820, '5W-30', 6.2, 90, '255/50 R20', 2.4, 2.6, [TrEcuLibrary.hkEdc17C08]),
    ]),

    // ======================= CHERY & JAECOO & ÇİN MARKALARI =======================
    CatalogBuilders.model('chery-omoda5', 'Chery', 'Omoda 5', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 TGDI', 'SQRF4J16-OM5', 2023, 2026, 1598, 183, 275, 51, 4400, 1830, 1588, 180, 1455, 65, 580, '5W-30', 4.7, 92, '215/55 R18', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('chery-tiggo7', 'Chery', 'Tiggo 7 Pro', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 TGDI', 'SQRF4J16', 2023, 2026, 1598, 183, 275, 51, 4500, 1842, 1705, 190, 1480, 65, 580, '5W-30', 4.7, 92, '225/60 R18', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('chery-tiggo7-max', 'Chery', 'Tiggo 7 Pro Max', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 TGDI', 'SQRF4J16-T7M', 2024, 2026, 1598, 183, 275, 51, 4513, 1862, 1696, 190, 1525, 65, 580, '5W-30', 4.7, 92, '225/55 R19', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('chery-tiggo8', 'Chery', 'Tiggo 8 Pro', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 TGDI', 'SQRF4J16-T8', 2023, 2026, 1598, 183, 275, 51, 4722, 1860, 1705, 190, 1590, 68, 600, '5W-30', 4.7, 92, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('chery-tiggo8-max', 'Chery', 'Tiggo 8 Pro Max', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 TGDI', 'SQRF4J16-T8M', 2024, 2026, 1598, 183, 275, 51, 4720, 1860, 1705, 190, 1620, 68, 600, '5W-30', 4.7, 92, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
      CatalogBuilders.benzin('2.0 TGDI AWD', 'SQRF4J20-T8M', 2024, 2026, 1998, 254, 390, 57, 4720, 1860, 1705, 190, 1735, 70, 620, '0W-20', 5.0, 92, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('chery-alia', 'Chery', 'Alia', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 Acteco', 'SQR481F-ALA', 2008, 2012, 1597, 119, 147, 52, 4552, 1750, 1483, 145, 1280, 55, 480, '10W-40', 4.2, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.cheryChinaEcu]),
    ]),
    CatalogBuilders.model('chery-kimo', 'Chery', 'Kimo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 Acteco', 'SQR473F-KMO', 2008, 2012, 1297, 83, 114, 43, 3700, 1578, 1527, 145, 1040, 45, 400, '10W-40', 3.5, 90, '175/60 R14', 2.1, 2.1, [TrEcuLibrary.cheryChinaEcu]),
    ]),
    CatalogBuilders.model('chery-tiggo3', 'Chery', 'Tiggo 3', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 Acteco', 'SQR481F-TG3', 2008, 2013, 1597, 119, 147, 57, 4285, 1765, 1705, 190, 1375, 55, 480, '10W-40', 4.2, 90, '235/60 R16', 2.2, 2.2, [TrEcuLibrary.cheryChinaEcu]),
    ]),
    CatalogBuilders.model('mg-hs', 'MG', 'HS', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 T-GDI', '15E4E', 2021, 2026, 1490, 162, 250, 55, 4610, 1876, 1685, 168, 1545, 60, 540, '0W-20', 4.0, 91, '235/50 R18', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
      CatalogBuilders.hibrit('1.5 PHEV', '15E4E-PHEV', 2022, 2026, 1490, 258, 480, 37, 4610, 1876, 1685, 165, 1737, 50, 440, '0W-20', 4.0, 89, '235/50 R18', 2.5, 2.5, [TrEcuLibrary.cheryChinaEcu, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('mg-zs', 'MG', 'ZS', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 VTi-Tech', '15S4C', 2020, 2025, 1498, 106, 141, 45, 4323, 1809, 1653, 165, 1231, 52, 460, '5W-30', 4.0, 90, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.cheryChinaEcu]),
      CatalogBuilders.benzin('1.0 T-GDI', '10E4E-ZS', 2021, 2025, 999, 111, 160, 45, 4323, 1809, 1653, 165, 1265, 55, 500, '0W-20', 3.8, 91, '215/55 R17', 2.3, 2.3, [TrEcuLibrary.cheryChinaEcu], turbo: true),
      CatalogBuilders.hibrit('1.5 Hybrid+', '15S4C-HYB', 2024, 2026, 1498, 197, 465, 41, 4430, 1818, 1635, 165, 1410, 45, 380, '0W-20', 4.0, 88, '215/50 R18', 2.4, 2.3, [TrEcuLibrary.cheryChinaEcu, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('mg-zs-ev', 'MG', 'ZS EV', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Luxury Elektrik (72.6 kWh)', 'MG-ZSEV', 2021, 2026, 156, 280, 4323, 1809, 1649, 161, 1620, 42, '215/55 R17', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('mg-4', 'MG', 'MG4 Electric', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Comfort (51 kWh)', 'EV-MG4-51', 2023, 2026, 170, 250, 4287, 1836, 1504, 150, 1655, 42, '215/50 R17', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Luxury (64 kWh)', 'EV-MG4', 2023, 2026, 204, 250, 4287, 1836, 1504, 150, 1685, 42, '235/45 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('XPOWER AWD (64 kWh)', 'EV-MG4-XP', 2023, 2026, 435, 600, 4287, 1836, 1516, 150, 1800, 42, '235/45 R18', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('byd-sealu', 'BYD', 'Seal U', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Seal U EV (87 kWh)', 'BYD-SLU-EV', 2024, 2026, 218, 330, 4785, 1890, 1668, 170, 2147, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('byd-sealu-dmi', 'BYD', 'Seal U DM-i', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.5 DM-i Şarjlı Hibrit', 'BYD-DMI', 2024, 2026, 1498, 218, 300, 60, 4775, 1890, 1670, 170, 1940, 50, 420, '0W-20', 3.7, 88, '235/50 R19', 2.5, 2.5, [TrEcuLibrary.cheryChinaEcu, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('byd-atto3', 'BYD', 'Atto 3', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Blade Batarya EV (60.4 kWh)', 'BYD-ATTO3', 2023, 2026, 204, 310, 4455, 1875, 1615, 175, 1750, 42, '235/50 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('byd-dolphin', 'BYD', 'Dolphin', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Blade Batarya EV (60.4 kWh)', 'BYD-DLPH', 2024, 2026, 204, 310, 4290, 1770, 1570, 150, 1658, 42, '205/50 R17', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('byd-seal', 'BYD', 'Seal', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Design RWD (61.4 kWh)', 'BYD-SEAL-RWD', 2024, 2026, 231, 330, 4800, 1875, 1460, 145, 1920, 42, '225/50 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Excellence AWD (82.5 kWh)', 'BYD-SEAL-AWD', 2024, 2026, 530, 670, 4800, 1875, 1460, 145, 2185, 42, '235/45 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('byd-han', 'BYD', 'Han', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Flagship AWD (85.4 kWh)', 'BYD-HAN', 2024, 2026, 517, 700, 4995, 1910, 1495, 145, 2250, 42, '245/45 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('byd-tang', 'BYD', 'Tang', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Flagship AWD (108.8 kWh)', 'BYD-TANG', 2024, 2026, 517, 700, 4970, 1955, 1745, 180, 2630, 42, '265/45 R21', 2.7, 2.7, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('tesla-modely', 'Tesla', 'Model Y', 'SUV / Crossover', [
      CatalogBuilders.elektrik('RWD Standart Menzil (60 kWh)', 'TSL-MY-RWD', 2022, 2026, 299, 420, 4751, 1921, 1624, 167, 1909, 44, '255/45 R19', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Long Range Dual Motor', 'TSL-MY', 2022, 2026, 514, 493, 4751, 1921, 1624, 167, 1979, 44, '255/45 R19', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Performance AWD', 'TSL-MY-PRF', 2022, 2026, 534, 660, 4751, 1921, 1605, 157, 1995, 44, '255/35 R21', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('tesla-model3', 'Tesla', 'Model 3', 'Binek Otomobil', [
      CatalogBuilders.elektrik('RWD Standart Menzil (60 kWh)', 'TSL-M3-RWD', 2020, 2026, 283, 420, 4720, 1848, 1441, 138, 1765, 44, '235/45 R18', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Long Range Dual Motor', 'TSL-M3-LR', 2020, 2026, 498, 493, 4720, 1848, 1441, 138, 1828, 44, '235/40 R19', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Performance AWD', 'TSL-M3-PRF', 2021, 2026, 510, 660, 4724, 1848, 1430, 128, 1851, 44, '235/35 R20', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('tesla-models', 'Tesla', 'Model S', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Long Range Dual Motor', 'TSL-MS-LR', 2016, 2025, 670, 750, 5021, 1987, 1431, 135, 2069, 44, '255/45 R19', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Plaid Tri Motor', 'TSL-MS-PLD', 2022, 2025, 1020, 1420, 5021, 1987, 1431, 135, 2162, 44, '285/30 R21', 3.0, 3.0, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('tesla-modelx', 'Tesla', 'Model X', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Long Range Dual Motor', 'TSL-MX-LR', 2017, 2025, 670, 750, 5057, 1999, 1680, 175, 2352, 44, '265/45 R20', 2.9, 2.9, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Plaid Tri Motor', 'TSL-MX-PLD', 2022, 2025, 1020, 1420, 5057, 1999, 1680, 175, 2464, 44, '275/35 R22', 3.0, 3.0, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('jaecoo-j7', 'Jaecoo', 'J7', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 TGDI', 'JAE-16T', 2024, 2026, 1598, 145, 275, 51, 4500, 1865, 1680, 200, 1599, 65, 580, '5W-30', 4.7, 92, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('swm-g01', 'SWM', 'G01', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 Turbo', 'SWM-15T', 2023, 2026, 1498, 150, 212, 52, 4610, 1855, 1725, 170, 1545, 60, 540, '5W-30', 4.3, 91, '225/60 R18', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('swm-g01f', 'SWM', 'G01F', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 Turbo', 'SWM-15T-G01F', 2023, 2026, 1498, 150, 212, 52, 4670, 1855, 1740, 170, 1560, 60, 540, '5W-30', 4.3, 91, '225/60 R18', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('swm-g03f', 'SWM', 'G03F', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 MPI', 'SWM-15M-G03F', 2023, 2026, 1498, 110, 152, 50, 4605, 1815, 1825, 195, 1445, 55, 490, '5W-30', 4.2, 90, '215/60 R17', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu]),
    ]),
    CatalogBuilders.model('dfsk-fengon-5', 'DFSK', 'Fengon 5', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 Turbo', 'DFSK-15T-F5', 2023, 2026, 1498, 137, 220, 58, 4685, 1865, 1645, 180, 1570, 60, 540, '5W-30', 4.4, 91, '235/50 R18', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),
    CatalogBuilders.model('dfsk-glory-580', 'DFSK', 'Glory 580', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 Turbo', 'DFSK-15T-G580', 2022, 2026, 1498, 150, 220, 58, 4680, 1845, 1715, 180, 1510, 60, 540, '5W-30', 4.4, 91, '225/60 R17', 2.4, 2.4, [TrEcuLibrary.cheryChinaEcu], turbo: true),
    ]),

    // ======================= LADA, TATA, GEELY, ROVER, SAAB, DODGE, INFINITI, PROTON =======================
    CatalogBuilders.model('lada-vega', 'Lada', 'Vega', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 8V', 'VAZ-2111', 1999, 2008, 1499, 77, 116, 43, 4265, 1680, 1435, 160, 995, 55, 480, '10W-40', 3.5, 90, '175/70 R13', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.5 16V', 'VAZ-2112', 2000, 2008, 1499, 91, 131, 43, 4265, 1680, 1435, 160, 1020, 55, 480, '10W-40', 3.5, 90, '175/65 R14', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V', 'VAZ-21124', 2004, 2009, 1596, 89, 131, 43, 4265, 1680, 1435, 160, 1030, 55, 480, '10W-40', 3.5, 90, '185/60 R14', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('lada-samara', 'Lada', 'Samara', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5i', 'VAZ-2111-SMR', 1993, 2005, 1499, 78, 115, 43, 4205, 1650, 1402, 165, 945, 55, 460, '10W-40', 3.5, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('lada-niva', 'Lada', 'Niva', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.7i 4x4', 'VAZ-21214', 1995, 2022, 1690, 83, 129, 42, 3740, 1680, 1640, 220, 1285, 60, 520, '10W-40', 3.75, 90, '185/75 R16', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('tata-indica', 'Tata', 'Indica', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Safire', 'TATA-14S-IND', 2008, 2014, 1368, 85, 115, 37, 3690, 1665, 1500, 165, 995, 50, 440, '5W-40', 3.1, 90, '165/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.3 Quadrajet', 'TATA-13Q-IND', 2009, 2014, 1248, 75, 190, 37, 3790, 1695, 1550, 165, 1085, 62, 540, '5W-30', 3.2, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.4 TDI', 'TATA-14TD-IND', 2005, 2014, 1405, 70, 135, 37, 3690, 1665, 1500, 165, 1070, 62, 540, '15W-40', 4.5, 90, '165/65 R14', 2.2, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('tata-indigo', 'Tata', 'Indigo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Safire', 'TATA-14S-IG', 2008, 2014, 1368, 85, 115, 42, 4150, 1620, 1540, 165, 1040, 50, 440, '5W-40', 3.1, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.3 Quadrajet', 'TATA-13Q-IG', 2009, 2014, 1248, 75, 190, 42, 4150, 1620, 1540, 165, 1110, 62, 540, '5W-30', 3.2, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.4 TDI', 'TATA-14TD-IG', 2005, 2014, 1405, 70, 135, 42, 4150, 1620, 1540, 165, 1095, 62, 540, '15W-40', 4.5, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('tata-vista', 'Tata', 'Vista', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Safire', 'TATA-14S', 2009, 2015, 1368, 90, 116, 44, 3795, 1695, 1550, 165, 1045, 50, 440, '5W-40', 3.1, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.3 Quadrajet', 'TATA-13Q', 2009, 2015, 1248, 75, 190, 44, 3795, 1695, 1550, 165, 1125, 62, 540, '5W-30', 3.2, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.4 TDI', 'TATA-14TD', 2009, 2014, 1405, 71, 135, 44, 3795, 1695, 1550, 165, 1110, 62, 540, '15W-40', 4.5, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('tata-xenon', 'Tata', 'Xenon', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 Dicor 4x2', 'TATA-22D-4X2', 2008, 2016, 2179, 140, 320, 65, 5125, 1860, 1765, 210, 1960, 85, 740, '15W-40', 6.5, 90, '235/70 R16', 2.4, 2.6, [TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('2.2 Dicor 4x4', 'TATA-22D', 2008, 2016, 2179, 150, 320, 65, 5125, 1860, 1765, 210, 2060, 85, 740, '15W-40', 6.5, 90, '235/70 R16', 2.4, 2.6, [TrEcuLibrary.commercialDieselEdc17]),
    ]),
    CatalogBuilders.model('geely-emgrand', 'Geely', 'Emgrand', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 CVVT', 'JL4G15', 2010, 2015, 1498, 106, 140, 50, 4635, 1789, 1470, 160, 1280, 55, 480, '5W-30', 4.0, 90, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.cheryChinaEcu]),
    ]),
    CatalogBuilders.model('geely-familia', 'Geely', 'Familia', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 CVVT', 'MR479QA', 2009, 2014, 1498, 94, 128, 45, 4342, 1692, 1435, 155, 1115, 50, 440, '5W-30', 3.5, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.cheryChinaEcu]),
    ]),
    CatalogBuilders.model('rover-25', 'Rover', '25', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 16V', '14K4F-R25', 2000, 2005, 1396, 103, 123, 50, 3990, 1690, 1420, 140, 1020, 52, 460, '10W-40', 4.5, 90, '185/55 R15', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V', '16K4F-R25', 2000, 2005, 1588, 109, 138, 50, 3990, 1690, 1420, 140, 1045, 52, 460, '10W-40', 4.5, 90, '185/55 R15', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('2.0 IDT', '20T2N-R25', 2000, 2005, 1994, 101, 240, 50, 3990, 1690, 1420, 140, 1145, 68, 600, '10W-40', 5.0, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('rover-45', 'Rover', '45', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', '16K4F-R45', 2000, 2005, 1588, 109, 138, 55, 4517, 1695, 1390, 140, 1175, 55, 480, '10W-40', 4.5, 90, '195/55 R15', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.8 16V', '18K4F-R45', 2000, 2005, 1796, 117, 160, 55, 4517, 1695, 1390, 140, 1210, 55, 480, '10W-40', 4.5, 90, '205/50 R16', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('2.0 IDT', '20T2N-R45', 2000, 2005, 1994, 101, 240, 55, 4517, 1695, 1390, 140, 1295, 68, 600, '10W-40', 5.0, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('rover-75', 'Rover', '75', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.8 Turbo', '18K4G-R75', 2002, 2005, 1796, 150, 215, 65, 4745, 1778, 1427, 140, 1445, 65, 560, '5W-40', 4.5, 92, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.legacyIso9141], turbo: true),
      CatalogBuilders.benzin('2.0 V6', '20K4F-R75', 1999, 2005, 1997, 150, 185, 65, 4745, 1778, 1427, 140, 1465, 65, 560, '10W-40', 5.2, 92, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('2.0 CDT', 'M47R-R75', 1999, 2005, 1951, 131, 300, 65, 4745, 1778, 1427, 140, 1525, 75, 680, '5W-40', 6.8, 90, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.bmwEdc17, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('rover-216', 'Rover', '216', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', '16K4F-R216', 1996, 2000, 1588, 111, 145, 50, 3973, 1688, 1417, 140, 1025, 52, 460, '10W-40', 4.5, 90, '185/55 R15', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('rover-416', 'Rover', '416', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', '16K4F-R416', 1996, 2000, 1588, 111, 145, 55, 4490, 1695, 1390, 140, 1165, 55, 480, '10W-40', 4.5, 90, '195/55 R15', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('saab-93', 'Saab', '9-3', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.8t Turbo', 'B207E', 2003, 2011, 1998, 150, 240, 61, 4647, 1762, 1473, 135, 1495, 65, 580, '0W-40', 6.0, 92, '215/55 R16', 2.4, 2.3, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.benzin('2.0 Turbo', 'B207R', 2003, 2011, 1998, 210, 300, 61, 4647, 1762, 1473, 135, 1525, 65, 580, '0W-40', 6.0, 92, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.dizel('1.9 TiD', 'Z19DTH-SB', 2005, 2011, 1910, 150, 320, 58, 4647, 1762, 1473, 135, 1545, 74, 680, '5W-30', 4.5, 90, '215/55 R16', 2.4, 2.3, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('saab-95', 'Saab', '9-5', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0t Turbo', 'B205E-95', 2002, 2010, 1985, 150, 240, 75, 4836, 1792, 1449, 140, 1595, 70, 620, '0W-40', 4.0, 92, '215/55 R16', 2.4, 2.3, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.dizel('1.9 TiD', 'Z19DTH-95', 2006, 2010, 1910, 150, 320, 70, 4836, 1792, 1449, 140, 1645, 74, 680, '5W-30', 4.5, 90, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.gmEdc17C59]),
      CatalogBuilders.dizel('2.2 TiD', 'D223L-95', 2002, 2006, 2171, 120, 280, 70, 4827, 1792, 1449, 140, 1630, 74, 680, '5W-30', 5.5, 90, '215/55 R16', 2.4, 2.3, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('dodge-caliber', 'Dodge', 'Caliber', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.8 16V', 'EBA-CLB', 2006, 2010, 1798, 150, 168, 51, 4415, 1800, 1535, 175, 1345, 60, 520, '5W-30', 4.3, 90, '205/65 R16', 2.3, 2.3, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('2.0 16V', 'ECN-20', 2006, 2012, 1998, 156, 190, 51, 4415, 1800, 1535, 175, 1365, 60, 520, '5W-30', 4.3, 90, '215/60 R17', 2.3, 2.3, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.dizel('2.0 CRD', 'ECD-20', 2006, 2011, 1968, 140, 310, 51, 4415, 1800, 1535, 175, 1445, 72, 640, '5W-30', 4.0, 90, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('dodge-nitro', 'Dodge', 'Nitro', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.8 CRD 4x4', 'ENS-28', 2007, 2012, 2777, 177, 460, 73, 4584, 1856, 1773, 205, 2035, 85, 760, '5W-30', 6.6, 90, '245/50 R20', 2.4, 2.4, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.benzin('3.7 V6', 'EKG-37', 2007, 2011, 3701, 205, 314, 70, 4584, 1856, 1773, 205, 1890, 70, 620, '5W-30', 4.7, 92, '235/65 R17', 2.3, 2.3, [TrEcuLibrary.boschMe7910]),
    ]),
    CatalogBuilders.model('dodge-journey', 'Dodge', 'Journey', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.0 CRD', 'ECE-20', 2008, 2015, 1968, 140, 310, 77, 4888, 1834, 1692, 182, 1840, 75, 680, '5W-30', 4.3, 90, '225/65 R17', 2.4, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('infiniti-q30', 'Infiniti', 'Q30', 'Binek Otomobil', [
      CatalogBuilders.dizel('1.5d', 'K9K-INF', 2015, 2019, 1461, 109, 260, 50, 4425, 1805, 1495, 140, 1419, 70, 640, '5W-30', 4.5, 90, '235/50 R18', 2.4, 2.3, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.benzin('1.6t Turbo', 'M270-INF', 2015, 2019, 1595, 156, 250, 50, 4425, 1805, 1495, 140, 1395, 62, 560, '5W-30', 5.8, 92, '235/50 R18', 2.4, 2.3, [TrEcuLibrary.mercedesMed40], turbo: true),
    ]),
    CatalogBuilders.model('infiniti-q50', 'Infiniti', 'Q50', 'Binek Otomobil', [
      CatalogBuilders.dizel('2.2d', 'OM651-INF', 2013, 2020, 2143, 170, 400, 74, 4790, 1820, 1445, 136, 1675, 80, 720, '5W-30', 6.5, 91, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.benzin('2.0t Turbo', 'M274-INF', 2014, 2020, 1991, 211, 350, 80, 4790, 1820, 1445, 136, 1660, 70, 620, '5W-40', 6.2, 92, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.mercedesMed40], turbo: true),
    ]),
    CatalogBuilders.model('infiniti-qx70', 'Infiniti', 'QX70', 'SUV / Crossover', [
      CatalogBuilders.dizel('3.0d V6 AWD', 'V9X-INF', 2013, 2018, 2993, 238, 550, 90, 4865, 1925, 1680, 184, 2175, 95, 850, '5W-30', 7.1, 90, '265/45 R21', 2.4, 2.4, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.benzin('3.7 V6 AWD', 'VQ37VHR', 2013, 2018, 3696, 320, 360, 90, 4865, 1925, 1680, 184, 2010, 75, 650, '5W-30', 4.9, 90, '265/45 R21', 2.4, 2.4, [TrEcuLibrary.densoGasoline]),
    ]),
    CatalogBuilders.model('proton-gen-2', 'Proton', 'Gen-2', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 CamPro', 'S4PH-16', 2004, 2012, 1597, 110, 148, 50, 4310, 1725, 1435, 145, 1190, 50, 440, '10W-40', 3.5, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('proton-persona', 'Proton', 'Persona', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 CamPro', 'S4PH-PRS', 2008, 2012, 1597, 110, 148, 50, 4477, 1725, 1438, 145, 1210, 50, 440, '10W-40', 3.5, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('proton-wira', 'Proton', 'Wira', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 4G92', '4G92-WRA', 1998, 2006, 1597, 95, 137, 50, 4360, 1690, 1385, 150, 1085, 50, 440, '10W-40', 3.8, 90, '185/60 R14', 2.1, 2.1, [TrEcuLibrary.mitsubishiEcu, TrEcuLibrary.legacyIso9141]),
    ]),
  ];
}
