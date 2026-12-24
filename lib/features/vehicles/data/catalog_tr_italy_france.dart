import '../models/vehicle_catalog_models.dart';
import 'catalog_builders.dart';
import 'tr_ecu_library.dart';

/// Türkiye (Tofaş), İtalya (Fiat, Alfa Romeo, Lancia, Maserati, Iveco) ve
/// Fransa (Renault, Dacia, Peugeot, Citroën, DS Automobiles) markalarının
/// her model ve motor seçeneği ayrı listelenmiş Türkiye kataloğu.
class CatalogTrItalyFrance {
  static final List<CatalogModelEntry> entries = [
    // ======================= TOFAŞ =======================
    CatalogBuilders.model('tofas-sahin', 'Tofaş', 'Şahin', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4', '1400-OHC', 1994, 2002, 1372, 72, 108, 50, 4316, 1650, 1437, 160, 960, 55, 450, '20W-50', 4.0, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6', '1600-OHC', 1994, 2001, 1581, 80, 127, 50, 4316, 1650, 1437, 160, 975, 55, 450, '20W-50', 4.2, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6 S', '1600-S', 1995, 2002, 1581, 82, 128, 50, 4316, 1650, 1437, 160, 980, 55, 450, '20W-50', 4.2, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6 i.e. (Enjeksiyonlu)', '1600-IE', 1998, 2003, 1581, 83, 128, 50, 4316, 1650, 1437, 160, 990, 55, 450, '15W-40', 4.2, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('tofas-dogan', 'Tofaş', 'Doğan', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 L', '1600-DL', 1990, 1995, 1581, 80, 126, 50, 4316, 1650, 1437, 160, 985, 55, 450, '20W-50', 4.2, 90, '185/65 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6 SL', '1600-DSL', 1992, 1996, 1581, 82, 127, 50, 4316, 1650, 1437, 160, 990, 55, 450, '20W-50', 4.2, 90, '185/65 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6 SLX', '1600-SLX', 1993, 2000, 1581, 83, 128, 50, 4316, 1650, 1437, 160, 995, 55, 450, '20W-50', 4.2, 90, '185/65 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6 i.e. (Enjeksiyonlu)', '1600-SLX-IE', 1998, 2002, 1581, 85, 130, 50, 4316, 1650, 1437, 160, 1010, 55, 450, '15W-40', 4.2, 90, '185/65 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('tofas-kartal', 'Tofaş', 'Kartal', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 SLX', '1600-KRT', 1994, 2001, 1581, 83, 128, 50, 4316, 1650, 1465, 165, 1055, 55, 450, '20W-50', 4.2, 90, '175/70 R13', 2.1, 2.2, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6 Cargo', '1600-KRT-CRG', 1997, 2002, 1581, 83, 128, 50, 4316, 1650, 1465, 165, 1060, 55, 450, '15W-40', 4.2, 90, '175/70 R13', 2.1, 2.3, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6 i.e. SLX (Enjeksiyonlu)', '1600-KRT-IE', 1998, 2003, 1581, 85, 130, 50, 4316, 1650, 1465, 165, 1070, 55, 450, '15W-40', 4.2, 90, '175/70 R13', 2.1, 2.2, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('tofas-serce', 'Tofaş', 'Serçe', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3', '131-SERCE', 1988, 1995, 1297, 65, 98, 45, 4170, 1620, 1380, 155, 895, 50, 420, '20W-50', 3.8, 90, '165/70 R13', 1.9, 1.9, [TrEcuLibrary.tofasMarelli]),
    ]),
    CatalogBuilders.model('tofas-murat131', 'Tofaş', 'Murat 131', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3', '131-MRT-13', 1977, 1986, 1297, 65, 102, 45, 4240, 1630, 1385, 155, 910, 50, 420, '20W-50', 3.8, 90, '165/70 R13', 1.9, 1.9, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.6', '131-MRT', 1981, 1988, 1585, 75, 118, 45, 4265, 1650, 1390, 155, 945, 50, 430, '20W-50', 4.0, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
    ]),

    // ======================= FIAT =======================
    CatalogBuilders.model('fiat-egea', 'Fiat', 'Egea', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Fire', '843A1000', 2015, 2026, 1368, 95, 127, 45, 4532, 1792, 1497, 150, 1225, 55, 480, '5W-40', 2.9, 90, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.boschMe7910]),
      CatalogBuilders.benzin('1.6 E-Torq', '55263842', 2015, 2021, 1598, 110, 152, 45, 4532, 1792, 1497, 150, 1280, 60, 520, '5W-30', 4.4, 90, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.benzin('1.0 Firefly Turbo', '46341162', 2021, 2026, 999, 100, 190, 45, 4532, 1792, 1497, 150, 1255, 60, 540, '0W-20', 3.2, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.3 Multijet II', '55283775', 2015, 2024, 1248, 95, 200, 45, 4532, 1792, 1497, 150, 1280, 65, 600, '0W-30', 3.2, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.marelliMjd6F3, TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.dizel('1.6 Multijet II', '55280444', 2015, 2026, 1598, 130, 320, 45, 4532, 1792, 1497, 150, 1345, 70, 640, '0W-20', 4.8, 90, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.hibrit('1.5 T4 Hibrit', '46347812', 2022, 2026, 1469, 130, 240, 45, 4532, 1792, 1497, 150, 1390, 60, 540, '0W-20', 4.2, 90, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('fiat-egea-cross', 'Fiat', 'Egea Cross', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.4 Fire', '843A1000-CRS', 2021, 2026, 1368, 95, 127, 45, 4386, 1802, 1556, 187, 1265, 55, 480, '5W-40', 2.9, 90, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.boschMe7910]),
      CatalogBuilders.benzin('1.0 Firefly Turbo', '46341162-CRS', 2021, 2025, 999, 100, 190, 45, 4386, 1802, 1556, 187, 1295, 60, 540, '0W-20', 3.2, 92, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.6 Multijet II', '55280444-CRS', 2021, 2026, 1598, 130, 320, 45, 4386, 1802, 1556, 187, 1395, 70, 640, '0W-20', 4.8, 90, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.hibrit('1.5 T4 Hibrit', '46347812-CRS', 2022, 2026, 1469, 130, 240, 45, 4386, 1802, 1556, 187, 1415, 60, 540, '0W-20', 4.2, 90, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('fiat-linea', 'Fiat', 'Linea', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Fire', '350A1000', 2007, 2018, 1368, 77, 115, 45, 4560, 1730, 1494, 150, 1160, 52, 470, '5W-40', 2.9, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.boschMe7910]),
      CatalogBuilders.benzin('1.4 T-Jet', '198A4000', 2007, 2015, 1368, 120, 206, 45, 4560, 1730, 1494, 150, 1210, 60, 520, '5W-40', 3.4, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.3 Multijet', '199A3000', 2007, 2018, 1248, 95, 200, 45, 4560, 1730, 1494, 150, 1240, 65, 600, '5W-30', 3.2, 90, '195/60 R15', 2.3, 2.2, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.6 Multijet', '198A3000', 2009, 2016, 1598, 105, 290, 45, 4560, 1730, 1494, 150, 1310, 68, 620, '5W-30', 4.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('fiat-albea', 'Fiat', 'Albea', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 16V', '188A5000', 2002, 2008, 1242, 80, 114, 47, 4186, 1703, 1490, 155, 1030, 50, 450, '10W-40', 2.8, 90, '175/70 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.4 Fire', '350A1000', 2005, 2012, 1368, 77, 115, 47, 4186, 1703, 1490, 155, 1045, 50, 450, '5W-40', 2.9, 90, '185/65 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.benzin('1.6 16V', '182B6000', 2002, 2007, 1596, 103, 145, 47, 4186, 1703, 1490, 155, 1085, 55, 480, '10W-40', 4.0, 90, '185/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.3 Multijet', '188A9000', 2004, 2012, 1248, 70, 180, 47, 4186, 1703, 1490, 155, 1120, 62, 540, '5W-30', 3.0, 90, '185/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('fiat-palio', 'Fiat', 'Palio', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 8V', '188A4000', 1998, 2011, 1242, 60, 102, 47, 3765, 1620, 1440, 150, 940, 48, 420, '10W-40', 2.8, 90, '175/65 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.4 Fire', '350A1000', 2006, 2011, 1368, 77, 115, 47, 3827, 1634, 1445, 150, 980, 50, 440, '5W-40', 2.9, 90, '175/65 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.benzin('1.6 16V HL', '178B3000', 1998, 2005, 1581, 100, 140, 47, 3765, 1620, 1440, 150, 1030, 55, 480, '10W-40', 4.0, 90, '185/60 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.3 Multijet', '188A9000', 2003, 2011, 1248, 70, 180, 47, 3827, 1634, 1445, 150, 1065, 62, 540, '5W-30', 3.0, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('fiat-siena', 'Fiat', 'Siena', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 EL', '178B5000', 1998, 2004, 1372, 71, 105, 47, 4128, 1620, 1445, 155, 985, 50, 440, '10W-40', 3.8, 90, '175/70 R13', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V HL', '178B3000', 1998, 2003, 1581, 103, 144, 47, 4128, 1620, 1445, 155, 1055, 55, 480, '10W-40', 4.0, 90, '185/60 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('fiat-punto', 'Fiat', 'Punto', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 8V', '199A4000', 2003, 2015, 1242, 69, 102, 45, 4065, 1687, 1490, 145, 1030, 50, 440, '5W-40', 2.6, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.benzin('1.4 Fire', '350A1000', 2006, 2018, 1368, 77, 115, 45, 4065, 1687, 1490, 145, 1060, 52, 460, '5W-40', 2.9, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.benzin('1.4 T-Jet', '198A4000', 2007, 2014, 1368, 120, 206, 45, 4030, 1687, 1490, 145, 1135, 60, 520, '5W-40', 3.4, 92, '205/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.3 Multijet', '199A2000', 2004, 2018, 1248, 75, 190, 45, 4065, 1687, 1490, 145, 1150, 62, 560, '5W-30', 3.2, 90, '185/65 R15', 2.3, 2.1, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('fiat-grande-punto', 'Fiat', 'Grande Punto', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Fire', '350A1000-GP', 2006, 2012, 1368, 77, 115, 45, 4030, 1687, 1490, 145, 1055, 52, 460, '5W-40', 2.9, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.benzin('1.4 16V Starjet', '199A6000-GP', 2006, 2010, 1368, 95, 125, 45, 4030, 1687, 1490, 145, 1085, 52, 460, '5W-40', 2.9, 90, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.boschMe7910]),
      CatalogBuilders.dizel('1.3 Multijet', '199A3000-GP', 2006, 2012, 1248, 90, 200, 45, 4030, 1687, 1490, 145, 1155, 62, 560, '5W-30', 3.2, 90, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('fiat-bravo', 'Fiat', 'Bravo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 T-Jet', '198A4000', 2007, 2014, 1368, 120, 206, 58, 4336, 1792, 1498, 140, 1260, 60, 520, '5W-40', 3.4, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.benzin('1.4 MultiAir', '198A7000', 2010, 2014, 1368, 140, 230, 58, 4336, 1792, 1498, 140, 1275, 60, 540, '5W-40', 3.4, 92, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.6 Multijet', '198A2000', 2008, 2014, 1598, 120, 300, 58, 4336, 1792, 1498, 140, 1320, 70, 640, '5W-30', 4.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('fiat-brava', 'Fiat', 'Brava', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', '182B6000-BRV', 1996, 2002, 1596, 103, 144, 50, 4187, 1741, 1420, 145, 1110, 55, 480, '10W-40', 4.0, 90, '185/65 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('fiat-marea', 'Fiat', 'Marea', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V Liberty', '182A4000', 1997, 2007, 1581, 103, 144, 63, 4390, 1741, 1420, 145, 1175, 55, 480, '10W-40', 4.0, 90, '185/65 R14', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V Exclusive', '182B6000-MRA', 2002, 2007, 1596, 103, 145, 63, 4390, 1741, 1420, 145, 1190, 55, 480, '10W-40', 4.0, 90, '195/60 R15', 2.1, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.benzin('2.0 20V HLX', '182A1000', 1997, 2002, 1998, 155, 186, 63, 4390, 1741, 1420, 145, 1285, 65, 540, '10W-40', 5.0, 92, '195/55 R15', 2.2, 2.2, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('fiat-stilo', 'Fiat', 'Stilo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 16V', '843A1000-STL', 2004, 2007, 1368, 95, 128, 58, 4253, 1756, 1525, 145, 1170, 52, 460, '10W-40', 2.9, 90, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.boschMe7910]),
      CatalogBuilders.benzin('1.6 16V', '182B6000', 2002, 2007, 1596, 103, 145, 58, 4253, 1756, 1525, 145, 1205, 55, 480, '10W-40', 4.0, 90, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.9 JTD', '192A1000', 2002, 2007, 1910, 115, 255, 58, 4253, 1756, 1525, 145, 1295, 70, 620, '5W-40', 4.7, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('fiat-tempra', 'Fiat', 'Tempra', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 SX', '159A3000', 1991, 2000, 1581, 86, 132, 65, 4354, 1695, 1445, 150, 1070, 55, 450, '15W-40', 4.2, 90, '175/65 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 SXA i.e.', '159A3046', 1995, 2000, 1581, 90, 134, 65, 4354, 1695, 1445, 150, 1085, 55, 450, '15W-40', 4.2, 90, '185/60 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('2.0 16V', '836A3000', 1993, 1998, 1995, 148, 186, 65, 4354, 1695, 1445, 150, 1210, 60, 500, '10W-40', 4.8, 90, '195/55 R15', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('fiat-tipo', 'Fiat', 'Tipo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 SX', '160A1046-TP14', 1992, 2000, 1372, 71, 106, 55, 3958, 1700, 1445, 150, 995, 50, 430, '15W-40', 4.0, 90, '175/65 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 SX', '160A2000-TP16', 1993, 2000, 1581, 86, 132, 55, 3958, 1700, 1445, 150, 1035, 55, 450, '15W-40', 4.2, 90, '185/60 R14', 2.0, 2.0, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('2.0 16V Sedicivalvole', '836A3000-TP', 1993, 1997, 1995, 148, 180, 55, 3958, 1700, 1445, 150, 1185, 60, 500, '10W-40', 4.8, 90, '195/55 R15', 2.1, 2.1, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('fiat-uno', 'Fiat', 'Uno', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 70S', '160A1046', 1994, 2000, 1372, 71, 106, 42, 3690, 1560, 1430, 150, 845, 45, 400, '15W-40', 3.8, 90, '165/70 R13', 2.0, 2.0, [TrEcuLibrary.tofasMarelli]),
      CatalogBuilders.benzin('1.4 i.e. Hobby', '160A1046-HBY', 1997, 2001, 1372, 71, 106, 42, 3690, 1560, 1430, 150, 855, 45, 400, '15W-40', 3.8, 90, '165/70 R13', 2.0, 2.0, [TrEcuLibrary.tofasMarelli, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('fiat-panda', 'Fiat', 'Panda', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 8V', '169A4000', 2004, 2020, 1242, 69, 102, 37, 3653, 1643, 1551, 155, 940, 48, 420, '5W-40', 2.8, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.hibrit('1.0 Mild Hibrit', '46341162-HYB', 2020, 2025, 999, 70, 92, 38, 3686, 1662, 1551, 155, 980, 50, 440, '0W-20', 2.7, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('fiat-500', 'Fiat', '500', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 Fire', '169A4000', 2008, 2022, 1242, 69, 102, 35, 3571, 1627, 1488, 135, 930, 48, 420, '5W-40', 2.8, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.hibrit('1.0 Hibrit', '46341162-500', 2020, 2025, 999, 70, 92, 35, 3571, 1627, 1488, 135, 980, 50, 440, '0W-20', 2.7, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('500e (42 kWh)', 'FIAT-500E', 2022, 2026, 118, 220, 3632, 1683, 1527, 135, 1365, 42, '205/45 R17', 2.4, 2.3, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('fiat-500l', 'Fiat', '500L', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Fire', '843A1000-500L', 2013, 2022, 1368, 95, 127, 50, 4242, 1784, 1658, 150, 1245, 55, 480, '5W-40', 2.9, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.3 Multijet', '199B4000-13', 2013, 2020, 1248, 95, 200, 50, 4242, 1784, 1658, 150, 1315, 65, 580, '5W-30', 3.2, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.6 Multijet', '199B5000', 2013, 2022, 1598, 120, 320, 50, 4242, 1784, 1658, 150, 1365, 70, 640, '0W-30', 4.8, 90, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('fiat-500x', 'Fiat', '500X', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.4 MultiAir', '55263624', 2015, 2022, 1368, 140, 230, 48, 4264, 1796, 1595, 162, 1320, 62, 560, '0W-30', 3.5, 92, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.benzin('1.0 T3 Firefly', '55282151', 2019, 2024, 999, 120, 190, 48, 4264, 1796, 1595, 162, 1310, 60, 540, '0W-20', 3.3, 92, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.6 Multijet II', '55260384', 2015, 2023, 1598, 130, 320, 48, 4264, 1796, 1595, 162, 1395, 70, 640, '0W-20', 4.8, 90, '215/55 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('fiat-600', 'Fiat', '600', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.2 Hybrid 136', 'EB2-600', 2024, 2026, 1199, 136, 230, 44, 4171, 1781, 1523, 199, 1355, 60, 540, '0W-20', 3.5, 90, '215/55 R18', 2.4, 2.3, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('fiat-600e', 'Fiat', '600e', 'SUV / Crossover', [
      CatalogBuilders.elektrik('600e La Prima (54 kWh)', 'FIAT-600E', 2024, 2026, 156, 260, 4171, 1781, 1523, 199, 1520, 42, '215/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('fiat-freemont', 'Fiat', 'Freemont', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.0 Multijet 4x4', '939B5000', 2012, 2016, 1956, 170, 350, 77, 4888, 1878, 1691, 182, 1945, 80, 720, '5W-30', 4.9, 90, '225/55 R19', 2.4, 2.4, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('fiat-fiorino', 'Fiat', 'Fiorino', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.4 Fire', '350A1000-FIO', 2016, 2025, 1368, 77, 115, 45, 3957, 1716, 1721, 165, 1090, 52, 460, '5W-40', 2.9, 90, '185/65 R15', 2.3, 2.4, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.3 Multijet', '199B1000', 2008, 2025, 1248, 95, 200, 45, 3957, 1716, 1721, 165, 1180, 65, 600, '5W-30', 3.2, 90, '195/55 R16', 2.4, 2.5, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('fiat-doblo', 'Fiat', 'Doblò', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.4 Fire', '350A1000-DBL', 2006, 2020, 1368, 95, 127, 60, 4406, 1832, 1845, 170, 1340, 55, 490, '5W-40', 2.9, 90, '195/60 R16', 2.4, 2.6, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.3 Multijet', '263A2000', 2005, 2023, 1248, 95, 200, 60, 4406, 1832, 1845, 170, 1410, 68, 620, '5W-30', 3.2, 90, '195/60 R16', 2.4, 2.7, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.6 Multijet', '263A8000', 2010, 2024, 1598, 120, 320, 60, 4406, 1832, 1845, 170, 1475, 72, 660, '0W-30', 4.8, 90, '195/60 R16', 2.5, 2.8, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.dizel('1.5 BlueHDi (Yeni Kasa)', 'DV5RC', 2023, 2026, 1499, 130, 300, 50, 4403, 1848, 1844, 155, 1465, 70, 680, '0W-20', 4.0, 90, '205/60 R16', 2.4, 2.6, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('fiat-pratico', 'Fiat', 'Pratico', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.3 Multijet', '263A2000-PRT', 2011, 2021, 1248, 95, 200, 60, 4963, 1872, 1860, 170, 1490, 68, 620, '5W-30', 3.2, 90, '195/60 R16', 2.6, 3.0, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.6 Multijet', '263A8000-PRT', 2011, 2022, 1598, 105, 290, 60, 4963, 1872, 1860, 170, 1530, 72, 660, '5W-30', 4.8, 90, '195/60 R16', 2.6, 3.0, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('fiat-scudo', 'Fiat', 'Scudo', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.6 Multijet', '9HU-SCD', 2007, 2016, 1560, 90, 180, 80, 4805, 1895, 1942, 165, 1745, 75, 680, '5W-30', 3.8, 90, '215/60 R16', 2.6, 2.8, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.0 Multijet', 'RHZ-SCD', 2007, 2016, 1997, 136, 320, 80, 5135, 1895, 1942, 165, 1795, 80, 720, '5W-30', 5.2, 90, '215/60 R16', 2.6, 2.8, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.0 BlueHDi', 'DW10FD', 2022, 2026, 1997, 145, 340, 69, 4959, 1920, 1895, 165, 1790, 80, 740, '0W-30', 6.1, 90, '215/65 R16', 2.7, 2.9, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('fiat-ducato', 'Fiat', 'Ducato', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.3 Multijet', 'F1AE3481D', 2007, 2022, 2287, 150, 350, 90, 5413, 2050, 2524, 185, 2095, 95, 850, '5W-30', 6.5, 90, '215/70 R15', 4.1, 4.5, [TrEcuLibrary.boschEdc17C69, TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('3.0 Multijet', 'F1CE3481E', 2007, 2016, 2999, 177, 400, 90, 5998, 2050, 2524, 185, 2195, 100, 880, '5W-30', 9.0, 90, '225/75 R16', 4.3, 4.7, [TrEcuLibrary.boschEdc17C69, TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('2.2 Multijet3', '46348913', 2022, 2026, 2184, 140, 350, 90, 5998, 2050, 2524, 185, 2140, 95, 850, '0W-30', 6.0, 90, '215/75 R16', 4.2, 4.6, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('fiat-fullback', 'Fiat', 'Fullback', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.4 D AWD', '4N15-FB', 2016, 2020, 2442, 181, 430, 75, 5285, 1815, 1780, 205, 1950, 85, 760, '5W-30', 7.3, 89, '245/65 R17', 2.3, 2.5, [TrEcuLibrary.mitsubishiEcu]),
    ]),

    // ======================= ALFA ROMEO & LANCIA =======================
    CatalogBuilders.model('alfa-giulietta', 'Alfa Romeo', 'Giulietta', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 TB', '940A2000', 2010, 2021, 1368, 120, 215, 60, 4351, 1798, 1465, 135, 1290, 60, 540, '5W-40', 3.4, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.benzin('1.4 MultiAir', '940B4000', 2010, 2020, 1368, 170, 250, 60, 4351, 1798, 1465, 135, 1310, 60, 540, '5W-40', 3.5, 92, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.6 JTDM', '940C1000', 2010, 2021, 1598, 120, 320, 60, 4351, 1798, 1465, 135, 1360, 70, 640, '0W-30', 4.8, 90, '205/55 R16', 2.4, 2.2, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('alfa-mito', 'Alfa Romeo', 'MiTo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 TB', '198A4000-MT', 2009, 2014, 1368, 120, 206, 45, 4063, 1720, 1446, 135, 1145, 55, 500, '5W-40', 3.4, 92, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.benzin('1.4 MultiAir', '955A6000', 2010, 2018, 1368, 135, 206, 45, 4063, 1720, 1446, 135, 1155, 60, 520, '5W-40', 3.5, 92, '215/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.3 JTDM', '199B4000-MT', 2009, 2018, 1248, 95, 200, 45, 4063, 1720, 1446, 135, 1205, 65, 580, '5W-30', 3.2, 90, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('alfa-159', 'Alfa Romeo', '159', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.9 JTS', '939A6000', 2006, 2010, 1859, 160, 190, 70, 4660, 1828, 1422, 135, 1490, 62, 540, '5W-40', 4.5, 90, '215/55 R16', 2.3, 2.3, [TrEcuLibrary.boschMe7910]),
      CatalogBuilders.benzin('1.75 TBi', '939B1000', 2009, 2012, 1742, 200, 320, 70, 4660, 1828, 1422, 135, 1505, 65, 580, '5W-40', 4.5, 92, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.9 JTDM', '939A2000', 2006, 2012, 1910, 150, 320, 70, 4660, 1828, 1422, 135, 1535, 74, 680, '5W-30', 4.6, 90, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('alfa-147', 'Alfa Romeo', '147', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 Twin Spark', 'AR32104', 2001, 2010, 1598, 120, 146, 60, 4223, 1729, 1442, 135, 1205, 55, 480, '10W-40', 4.4, 90, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.boschMe7910, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('2.0 Twin Spark', 'AR32310', 2001, 2008, 1970, 150, 181, 60, 4223, 1729, 1442, 135, 1265, 60, 520, '10W-60', 4.4, 90, '215/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMe7910, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('alfa-156', 'Alfa Romeo', '156', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 Twin Spark', 'AR32104-156', 1998, 2006, 1598, 120, 146, 63, 4435, 1745, 1415, 135, 1230, 55, 480, '10W-40', 4.4, 90, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('2.0 Twin Spark', 'AR32301-156', 1998, 2005, 1970, 155, 187, 63, 4435, 1745, 1415, 135, 1275, 60, 520, '10W-60', 4.4, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.9 JTD', '937A2000-156', 2001, 2006, 1910, 115, 275, 63, 4435, 1745, 1415, 135, 1340, 70, 620, '5W-40', 4.4, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('alfa-giulia', 'Alfa Romeo', 'Giulia', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 Turbo', '55273835', 2016, 2026, 1995, 280, 400, 58, 4643, 1860, 1436, 135, 1535, 70, 620, '0W-30', 5.2, 92, '225/45 R18', 2.4, 2.5, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('2.2 JTDM', '55268532', 2016, 2024, 2143, 210, 470, 52, 4643, 1860, 1436, 135, 1545, 80, 740, '0W-20', 4.3, 90, '225/50 R17', 2.4, 2.5, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('alfa-tonale', 'Alfa Romeo', 'Tonale', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.5 Hybrid VGT', '46347812-ALF', 2022, 2026, 1469, 160, 240, 55, 4528, 1841, 1601, 156, 1600, 65, 580, '0W-20', 4.2, 90, '235/45 R19', 2.5, 2.4, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('1.6 Diesel', '46346020', 2023, 2026, 1598, 130, 320, 55, 4528, 1841, 1601, 156, 1590, 70, 660, '0W-20', 4.8, 90, '235/50 R18', 2.5, 2.4, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('alfa-stelvio', 'Alfa Romeo', 'Stelvio', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 Turbo Q4', '55273835-STV', 2017, 2026, 1995, 280, 400, 64, 4687, 1903, 1671, 200, 1735, 80, 720, '0W-30', 5.2, 92, '235/55 R19', 2.4, 2.5, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('2.2 JTDM Q4', '55268532-STV', 2017, 2025, 2143, 210, 470, 58, 4687, 1903, 1671, 200, 1745, 85, 760, '0W-20', 4.3, 90, '235/55 R19', 2.4, 2.5, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('alfa-junior', 'Alfa Romeo', 'Junior', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.2 Ibrida 136', 'EB2-JNR', 2024, 2026, 1199, 136, 230, 44, 4173, 1781, 1532, 199, 1375, 60, 540, '0W-20', 3.5, 90, '215/55 R18', 2.4, 2.3, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Elettrica (54 kWh)', 'ALF-JNREV', 2024, 2026, 156, 260, 4173, 1781, 1505, 195, 1620, 42, '215/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('lancia-delta', 'Lancia', 'Delta', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 MultiAir', '198A7000-DLT', 2010, 2014, 1368, 140, 230, 57, 4520, 1797, 1499, 140, 1320, 60, 540, '5W-40', 3.4, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMe7910], turbo: true),
      CatalogBuilders.dizel('1.6 Multijet', '844A3000', 2008, 2014, 1598, 120, 300, 57, 4520, 1797, 1499, 140, 1410, 70, 640, '5W-30', 4.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('lancia-ypsilon', 'Lancia', 'Ypsilon', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 Fire', '169A4000-YP', 2011, 2017, 1242, 69, 102, 40, 3842, 1676, 1518, 145, 965, 48, 420, '5W-40', 2.8, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.marelliIaw5Sf8]),
      CatalogBuilders.dizel('1.3 Multijet', '199B4000-YP', 2011, 2016, 1248, 95, 200, 40, 3842, 1676, 1518, 145, 1065, 62, 540, '5W-30', 3.2, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.marelliMjd6F3]),
    ]),

    // ======================= RENAULT =======================
    CatalogBuilders.model('renault-clio', 'Renault', 'Clio', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 16V', 'D4F-740', 2001, 2019, 1149, 75, 107, 45, 4062, 1732, 1448, 140, 1055, 50, 440, '5W-40', 4.0, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.4 16V', 'K4J-710', 2000, 2009, 1390, 98, 127, 50, 3812, 1639, 1417, 140, 1020, 50, 450, '5W-40', 4.8, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('0.9 TCe', 'H4B-408', 2013, 2020, 898, 90, 140, 45, 4062, 1732, 1448, 140, 1085, 55, 500, '5W-30', 4.1, 90, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.0 SCe', 'B4D-419', 2019, 2024, 999, 65, 95, 42, 4050, 1798, 1440, 140, 1042, 50, 460, '5W-30', 3.0, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.0 TCe', 'H4D-470', 2019, 2026, 999, 90, 160, 42, 4050, 1798, 1440, 140, 1095, 60, 540, '5W-30', 4.1, 90, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-608', 2003, 2023, 1461, 90, 220, 45, 4062, 1732, 1448, 140, 1145, 65, 600, '5W-30', 4.5, 90, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.hibrit('1.6 E-Tech Hibrit', 'H4M-HYB', 2021, 2026, 1598, 145, 148, 39, 4050, 1798, 1440, 140, 1315, 50, 420, '0W-20', 4.3, 88, '205/45 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('renault-megane', 'Renault', 'Megane', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 16V', 'K4J-730', 1999, 2008, 1390, 98, 127, 60, 4209, 1777, 1457, 140, 1175, 52, 470, '5W-40', 4.8, 90, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V', 'K4M-858', 1999, 2019, 1598, 115, 156, 50, 4632, 1814, 1443, 145, 1265, 55, 500, '5W-40', 4.8, 90, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.2 TCe', 'H5F-408', 2014, 2019, 1197, 130, 205, 47, 4632, 1814, 1443, 145, 1275, 60, 550, '5W-30', 4.6, 91, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.3 TCe', 'H5H-470', 2019, 2026, 1332, 140, 240, 50, 4632, 1814, 1443, 145, 1305, 62, 580, '5W-30', 5.4, 90, '205/50 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-836-MG', 2004, 2019, 1461, 110, 260, 47, 4632, 1814, 1443, 145, 1355, 70, 640, '5W-30', 4.5, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.5 Blue dCi', 'K9K-872', 2019, 2026, 1461, 115, 270, 45, 4632, 1814, 1443, 145, 1365, 70, 660, '5W-30', 4.8, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.6 dCi', 'R9M-MG', 2012, 2019, 1598, 130, 320, 47, 4632, 1814, 1443, 145, 1420, 70, 660, '5W-30', 5.5, 90, '205/50 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.elektrik('Megane E-Tech EV (60 kWh)', 'MEGANE-EV', 2023, 2026, 220, 300, 4200, 1768, 1505, 135, 1636, 42, '215/45 R20', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('renault-fluence', 'Renault', 'Fluence', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'K4M-838', 2009, 2016, 1598, 110, 151, 60, 4620, 1809, 1479, 150, 1255, 55, 490, '5W-40', 4.8, 90, '205/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-836', 2009, 2017, 1461, 110, 240, 60, 4620, 1809, 1479, 150, 1285, 68, 620, '5W-30', 4.5, 90, '205/60 R16', 2.3, 2.1, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.6 dCi', 'R9M-402', 2013, 2016, 1598, 130, 320, 60, 4620, 1809, 1479, 150, 1345, 70, 660, '5W-30', 5.5, 90, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-symbol', 'Renault', 'Symbol', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 16V', 'D4F-728', 2006, 2017, 1149, 75, 107, 50, 4348, 1733, 1517, 155, 995, 50, 440, '5W-40', 4.0, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.4 16V', 'K4J-712', 2002, 2013, 1390, 98, 127, 50, 4261, 1639, 1439, 155, 1015, 50, 450, '5W-40', 4.8, 90, '185/65 R14', 2.2, 2.1, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.0 SCe', 'B4D', 2017, 2021, 998, 73, 95, 50, 4348, 1733, 1517, 155, 1015, 50, 450, '5W-30', 3.0, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('0.9 TCe', 'H4B-SYM', 2014, 2021, 898, 90, 140, 50, 4348, 1733, 1517, 155, 1045, 55, 500, '5W-30', 4.1, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-612', 2005, 2021, 1461, 90, 220, 50, 4348, 1733, 1517, 155, 1095, 65, 600, '5W-30', 4.5, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-taliant', 'Renault', 'Taliant', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 SCe', 'B4D-TLN', 2021, 2024, 999, 65, 95, 50, 4396, 1848, 1501, 160, 1075, 50, 460, '5W-30', 3.0, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.0 Turbo X-Tronic', 'H4D-TLN', 2021, 2026, 999, 90, 142, 50, 4396, 1848, 1501, 160, 1140, 60, 540, '5W-30', 4.1, 90, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
    ]),
    CatalogBuilders.model('renault-talisman', 'Renault', 'Talisman', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.3 TCe', 'H5H-TLS', 2019, 2022, 1332, 160, 270, 51, 4849, 1868, 1463, 145, 1435, 65, 600, '5W-30', 5.4, 90, '245/45 R18', 2.4, 2.3, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-646', 2016, 2020, 1461, 110, 260, 47, 4849, 1868, 1463, 145, 1430, 70, 640, '5W-30', 4.5, 90, '225/55 R17', 2.3, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.6 dCi', 'R9M-TLS', 2016, 2019, 1598, 160, 380, 47, 4849, 1868, 1463, 145, 1518, 70, 660, '5W-30', 6.2, 90, '245/45 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.7 Blue dCi', 'R9N-TLS', 2019, 2022, 1749, 150, 340, 52, 4849, 1868, 1463, 145, 1540, 72, 680, '5W-30', 5.6, 90, '245/45 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-laguna', 'Renault', 'Laguna', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'K4M-LGN', 1998, 2011, 1598, 110, 151, 66, 4695, 1811, 1445, 140, 1345, 55, 500, '5W-40', 4.8, 90, '205/60 R16', 2.2, 2.1, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('2.0 16V', 'F4R-LGN', 1998, 2010, 1998, 140, 195, 66, 4695, 1811, 1445, 140, 1410, 60, 540, '5W-40', 5.4, 90, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-LGN', 2007, 2012, 1461, 110, 240, 66, 4695, 1811, 1445, 140, 1390, 70, 640, '5W-30', 4.5, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid307]),
      CatalogBuilders.dizel('2.0 dCi', 'M9R-LGN', 2006, 2012, 1995, 150, 340, 66, 4695, 1811, 1445, 140, 1495, 74, 680, '5W-30', 7.4, 90, '215/50 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-latitude', 'Renault', 'Latitude', 'Binek Otomobil', [
      CatalogBuilders.dizel('1.5 dCi', 'K9K-LAT', 2011, 2015, 1461, 110, 240, 70, 4897, 1832, 1483, 145, 1440, 70, 640, '5W-30', 4.5, 90, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid307]),
      CatalogBuilders.dizel('2.0 dCi', 'M9R-LAT', 2011, 2015, 1995, 175, 380, 70, 4897, 1832, 1483, 145, 1585, 75, 680, '5W-30', 7.4, 90, '225/50 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-scenic', 'Renault', 'Scenic', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'K4M-SCN', 2000, 2016, 1598, 110, 151, 60, 4344, 1845, 1637, 145, 1320, 55, 500, '5W-40', 4.8, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-SCN', 2004, 2018, 1461, 110, 260, 60, 4344, 1845, 1637, 145, 1385, 70, 640, '5W-30', 4.5, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.6 dCi', 'R9M-SCN', 2012, 2018, 1598, 130, 320, 60, 4366, 1845, 1640, 145, 1435, 70, 660, '5W-30', 5.5, 90, '205/55 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-grand-scenic', 'Renault', 'Grand Scenic', 'Binek Otomobil', [
      CatalogBuilders.dizel('1.5 dCi', 'K9K-GSCN', 2006, 2018, 1461, 110, 260, 60, 4560, 1845, 1645, 145, 1470, 70, 640, '5W-30', 4.5, 90, '205/60 R16', 2.4, 2.4, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.6 dCi', 'R9M-GSCN', 2012, 2018, 1598, 130, 320, 60, 4573, 1845, 1645, 145, 1525, 70, 660, '5W-30', 5.5, 90, '205/55 R17', 2.4, 2.4, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-r19', 'Renault', 'R 19 Europa', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Karbüratörlü', 'E6J-19', 1994, 2000, 1390, 80, 108, 55, 4260, 1694, 1412, 150, 995, 50, 440, '15W-40', 3.4, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 i.e.', 'K7M-19', 1995, 2001, 1598, 90, 131, 55, 4260, 1694, 1412, 150, 1030, 52, 460, '15W-40', 4.0, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.8 RT', 'F3P-19', 1994, 2000, 1794, 95, 148, 55, 4260, 1694, 1412, 150, 1065, 55, 480, '10W-40', 5.0, 90, '185/60 R14', 2.1, 2.0, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('renault-r9', 'Renault', 'R 9 Broadway', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 GTE', 'C2J-R9', 1990, 1997, 1397, 72, 106, 47, 4065, 1650, 1405, 155, 905, 50, 420, '20W-50', 3.5, 90, '165/70 R13', 2.0, 2.0, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.4 RNi (Enjeksiyonlu)', 'E7J-R9', 1997, 2000, 1390, 80, 110, 47, 4065, 1650, 1405, 155, 935, 50, 420, '15W-40', 3.4, 90, '175/70 R13', 2.0, 2.0, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('renault-spring', 'Renault', 'R 9 Spring', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4', 'C1J-SPR', 1991, 1999, 1397, 68, 102, 47, 4065, 1650, 1405, 155, 890, 50, 420, '20W-50', 3.5, 90, '165/70 R13', 2.0, 2.0, [TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('renault-twingo', 'Renault', 'Twingo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 8V', 'D7F-TWG', 1997, 2006, 1149, 60, 93, 40, 3433, 1630, 1423, 145, 845, 45, 400, '10W-40', 4.0, 90, '155/65 R14', 2.1, 2.0, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.2 16V', 'D4F-TWG', 2001, 2014, 1149, 75, 107, 40, 3600, 1654, 1470, 145, 925, 48, 420, '5W-40', 4.0, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
    ]),
    CatalogBuilders.model('renault-modus', 'Renault', 'Modus', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 16V', 'D4F-MDS', 2005, 2012, 1149, 75, 105, 49, 3792, 1695, 1589, 145, 1145, 50, 440, '5W-40', 4.0, 90, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.4 16V', 'K4J-MDS', 2005, 2010, 1390, 98, 127, 49, 3792, 1695, 1589, 145, 1165, 52, 460, '5W-40', 4.8, 90, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-MDS', 2005, 2012, 1461, 86, 200, 49, 3792, 1695, 1589, 145, 1215, 65, 580, '5W-30', 4.5, 90, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.siemensSid307]),
    ]),
    CatalogBuilders.model('renault-captur', 'Renault', 'Captur', 'SUV / Crossover', [
      CatalogBuilders.benzin('0.9 TCe', 'H4B-CPT', 2013, 2019, 898, 90, 140, 45, 4122, 1778, 1566, 170, 1175, 55, 500, '5W-30', 4.1, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.2 TCe', 'H5F-CPT', 2013, 2019, 1197, 120, 190, 45, 4122, 1778, 1566, 170, 1205, 60, 540, '5W-30', 4.6, 90, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.0 TCe', 'H4D-CPT', 2020, 2025, 999, 90, 160, 48, 4227, 1797, 1576, 170, 1220, 60, 540, '5W-30', 4.1, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.3 TCe', 'H5H-CPT', 2020, 2026, 1332, 140, 260, 48, 4227, 1797, 1576, 170, 1300, 62, 580, '5W-30', 5.4, 90, '215/55 R18', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-CPT', 2013, 2021, 1461, 90, 220, 45, 4122, 1778, 1566, 170, 1245, 65, 600, '5W-30', 4.5, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-kadjar', 'Renault', 'Kadjar', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 TCe', 'H5F-KDJ', 2015, 2019, 1197, 130, 205, 55, 4449, 1836, 1607, 200, 1350, 60, 550, '5W-30', 4.6, 90, '215/60 R17', 2.3, 2.3, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.3 TCe', 'H5H-KDJ', 2019, 2023, 1332, 140, 240, 55, 4489, 1836, 1613, 200, 1390, 65, 600, '5W-30', 5.4, 90, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-646-KDJ', 2015, 2018, 1461, 110, 260, 55, 4449, 1836, 1607, 200, 1415, 70, 640, '5W-30', 4.5, 90, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.siemensSid307]),
      CatalogBuilders.dizel('1.5 Blue dCi', 'K9K-KDJ', 2019, 2022, 1461, 115, 270, 55, 4489, 1836, 1613, 200, 1435, 70, 660, '5W-30', 4.8, 90, '225/45 R19', 2.4, 2.3, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-austral', 'Renault', 'Austral', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.3 TCe Mild Hibrit', 'H5H', 2023, 2026, 1332, 160, 270, 55, 4510, 1825, 1618, 180, 1464, 65, 600, '5W-30', 5.4, 90, '235/45 R20', 2.5, 2.4, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.hibrit('1.2 E-Tech Full Hibrit', 'HR12-HYB', 2023, 2026, 1199, 200, 410, 55, 4510, 1825, 1618, 180, 1592, 60, 520, '0W-20', 4.1, 88, '235/45 R20', 2.5, 2.4, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('renault-koleos', 'Renault', 'Koleos', 'SUV / Crossover', [
      CatalogBuilders.dizel('1.6 dCi', 'R9M-KOL', 2017, 2019, 1598, 130, 320, 60, 4673, 1843, 1678, 210, 1615, 70, 660, '5W-30', 5.5, 90, '225/60 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('2.0 dCi AWD', 'M9R-KOL', 2009, 2022, 1995, 177, 380, 60, 4673, 1843, 1678, 210, 1745, 75, 700, '5W-30', 7.4, 90, '225/55 R19', 2.4, 2.4, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-rafale', 'Renault', 'Rafale', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.2 E-Tech Full Hibrit', 'HR12-RFL', 2024, 2026, 1199, 200, 410, 55, 4710, 1866, 1613, 180, 1653, 60, 520, '0W-20', 4.1, 88, '245/45 R20', 2.5, 2.4, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('renault-kangoo', 'Renault', 'Kangoo', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.4 RN', 'K7J-KNG', 1998, 2007, 1390, 75, 114, 50, 4035, 1672, 1827, 160, 1085, 50, 440, '10W-40', 3.4, 90, '175/65 R14', 2.3, 2.4, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V', 'K4M-KNG', 2002, 2012, 1598, 105, 148, 56, 4213, 1829, 1839, 160, 1295, 55, 480, '5W-40', 4.8, 90, '195/65 R15', 2.3, 2.5, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.3 TCe', 'H5H-KNG', 2022, 2026, 1332, 130, 240, 54, 4486, 1919, 1838, 160, 1465, 65, 600, '5W-30', 5.4, 90, '205/60 R16', 2.4, 2.6, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K', 2002, 2021, 1461, 90, 220, 60, 4282, 1829, 1805, 165, 1365, 68, 620, '5W-30', 4.5, 90, '195/65 R15', 2.4, 2.7, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.5 Blue dCi', 'K9K-KNG-BL', 2022, 2026, 1461, 115, 270, 54, 4486, 1919, 1838, 160, 1530, 70, 660, '5W-30', 4.8, 90, '205/60 R16', 2.4, 2.7, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-express', 'Renault', 'Express', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.5 Blue dCi', 'K9K-EXP', 2021, 2026, 1461, 95, 220, 50, 4393, 1775, 1811, 160, 1390, 68, 620, '5W-30', 4.8, 90, '185/65 R15', 2.4, 2.7, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-trafic', 'Renault', 'Trafic', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.9 dCi', 'F9Q-TRF', 2004, 2008, 1870, 100, 240, 90, 4782, 1904, 1940, 165, 1745, 80, 720, '5W-40', 4.6, 90, '205/65 R16', 3.1, 3.3, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.6 dCi', 'R9M-TRF', 2015, 2019, 1598, 125, 320, 80, 5399, 1956, 1971, 160, 1795, 80, 740, '5W-30', 7.4, 90, '215/65 R16', 3.1, 3.4, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('2.0 Blue dCi', 'M9R-TRF', 2010, 2026, 1997, 150, 350, 80, 5399, 1956, 1971, 160, 1845, 85, 760, '5W-30', 7.7, 90, '215/65 R16', 3.2, 3.5, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('renault-master', 'Renault', 'Master', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.5 dCi', 'G9U-MST', 2004, 2010, 2464, 120, 300, 100, 5399, 1990, 2495, 175, 1985, 95, 820, '5W-40', 8.0, 90, '225/65 R16', 3.8, 4.2, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.3 dCi', 'M9T', 2010, 2024, 2299, 165, 380, 105, 6198, 2070, 2500, 175, 2120, 95, 850, '5W-30', 8.9, 90, '225/65 R16', 4.0, 4.4, [TrEcuLibrary.boschEdc17C84, TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('2.0 Blue dCi', 'M9R-MST', 2024, 2026, 1997, 170, 380, 80, 5685, 2070, 2500, 175, 2090, 95, 850, '5W-30', 7.7, 90, '225/65 R16', 4.0, 4.4, [TrEcuLibrary.boschEdc17C84, TrEcuLibrary.commercialDieselEdc17]),
    ]),

    // ======================= DACIA =======================
    CatalogBuilders.model('dacia-duster', 'Dacia', 'Duster', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 16V', 'K4M-DST', 2010, 2016, 1598, 105, 148, 50, 4315, 1822, 1625, 210, 1205, 55, 480, '5W-40', 4.8, 90, '215/65 R16', 2.2, 2.2, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.6 SCe', 'H4M-DST', 2016, 2021, 1598, 115, 156, 50, 4341, 1804, 1693, 210, 1235, 55, 500, '5W-30', 4.3, 90, '215/65 R16', 2.2, 2.2, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.2 TCe', 'H5F-DST', 2014, 2018, 1197, 125, 205, 50, 4315, 1822, 1695, 210, 1275, 60, 540, '5W-30', 4.6, 90, '215/65 R16', 2.2, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.0 TCe (ECO-G)', 'H4D-DST', 2019, 2026, 999, 100, 170, 50, 4341, 1804, 1693, 210, 1265, 60, 540, '5W-30', 4.1, 90, '215/65 R16', 2.2, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.3 TCe', 'H5H-DST', 2019, 2026, 1332, 150, 250, 50, 4341, 1804, 1693, 210, 1315, 62, 580, '5W-30', 5.4, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-856', 2010, 2019, 1461, 110, 240, 50, 4315, 1822, 1695, 210, 1310, 68, 620, '5W-30', 4.5, 90, '215/65 R16', 2.2, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('1.5 Blue dCi', 'K9K', 2019, 2024, 1461, 115, 260, 50, 4341, 1804, 1693, 210, 1335, 70, 660, '5W-30', 4.8, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.hibrit('1.6 Hybrid 140', 'H4M-D-HYB', 2024, 2026, 1598, 140, 148, 50, 4343, 1813, 1656, 209, 1380, 50, 420, '0W-20', 4.3, 88, '215/60 R18', 2.3, 2.3, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('dacia-sandero', 'Dacia', 'Sandero', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 16V', 'D4F-SND', 2009, 2017, 1149, 75, 107, 50, 4058, 1733, 1518, 155, 975, 50, 440, '5W-40', 4.0, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('0.9 TCe', 'H4B-SND', 2013, 2020, 898, 90, 140, 50, 4069, 1733, 1519, 155, 1020, 55, 500, '5W-30', 4.1, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.0 SCe', 'B4D-SND', 2017, 2022, 998, 73, 95, 50, 4088, 1848, 1499, 160, 1015, 50, 450, '5W-30', 3.0, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.0 TCe', 'H4D-SND', 2021, 2026, 999, 90, 160, 50, 4088, 1848, 1499, 160, 1090, 60, 540, '5W-30', 4.1, 90, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-SND', 2009, 2021, 1461, 90, 220, 50, 4069, 1733, 1519, 155, 1090, 65, 580, '5W-30', 4.5, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('dacia-stepway', 'Dacia', 'Sandero Stepway', 'SUV / Crossover', [
      CatalogBuilders.benzin('0.9 TCe', 'H4B-STP', 2013, 2020, 898, 90, 140, 50, 4089, 1761, 1615, 173, 1095, 55, 500, '5W-30', 4.1, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.0 TCe', 'H4D-STP', 2021, 2026, 999, 90, 160, 50, 4099, 1848, 1535, 201, 1140, 60, 540, '5W-30', 4.1, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-STP', 2010, 2021, 1461, 90, 220, 50, 4089, 1761, 1615, 173, 1150, 65, 600, '5W-30', 4.5, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('dacia-logan', 'Dacia', 'Logan', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 MPI', 'K7J-LGN', 2005, 2011, 1390, 75, 112, 50, 4250, 1740, 1525, 155, 980, 50, 440, '10W-40', 3.3, 90, '185/65 R15', 2.2, 2.2, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 MPI', 'K7M', 2005, 2013, 1598, 90, 128, 50, 4290, 1740, 1525, 155, 1020, 52, 460, '5W-40', 3.5, 90, '185/65 R15', 2.2, 2.2, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('1.2 16V', 'D4F-LGN', 2013, 2017, 1149, 75, 107, 50, 4347, 1733, 1517, 155, 1015, 50, 440, '5W-40', 4.0, 90, '185/65 R15', 2.2, 2.2, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.benzin('0.9 TCe', 'H4B-LGN', 2014, 2021, 898, 90, 140, 50, 4347, 1733, 1517, 155, 1045, 55, 500, '5W-30', 4.1, 90, '185/65 R15', 2.2, 2.2, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-LGN', 2006, 2021, 1461, 90, 220, 50, 4347, 1733, 1517, 155, 1110, 65, 580, '5W-30', 4.5, 90, '185/65 R15', 2.2, 2.2, [TrEcuLibrary.siemensSid307, TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('dacia-lodgy', 'Dacia', 'Lodgy', 'Binek Otomobil', [
      CatalogBuilders.dizel('1.5 dCi', 'K9K-LDG', 2012, 2019, 1461, 110, 240, 50, 4498, 1751, 1680, 160, 1280, 68, 620, '5W-30', 4.5, 90, '195/55 R16', 2.4, 2.5, [TrEcuLibrary.siemensSid307]),
      CatalogBuilders.dizel('1.5 Blue dCi', 'K9K-LDG-BL', 2019, 2022, 1461, 115, 260, 50, 4498, 1751, 1680, 160, 1305, 70, 640, '5W-30', 4.8, 90, '195/55 R16', 2.4, 2.5, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('dacia-jogger', 'Dacia', 'Jogger', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 TCe Turbo', 'H5D-JGR', 2022, 2026, 999, 110, 200, 50, 4547, 1784, 1632, 200, 1245, 60, 540, '5W-30', 4.1, 90, '205/60 R16', 2.3, 2.4, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.benzin('1.0 ECO-G (Fabrika LPG)', 'H4D-JGR', 2022, 2026, 999, 100, 170, 50, 4547, 1784, 1632, 200, 1265, 60, 540, '5W-30', 4.1, 90, '205/60 R16', 2.3, 2.4, [TrEcuLibrary.continentalEms3125], turbo: true),
      CatalogBuilders.hibrit('1.6 Hybrid 140', 'H4M-JGR', 2023, 2026, 1598, 140, 148, 50, 4547, 1784, 1632, 200, 1385, 50, 420, '0W-20', 4.3, 88, '205/60 R16', 2.3, 2.4, [TrEcuLibrary.continentalEms3125, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('dacia-dokker', 'Dacia', 'Dokker', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.6 MPI', 'K7M-DKR', 2012, 2017, 1598, 85, 134, 50, 4363, 1751, 1814, 185, 1210, 52, 460, '5W-40', 3.5, 90, '185/65 R15', 2.4, 2.7, [TrEcuLibrary.continentalEms3125]),
      CatalogBuilders.dizel('1.5 dCi', 'K9K-DKR', 2012, 2019, 1461, 90, 200, 50, 4363, 1751, 1814, 185, 1265, 65, 580, '5W-30', 4.5, 90, '185/65 R15', 2.4, 2.7, [TrEcuLibrary.siemensSid307]),
      CatalogBuilders.dizel('1.5 Blue dCi', 'K9K-DKR-BL', 2019, 2021, 1461, 95, 220, 50, 4363, 1751, 1814, 185, 1295, 68, 620, '5W-30', 4.8, 90, '185/65 R15', 2.4, 2.7, [TrEcuLibrary.boschEdc17C84]),
    ]),
    CatalogBuilders.model('dacia-spring', 'Dacia', 'Spring Electric', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Extreme 65 (26.8 kWh)', 'DAC-SPR', 2023, 2026, 65, 113, 3734, 1579, 1516, 155, 975, 38, '165/70 R14', 2.2, 2.2, [TrEcuLibrary.evVcuController]),
    ]),

    // ======================= CITROËN =======================
    CatalogBuilders.model('citroen-c3', 'Citroën', 'C3', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4i', 'TU3JP-C3', 2003, 2010, 1360, 75, 118, 47, 3860, 1667, 1519, 140, 1020, 50, 440, '5W-40', 3.0, 90, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.boschMe745, TrEcuLibrary.valeoV46]),
      CatalogBuilders.benzin('1.2 VTi', 'HMZ', 2013, 2017, 1199, 82, 118, 50, 3941, 1728, 1524, 140, 975, 50, 460, '0W-30', 3.25, 92, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.benzin('1.2 PureTech', 'EB2ADTS-C3', 2017, 2026, 1199, 110, 205, 45, 3996, 1749, 1474, 140, 1090, 60, 540, '0W-20', 3.5, 93, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 HDi', '8HR', 2004, 2015, 1398, 70, 160, 47, 3941, 1728, 1524, 140, 1065, 62, 560, '5W-30', 3.75, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34, TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('1.6 HDi', '9HP-C3', 2010, 2018, 1560, 92, 230, 45, 3941, 1728, 1524, 140, 1095, 65, 600, '5W-30', 3.75, 90, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RD-C3', 2018, 2024, 1499, 100, 250, 42, 3996, 1749, 1474, 140, 1090, 68, 640, '0W-20', 4.0, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('citroen-c3-aircross', 'Citroën', 'C3 Aircross', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2-C3A', 2018, 2026, 1199, 110, 205, 45, 4155, 1756, 1637, 175, 1179, 60, 540, '0W-20', 3.5, 93, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-C3A', 2018, 2024, 1499, 110, 250, 45, 4155, 1756, 1637, 175, 1235, 70, 660, '0W-20', 4.0, 90, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('citroen-c4', 'Citroën', 'C4', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'TU5JP4-C4', 2005, 2010, 1587, 110, 147, 60, 4260, 1773, 1458, 140, 1200, 55, 480, '5W-40', 3.25, 92, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.benzin('1.6 VTi', '5FS-C4', 2011, 2016, 1598, 120, 160, 60, 4329, 1789, 1489, 140, 1225, 55, 500, '5W-30', 4.2, 95, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('1.2 PureTech', 'EB2ADTD', 2015, 2026, 1199, 130, 230, 50, 4360, 1800, 1525, 156, 1275, 60, 560, '0W-20', 3.5, 93, '195/60 R18', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 HDi', 'DV6FD', 2005, 2018, 1560, 115, 270, 50, 4329, 1789, 1489, 140, 1295, 62, 600, '0W-30', 3.75, 89, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.siemensSid807, TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-C4', 2018, 2026, 1499, 130, 300, 50, 4360, 1800, 1525, 156, 1335, 70, 680, '0W-20', 4.0, 90, '195/60 R18', 2.4, 2.2, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.elektrik('ë-C4 (54 kWh)', 'CIT-EC4', 2022, 2026, 156, 260, 4360, 1800, 1525, 156, 1561, 42, '195/60 R18', 2.5, 2.4, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('citroen-c4-cactus', 'Citroën', 'C4 Cactus', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2-CCT', 2015, 2021, 1199, 110, 205, 50, 4170, 1729, 1480, 150, 1090, 60, 540, '0W-20', 3.5, 93, '205/50 R17', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 HDi', 'DV6-CCT', 2015, 2018, 1560, 100, 254, 45, 4157, 1729, 1480, 150, 1085, 68, 620, '0W-30', 3.75, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-CCT', 2018, 2021, 1499, 100, 250, 45, 4170, 1729, 1480, 150, 1110, 68, 640, '0W-20', 4.0, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('citroen-c4x', 'Citroën', 'C4 X', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2ADTS', 2023, 2026, 1199, 130, 230, 50, 4600, 1800, 1525, 156, 1289, 60, 560, '0W-20', 3.5, 93, '195/60 R18', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-X', 2023, 2026, 1499, 130, 300, 50, 4600, 1800, 1525, 156, 1345, 70, 680, '0W-20', 4.0, 90, '195/60 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.elektrik('ë-C4 X (54 kWh)', 'CIT-EC4X', 2023, 2026, 156, 260, 4600, 1800, 1525, 156, 1584, 42, '195/60 R18', 2.5, 2.4, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('citroen-celysee', 'Citroën', 'C-Elysée', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 VTi', 'HMZ-EL', 2013, 2016, 1199, 72, 110, 50, 4427, 1748, 1466, 145, 980, 50, 460, '5W-30', 3.25, 92, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.benzin('1.2 PureTech', 'EB2FB', 2016, 2023, 1199, 82, 118, 50, 4427, 1748, 1466, 145, 1015, 52, 480, '0W-30', 3.25, 92, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.benzin('1.6 VTi', 'EC5-EL', 2013, 2018, 1587, 115, 150, 50, 4427, 1748, 1466, 145, 1090, 55, 500, '5W-30', 3.25, 92, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.dizel('1.6 HDi', 'BHY', 2013, 2018, 1560, 92, 230, 50, 4427, 1748, 1466, 145, 1090, 68, 620, '0W-30', 3.75, 90, '185/65 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RD-EL', 2019, 2025, 1499, 100, 250, 48, 4427, 1748, 1466, 145, 1105, 70, 660, '0W-20', 4.0, 90, '185/65 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('citroen-c5', 'Citroën', 'C5', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 THP', '5FV-C5', 2009, 2016, 1598, 156, 240, 71, 4779, 1860, 1458, 145, 1480, 65, 580, '5W-30', 4.25, 98, '225/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 e-HDi', '9HR-C5', 2008, 2017, 1560, 115, 270, 71, 4779, 1860, 1458, 145, 1495, 72, 660, '5W-30', 3.75, 90, '225/60 R16', 2.4, 2.3, [TrEcuLibrary.siemensSid807, TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('2.0 HDi', 'RHH-C5', 2005, 2016, 1997, 163, 340, 71, 4779, 1860, 1458, 145, 1605, 75, 700, '5W-30', 5.25, 90, '225/55 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('citroen-c5-aircross', 'Citroën', 'C5 Aircross', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 PureTech', '5G06', 2019, 2025, 1598, 180, 250, 53, 4500, 1840, 1670, 230, 1430, 68, 620, '0W-30', 4.25, 98, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.hibrit('1.2 Hybrid 136', 'EB2-C5A-HYB', 2024, 2026, 1199, 136, 230, 53, 4500, 1840, 1670, 230, 1530, 60, 540, '0W-20', 3.5, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-C5', 2019, 2026, 1499, 130, 300, 53, 4500, 1840, 1670, 230, 1465, 70, 680, '0W-20', 4.0, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('citroen-xsara', 'Citroën', 'Xsara', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'TU5JP4-XSR', 1998, 2006, 1587, 109, 147, 54, 4188, 1705, 1405, 140, 1140, 52, 460, '10W-40', 3.25, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.boschMe745, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.4 HDi', '8HX-XSR', 2003, 2006, 1398, 68, 160, 54, 4188, 1705, 1405, 140, 1155, 62, 540, '5W-30', 3.75, 90, '185/65 R14', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.0 HDi', 'RHY-XSR', 2000, 2006, 1997, 90, 205, 54, 4188, 1705, 1405, 140, 1215, 70, 620, '5W-40', 4.5, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('citroen-saxo', 'Citroën', 'Saxo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4i', 'TU3JP-SXO', 1998, 2004, 1360, 75, 111, 45, 3718, 1595, 1360, 140, 865, 45, 400, '10W-40', 3.0, 90, '165/65 R14', 2.1, 2.0, [TrEcuLibrary.boschMe745, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 VTS', 'TU5J4-SXO', 1998, 2004, 1587, 118, 145, 45, 3737, 1620, 1360, 130, 935, 50, 440, '10W-40', 3.25, 90, '195/45 R15', 2.1, 2.0, [TrEcuLibrary.boschMe745, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('citroen-c2', 'Citroën', 'C2', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4i', 'TU3JP-C2', 2004, 2009, 1360, 75, 118, 41, 3666, 1659, 1461, 135, 955, 48, 420, '10W-40', 3.0, 90, '185/55 R15', 2.2, 2.1, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.benzin('1.6 VTS', 'TU5JP4S-C2', 2005, 2009, 1587, 125, 143, 41, 3666, 1659, 1461, 130, 1045, 52, 460, '5W-40', 3.25, 90, '195/45 R16', 2.2, 2.1, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.dizel('1.4 HDi', '8HX-C2', 2004, 2009, 1398, 68, 160, 41, 3666, 1659, 1461, 135, 995, 60, 540, '5W-30', 3.75, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('citroen-berlingo', 'Citroën', 'Berlingo', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.4i', 'TU3JP-BRL', 2003, 2009, 1360, 75, 118, 55, 4137, 1724, 1810, 160, 1170, 52, 460, '10W-40', 3.0, 90, '185/65 R15', 2.3, 2.5, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.dizel('1.6 HDi', '9HX-BRL', 2005, 2018, 1560, 92, 230, 60, 4380, 1810, 1801, 160, 1410, 70, 640, '5W-30', 3.75, 90, '205/65 R15', 2.4, 2.7, [TrEcuLibrary.boschEdc16C34, TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-BRL', 2019, 2026, 1499, 130, 300, 50, 4403, 1848, 1844, 160, 1460, 70, 680, '0W-20', 4.0, 90, '205/60 R16', 2.4, 2.6, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('citroen-nemo', 'Citroën', 'Nemo', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.4i', 'TU3JP-NMO', 2008, 2013, 1360, 75, 118, 45, 3959, 1716, 1721, 165, 1085, 50, 440, '10W-40', 3.0, 90, '185/65 R15', 2.3, 2.4, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.dizel('1.4 HDi', '8HS-NMO', 2008, 2013, 1398, 68, 160, 45, 3959, 1716, 1721, 165, 1170, 62, 560, '5W-30', 3.75, 90, '185/65 R15', 2.4, 2.5, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.3 HDi', 'FHZ', 2010, 2018, 1248, 75, 190, 45, 3959, 1716, 1721, 165, 1190, 65, 600, '5W-30', 3.2, 90, '185/65 R15', 2.4, 2.5, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('citroen-jumpy', 'Citroën', 'Jumpy', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.6 HDi', '9HU-JPY', 2008, 2016, 1560, 90, 180, 80, 4805, 1895, 1942, 165, 1720, 75, 680, '5W-30', 3.8, 90, '215/60 R16', 2.6, 2.8, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.0 HDi', 'RHR-JPY', 2008, 2016, 1997, 136, 320, 80, 5135, 1895, 1942, 165, 1765, 80, 720, '5W-30', 5.25, 90, '215/60 R16', 2.6, 2.8, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.0 BlueHDi', 'DW10-JPY', 2017, 2026, 1997, 145, 340, 69, 4959, 1920, 1895, 165, 1775, 80, 740, '0W-30', 6.1, 90, '215/65 R16', 2.7, 2.9, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('citroen-jumper', 'Citroën', 'Jumper', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 HDi', '4HH-JMP', 2008, 2016, 2198, 130, 320, 90, 5998, 2050, 2524, 185, 2040, 95, 840, '5W-30', 6.2, 90, '215/75 R16', 4.1, 4.5, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('2.2 BlueHDi', 'DW12-JMP', 2017, 2026, 2179, 140, 340, 90, 5998, 2050, 2524, 185, 2090, 95, 850, '0W-30', 6.0, 90, '215/75 R16', 4.2, 4.6, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.commercialDieselEdc17]),
    ]),

    // ======================= PEUGEOT =======================
    CatalogBuilders.model('peugeot-206', 'Peugeot', '206', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 8V', 'TU3JP-206', 1999, 2011, 1360, 75, 118, 50, 3835, 1652, 1428, 140, 950, 48, 420, '10W-40', 3.0, 90, '175/65 R14', 2.1, 2.1, [TrEcuLibrary.boschMe745, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V', 'TU5JP4', 2000, 2009, 1587, 109, 147, 50, 3835, 1652, 1428, 140, 1025, 52, 460, '5W-40', 3.25, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.dizel('1.4 HDi', '8HZ', 2002, 2011, 1398, 68, 160, 50, 3835, 1652, 1428, 140, 1020, 62, 540, '5W-30', 3.75, 90, '175/65 R14', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('peugeot-207', 'Peugeot', '207', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 VTi', '8FS-207', 2006, 2013, 1397, 95, 136, 50, 4045, 1748, 1472, 140, 1140, 52, 470, '5W-30', 4.2, 95, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('1.6 VTi', '5FS-207', 2007, 2013, 1598, 120, 160, 50, 4045, 1748, 1472, 140, 1185, 55, 500, '5W-30', 4.2, 95, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.dizel('1.4 HDi', '8HR-207', 2006, 2013, 1398, 68, 160, 50, 4045, 1748, 1472, 140, 1170, 62, 560, '5W-30', 3.75, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.6 HDi', '9HX-207', 2006, 2013, 1560, 92, 230, 50, 4045, 1748, 1472, 140, 1210, 65, 600, '5W-30', 3.75, 90, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.boschEdc16C34, TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-208', 'Peugeot', '208', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 VTi', 'HMZ-208', 2013, 2018, 1199, 82, 118, 50, 3973, 1739, 1460, 138, 975, 50, 460, '0W-30', 3.25, 92, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.benzin('1.2 PureTech', 'EB2ADTS-208', 2015, 2026, 1199, 100, 205, 44, 4055, 1745, 1430, 138, 1090, 60, 540, '0W-20', 3.5, 93, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 HDi', '8HR-208', 2013, 2015, 1398, 68, 160, 50, 3962, 1739, 1460, 138, 1050, 62, 560, '5W-30', 3.75, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.6 HDi', 'BHY-208', 2013, 2018, 1560, 92, 230, 50, 3973, 1739, 1460, 138, 1090, 68, 620, '0W-30', 3.75, 90, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-208', 2018, 2023, 1499, 100, 250, 41, 4055, 1745, 1430, 138, 1150, 70, 660, '0W-20', 4.0, 90, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.elektrik('e-208 (50 kWh)', 'PEU-E208', 2022, 2026, 136, 260, 4055, 1745, 1430, 138, 1455, 42, '205/45 R17', 2.5, 2.4, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('peugeot-301', 'Peugeot', '301', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 VTi', 'HMZ-301', 2013, 2016, 1199, 72, 110, 50, 4442, 1748, 1466, 145, 980, 50, 460, '5W-30', 3.25, 92, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.benzin('1.2 PureTech', 'EB2-301', 2016, 2023, 1199, 82, 118, 50, 4442, 1748, 1466, 145, 1015, 52, 480, '0W-30', 3.25, 92, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.dizel('1.6 HDi', 'BHY-301', 2013, 2018, 1560, 92, 230, 50, 4442, 1748, 1466, 145, 1090, 68, 620, '0W-30', 3.75, 90, '185/65 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-301', 2019, 2025, 1499, 100, 250, 48, 4442, 1748, 1466, 145, 1105, 70, 660, '0W-20', 4.0, 90, '185/65 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-307', 'Peugeot', '307', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'TU5JP4-307', 2002, 2008, 1587, 110, 147, 60, 4212, 1757, 1510, 140, 1210, 55, 480, '5W-40', 3.25, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.dizel('1.4 HDi', '8HZ-307', 2002, 2006, 1398, 68, 160, 60, 4202, 1746, 1510, 140, 1215, 62, 560, '5W-30', 3.75, 90, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.6 HDi', '9HX-307', 2004, 2008, 1560, 110, 240, 60, 4212, 1757, 1510, 140, 1295, 70, 620, '5W-30', 3.75, 90, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('peugeot-308', 'Peugeot', '308', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 VTi', '5FS-308', 2008, 2013, 1598, 120, 160, 60, 4276, 1815, 1498, 138, 1265, 55, 500, '5W-30', 4.25, 95, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('1.6 THP', '5FV-308', 2008, 2015, 1598, 156, 240, 60, 4276, 1815, 1498, 138, 1310, 60, 540, '5W-30', 4.25, 98, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.2 PureTech', 'EB2ADTS', 2015, 2026, 1199, 130, 230, 52, 4367, 1852, 1441, 138, 1280, 62, 580, '0W-20', 3.5, 93, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 HDi', '9HR-308', 2008, 2018, 1560, 115, 270, 53, 4253, 1804, 1457, 138, 1295, 70, 640, '0W-30', 3.75, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-308', 2018, 2026, 1499, 130, 300, 52, 4367, 1852, 1441, 138, 1345, 70, 680, '0W-20', 4.0, 90, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-408', 'Peugeot', '408', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2ADTS-408', 2023, 2026, 1199, 130, 230, 52, 4687, 1848, 1478, 189, 1467, 65, 600, '0W-20', 3.5, 93, '205/55 R19', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.hibrit('1.2 Hybrid 136', 'EB2-408-HYB', 2024, 2026, 1199, 136, 230, 52, 4687, 1848, 1478, 189, 1544, 60, 540, '0W-20', 3.5, 90, '205/55 R19', 2.4, 2.4, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('peugeot-407', 'Peugeot', '407', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 VTi', '6FY-407', 2005, 2010, 1749, 125, 163, 66, 4676, 1811, 1445, 140, 1380, 60, 520, '5W-40', 4.25, 92, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.benzin('2.0 16V', 'EW10A-407', 2005, 2010, 1997, 140, 200, 66, 4676, 1811, 1445, 140, 1415, 60, 540, '5W-40', 4.25, 92, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMe745]),
      CatalogBuilders.dizel('1.6 HDi', '9HZ-407', 2005, 2011, 1560, 110, 240, 66, 4676, 1811, 1445, 140, 1425, 70, 640, '5W-30', 3.75, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.0 HDi', 'RHR-407', 2005, 2011, 1997, 136, 320, 66, 4676, 1811, 1445, 140, 1505, 75, 700, '5W-30', 5.25, 90, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc16C34]),
    ]),
    CatalogBuilders.model('peugeot-508', 'Peugeot', '508', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 THP', '5FV-508', 2011, 2018, 1598, 156, 240, 72, 4830, 1828, 1456, 145, 1410, 65, 580, '5W-30', 4.25, 98, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.6 PureTech', 'EP6-508', 2019, 2025, 1598, 180, 250, 62, 4750, 1859, 1403, 145, 1420, 65, 580, '0W-30', 4.25, 98, '235/45 R18', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 HDi', '9HR-508', 2011, 2018, 1560, 115, 270, 72, 4830, 1828, 1456, 145, 1425, 72, 660, '0W-30', 3.75, 90, '215/60 R16', 2.4, 2.3, [TrEcuLibrary.siemensSid807, TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-508', 2018, 2025, 1499, 130, 300, 55, 4750, 1859, 1403, 145, 1495, 72, 680, '0W-20', 4.0, 90, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('2.0 HDi', 'RHH-508', 2011, 2022, 1997, 163, 340, 72, 4830, 1828, 1456, 145, 1545, 75, 700, '5W-30', 5.25, 90, '235/45 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-2008', 'Peugeot', '2008', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2-2008', 2014, 2026, 1199, 130, 230, 44, 4304, 1770, 1550, 170, 1205, 62, 580, '0W-20', 3.5, 93, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 e-HDi', '9HP-2008', 2014, 2018, 1560, 115, 270, 50, 4159, 1739, 1556, 165, 1180, 68, 620, '0W-30', 3.75, 90, '205/50 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-2008', 2018, 2025, 1499, 130, 300, 41, 4304, 1770, 1550, 170, 1275, 70, 680, '0W-20', 4.0, 90, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.elektrik('e-2008 (54 kWh)', 'PEU-E2008', 2022, 2026, 156, 260, 4304, 1770, 1550, 170, 1548, 42, '215/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('peugeot-3008', 'Peugeot', '3008', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2-3008', 2017, 2024, 1199, 130, 230, 53, 4447, 1841, 1624, 219, 1320, 65, 580, '0W-20', 3.5, 93, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.6 PureTech', 'EP6FADTX', 2017, 2024, 1598, 180, 250, 53, 4447, 1841, 1624, 219, 1430, 68, 620, '0W-30', 4.25, 98, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 HDi', '9HR-3008', 2010, 2016, 1560, 115, 270, 60, 4365, 1837, 1639, 185, 1425, 70, 640, '5W-30', 3.75, 90, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.siemensSid807, TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.6 BlueHDi', 'BHZ-3008', 2016, 2018, 1560, 120, 300, 53, 4447, 1841, 1624, 219, 1390, 70, 660, '0W-30', 3.75, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-3008', 2018, 2025, 1499, 130, 300, 53, 4447, 1841, 1624, 219, 1430, 70, 680, '0W-20', 4.0, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.hibrit('1.2 Hybrid 136', 'EB2-HYB3008', 2024, 2026, 1199, 136, 230, 55, 4542, 1895, 1641, 198, 1573, 60, 540, '0W-20', 3.5, 90, '235/55 R19', 2.5, 2.4, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('peugeot-5008', 'Peugeot', '5008', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 PureTech', 'EP6-5008', 2017, 2025, 1598, 180, 250, 56, 4641, 1844, 1646, 236, 1490, 68, 620, '0W-30', 4.25, 98, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 BlueHDi', 'BHZ-5008', 2017, 2018, 1560, 120, 300, 56, 4641, 1844, 1646, 236, 1465, 70, 660, '0W-30', 3.75, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-5008', 2018, 2025, 1499, 130, 300, 56, 4641, 1844, 1646, 236, 1505, 70, 680, '0W-20', 4.0, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.hibrit('1.2 Hybrid 136', 'EB2-HYB5008', 2024, 2026, 1199, 136, 230, 55, 4791, 1895, 1694, 202, 1680, 60, 540, '0W-20', 3.5, 90, '235/55 R19', 2.5, 2.4, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('peugeot-rifter', 'Peugeot', 'Rifter', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-RFT', 2019, 2026, 1499, 130, 300, 50, 4403, 1848, 1879, 180, 1435, 70, 680, '0W-20', 4.0, 90, '215/60 R17', 2.4, 2.6, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-partner', 'Peugeot', 'Partner Tepee', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.6 HDi', '9HL-PRT', 2008, 2019, 1560, 115, 240, 60, 4380, 1810, 1801, 160, 1420, 70, 640, '5W-30', 3.75, 90, '215/55 R16', 2.4, 2.7, [TrEcuLibrary.boschEdc16C34, TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.6 BlueHDi', 'BHY-PRT', 2016, 2019, 1560, 100, 254, 60, 4380, 1810, 1801, 160, 1435, 70, 640, '0W-30', 3.75, 90, '205/65 R15', 2.4, 2.7, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-partner-van', 'Peugeot', 'Partner Van', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.9 D', 'WJY-PRT', 2000, 2008, 1868, 71, 125, 55, 4137, 1724, 1810, 160, 1245, 70, 620, '10W-40', 4.75, 90, '185/65 R15', 2.4, 2.7, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.6 HDi', '9HX-PRTV', 2006, 2019, 1560, 92, 230, 60, 4380, 1810, 1801, 160, 1380, 70, 640, '5W-30', 3.75, 90, '195/65 R15', 2.4, 2.8, [TrEcuLibrary.boschEdc16C34, TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RD-PRTV', 2019, 2026, 1499, 100, 250, 50, 4403, 1848, 1844, 160, 1390, 70, 660, '0W-20', 4.0, 90, '205/60 R16', 2.4, 2.8, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-bipper', 'Peugeot', 'Bipper', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.4i', 'TU3JP-BPR', 2008, 2013, 1360, 75, 118, 45, 3959, 1716, 1721, 165, 1085, 50, 440, '10W-40', 3.0, 90, '185/65 R15', 2.3, 2.4, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.dizel('1.4 HDi', '8HS-BPR', 2008, 2013, 1398, 68, 160, 45, 3959, 1716, 1721, 165, 1170, 62, 560, '5W-30', 3.75, 90, '185/65 R15', 2.4, 2.5, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.3 HDi', 'FHZ-BPR', 2011, 2017, 1248, 75, 190, 45, 3959, 1716, 1721, 165, 1190, 65, 600, '5W-30', 3.2, 90, '185/65 R15', 2.4, 2.5, [TrEcuLibrary.marelliMjd6F3]),
    ]),
    CatalogBuilders.model('peugeot-boxer', 'Peugeot', 'Boxer', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 HDi', '4HH-BXR', 2007, 2016, 2198, 130, 320, 90, 5998, 2050, 2524, 185, 2040, 95, 840, '5W-30', 6.2, 90, '215/75 R16', 4.1, 4.5, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('2.2 BlueHDi', 'DW12-BXR', 2017, 2026, 2179, 140, 340, 90, 5998, 2050, 2524, 185, 2090, 95, 850, '0W-30', 6.0, 90, '215/75 R16', 4.2, 4.6, [TrEcuLibrary.boschEdc17C60, TrEcuLibrary.commercialDieselEdc17]),
    ]),
    CatalogBuilders.model('peugeot-expert', 'Peugeot', 'Expert', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.6 HDi', '9HU-EXP', 2008, 2016, 1560, 90, 180, 80, 4805, 1895, 1942, 165, 1720, 75, 680, '5W-30', 3.8, 90, '215/60 R16', 2.6, 2.8, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-EXP', 2018, 2024, 1499, 120, 300, 69, 4959, 1920, 1895, 165, 1685, 72, 680, '0W-20', 4.0, 90, '215/65 R16', 2.7, 2.9, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('2.0 BlueHDi', 'DW10-EXP', 2017, 2026, 1997, 145, 340, 69, 4959, 1920, 1895, 165, 1785, 80, 740, '0W-30', 6.1, 90, '215/65 R16', 2.7, 2.9, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('peugeot-traveller', 'Peugeot', 'Traveller', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5RC-TRV', 2018, 2024, 1499, 120, 300, 69, 4956, 1920, 1890, 165, 1710, 72, 680, '0W-20', 4.0, 90, '215/65 R16', 2.7, 2.9, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('2.0 BlueHDi', 'DW10-TRV', 2017, 2026, 1997, 180, 400, 69, 5309, 1920, 1890, 165, 1835, 80, 740, '0W-30', 6.1, 90, '225/55 R17', 2.7, 2.9, [TrEcuLibrary.boschEdc17C60]),
    ]),

    // ======================= DS AUTOMOBILES =======================
    CatalogBuilders.model('ds-3', 'DS Automobiles', 'DS 3', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2-DS3', 2016, 2025, 1199, 130, 230, 44, 4118, 1791, 1534, 170, 1205, 62, 560, '0W-20', 3.5, 93, '215/55 R18', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-DS3', 2018, 2025, 1499, 130, 300, 41, 4118, 1791, 1534, 170, 1275, 70, 660, '0W-20', 4.0, 90, '215/55 R18', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.elektrik('E-Tense (54 kWh)', 'DS3-EV', 2023, 2026, 156, 260, 4118, 1791, 1534, 170, 1550, 42, '215/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('ds-4', 'DS Automobiles', 'DS 4', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 PureTech', 'EB2-DS4', 2021, 2026, 1199, 130, 230, 52, 4400, 1830, 1470, 145, 1353, 62, 560, '0W-20', 3.5, 93, '205/55 R19', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.6 PureTech', 'EP6-DS4', 2015, 2025, 1598, 180, 250, 52, 4400, 1830, 1470, 145, 1425, 65, 600, '0W-30', 4.25, 98, '205/55 R19', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 BlueHDi', 'BHY-DS4', 2015, 2018, 1560, 120, 300, 60, 4284, 1810, 1529, 145, 1365, 70, 640, '0W-30', 3.75, 90, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-DS4', 2021, 2026, 1499, 130, 300, 52, 4400, 1830, 1470, 145, 1419, 70, 680, '0W-20', 4.0, 90, '205/55 R19', 2.4, 2.3, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('ds-7', 'DS Automobiles', 'DS 7', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 PureTech 180', 'EP6-DS7-180', 2018, 2024, 1598, 180, 250, 62, 4573, 1906, 1625, 190, 1485, 68, 620, '0W-30', 4.25, 98, '235/50 R19', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.6 PureTech 225', 'EP6-DS7', 2018, 2026, 1598, 225, 300, 62, 4573, 1906, 1625, 190, 1510, 68, 620, '0W-30', 4.25, 98, '235/45 R20', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.5 BlueHDi', 'DV5-DS7', 2018, 2026, 1499, 130, 300, 55, 4573, 1906, 1625, 190, 1495, 70, 680, '0W-20', 4.0, 90, '235/50 R19', 2.5, 2.4, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('ds-9', 'DS Automobiles', 'DS 9', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 PureTech 225', 'EP6-DS9', 2021, 2026, 1598, 225, 300, 60, 4934, 1855, 1460, 140, 1590, 68, 620, '0W-30', 4.25, 98, '235/45 R19', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.hibrit('1.6 E-Tense 250', 'EP6-DS9-HYB', 2022, 2026, 1598, 250, 360, 42, 4934, 1855, 1460, 140, 1839, 65, 580, '0W-30', 4.25, 95, '235/45 R19', 2.5, 2.4, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),

    // ======================= MASERATI & IVECO =======================
    CatalogBuilders.model('maserati-ghibli', 'Maserati', 'Ghibli', 'Binek Otomobil', [
      CatalogBuilders.hibrit('2.0 MHEV GT', 'M156-GHB-HYB', 2021, 2024, 1995, 330, 450, 70, 4971, 1945, 1461, 135, 1950, 80, 720, '0W-30', 5.2, 92, '235/50 R18', 2.4, 2.5, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('3.0 V6 Diesel', 'A630-MAS', 2014, 2020, 2987, 275, 600, 70, 4971, 1945, 1461, 135, 1875, 95, 850, '5W-30', 8.2, 92, '245/45 R19', 2.4, 2.5, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('maserati-levante', 'Maserati', 'Levante', 'SUV / Crossover', [
      CatalogBuilders.hibrit('2.0 MHEV GT AWD', 'M156-LVT-HYB', 2021, 2024, 1995, 330, 450, 80, 5005, 1981, 1693, 207, 2165, 80, 720, '0W-30', 5.2, 92, '265/50 R19', 2.5, 2.6, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('3.0 V6 Diesel AWD', 'A630-LVT', 2017, 2021, 2987, 275, 600, 80, 5005, 1981, 1693, 207, 2205, 95, 850, '5W-30', 8.2, 92, '265/50 R19', 2.5, 2.6, [TrEcuLibrary.boschEdc17C69]),
    ]),
    CatalogBuilders.model('maserati-grecale', 'Maserati', 'Grecale', 'SUV / Crossover', [
      CatalogBuilders.hibrit('2.0 MHEV GT', 'M182-GRC-HYB', 2023, 2026, 1995, 300, 450, 64, 4846, 1948, 1670, 190, 1870, 75, 680, '0W-30', 5.2, 92, '255/50 R19', 2.4, 2.5, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
      CatalogBuilders.hibrit('2.0 MHEV Modena', 'M182-GRC-MDN', 2023, 2026, 1995, 330, 450, 64, 4846, 1948, 1670, 190, 1895, 75, 680, '0W-30', 5.2, 92, '255/45 R20', 2.5, 2.5, [TrEcuLibrary.boschMe7910, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('iveco-daily', 'Iveco', 'Daily', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.3 HPI', 'F1AE-IVC23', 2006, 2026, 2287, 156, 380, 100, 5963, 2010, 2660, 185, 2290, 100, 880, '5W-30', 6.5, 90, '225/65 R16', 4.3, 4.7, [TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('3.0 HPT', 'F1CE-IVC30', 2006, 2026, 2998, 210, 470, 100, 7128, 2010, 2700, 185, 2450, 105, 900, '5W-30', 7.6, 90, '195/75 R16', 4.5, 4.9, [TrEcuLibrary.commercialDieselEdc17]),
    ]),
  ];
}
