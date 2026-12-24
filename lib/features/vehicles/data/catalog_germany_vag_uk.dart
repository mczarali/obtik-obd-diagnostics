import '../models/vehicle_catalog_models.dart';
import 'catalog_builders.dart';
import 'tr_ecu_library.dart';

/// Almanya, VAG Grubu, İngiltere ve İskandinavya markalarının
/// her model ve motor seçeneği ayrı listelenmiş Türkiye kataloğu.
class CatalogGermanyVagUk {
  static final List<CatalogModelEntry> entries = [
    // ======================= VOLKSWAGEN =======================
    CatalogBuilders.model('vw-polo', 'Volkswagen', 'Polo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 MPI', 'CGPA-PLO', 2009, 2015, 1198, 70, 112, 45, 3970, 1682, 1462, 140, 1067, 52, 460, '5W-40', 2.8, 90, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.4 MPI', 'CGGB', 2001, 2014, 1390, 85, 132, 45, 3970, 1682, 1462, 140, 1090, 52, 470, '5W-40', 3.2, 90, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.simosLegacy, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.0 MPI', 'CHYB', 2015, 2022, 999, 75, 95, 40, 4053, 1751, 1446, 135, 1105, 52, 470, '5W-30', 3.4, 90, '185/70 R14', 2.2, 2.1, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('1.0 TSI', 'DLAB-PLO', 2018, 2026, 999, 95, 175, 40, 4074, 1751, 1451, 135, 1140, 55, 500, '0W-20', 4.0, 91, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.2 TSI', 'CJZC', 2011, 2018, 1197, 90, 160, 45, 3972, 1682, 1453, 140, 1110, 55, 500, '5W-30', 3.8, 91, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI GTI', 'CAVD-PLO', 2010, 2015, 1390, 180, 250, 45, 3976, 1682, 1452, 135, 1269, 60, 540, '5W-30', 3.6, 93, '215/40 R17', 2.4, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 TDI', 'CUSB', 2014, 2018, 1422, 90, 230, 45, 3972, 1682, 1453, 140, 1165, 60, 550, '5W-30', 4.3, 90, '185/60 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('1.6 TDI', 'CAYA-PLO', 2010, 2020, 1598, 95, 250, 45, 4053, 1751, 1446, 140, 1215, 65, 600, '5W-30', 4.6, 90, '185/65 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-golf', 'Volkswagen', 'Golf', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI (Atmosferik)', 'BSE', 1998, 2012, 1595, 102, 148, 55, 4204, 1759, 1485, 140, 1185, 52, 470, '5W-40', 4.5, 90, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.simosLegacy, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.0 TSI', 'CHZD-GLF', 2016, 2020, 999, 115, 200, 50, 4258, 1790, 1492, 140, 1215, 60, 540, '0W-20', 4.0, 91, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.0 eTSI', 'DLAA-GLF', 2020, 2024, 999, 110, 200, 45, 4284, 1789, 1491, 138, 1275, 60, 560, '0W-20', 4.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.2 TSI', 'CJZA', 2012, 2017, 1197, 110, 175, 50, 4255, 1799, 1452, 140, 1210, 55, 500, '5W-30', 4.0, 91, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CZCA', 2008, 2018, 1395, 125, 200, 50, 4255, 1799, 1452, 140, 1250, 60, 560, '5W-30', 4.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI', 'DADA-GLF', 2019, 2024, 1498, 150, 250, 50, 4284, 1789, 1491, 138, 1300, 62, 580, '0W-20', 4.3, 93, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 eTSI', 'DPCA-GLF', 2020, 2026, 1498, 150, 250, 50, 4284, 1789, 1491, 138, 1345, 65, 600, '0W-20', 4.3, 93, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'CLHA', 2009, 2020, 1598, 110, 250, 50, 4255, 1799, 1452, 140, 1295, 65, 620, '5W-30', 4.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'CRLB', 2009, 2024, 1968, 150, 340, 50, 4258, 1799, 1452, 140, 1395, 70, 660, '5W-30', 4.7, 90, '225/45 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 GTD', 'CUNA-GTD', 2014, 2024, 1968, 184, 380, 50, 4268, 1799, 1442, 135, 1425, 70, 680, '5W-30', 4.7, 91, '225/40 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-jetta', 'Volkswagen', 'Jetta', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'BGU-JTT', 2006, 2011, 1595, 102, 148, 55, 4554, 1781, 1459, 140, 1290, 55, 480, '5W-40', 4.5, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.2 TSI', 'CBZB-JTT', 2011, 2018, 1197, 105, 175, 55, 4644, 1778, 1482, 140, 1295, 58, 520, '5W-30', 3.9, 91, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CAXA', 2008, 2018, 1390, 122, 200, 55, 4644, 1778, 1482, 140, 1335, 60, 540, '5W-30', 3.6, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'CAYC', 2009, 2018, 1598, 105, 250, 55, 4644, 1778, 1482, 140, 1395, 68, 620, '5W-30', 4.3, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-bora', 'Volkswagen', 'Bora', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 8V', 'AKL-BRA', 1999, 2002, 1595, 101, 145, 55, 4376, 1735, 1446, 140, 1190, 55, 480, '10W-40', 4.5, 90, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.simosLegacy, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 16V', 'AZD-BRA', 2000, 2005, 1598, 105, 148, 55, 4376, 1735, 1446, 140, 1210, 55, 480, '5W-40', 3.5, 90, '195/65 R15', 2.2, 2.1, [TrEcuLibrary.simosLegacy, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.9 TDI', 'ALH-BRA', 1999, 2005, 1896, 110, 235, 55, 4376, 1735, 1446, 140, 1295, 70, 620, '5W-40', 4.5, 90, '195/65 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46, TrEcuLibrary.legacyIso9141]),
    ]),
    CatalogBuilders.model('vw-passat', 'Volkswagen', 'Passat', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'ALZ-PST', 1998, 2005, 1595, 102, 148, 62, 4703, 1746, 1462, 140, 1345, 60, 520, '5W-40', 3.5, 90, '195/65 R15', 2.2, 2.2, [TrEcuLibrary.simosLegacy, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('1.6 FSI', 'BLF-PST', 2005, 2008, 1598, 115, 155, 70, 4765, 1820, 1472, 140, 1380, 60, 540, '5W-30', 3.6, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('1.8 T', 'AWT-PST', 1998, 2005, 1781, 150, 210, 62, 4703, 1746, 1462, 140, 1395, 62, 540, '5W-40', 3.9, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17, TrEcuLibrary.legacyIso9141], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CZDA-PST', 2008, 2019, 1395, 150, 250, 66, 4767, 1832, 1456, 145, 1420, 62, 560, '5W-30', 4.0, 92, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI', 'DADA', 2019, 2024, 1498, 150, 250, 66, 4775, 1832, 1483, 145, 1445, 65, 600, '0W-20', 4.3, 93, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.9 TDI', 'AVF-PST', 1998, 2010, 1896, 130, 310, 62, 4703, 1746, 1462, 140, 1465, 75, 680, '5W-40', 3.8, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.6 TDI', 'DCXA', 2010, 2021, 1598, 120, 250, 66, 4767, 1832, 1456, 145, 1460, 70, 660, '5W-30', 4.6, 90, '215/60 R16', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'DFGA-PST', 2005, 2024, 1968, 150, 340, 66, 4775, 1832, 1483, 145, 1525, 74, 680, '5W-30', 4.7, 90, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-passat-variant', 'Volkswagen', 'Passat Variant', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 eTSI', 'DXDB-VAR', 2024, 2026, 1498, 150, 250, 66, 4917, 1849, 1506, 145, 1575, 68, 620, '0W-20', 4.3, 93, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CZDA-VAR', 2015, 2019, 1395, 125, 200, 59, 4767, 1832, 1477, 145, 1465, 62, 560, '5W-30', 4.0, 92, '215/60 R16', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DCXA-VAR', 2011, 2021, 1598, 120, 250, 66, 4767, 1832, 1477, 145, 1505, 70, 660, '5W-30', 4.6, 90, '215/60 R16', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'DFGA-VAR', 2011, 2026, 1968, 150, 360, 66, 4917, 1849, 1506, 145, 1660, 74, 680, '0W-30', 5.5, 90, '235/45 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-cc', 'Volkswagen', 'CC', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 TSI', 'CTHD-CC', 2009, 2017, 1390, 160, 240, 70, 4802, 1855, 1417, 138, 1510, 65, 580, '5W-30', 3.6, 92, '235/45 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.8 TSI', 'CDAA-CC', 2009, 2014, 1798, 160, 250, 70, 4799, 1855, 1417, 138, 1530, 65, 580, '5W-30', 4.6, 92, '235/45 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI', 'CFFB-CC', 2009, 2017, 1968, 140, 320, 70, 4802, 1855, 1417, 138, 1575, 74, 680, '5W-30', 4.3, 90, '235/45 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-arteon', 'Volkswagen', 'Arteon', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 TSI', 'DADA-ART', 2018, 2025, 1498, 150, 250, 66, 4862, 1871, 1450, 138, 1545, 65, 600, '0W-20', 4.3, 93, '245/45 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 TSI 4MOTION', 'DNFE-ART', 2018, 2024, 1984, 280, 400, 66, 4862, 1871, 1450, 138, 1715, 70, 640, '0W-30', 5.7, 94, '245/40 R19', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI', 'CUAA-ART', 2017, 2024, 1968, 190, 400, 66, 4862, 1871, 1450, 138, 1650, 74, 680, '0W-30', 5.5, 90, '245/45 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-scirocco', 'Volkswagen', 'Scirocco', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 TSI', 'CAVD-SCR', 2009, 2017, 1390, 160, 240, 55, 4256, 1810, 1404, 130, 1345, 60, 540, '5W-30', 3.6, 93, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 TSI', 'CCZB-SCR', 2009, 2017, 1984, 210, 280, 55, 4256, 1810, 1404, 130, 1395, 65, 580, '5W-30', 4.6, 93, '235/40 R18', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('vw-beetle', 'Volkswagen', 'Beetle', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 TSI', 'CBZB-BTL', 2012, 2018, 1197, 105, 175, 55, 4278, 1808, 1486, 140, 1274, 60, 540, '5W-30', 3.9, 91, '215/60 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CZDA-BTL', 2013, 2018, 1395, 150, 240, 55, 4278, 1808, 1486, 140, 1345, 62, 560, '5W-30', 4.0, 92, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('vw-tiguan', 'Volkswagen', 'Tiguan', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.4 TSI', 'CZDA-TGN', 2009, 2019, 1395, 150, 250, 58, 4486, 1839, 1632, 189, 1490, 65, 580, '5W-30', 4.0, 92, '215/65 R17', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI', 'DPCA', 2019, 2024, 1498, 150, 250, 58, 4509, 1839, 1675, 189, 1525, 65, 600, '0W-20', 4.3, 93, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 eTSI', 'DXDB-TGN', 2024, 2026, 1498, 150, 250, 55, 4539, 1842, 1658, 189, 1585, 68, 620, '0W-20', 4.3, 93, '235/55 R18', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DGTE-TGN', 2016, 2020, 1598, 115, 280, 58, 4486, 1839, 1654, 189, 1565, 70, 660, '5W-30', 4.7, 90, '215/65 R17', 2.4, 2.4, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI 4MOTION', 'DFGA', 2009, 2026, 1968, 150, 360, 60, 4539, 1842, 1675, 199, 1695, 74, 700, '0W-30', 5.5, 90, '235/55 R18', 2.5, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-troc', 'Volkswagen', 'T-Roc', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 TSI', 'DADA-TRC', 2018, 2026, 1498, 150, 250, 50, 4236, 1819, 1573, 161, 1345, 62, 580, '0W-20', 4.3, 93, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('vw-taigo', 'Volkswagen', 'Taigo', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 TSI', 'DLAB-TGO', 2022, 2026, 999, 110, 200, 40, 4266, 1757, 1515, 180, 1242, 55, 500, '0W-20', 4.0, 91, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI', 'DPCA-TGO', 2022, 2026, 1498, 150, 250, 40, 4266, 1757, 1515, 180, 1304, 60, 560, '0W-20', 4.3, 92, '215/45 R18', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('vw-tcross', 'Volkswagen', 'T-Cross', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 TSI', 'CHZL-TCR', 2019, 2026, 999, 115, 200, 40, 4108, 1760, 1584, 180, 1250, 55, 500, '0W-20', 4.0, 91, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('vw-touareg', 'Volkswagen', 'Touareg', 'SUV / Crossover', [
      CatalogBuilders.dizel('3.0 V6 TDI 4MOTION', 'DEND-TRG', 2005, 2026, 2967, 286, 600, 75, 4878, 1984, 1717, 215, 2070, 95, 850, '5W-30', 6.1, 90, '255/55 R19', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-caddy', 'Volkswagen', 'Caddy', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.9 TDI', 'BJB-CDY', 2004, 2010, 1896, 105, 250, 60, 4405, 1794, 1833, 155, 1465, 70, 640, '5W-40', 3.8, 90, '195/65 R15', 2.4, 2.6, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('1.6 TDI', 'CAYD-CDY', 2010, 2015, 1598, 102, 250, 60, 4406, 1794, 1823, 155, 1495, 70, 640, '5W-30', 4.3, 90, '195/65 R15', 2.4, 2.6, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'DTRC', 2016, 2026, 1968, 122, 320, 50, 4500, 1855, 1832, 155, 1545, 72, 680, '0W-30', 5.5, 90, '205/60 R16', 2.5, 2.7, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-transporter', 'Volkswagen', 'Transporter', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.9 TDI', 'AXB-TRP', 2003, 2009, 1896, 102, 250, 80, 4890, 1904, 1970, 175, 1840, 80, 720, '5W-30', 5.8, 90, '205/65 R16', 3.2, 3.4, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.5 TDI', 'AXD-TRP', 2003, 2009, 2461, 130, 340, 80, 5290, 1904, 1990, 175, 1930, 85, 760, '0W-30', 7.4, 90, '215/65 R16', 3.2, 3.4, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'CXHA', 2010, 2026, 1968, 150, 340, 70, 5304, 1904, 1990, 175, 1910, 80, 740, '5W-30', 7.4, 90, '215/65 R16', 3.2, 3.4, [TrEcuLibrary.boschEdc17C46, TrEcuLibrary.commercialDieselEdc17]),
    ]),
    CatalogBuilders.model('vw-caravelle', 'Volkswagen', 'Caravelle', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.0 TDI', 'CAAC-CRV', 2010, 2026, 1968, 150, 340, 70, 5304, 1904, 1970, 175, 2040, 85, 760, '5W-30', 7.4, 90, '215/65 R16', 3.1, 3.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 BiTDI', 'CFCA-CRV', 2010, 2025, 1968, 204, 450, 70, 5304, 1904, 1970, 175, 2140, 90, 800, '5W-30', 7.4, 90, '235/55 R17', 3.2, 3.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-multivan', 'Volkswagen', 'Multivan', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.0 TDI', 'DNAA-MVN', 2010, 2026, 1968, 150, 360, 60, 4973, 1941, 1907, 160, 2090, 85, 760, '0W-30', 6.0, 90, '235/55 R17', 3.1, 3.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.hibrit('1.4 eHybrid', 'DGEB-MVN', 2022, 2026, 1395, 218, 350, 45, 4973, 1941, 1907, 160, 2120, 70, 620, '0W-20', 4.0, 90, '235/50 R18', 3.0, 3.1, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('vw-crafter', 'Volkswagen', 'Crafter', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.0 TDI', 'DAVA-CRF', 2012, 2026, 1968, 177, 410, 75, 5986, 2040, 2590, 185, 2245, 95, 850, '5W-30', 7.0, 90, '235/65 R16', 4.0, 4.5, [TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('2.5 TDI', 'BJM-CRF', 2007, 2012, 2461, 136, 300, 75, 5910, 1993, 2725, 185, 2190, 95, 840, '5W-30', 9.0, 90, '235/65 R16', 4.0, 4.5, [TrEcuLibrary.commercialDieselEdc17]),
    ]),
    CatalogBuilders.model('vw-amarok', 'Volkswagen', 'Amarok', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.0 BiTDI 4MOTION', 'CDCA-AMR', 2011, 2017, 1968, 180, 420, 80, 5254, 1954, 1834, 226, 2110, 85, 760, '5W-30', 7.0, 90, '245/65 R17', 2.4, 2.6, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI 4MOTION (Yeni Kasa)', 'YN2X-AMR', 2023, 2026, 1996, 205, 500, 80, 5350, 1910, 1884, 237, 2245, 85, 780, '0W-30', 6.5, 90, '255/65 R18', 2.4, 2.6, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('3.0 V6 TDI 4MOTION', 'DDXE', 2017, 2026, 2967, 240, 600, 80, 5350, 1910, 1884, 237, 2345, 95, 850, '5W-30', 6.1, 90, '255/55 R20', 2.5, 2.7, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('vw-id3', 'Volkswagen', 'ID.3', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Pro Performance (58 kWh)', 'VW-ID3-58', 2022, 2026, 204, 310, 4261, 1809, 1568, 150, 1815, 42, '215/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Pro S (77 kWh)', 'VW-ID3-77', 2023, 2026, 204, 310, 4261, 1809, 1568, 150, 1934, 42, '215/50 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('vw-id4', 'Volkswagen', 'ID.4', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Pure (52 kWh)', 'VW-ID4-52', 2023, 2026, 170, 310, 4584, 1852, 1631, 163, 1966, 42, '235/60 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Pro Performance (77 kWh)', 'VW-ID4', 2022, 2026, 286, 545, 4584, 1852, 1631, 163, 2149, 42, '235/55 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('vw-id7', 'Volkswagen', 'ID.7', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Pro (77 kWh)', 'VW-ID7-77', 2024, 2026, 286, 545, 4961, 1862, 1536, 145, 2172, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Pro S (86 kWh)', 'VW-ID7-86', 2024, 2026, 286, 545, 4961, 1862, 1536, 145, 2226, 42, '235/45 R20', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),

    // ======================= AUDI =======================
    CatalogBuilders.model('audi-a1', 'Audi', 'A1', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 TFSI', 'DKRF-A1', 2015, 2024, 999, 116, 200, 40, 4029, 1740, 1409, 130, 1180, 58, 520, '0W-20', 4.0, 91, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TFSI', 'CZCA-A1', 2011, 2018, 1395, 125, 200, 45, 3973, 1740, 1416, 130, 1190, 60, 540, '5W-30', 4.0, 92, '215/45 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'CXMA-A1', 2011, 2018, 1598, 116, 250, 45, 3973, 1740, 1416, 130, 1250, 65, 600, '5W-30', 4.6, 90, '215/45 R16', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-a3', 'Audi', 'A3', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'BGU-A3', 2001, 2012, 1595, 102, 148, 55, 4214, 1765, 1421, 135, 1235, 55, 480, '5W-40', 4.5, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.0 TFSI (30 TFSI)', 'DLAA-A3', 2016, 2024, 999, 110, 200, 45, 4343, 1816, 1449, 135, 1295, 60, 540, '0W-20', 4.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TFSI', 'CZCA-A3', 2011, 2018, 1395, 125, 200, 50, 4292, 1777, 1423, 135, 1280, 60, 560, '5W-30', 4.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TFSI (35 TFSI)', 'DXDB', 2018, 2026, 1498, 150, 250, 50, 4343, 1816, 1449, 135, 1360, 65, 600, '0W-20', 4.3, 93, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'CLHA-A3', 2009, 2020, 1598, 116, 250, 50, 4313, 1785, 1426, 135, 1345, 68, 620, '5W-30', 4.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'CRLB-A3', 2012, 2023, 1968, 150, 340, 50, 4343, 1816, 1449, 135, 1430, 72, 680, '0W-30', 4.7, 90, '225/45 R17', 2.4, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-a4', 'Audi', 'A4', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.8 TFSI', 'CDHB', 2008, 2015, 1798, 160, 250, 63, 4703, 1826, 1427, 135, 1475, 68, 620, '5W-30', 4.6, 94, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TFSI', 'CVNA-A4', 2016, 2019, 1395, 150, 250, 54, 4726, 1842, 1427, 135, 1450, 68, 620, '5W-30', 4.0, 92, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 TFSI (45 TFSI Quattro)', 'DMSA-A4', 2016, 2026, 1984, 265, 370, 58, 4762, 1847, 1428, 135, 1620, 75, 680, '0W-20', 5.2, 95, '245/40 R18', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI (35 TDI)', 'DEUA-A4', 2005, 2022, 1968, 163, 380, 54, 4762, 1847, 1428, 135, 1595, 80, 720, '0W-30', 4.7, 90, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI (40 TDI Quattro)', 'DETA', 2016, 2026, 1968, 204, 400, 58, 4762, 1847, 1428, 135, 1650, 80, 740, '0W-30', 4.7, 90, '245/40 R18', 2.5, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-a5', 'Audi', 'A5', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 TFSI', 'CVNA-A5', 2017, 2019, 1395, 150, 250, 54, 4733, 1843, 1386, 132, 1495, 68, 620, '5W-30', 4.0, 92, '245/40 R18', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 TFSI (45 TFSI Quattro)', 'DDWA-A5', 2010, 2026, 1984, 265, 370, 58, 4757, 1843, 1386, 132, 1645, 75, 680, '0W-20', 5.2, 95, '245/40 R18', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI (40 TDI Quattro)', 'DETA-A5', 2010, 2026, 1968, 204, 400, 58, 4757, 1843, 1386, 132, 1675, 80, 740, '0W-30', 4.7, 90, '245/40 R18', 2.5, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-a6', 'Audi', 'A6', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 TFSI (45 TFSI Quattro)', 'DKNA-A6', 2012, 2026, 1984, 265, 370, 73, 4939, 1886, 1457, 140, 1745, 80, 720, '0W-20', 5.2, 94, '245/45 R19', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI (40 TDI)', 'DFBA-A6', 2008, 2026, 1968, 204, 400, 63, 4939, 1886, 1457, 140, 1795, 85, 780, '0W-30', 5.5, 91, '225/55 R18', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('3.0 V6 TDI (50 TDI Quattro)', 'DDVB', 2005, 2026, 2967, 286, 620, 73, 4939, 1886, 1457, 140, 1935, 95, 850, '5W-30', 6.1, 91, '245/45 R19', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-a7', 'Audi', 'A7', 'Binek Otomobil', [
      CatalogBuilders.benzin('3.0 V6 TFSI (55 TFSI Quattro)', 'DLZA-A7', 2018, 2025, 2995, 340, 500, 73, 4969, 1908, 1422, 135, 1890, 85, 760, '0W-20', 7.6, 94, '255/40 R20', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('3.0 V6 TDI (50 TDI Quattro)', 'DDVB-A7', 2011, 2025, 2967, 286, 620, 73, 4969, 1908, 1422, 135, 1955, 95, 850, '5W-30', 6.1, 91, '255/45 R19', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-a8', 'Audi', 'A8', 'Binek Otomobil', [
      CatalogBuilders.dizel('3.0 V6 TDI (50 TDI Quattro)', 'DDVB-A8', 2008, 2026, 2967, 286, 600, 82, 5172, 1945, 1473, 140, 2075, 95, 850, '5W-30', 6.1, 91, '255/45 R19', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.benzin('3.0 V6 TFSI (55 TFSI Quattro)', 'CZSE-A8', 2018, 2026, 2995, 340, 500, 82, 5172, 1945, 1473, 140, 1995, 90, 800, '0W-20', 7.6, 94, '265/40 R20', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('audi-q2', 'Audi', 'Q2', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 TFSI (30 TFSI)', 'DKRF-Q2', 2017, 2025, 999, 110, 200, 50, 4208, 1794, 1508, 150, 1325, 60, 540, '0W-20', 4.0, 91, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TFSI (35 TFSI)', 'DADA-Q2', 2018, 2026, 1498, 150, 250, 50, 4208, 1794, 1508, 150, 1380, 62, 580, '0W-20', 4.3, 93, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI (30 TDI)', 'DDYA-Q2', 2017, 2021, 1598, 116, 250, 50, 4191, 1794, 1508, 150, 1420, 68, 620, '5W-30', 4.6, 90, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-q3', 'Audi', 'Q3', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 TFSI (35 TFSI)', 'DADA-Q3', 2015, 2026, 1498, 150, 250, 58, 4484, 1849, 1585, 170, 1570, 65, 600, '0W-20', 4.3, 93, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI Quattro', 'DFGA-Q3', 2012, 2025, 1968, 150, 340, 60, 4484, 1849, 1585, 170, 1655, 74, 680, '0W-30', 5.5, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-q5', 'Audi', 'Q5', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 TFSI (45 TFSI Quattro)', 'DMSA-Q5', 2017, 2026, 1984, 265, 370, 70, 4682, 1893, 1662, 208, 1825, 75, 680, '0W-20', 5.2, 94, '235/60 R18', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI (40 TDI Quattro)', 'DETA-Q5', 2009, 2026, 1968, 204, 400, 65, 4682, 1893, 1662, 208, 1880, 85, 760, '0W-30', 5.5, 90, '235/60 R18', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-q7', 'Audi', 'Q7', 'SUV / Crossover', [
      CatalogBuilders.dizel('3.0 V6 TDI (50 TDI Quattro)', 'DHXA-Q7', 2007, 2026, 2967, 286, 600, 75, 5063, 1970, 1741, 210, 2240, 95, 850, '0W-30', 6.1, 90, '285/45 R20', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('audi-q8', 'Audi', 'Q8', 'SUV / Crossover', [
      CatalogBuilders.dizel('3.0 V6 TDI (50 TDI Quattro)', 'DHXA-Q8', 2019, 2026, 2967, 286, 600, 75, 4986, 1995, 1705, 210, 2220, 95, 850, '0W-30', 6.1, 90, '285/45 R21', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.benzin('3.0 V6 TFSI (55 TFSI Quattro)', 'DCBD-Q8', 2019, 2026, 2995, 340, 500, 85, 4986, 1995, 1705, 210, 2170, 90, 800, '0W-20', 7.6, 94, '285/45 R21', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
    ]),

    // ======================= SKODA, SEAT, CUPRA =======================
    CatalogBuilders.model('skoda-octavia', 'Skoda', 'Octavia', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'BSE-OCT', 2000, 2012, 1595, 102, 148, 55, 4569, 1769, 1462, 140, 1265, 55, 480, '5W-40', 4.5, 90, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.2 TSI', 'CJZA-OCT', 2013, 2017, 1197, 110, 175, 50, 4659, 1814, 1461, 140, 1230, 58, 520, '5W-30', 4.0, 91, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CZDA-OCT', 2013, 2018, 1395, 150, 250, 50, 4659, 1814, 1461, 140, 1265, 62, 560, '5W-30', 4.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.0 TSI e-TEC', 'DLAA', 2020, 2024, 999, 110, 200, 45, 4689, 1829, 1470, 143, 1335, 60, 540, '0W-20', 4.0, 92, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI e-TEC', 'DXDB-OCT', 2021, 2026, 1498, 150, 250, 45, 4698, 1829, 1470, 143, 1380, 65, 600, '0W-20', 4.3, 93, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'CRKB', 2009, 2021, 1598, 115, 250, 50, 4659, 1814, 1461, 140, 1345, 68, 620, '5W-30', 4.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'DTTA-OCT', 2013, 2026, 1968, 150, 360, 45, 4689, 1829, 1470, 143, 1435, 72, 680, '0W-30', 5.5, 90, '225/45 R18', 2.4, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-superb', 'Skoda', 'Superb', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 TSI', 'CZDA-SPB', 2010, 2018, 1395, 150, 250, 66, 4861, 1864, 1468, 148, 1425, 65, 580, '5W-30', 4.0, 92, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI mHEV', 'DADA-SPB', 2019, 2026, 1498, 150, 250, 66, 4912, 1849, 1481, 148, 1559, 68, 620, '0W-20', 4.3, 93, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DCXA-SPB', 2010, 2021, 1598, 120, 250, 66, 4861, 1864, 1468, 148, 1465, 70, 660, '5W-30', 4.6, 90, '215/60 R16', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI', 'DFGA-SPB', 2010, 2026, 1968, 150, 360, 66, 4912, 1849, 1481, 148, 1615, 74, 700, '0W-30', 5.5, 90, '235/45 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-fabia', 'Skoda', 'Fabia', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 MPI', 'CGPA-FAB', 2004, 2015, 1198, 70, 112, 45, 4000, 1642, 1498, 140, 1020, 50, 440, '5W-40', 2.8, 90, '185/60 R14', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.4 MPI', 'BXW-FAB', 2002, 2014, 1390, 86, 132, 45, 4000, 1642, 1498, 140, 1065, 52, 460, '5W-40', 3.2, 90, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.0 TSI', 'DKRF-FAB', 2017, 2026, 999, 110, 200, 40, 4108, 1780, 1459, 138, 1145, 58, 520, '0W-20', 4.0, 91, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 TDI', 'CUSB-FAB', 2008, 2018, 1422, 90, 230, 45, 3992, 1732, 1467, 140, 1155, 62, 560, '5W-30', 4.3, 90, '185/60 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('1.6 TDI', 'CAYA-FAB', 2010, 2015, 1598, 90, 230, 45, 4000, 1642, 1498, 140, 1205, 65, 600, '5W-30', 4.3, 90, '195/55 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-scala', 'Skoda', 'Scala', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0 TSI', 'DKRF', 2020, 2026, 999, 115, 200, 50, 4362, 1793, 1471, 149, 1215, 58, 520, '0W-20', 4.0, 91, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI', 'DADA-SCL', 2020, 2026, 1498, 150, 250, 50, 4362, 1793, 1471, 149, 1265, 62, 580, '0W-20', 4.3, 92, '205/50 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DGTA-SCL', 2020, 2021, 1598, 115, 250, 50, 4362, 1793, 1471, 149, 1320, 68, 620, '0W-30', 4.7, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-rapid', 'Skoda', 'Rapid', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 TSI', 'CJZC-RPD', 2013, 2017, 1197, 90, 160, 55, 4483, 1706, 1461, 140, 1140, 55, 500, '5W-30', 3.8, 91, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.0 TSI', 'CHZB-RPD', 2017, 2020, 999, 95, 160, 55, 4483, 1706, 1461, 140, 1135, 55, 500, '0W-20', 4.0, 91, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 TDI', 'CUSB-RPD', 2015, 2019, 1422, 90, 230, 55, 4483, 1706, 1461, 140, 1215, 65, 600, '5W-30', 4.3, 90, '185/60 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('1.6 TDI', 'CLNA-RPD', 2013, 2020, 1598, 115, 250, 55, 4483, 1706, 1461, 140, 1245, 68, 620, '5W-30', 4.6, 90, '195/55 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-roomster', 'Skoda', 'Roomster', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 MPI', 'BXW-RMS', 2007, 2015, 1390, 86, 132, 55, 4214, 1684, 1607, 140, 1150, 52, 460, '5W-40', 3.2, 90, '195/55 R15', 2.2, 2.2, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.2 TSI', 'CBZA-RMS', 2010, 2015, 1197, 86, 160, 55, 4214, 1684, 1607, 140, 1170, 55, 500, '5W-30', 3.9, 91, '195/55 R15', 2.2, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 TDI', 'BMS-RMS', 2007, 2010, 1422, 80, 195, 55, 4205, 1684, 1607, 140, 1235, 65, 580, '5W-30', 3.8, 90, '195/55 R15', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('1.6 TDI', 'CAYA-RMS', 2010, 2015, 1598, 90, 230, 55, 4214, 1684, 1607, 140, 1255, 68, 620, '5W-30', 4.3, 90, '195/55 R15', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-kamiq', 'Skoda', 'Kamiq', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 TSI', 'DKRF-KMQ', 2020, 2026, 999, 115, 200, 50, 4241, 1793, 1553, 188, 1245, 58, 520, '0W-20', 4.0, 91, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 TSI', 'DPCA-KMQ', 2020, 2026, 1498, 150, 250, 50, 4241, 1793, 1553, 188, 1295, 62, 580, '0W-20', 4.3, 92, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DGTA-KMQ', 2020, 2021, 1598, 115, 250, 50, 4241, 1793, 1553, 188, 1350, 68, 620, '0W-30', 4.7, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-karoq', 'Skoda', 'Karoq', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 TSI', 'DPCA-KRQ', 2018, 2026, 1498, 150, 250, 50, 4390, 1841, 1603, 172, 1390, 62, 580, '0W-20', 4.3, 93, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DGTE-KRQ', 2018, 2021, 1598, 115, 250, 50, 4382, 1841, 1603, 172, 1435, 68, 620, '0W-30', 4.7, 90, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI 4x4', 'DFFA-KRQ', 2018, 2022, 1968, 150, 340, 55, 4382, 1841, 1603, 176, 1570, 74, 680, '0W-30', 5.5, 90, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-yeti', 'Skoda', 'Yeti', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 TSI', 'CBZB-YET', 2010, 2017, 1197, 105, 175, 60, 4222, 1793, 1691, 180, 1345, 58, 520, '5W-30', 3.9, 91, '215/60 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CZCA-YET', 2010, 2017, 1395, 125, 200, 55, 4222, 1793, 1691, 180, 1365, 60, 540, '5W-30', 4.0, 92, '225/50 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'CAYC-YET', 2011, 2017, 1598, 105, 250, 55, 4222, 1793, 1691, 180, 1410, 68, 620, '5W-30', 4.3, 90, '215/60 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI 4x4', 'CFHC-YET', 2010, 2017, 1968, 140, 320, 60, 4222, 1793, 1691, 180, 1525, 74, 680, '5W-30', 4.3, 90, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('skoda-kodiaq', 'Skoda', 'Kodiaq', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 TSI mHEV', 'DPCA-KDQ', 2017, 2026, 1498, 150, 250, 55, 4758, 1864, 1659, 187, 1665, 68, 620, '0W-20', 4.3, 93, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI 4x4', 'DFGA-KDQ', 2017, 2026, 1968, 193, 400, 58, 4758, 1864, 1659, 187, 1845, 80, 740, '0W-30', 5.5, 90, '235/55 R18', 2.5, 2.5, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('seat-leon', 'Seat', 'Leon', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'BSE-LEN', 2002, 2012, 1595, 102, 148, 55, 4315, 1768, 1455, 140, 1205, 55, 480, '5W-40', 4.5, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.2 TSI', 'CJZA-LEN', 2013, 2017, 1197, 110, 175, 50, 4263, 1816, 1459, 138, 1190, 58, 520, '5W-30', 4.0, 91, '205/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CZEA-LEN', 2013, 2018, 1395, 150, 250, 50, 4263, 1816, 1459, 138, 1235, 62, 560, '5W-30', 4.0, 92, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.0 eTSI', 'DLAA-LEN', 2021, 2025, 999, 110, 200, 45, 4368, 1800, 1456, 138, 1295, 60, 540, '0W-20', 4.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.5 eTSI', 'DPCA', 2019, 2026, 1498, 150, 250, 45, 4368, 1800, 1456, 138, 1350, 65, 600, '0W-20', 4.3, 93, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DDYA', 2010, 2021, 1598, 115, 250, 50, 4263, 1816, 1459, 138, 1285, 68, 620, '5W-30', 4.6, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('seat-ibiza', 'Seat', 'Ibiza', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 MPI', 'BXW-IBZ', 2003, 2015, 1390, 85, 132, 45, 4061, 1693, 1445, 140, 1075, 52, 460, '5W-40', 3.2, 90, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.2 TSI', 'CJZC-IBZ', 2012, 2017, 1197, 90, 160, 45, 4061, 1693, 1445, 140, 1095, 55, 500, '5W-30', 3.8, 91, '185/60 R15', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.0 EcoTSI', 'CHZL-IBZ', 2016, 2026, 999, 110, 200, 40, 4059, 1780, 1444, 140, 1140, 55, 500, '0W-20', 4.0, 91, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 TDI', 'CUSB-IBZ', 2007, 2017, 1422, 90, 230, 45, 4061, 1693, 1445, 140, 1160, 62, 560, '5W-30', 4.3, 90, '185/60 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('1.6 TDI', 'CAYB-IBZ', 2010, 2019, 1598, 95, 250, 40, 4059, 1780, 1444, 140, 1195, 65, 600, '5W-30', 4.6, 90, '185/65 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('seat-cordoba', 'Seat', 'Cordoba', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 16V', 'BBY-CRD', 2002, 2009, 1390, 85, 130, 45, 4280, 1698, 1441, 140, 1085, 52, 460, '5W-40', 3.2, 90, '185/60 R14', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.dizel('1.4 TDI', 'AMF-CRD', 2003, 2009, 1422, 80, 195, 45, 4280, 1698, 1441, 140, 1165, 65, 580, '5W-30', 3.8, 90, '185/60 R14', 2.2, 2.1, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('seat-toledo', 'Seat', 'Toledo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 MPI', 'BGU-TLD', 2002, 2009, 1595, 102, 148, 55, 4458, 1768, 1572, 140, 1295, 55, 480, '5W-40', 4.5, 90, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.simosLegacy]),
      CatalogBuilders.benzin('1.2 TSI', 'CJZC-TLD', 2013, 2017, 1197, 90, 160, 55, 4482, 1706, 1461, 140, 1150, 55, 500, '5W-30', 3.8, 91, '195/55 R15', 2.2, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('1.4 TSI', 'CAXA-TLD', 2013, 2018, 1390, 122, 200, 55, 4482, 1706, 1461, 140, 1215, 60, 540, '5W-30', 3.6, 92, '215/45 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.4 TDI', 'CUSB-TLD', 2015, 2019, 1422, 90, 230, 55, 4482, 1706, 1461, 140, 1225, 65, 600, '5W-30', 4.3, 90, '185/60 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('1.6 TDI', 'CLNA-TLD', 2013, 2019, 1598, 115, 250, 55, 4482, 1706, 1461, 140, 1255, 68, 620, '5W-30', 4.6, 90, '195/55 R15', 2.3, 2.1, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('seat-arona', 'Seat', 'Arona', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 EcoTSI', 'DLAA-ARN', 2018, 2026, 999, 110, 200, 40, 4153, 1780, 1537, 190, 1210, 55, 500, '0W-20', 4.0, 91, '205/55 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DGTD-ARN', 2018, 2020, 1598, 95, 250, 40, 4138, 1780, 1552, 190, 1295, 65, 600, '0W-30', 4.6, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('seat-ateca', 'Seat', 'Ateca', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 EcoTSI', 'DPCA-ATC', 2017, 2026, 1498, 150, 250, 50, 4381, 1841, 1615, 189, 1380, 62, 580, '0W-20', 4.3, 93, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 TDI', 'DGTE-ATC', 2017, 2021, 1598, 115, 250, 50, 4363, 1841, 1615, 189, 1425, 68, 620, '0W-30', 4.7, 90, '215/55 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.dizel('2.0 TDI 4Drive', 'DFFA-ATC', 2017, 2023, 1968, 150, 340, 55, 4381, 1841, 1615, 189, 1560, 74, 680, '0W-30', 5.5, 90, '225/50 R18', 2.4, 2.3, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('seat-tarraco', 'Seat', 'Tarraco', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 EcoTSI', 'DPCA-TRC', 2019, 2025, 1498, 150, 250, 58, 4735, 1839, 1658, 190, 1599, 65, 600, '0W-20', 4.3, 93, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 TDI 4Drive', 'DFGA-TRC', 2019, 2024, 1968, 150, 340, 60, 4735, 1839, 1658, 190, 1735, 74, 680, '0W-30', 5.5, 90, '235/50 R19', 2.5, 2.4, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('cupra-formentor', 'Cupra', 'Formentor', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 eTSI', 'DXDB-FRM', 2021, 2026, 1498, 150, 250, 50, 4450, 1839, 1528, 160, 1437, 65, 600, '0W-20', 4.3, 93, '245/45 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 TSI VZ 4Drive', 'DNFB-FRM', 2021, 2026, 1984, 310, 400, 55, 4450, 1839, 1511, 150, 1644, 70, 640, '0W-30', 5.7, 94, '245/40 R19', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.hibrit('1.4 e-Hybrid VZ', 'DGEA-FRM', 2022, 2026, 1395, 245, 400, 40, 4450, 1839, 1510, 150, 1704, 60, 540, '0W-20', 4.0, 90, '245/40 R19', 2.5, 2.5, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('cupra-leon', 'Cupra', 'Leon', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 eTSI', 'DXDB-CPR', 2022, 2026, 1498, 150, 250, 45, 4398, 1799, 1442, 135, 1392, 65, 600, '0W-20', 4.3, 93, '225/40 R18', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 TSI VZ', 'DNFC-CPR', 2022, 2026, 1984, 300, 400, 50, 4398, 1799, 1442, 130, 1490, 70, 640, '0W-30', 5.7, 94, '235/35 R19', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('cupra-born', 'Cupra', 'Born', 'Binek Otomobil', [
      CatalogBuilders.elektrik('e-Boost (58 kWh)', 'CPR-BRN-58', 2023, 2026, 231, 310, 4322, 1809, 1540, 140, 1846, 42, '215/50 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('VZ (77 kWh)', 'CPR-BRN-77', 2024, 2026, 326, 545, 4324, 1809, 1537, 140, 1999, 42, '235/40 R20', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('cupra-terramar', 'Cupra', 'Terramar', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 eTSI', 'DXDB-TMR', 2025, 2026, 1498, 150, 250, 55, 4519, 1863, 1584, 175, 1563, 65, 600, '0W-20', 4.3, 93, '235/55 R18', 2.5, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 TSI VZ 4Drive', 'DNFA-TMR', 2025, 2026, 1984, 265, 400, 60, 4519, 1863, 1584, 175, 1749, 70, 640, '0W-30', 5.7, 94, '255/45 R19', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.hibrit('1.5 e-Hybrid VZ', 'DUGA-TMR', 2025, 2026, 1498, 272, 400, 45, 4519, 1863, 1584, 175, 1904, 65, 580, '0W-20', 4.3, 90, '255/45 R19', 2.5, 2.5, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),

    // ======================= OPEL =======================
    CatalogBuilders.model('opel-astra', 'Opel', 'Astra', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V Twinport', 'Z16XEP', 1999, 2015, 1598, 115, 155, 52, 4249, 1753, 1460, 140, 1235, 55, 500, '5W-30', 4.5, 102, '205/55 R16', 2.2, 2.1, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.4 Turbo', 'A14NET', 2010, 2022, 1364, 140, 200, 56, 4419, 1814, 1510, 140, 1345, 60, 560, '5W-30', 4.0, 105, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.benzin('1.2 Turbo (L)', 'F12XHT', 2022, 2026, 1199, 130, 230, 52, 4374, 1860, 1441, 140, 1341, 62, 580, '0W-20', 3.5, 93, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.3 CDTi', 'Z13DTH-AST', 2005, 2015, 1248, 90, 200, 52, 4249, 1753, 1460, 140, 1275, 65, 600, '5W-30', 3.2, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.6 CDTi', 'B16DTH', 2014, 2021, 1598, 136, 320, 48, 4370, 1809, 1485, 140, 1365, 70, 660, '5W-30', 5.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.gmEdc17C59]),
      CatalogBuilders.dizel('1.5 Dizel', 'F15DVH-AST', 2020, 2025, 1499, 130, 300, 52, 4374, 1860, 1441, 140, 1390, 70, 680, '0W-20', 4.0, 90, '225/45 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('opel-corsa', 'Opel', 'Corsa', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.2 Twinport', 'A12XER-CRS', 2001, 2019, 1229, 85, 115, 45, 4021, 1746, 1479, 135, 1120, 50, 440, '5W-30', 4.0, 98, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.4 Twinport', 'A14XER', 2006, 2019, 1398, 100, 130, 45, 4021, 1746, 1479, 135, 1140, 52, 460, '5W-30', 4.0, 98, '195/55 R16', 2.2, 2.1, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.2 PureTech', 'F12XEL-CRS', 2020, 2025, 1199, 75, 118, 40, 4060, 1765, 1433, 135, 1055, 52, 480, '0W-20', 3.25, 92, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.valeoV46]),
      CatalogBuilders.benzin('1.2 Turbo', 'F12XHL', 2020, 2026, 1199, 100, 205, 44, 4060, 1765, 1433, 135, 1140, 60, 540, '0W-20', 3.5, 93, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.3 CDTi', 'A13DTE', 2004, 2019, 1248, 95, 190, 45, 4021, 1746, 1479, 135, 1195, 65, 580, '5W-30', 3.2, 90, '185/65 R15', 2.2, 2.1, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.5 Dizel', 'DV5RD-CRS', 2020, 2023, 1499, 102, 250, 41, 4060, 1765, 1433, 135, 1165, 68, 640, '0W-20', 4.0, 90, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.elektrik('Corsa-e (50 kWh)', 'OPEL-CORSAE', 2022, 2026, 136, 260, 4060, 1765, 1433, 135, 1455, 42, '195/55 R16', 2.5, 2.4, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('opel-vectra', 'Opel', 'Vectra', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'Z16XE-VCT', 1996, 2008, 1598, 105, 150, 61, 4611, 1798, 1460, 140, 1345, 55, 500, '5W-30', 4.5, 98, '205/55 R16', 2.2, 2.2, [TrEcuLibrary.acDelcoE83, TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.benzin('2.0 16V', 'X20XEV-VCT', 1996, 2002, 1998, 136, 188, 60, 4495, 1707, 1425, 140, 1340, 60, 520, '10W-40', 5.0, 92, '195/65 R15', 2.2, 2.2, [TrEcuLibrary.legacyIso9141]),
      CatalogBuilders.dizel('1.9 CDTi', 'Z19DTH', 2005, 2008, 1910, 150, 320, 61, 4611, 1798, 1460, 140, 1465, 74, 680, '5W-30', 4.5, 90, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('opel-insignia', 'Opel', 'Insignia', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 Turbo', 'B16SHT', 2009, 2017, 1598, 170, 260, 70, 4842, 1856, 1498, 140, 1525, 65, 580, '5W-30', 5.0, 102, '225/55 R17', 2.4, 2.3, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.benzin('1.5 Turbo', 'B15XFT-INS', 2017, 2022, 1490, 165, 250, 62, 4897, 1863, 1455, 140, 1445, 65, 600, '0W-20', 4.0, 96, '225/55 R17', 2.4, 2.3, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.dizel('1.6 CDTi', 'B16DTH-INS', 2015, 2022, 1598, 136, 320, 62, 4897, 1863, 1455, 140, 1505, 70, 660, '5W-30', 5.0, 92, '225/55 R17', 2.4, 2.3, [TrEcuLibrary.gmEdc17C59]),
      CatalogBuilders.dizel('2.0 CDTi', 'A20DTH-INS', 2009, 2023, 1956, 170, 400, 70, 4897, 1863, 1455, 140, 1625, 75, 700, '5W-30', 4.5, 92, '245/45 R18', 2.5, 2.4, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('opel-mokka', 'Opel', 'Mokka', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.4 Turbo', 'A14NET-MKK', 2013, 2020, 1364, 140, 200, 53, 4275, 1781, 1658, 165, 1390, 60, 560, '5W-30', 4.0, 102, '215/55 R18', 2.3, 2.3, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.benzin('1.2 Turbo', 'F12XHT-MKK', 2021, 2026, 1199, 130, 230, 44, 4151, 1791, 1531, 160, 1295, 60, 560, '0W-20', 3.5, 93, '215/60 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 CDTi', 'B16DTH-MKK', 2015, 2020, 1598, 136, 320, 53, 4275, 1781, 1658, 165, 1445, 70, 660, '5W-30', 5.0, 92, '215/55 R18', 2.4, 2.3, [TrEcuLibrary.gmEdc17C59]),
      CatalogBuilders.elektrik('Mokka-e (50 kWh)', 'OPEL-MKKE', 2022, 2026, 136, 260, 4151, 1791, 1534, 160, 1598, 42, '215/60 R17', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('opel-crossland', 'Opel', 'Crossland', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 Turbo', 'F12XHT-CRS', 2017, 2025, 1199, 130, 230, 45, 4217, 1765, 1605, 170, 1265, 60, 540, '0W-20', 3.5, 93, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 CDTi', 'B16DT-CRS', 2017, 2019, 1560, 120, 300, 45, 4212, 1765, 1605, 170, 1319, 70, 640, '0W-30', 3.75, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 Dizel', 'DV5RC-CRS', 2019, 2024, 1499, 120, 300, 45, 4217, 1765, 1605, 170, 1345, 70, 660, '0W-20', 4.0, 90, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('opel-meriva', 'Opel', 'Meriva', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Twinport', 'Z14XEP-MRV', 2004, 2010, 1364, 90, 125, 53, 4052, 1694, 1624, 145, 1280, 52, 460, '5W-30', 3.5, 98, '185/60 R15', 2.2, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.6 Twinport', 'Z16XEP-MRV', 2004, 2010, 1598, 105, 150, 53, 4052, 1694, 1624, 145, 1310, 55, 480, '5W-30', 4.5, 100, '185/60 R15', 2.2, 2.2, [TrEcuLibrary.acDelcoE83]),
      CatalogBuilders.benzin('1.4 Turbo', 'A14NET-MRV', 2010, 2017, 1364, 140, 200, 54, 4288, 1812, 1615, 145, 1395, 60, 540, '5W-30', 4.0, 102, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.acDelcoE83], turbo: true),
      CatalogBuilders.dizel('1.3 CDTi', 'A13DTE-MRV', 2006, 2014, 1248, 95, 180, 54, 4288, 1812, 1615, 145, 1375, 65, 580, '5W-30', 3.2, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.6 CDTi', 'B16DTH-MRV', 2014, 2017, 1598, 136, 320, 54, 4300, 1812, 1615, 145, 1465, 70, 640, '5W-30', 5.0, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.gmEdc17C59]),
    ]),
    CatalogBuilders.model('opel-grandland', 'Opel', 'Grandland', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.2 PureTech Turbo', 'F12XHT-GRD', 2018, 2026, 1199, 130, 230, 53, 4477, 1856, 1609, 190, 1405, 62, 580, '0W-20', 3.5, 93, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 Dizel', 'B16DT-GRD', 2018, 2019, 1560, 120, 300, 53, 4477, 1856, 1609, 190, 1435, 70, 640, '0W-30', 3.75, 90, '215/65 R17', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('1.5 Dizel', 'DV5RC-GRD', 2019, 2025, 1499, 130, 300, 53, 4477, 1856, 1609, 190, 1455, 70, 680, '0W-20', 4.0, 90, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('opel-frontera', 'Opel', 'Frontera', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.2 Hybrid 136', 'EB2-FRN-HYB', 2024, 2026, 1199, 136, 230, 44, 4385, 1795, 1635, 200, 1344, 60, 540, '0W-20', 3.5, 90, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Frontera Elektrik (44 kWh)', 'OPEL-FRNEV', 2024, 2026, 113, 125, 4385, 1795, 1635, 200, 1514, 42, '215/60 R17', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('opel-combo', 'Opel', 'Combo', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.3 CDTi', 'Z13DT-CMB', 2005, 2018, 1248, 90, 200, 52, 4390, 1832, 1845, 165, 1390, 68, 620, '5W-30', 3.2, 90, '195/60 R16', 2.4, 2.7, [TrEcuLibrary.marelliMjd6F3]),
      CatalogBuilders.dizel('1.6 CDTi', 'B16DT-CMB', 2012, 2018, 1598, 105, 290, 60, 4390, 1832, 1845, 165, 1445, 72, 660, '5W-30', 4.8, 90, '195/60 R16', 2.4, 2.7, [TrEcuLibrary.boschEdc17C69]),
      CatalogBuilders.dizel('1.5 Dizel', 'DV5RC-CMB', 2019, 2026, 1499, 130, 300, 50, 4403, 1848, 1841, 160, 1455, 70, 680, '0W-20', 4.0, 90, '205/60 R16', 2.4, 2.6, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('opel-vivaro', 'Opel', 'Vivaro', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.6 CDTi', 'R9M-VVR', 2014, 2019, 1598, 125, 320, 80, 5398, 1956, 1971, 160, 1790, 80, 720, '5W-30', 7.4, 90, '215/65 R16', 3.1, 3.4, [TrEcuLibrary.boschEdc17C84]),
      CatalogBuilders.dizel('2.0 CDTi', 'M9R-VVR', 2006, 2014, 1995, 115, 290, 90, 5182, 1904, 1940, 165, 1765, 80, 720, '5W-30', 7.4, 90, '215/65 R16', 3.1, 3.3, [TrEcuLibrary.boschEdc16C34]),
      CatalogBuilders.dizel('2.0 Dizel', 'DW10-VVR', 2020, 2026, 1997, 145, 340, 69, 5309, 1920, 1895, 165, 1810, 80, 740, '0W-30', 6.1, 90, '215/65 R16', 2.7, 2.9, [TrEcuLibrary.boschEdc17C60]),
    ]),

    // ======================= FORD =======================
    CatalogBuilders.model('ford-fiesta', 'Ford', 'Fiesta', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.25 Duratec', 'SNJB', 2009, 2017, 1242, 82, 114, 42, 3969, 1722, 1495, 138, 1045, 48, 420, '5W-30', 3.8, 90, '195/50 R15', 2.2, 2.0, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.benzin('1.4 Duratec', 'SPJA-FST', 2003, 2012, 1388, 96, 128, 45, 3950, 1722, 1481, 138, 1055, 50, 440, '5W-30', 3.8, 90, '195/50 R15', 2.2, 2.0, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.benzin('1.1 Ti-VCT', 'XPJA-FST', 2018, 2022, 1084, 75, 110, 42, 4040, 1735, 1476, 135, 1113, 52, 480, '5W-20', 4.3, 90, '195/60 R15', 2.2, 2.1, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.benzin('1.0 EcoBoost', 'SFJA-FST', 2013, 2023, 998, 100, 170, 42, 4040, 1735, 1476, 135, 1164, 55, 500, '5W-20', 4.1, 92, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.dizel('1.4 TDCi', 'F6JD-FST', 2004, 2012, 1399, 70, 160, 40, 3950, 1722, 1481, 138, 1110, 62, 560, '5W-30', 3.8, 90, '195/50 R15', 2.2, 2.0, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 TDCi', 'XUJA', 2013, 2021, 1499, 85, 215, 42, 4040, 1735, 1476, 135, 1185, 68, 620, '0W-30', 3.85, 90, '195/55 R16', 2.3, 2.1, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-focus', 'Ford', 'Focus', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 Ti-VCT', 'IQDB', 2005, 2018, 1596, 125, 159, 55, 4538, 1823, 1484, 135, 1276, 55, 500, '5W-30', 4.1, 91, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.benzin('1.5 Ti-VCT', 'YZDA-FCS', 2018, 2022, 1497, 123, 150, 52, 4647, 1825, 1452, 135, 1308, 60, 540, '5W-20', 4.0, 91, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.benzin('1.0 EcoBoost', 'M1DA', 2012, 2025, 998, 125, 170, 52, 4647, 1825, 1452, 135, 1347, 60, 540, '5W-20', 4.1, 92, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.benzin('1.5 EcoBoost', 'M8DA-FCS', 2015, 2022, 1498, 150, 240, 55, 4538, 1823, 1484, 135, 1365, 62, 560, '5W-20', 4.1, 92, '215/50 R17', 2.3, 2.2, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.dizel('1.6 TDCi', 'T1DA', 2005, 2016, 1560, 115, 270, 53, 4534, 1823, 1484, 135, 1345, 70, 640, '5W-30', 3.85, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 TDCi', 'XWDA-FCS', 2015, 2018, 1499, 120, 270, 53, 4538, 1823, 1484, 135, 1365, 70, 640, '0W-30', 3.85, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 EcoBlue', 'ZTDA-FCS', 2018, 2025, 1499, 115, 250, 47, 4647, 1825, 1452, 135, 1419, 72, 680, '0W-20', 6.2, 90, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-mondeo', 'Ford', 'Mondeo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 EcoBoost', 'UNCA', 2015, 2022, 1498, 165, 240, 62.5, 4871, 1852, 1482, 140, 1485, 65, 580, '5W-20', 4.1, 92, '235/50 R17', 2.4, 2.3, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.benzin('2.0 Duratec', 'AOBA-MND', 2001, 2014, 1999, 145, 185, 58, 4778, 1886, 1500, 140, 1465, 60, 540, '5W-30', 4.3, 90, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.dizel('1.6 TDCi', 'T1BA-MND', 2011, 2016, 1560, 115, 270, 62.5, 4871, 1852, 1482, 140, 1495, 70, 640, '5W-30', 3.85, 90, '215/60 R16', 2.4, 2.3, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 TDCi', 'UGCA-MND', 2015, 2019, 1499, 120, 270, 62.5, 4871, 1852, 1482, 140, 1489, 70, 660, '0W-30', 3.85, 90, '215/60 R16', 2.4, 2.3, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('2.0 TDCi', 'T7CE', 2005, 2022, 1997, 180, 400, 62.5, 4871, 1852, 1482, 140, 1595, 75, 700, '0W-30', 6.1, 90, '235/45 R18', 2.4, 2.4, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-cmax', 'Ford', 'C-Max', 'Binek Otomobil', [
      CatalogBuilders.dizel('1.6 TDCi', 'T1DB-CMX', 2006, 2015, 1560, 115, 270, 53, 4380, 1828, 1626, 145, 1395, 70, 640, '5W-30', 3.85, 90, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 TDCi', 'XXDA-CMX', 2015, 2019, 1499, 120, 270, 53, 4379, 1828, 1610, 145, 1410, 70, 640, '0W-30', 3.85, 90, '215/55 R16', 2.3, 2.2, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-bmax', 'Ford', 'B-Max', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.4 Duratec', 'SPJD-BMX', 2013, 2017, 1388, 90, 127, 48, 4077, 1751, 1604, 145, 1275, 52, 460, '5W-30', 3.8, 90, '195/60 R15', 2.2, 2.2, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.dizel('1.5 TDCi', 'UGJC-BMX', 2013, 2018, 1499, 75, 185, 47, 4077, 1751, 1604, 145, 1310, 68, 620, '0W-30', 3.85, 90, '195/55 R16', 2.2, 2.2, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.6 TDCi', 'T3JB-BMX', 2013, 2015, 1560, 95, 215, 47, 4077, 1751, 1604, 145, 1315, 68, 620, '5W-30', 3.85, 90, '195/55 R16', 2.2, 2.2, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-smax', 'Ford', 'S-Max', 'Binek Otomobil', [
      CatalogBuilders.dizel('1.6 TDCi', 'T1WA-SMX', 2011, 2015, 1560, 115, 270, 70, 4768, 1884, 1658, 145, 1645, 72, 660, '5W-30', 3.85, 90, '215/60 R16', 2.4, 2.4, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('2.0 TDCi', 'T7CL-SMX', 2007, 2021, 1997, 180, 400, 70, 4796, 1916, 1655, 145, 1735, 75, 700, '0W-30', 6.1, 90, '235/55 R17', 2.5, 2.5, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-puma', 'Ford', 'Puma', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 EcoBoost Hibrit', 'B7JA', 2020, 2026, 998, 125, 210, 42, 4186, 1805, 1537, 165, 1280, 58, 520, '5W-20', 4.1, 92, '215/55 R17', 2.3, 2.2, [TrEcuLibrary.fordEms2204], turbo: true),
    ]),
    CatalogBuilders.model('ford-kuga', 'Ford', 'Kuga', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 EcoBoost', 'BNMA-KUG', 2014, 2026, 1497, 150, 240, 54, 4614, 1883, 1666, 190, 1564, 65, 600, '5W-20', 4.1, 92, '225/60 R18', 2.4, 2.4, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.dizel('1.5 TDCi', 'XWMB-KUG', 2017, 2019, 1499, 120, 270, 60, 4524, 1838, 1689, 190, 1595, 70, 660, '0W-30', 3.85, 90, '235/55 R17', 2.4, 2.4, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 EcoBlue', 'ZTDA', 2020, 2024, 1499, 120, 300, 54, 4614, 1883, 1666, 190, 1595, 72, 680, '0W-20', 6.2, 90, '225/65 R17', 2.4, 2.4, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('2.0 TDCi AWD', 'T7MA-KUG', 2010, 2019, 1997, 180, 400, 60, 4524, 1838, 1689, 190, 1715, 75, 700, '0W-30', 6.1, 90, '235/50 R18', 2.4, 2.4, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-ecosport', 'Ford', 'EcoSport', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.0 EcoBoost', 'SFJD-ECS', 2018, 2023, 998, 125, 170, 52, 4096, 1765, 1653, 190, 1280, 58, 520, '5W-20', 4.1, 92, '205/60 R16', 2.3, 2.2, [TrEcuLibrary.fordEms2204], turbo: true),
    ]),
    CatalogBuilders.model('ford-courier', 'Ford', 'Tourneo Courier', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.0 EcoBoost', 'SFDC', 2015, 2026, 998, 125, 170, 45, 4337, 1800, 1817, 160, 1345, 58, 520, '5W-20', 4.1, 92, '195/60 R16', 2.4, 2.5, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.dizel('1.5 TDCi', 'UGCA', 2014, 2023, 1499, 95, 215, 48, 4157, 1764, 1747, 160, 1280, 68, 620, '0W-30', 3.85, 90, '195/60 R15', 2.4, 2.6, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.6 TDCi', 'T3CA-CR', 2014, 2016, 1560, 95, 215, 48, 4157, 1764, 1747, 160, 1290, 68, 620, '5W-30', 3.85, 90, '195/60 R15', 2.4, 2.6, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 EcoBlue', 'ZTCA-CR', 2024, 2026, 1499, 100, 250, 45, 4337, 1800, 1817, 160, 1410, 70, 660, '0W-20', 6.2, 90, '195/60 R16', 2.4, 2.6, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-transit-courier', 'Ford', 'Transit Courier', 'Hafif Ticari', [
      CatalogBuilders.benzin('1.0 EcoBoost', 'SFDC-TC', 2015, 2026, 998, 100, 170, 45, 4337, 1800, 1817, 160, 1285, 58, 520, '5W-20', 4.1, 92, '195/60 R16', 2.5, 2.7, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.dizel('1.5 TDCi', 'UGCA-TC', 2014, 2023, 1499, 95, 215, 48, 4157, 1764, 1747, 160, 1235, 68, 620, '0W-30', 3.85, 90, '195/60 R15', 2.5, 2.8, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 EcoBlue', 'ZTCA-TC', 2024, 2026, 1499, 100, 250, 45, 4337, 1800, 1817, 160, 1365, 70, 660, '0W-20', 6.2, 90, '195/60 R16', 2.5, 2.8, [TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-connect', 'Ford', 'Tourneo Connect', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.8 TDCi', 'BHPA', 2003, 2013, 1753, 90, 220, 60, 4306, 1795, 1814, 165, 1445, 72, 660, '5W-30', 5.6, 90, '195/65 R15', 2.5, 2.9, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.6 TDCi', 'T1GA-CNT', 2014, 2016, 1560, 115, 270, 60, 4418, 1835, 1852, 165, 1510, 72, 660, '5W-30', 3.85, 90, '205/60 R16', 2.5, 2.8, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 TDCi', 'XVGA-CNT', 2016, 2019, 1499, 120, 270, 60, 4418, 1835, 1852, 165, 1520, 72, 660, '0W-30', 3.85, 90, '205/60 R16', 2.5, 2.8, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 EcoBlue', 'Z2GA-CNT', 2019, 2023, 1499, 120, 270, 50, 4425, 1835, 1852, 165, 1545, 72, 680, '0W-20', 6.2, 90, '205/60 R16', 2.5, 2.8, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('2.0 EcoBlue', 'DTRC-CNT', 2023, 2026, 1968, 122, 320, 50, 4500, 1855, 1835, 160, 1585, 74, 700, '0W-30', 5.5, 90, '205/60 R16', 2.5, 2.8, [TrEcuLibrary.boschEdc17C46, TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-transit-connect', 'Ford', 'Transit Connect', 'Hafif Ticari', [
      CatalogBuilders.dizel('1.8 TDCi', 'BHPA-TCN', 2003, 2013, 1753, 90, 220, 60, 4306, 1795, 1814, 165, 1410, 72, 660, '5W-30', 5.6, 90, '195/65 R15', 2.6, 3.0, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('1.5 EcoBlue', 'Z2GA-TCN', 2019, 2023, 1499, 100, 240, 50, 4425, 1835, 1844, 165, 1495, 72, 680, '0W-20', 6.2, 90, '205/60 R16', 2.6, 3.0, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('2.0 EcoBlue', 'DTRC-TCN', 2024, 2026, 1968, 122, 320, 50, 4500, 1855, 1833, 160, 1545, 74, 700, '0W-30', 5.5, 90, '205/60 R16', 2.6, 3.0, [TrEcuLibrary.boschEdc17C46, TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-transit', 'Ford', 'Transit', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 TDCi', 'DRFB-TRN', 2006, 2016, 2198, 155, 385, 80, 5981, 2059, 2547, 175, 2090, 95, 840, '5W-30', 9.7, 90, '235/65 R16', 4.0, 4.5, [TrEcuLibrary.fordSid206, TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('2.0 EcoBlue', 'YLFS', 2016, 2026, 1995, 165, 390, 80, 5981, 2059, 2547, 175, 2145, 95, 850, '0W-30', 9.7, 90, '235/65 R16', 4.0, 4.5, [TrEcuLibrary.commercialDieselEdc17, TrEcuLibrary.fordSid206]),
    ]),
    CatalogBuilders.model('ford-transit-custom', 'Ford', 'Transit Custom', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 TDCi', 'CVFF-CST', 2013, 2016, 2198, 155, 385, 80, 4972, 1986, 1979, 165, 1920, 85, 780, '5W-30', 9.7, 90, '215/65 R16', 3.4, 3.7, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('2.0 EcoBlue', 'YNFS-CST', 2016, 2026, 1995, 136, 360, 70, 5050, 2032, 1966, 165, 1945, 85, 780, '0W-30', 9.7, 90, '215/65 R16', 3.4, 3.7, [TrEcuLibrary.fordSid206, TrEcuLibrary.commercialDieselEdc17]),
    ]),
    CatalogBuilders.model('ford-ranger', 'Ford', 'Ranger', 'Hafif Ticari', [
      CatalogBuilders.dizel('2.2 TDCi 4x4', 'GBVAJQJ', 2012, 2019, 2198, 160, 385, 80, 5362, 1860, 1815, 229, 2090, 85, 760, '5W-30', 8.6, 90, '265/65 R17', 2.4, 2.6, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('3.2 TDCi Wildtrak 4x4', 'SA2R-RNG', 2012, 2019, 3198, 200, 470, 80, 5362, 1860, 1848, 237, 2245, 90, 820, '5W-30', 9.8, 90, '265/60 R18', 2.4, 2.6, [TrEcuLibrary.fordSid206]),
      CatalogBuilders.dizel('2.0 EcoBlue Bi-Turbo', 'YN2X-RNG', 2019, 2026, 1996, 205, 500, 80, 5370, 1918, 1884, 237, 2295, 85, 780, '0W-30', 6.5, 90, '255/65 R18', 2.4, 2.6, [TrEcuLibrary.fordSid206, TrEcuLibrary.commercialDieselEdc17]),
    ]),

    // ======================= BMW & MINI =======================
    CatalogBuilders.model('bmw-1', 'BMW', '1 Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('116i (N13 1.6)', 'N13B16', 2011, 2015, 1598, 136, 220, 52, 4324, 1765, 1421, 135, 1365, 70, 640, '5W-30', 4.2, 108, '205/55 R16', 2.3, 2.5, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.benzin('118i (B38 1.5)', 'B38A15', 2015, 2026, 1499, 136, 220, 42, 4361, 1800, 1459, 135, 1395, 70, 640, '0W-30', 4.25, 108, '205/55 R16', 2.3, 2.5, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('116d', 'B37C15', 2015, 2024, 1496, 116, 270, 42, 4319, 1799, 1434, 135, 1415, 80, 740, '5W-30', 4.4, 92, '205/55 R16', 2.3, 2.5, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('118d', 'B47D20-1', 2015, 2024, 1995, 150, 350, 52, 4329, 1765, 1421, 135, 1450, 80, 740, '5W-30', 5.0, 92, '225/45 R17', 2.4, 2.5, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-2', 'BMW', '2 Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('218i Gran Coupe', 'B38-218', 2015, 2026, 1499, 136, 220, 42, 4526, 1800, 1420, 135, 1425, 70, 640, '0W-30', 4.25, 108, '225/45 R17', 2.4, 2.5, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('216d Active Tourer', 'B37-216D', 2015, 2021, 1496, 116, 270, 51, 4342, 1800, 1555, 150, 1445, 80, 740, '5W-30', 4.4, 92, '205/60 R16', 2.4, 2.5, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('218d Gran Coupe', 'B47-218D', 2015, 2025, 1995, 150, 350, 50, 4526, 1800, 1420, 135, 1505, 80, 740, '5W-30', 5.0, 92, '225/45 R17', 2.4, 2.5, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-3', 'BMW', '3 Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('316i', 'N13B16-3', 2012, 2015, 1598, 136, 220, 60, 4624, 1811, 1429, 136, 1475, 75, 680, '5W-30', 4.2, 108, '205/60 R16', 2.3, 2.5, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.benzin('318i', 'B38B15-3', 2015, 2020, 1499, 136, 220, 60, 4633, 1811, 1429, 136, 1470, 75, 680, '0W-30', 4.25, 108, '225/50 R17', 2.3, 2.5, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.benzin('320i', 'B48B20', 2015, 2026, 1597, 170, 250, 59, 4713, 1827, 1440, 136, 1525, 80, 720, '0W-30', 5.25, 108, '225/45 R18', 2.4, 2.6, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('320d', 'B47D20', 2002, 2026, 1995, 190, 400, 59, 4713, 1827, 1440, 136, 1570, 90, 820, '5W-30', 5.0, 92, '225/50 R17', 2.4, 2.6, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-4', 'BMW', '4 Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('418i', 'B38-418', 2015, 2020, 1499, 136, 220, 60, 4638, 1825, 1377, 130, 1495, 75, 680, '0W-30', 4.25, 108, '225/50 R17', 2.4, 2.6, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.benzin('420i', 'B48-420', 2014, 2026, 1597, 170, 250, 59, 4768, 1852, 1383, 130, 1575, 80, 720, '0W-30', 5.25, 108, '225/45 R18', 2.4, 2.6, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('420d xDrive', 'B47-420D', 2014, 2024, 1995, 190, 400, 57, 4640, 1825, 1392, 130, 1665, 90, 820, '5W-30', 5.0, 92, '225/45 R18', 2.4, 2.6, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-5', 'BMW', '5 Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('520i (N20 1.6)', 'N20B16-5', 2013, 2017, 1592, 170, 250, 70, 4907, 1860, 1464, 140, 1670, 80, 720, '5W-30', 5.0, 108, '225/55 R17', 2.4, 2.6, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.benzin('520i (B48)', 'B48-520', 2017, 2026, 1597, 170, 250, 68, 5060, 1900, 1515, 144, 1720, 85, 760, '0W-30', 5.25, 108, '245/45 R18', 2.5, 2.7, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('520d', 'B47-520D', 2005, 2026, 1995, 197, 400, 60, 5060, 1900, 1515, 144, 1850, 95, 850, '5W-30', 5.0, 92, '225/55 R17', 2.5, 2.7, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('525d xDrive', 'N47S1-525D', 2012, 2017, 1995, 218, 450, 70, 4907, 1860, 1464, 140, 1815, 95, 850, '5W-30', 5.2, 92, '245/45 R18', 2.5, 2.7, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-7', 'BMW', '7 Serisi', 'Binek Otomobil', [
      CatalogBuilders.dizel('730d xDrive', 'B57D30-7', 2008, 2025, 2993, 286, 650, 78, 5120, 1902, 1467, 140, 1955, 105, 900, '5W-30', 6.5, 92, '245/50 R18', 2.5, 2.7, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('740d xDrive', 'B57D30T-7', 2015, 2026, 2993, 340, 700, 74, 5391, 1950, 1544, 140, 2255, 105, 920, '0W-30', 6.5, 92, '255/45 R19', 2.6, 2.8, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-i4', 'BMW', 'i4', 'Binek Otomobil', [
      CatalogBuilders.elektrik('eDrive35 (70.2 kWh)', 'BMW-I4-35', 2023, 2026, 286, 400, 4783, 1852, 1448, 125, 2065, 42, '225/55 R17', 2.6, 2.8, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('eDrive40 (83.9 kWh)', 'BMW-I4-40', 2022, 2026, 340, 430, 4783, 1852, 1448, 125, 2125, 42, '245/45 R18', 2.6, 2.8, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('bmw-i5', 'BMW', 'i5', 'Binek Otomobil', [
      CatalogBuilders.elektrik('eDrive40 (81.2 kWh)', 'BMW-I5', 2024, 2026, 340, 430, 5060, 1900, 1515, 144, 2205, 42, '245/45 R19', 2.6, 2.8, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('M60 xDrive (81.2 kWh)', 'BMW-I5-M60', 2024, 2026, 601, 820, 5060, 1900, 1505, 140, 2380, 42, '245/40 R20', 2.7, 2.9, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('bmw-x1', 'BMW', 'X1', 'SUV / Crossover', [
      CatalogBuilders.benzin('sDrive18i', 'B38-X1', 2016, 2026, 1499, 136, 220, 51, 4500, 1845, 1642, 205, 1505, 70, 640, '0W-30', 4.25, 108, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.benzin('sDrive20i', 'B38-X1-20I', 2023, 2026, 1499, 170, 280, 54, 4500, 1845, 1642, 205, 1575, 70, 640, '0W-20', 4.25, 106, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('sDrive16d', 'B37-X1D', 2016, 2023, 1496, 116, 270, 51, 4447, 1821, 1598, 183, 1500, 80, 740, '5W-30', 4.4, 92, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('xDrive20d', 'B47-X1D', 2011, 2024, 1995, 190, 400, 51, 4447, 1821, 1598, 183, 1645, 85, 780, '5W-30', 5.0, 92, '225/50 R18', 2.4, 2.4, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-x2', 'BMW', 'X2', 'SUV / Crossover', [
      CatalogBuilders.benzin('sDrive18i', 'B38-X2', 2018, 2023, 1499, 136, 220, 51, 4360, 1824, 1526, 182, 1470, 70, 640, '0W-30', 4.25, 108, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.benzin('sDrive20i', 'B38-X2-20I', 2024, 2026, 1499, 170, 280, 54, 4554, 1845, 1590, 207, 1570, 70, 640, '0W-20', 4.25, 106, '225/55 R18', 2.4, 2.4, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('sDrive16d', 'B37-X2D', 2018, 2023, 1496, 116, 270, 51, 4360, 1824, 1526, 182, 1495, 80, 740, '5W-30', 4.4, 92, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-ix1', 'BMW', 'iX1', 'SUV / Crossover', [
      CatalogBuilders.elektrik('eDrive20 (64.8 kWh)', 'BMW-IX1-20', 2023, 2026, 204, 250, 4500, 1845, 1616, 170, 1940, 42, '225/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('xDrive30 (64.8 kWh)', 'BMW-IX1', 2023, 2026, 313, 494, 4500, 1845, 1616, 170, 2085, 42, '245/45 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('bmw-x3', 'BMW', 'X3', 'SUV / Crossover', [
      CatalogBuilders.benzin('sDrive20i', 'B48-X3', 2018, 2025, 1597, 170, 250, 65, 4708, 1891, 1676, 204, 1790, 80, 720, '0W-30', 5.25, 108, '225/60 R18', 2.4, 2.5, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('xDrive20d', 'B47-X3', 2007, 2026, 1995, 190, 400, 60, 4708, 1891, 1676, 204, 1825, 90, 820, '5W-30', 5.0, 92, '225/60 R18', 2.4, 2.5, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('xDrive30d', 'B57-X3', 2012, 2025, 2993, 286, 650, 68, 4708, 1891, 1676, 204, 1945, 95, 850, '5W-30', 6.5, 92, '245/50 R19', 2.5, 2.6, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-x5', 'BMW', 'X5', 'SUV / Crossover', [
      CatalogBuilders.dizel('xDrive25d', 'B47-X5', 2014, 2021, 1995, 231, 500, 80, 4922, 2004, 1745, 214, 2110, 95, 850, '5W-30', 5.0, 92, '255/55 R18', 2.5, 2.6, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('xDrive30d', 'B57-X5', 2007, 2026, 2993, 298, 670, 80, 4935, 2004, 1765, 214, 2220, 105, 900, '5W-30', 6.5, 92, '275/45 R20', 2.5, 2.7, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('bmw-x6', 'BMW', 'X6', 'SUV / Crossover', [
      CatalogBuilders.dizel('xDrive30d', 'B57-X6', 2009, 2026, 2993, 298, 670, 80, 4960, 2004, 1700, 216, 2225, 105, 900, '5W-30', 6.5, 92, '275/45 R20', 2.5, 2.7, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('xDrive40d', 'B57S-X6', 2010, 2026, 2993, 352, 720, 80, 4960, 2004, 1700, 216, 2270, 105, 920, '0W-30', 6.5, 92, '275/40 R21', 2.6, 2.8, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('mini-cooper', 'Mini', 'Cooper', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 Atmosferik', 'N16B16-MNI', 2004, 2013, 1598, 122, 160, 40, 3723, 1683, 1407, 130, 1140, 55, 500, '5W-30', 4.2, 105, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.bmwMevd17]),
      CatalogBuilders.benzin('1.5 Turbo', 'B38-MNI', 2014, 2026, 1499, 136, 220, 40, 3863, 1727, 1414, 130, 1190, 65, 580, '0W-30', 4.25, 108, '205/45 R17', 2.4, 2.2, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('1.5 D', 'B37-MNI', 2014, 2021, 1496, 116, 270, 40, 3821, 1727, 1414, 130, 1215, 70, 640, '5W-30', 4.4, 92, '195/55 R16', 2.4, 2.2, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('1.6 D', 'N47C16-MNI', 2010, 2014, 1598, 112, 270, 40, 3723, 1683, 1407, 130, 1165, 70, 640, '5W-30', 5.0, 92, '195/55 R16', 2.3, 2.2, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('mini-countryman', 'Mini', 'Countryman', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.6 Atmosferik', 'N16B16-CNT', 2011, 2016, 1598, 122, 160, 47, 4097, 1789, 1561, 155, 1335, 60, 540, '5W-30', 4.2, 105, '205/55 R17', 2.3, 2.3, [TrEcuLibrary.bmwMevd17]),
      CatalogBuilders.benzin('1.5 Turbo', 'B38-CNT', 2017, 2026, 1499, 136, 220, 51, 4433, 1843, 1656, 202, 1465, 65, 600, '0W-30', 4.25, 108, '225/55 R17', 2.4, 2.3, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('1.6 D', 'N47C16-CNT', 2011, 2016, 1598, 112, 270, 47, 4097, 1789, 1561, 155, 1385, 70, 660, '5W-30', 5.0, 92, '205/55 R17', 2.4, 2.3, [TrEcuLibrary.bmwEdc17]),
      CatalogBuilders.dizel('1.5 D', 'B37-CNT', 2017, 2021, 1496, 116, 270, 51, 4299, 1822, 1557, 165, 1475, 70, 660, '5W-30', 4.4, 92, '225/55 R17', 2.4, 2.3, [TrEcuLibrary.bmwEdc17]),
    ]),
    CatalogBuilders.model('mini-clubman', 'Mini', 'Clubman', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 Turbo', 'B38-CLB', 2016, 2024, 1499, 136, 220, 48, 4266, 1800, 1441, 141, 1405, 65, 580, '0W-30', 4.25, 108, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.bmwMevd17], turbo: true),
      CatalogBuilders.dizel('1.5 D', 'B37-CLB', 2016, 2021, 1496, 116, 270, 48, 4253, 1800, 1441, 141, 1435, 70, 640, '5W-30', 4.4, 92, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.bmwEdc17]),
    ]),

    // ======================= MERCEDES-BENZ & SMART =======================
    CatalogBuilders.model('mb-a', 'Mercedes-Benz', 'A Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('A180', 'M270-A180', 2013, 2018, 1595, 122, 200, 50, 4299, 1780, 1433, 130, 1370, 70, 640, '5W-30', 5.8, 92, '205/55 R16', 2.4, 2.2, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.benzin('A200', 'M282-A', 2018, 2026, 1332, 163, 250, 43, 4419, 1796, 1440, 130, 1410, 70, 640, '5W-30', 5.1, 92, '205/55 R17', 2.4, 2.3, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.dizel('A180d', 'OM608-A', 2013, 2024, 1461, 116, 260, 43, 4419, 1796, 1440, 130, 1445, 75, 680, '5W-30', 4.8, 90, '205/55 R17', 2.4, 2.3, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-cla', 'Mercedes-Benz', 'CLA', 'Binek Otomobil', [
      CatalogBuilders.benzin('CLA 180', 'M270-CLA', 2013, 2019, 1595, 122, 200, 50, 4630, 1777, 1432, 130, 1395, 70, 640, '5W-30', 5.8, 92, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.benzin('CLA 200', 'M282-CLA', 2019, 2026, 1332, 163, 250, 43, 4688, 1830, 1439, 130, 1435, 70, 640, '5W-30', 5.1, 92, '225/45 R18', 2.4, 2.3, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.dizel('CLA 180d', 'OM608-CLA', 2013, 2023, 1461, 116, 260, 43, 4688, 1830, 1439, 130, 1495, 75, 680, '5W-30', 4.8, 90, '225/45 R18', 2.4, 2.3, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-b', 'Mercedes-Benz', 'B Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('B180', 'M270-B180', 2012, 2019, 1595, 122, 200, 50, 4393, 1786, 1557, 135, 1425, 70, 640, '5W-30', 5.8, 92, '205/55 R16', 2.4, 2.2, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.benzin('B200', 'M282-B200', 2019, 2025, 1332, 163, 250, 43, 4419, 1796, 1562, 135, 1460, 70, 640, '5W-30', 5.1, 92, '205/55 R17', 2.4, 2.3, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.dizel('B180d', 'OM608-B', 2006, 2023, 1461, 116, 260, 43, 4419, 1796, 1562, 135, 1485, 75, 680, '5W-30', 4.8, 90, '205/55 R17', 2.4, 2.3, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-c', 'Mercedes-Benz', 'C Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('C180 Kompressor', 'M271-C180', 2002, 2011, 1796, 156, 230, 62, 4581, 1770, 1447, 135, 1485, 75, 680, '5W-40', 5.5, 92, '205/55 R16', 2.3, 2.4, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.benzin('C180 Turbo', 'M274', 2014, 2021, 1595, 156, 250, 66, 4686, 1810, 1442, 135, 1465, 75, 680, '5W-40', 6.5, 92, '225/50 R17', 2.4, 2.5, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.benzin('C200 4MATIC', 'M254-C200', 2021, 2026, 1496, 204, 300, 66, 4751, 1820, 1437, 135, 1715, 75, 680, '0W-20', 6.0, 92, '225/45 R18', 2.4, 2.5, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.dizel('C200d', 'OM626-C200D', 2014, 2021, 1598, 136, 300, 66, 4686, 1810, 1442, 135, 1525, 80, 740, '5W-30', 6.0, 91, '225/50 R17', 2.4, 2.5, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('C220d', 'OM654', 2008, 2026, 1950, 200, 440, 66, 4751, 1820, 1437, 135, 1755, 85, 780, '0W-30', 6.3, 91, '225/45 R18', 2.4, 2.6, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-e', 'Mercedes-Benz', 'E Serisi', 'Binek Otomobil', [
      CatalogBuilders.benzin('E180', 'M274-E', 2013, 2026, 1595, 170, 250, 66, 4949, 1880, 1468, 138, 1720, 80, 720, '5W-40', 6.5, 92, '225/55 R17', 2.4, 2.5, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.benzin('E200', 'M264-E200', 2009, 2026, 1991, 197, 320, 66, 4949, 1880, 1468, 138, 1745, 80, 720, '0W-20', 6.6, 92, '245/45 R18', 2.4, 2.6, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.dizel('E220d', 'OM654-E', 2009, 2026, 1950, 194, 400, 66, 4949, 1880, 1468, 138, 1795, 85, 780, '5W-30', 6.3, 91, '245/45 R18', 2.4, 2.6, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('E250 CDI', 'OM651-E', 2009, 2016, 2143, 204, 500, 80, 4879, 1854, 1474, 138, 1785, 85, 780, '5W-30', 6.5, 91, '245/45 R17', 2.4, 2.6, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('E350d', 'OM656-E', 2010, 2023, 2925, 286, 600, 66, 4935, 1852, 1460, 138, 1920, 95, 850, '5W-30', 8.0, 91, '245/45 R18', 2.5, 2.7, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-cls', 'Mercedes-Benz', 'CLS', 'Binek Otomobil', [
      CatalogBuilders.dizel('CLS 350 CDI', 'OM642-CLS', 2011, 2018, 2987, 258, 620, 80, 4940, 1881, 1416, 130, 1855, 95, 850, '5W-30', 8.0, 91, '255/40 R18', 2.5, 2.6, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('CLS 300d', 'OM654-CLS', 2018, 2024, 1950, 265, 550, 66, 4988, 1890, 1435, 130, 1845, 85, 780, '5W-30', 6.3, 91, '245/40 R19', 2.5, 2.6, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('CLS 400d 4MATIC', 'OM656-CLS', 2018, 2024, 2925, 330, 700, 66, 4988, 1890, 1435, 130, 1945, 95, 850, '5W-30', 8.0, 91, '245/40 R19', 2.5, 2.7, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-s', 'Mercedes-Benz', 'S Serisi', 'Binek Otomobil', [
      CatalogBuilders.dizel('S350d 4MATIC', 'OM656-S350', 2006, 2026, 2989, 313, 650, 76, 5289, 1921, 1503, 140, 2110, 105, 900, '5W-30', 8.0, 91, '255/45 R19', 2.5, 2.7, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('S400d 4MATIC', 'OM656-S400', 2017, 2025, 2925, 330, 700, 76, 5289, 1921, 1503, 140, 2140, 105, 920, '5W-30', 8.0, 91, '255/40 R20', 2.6, 2.8, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.benzin('S500 4MATIC', 'M256-S500', 2014, 2026, 2999, 449, 560, 76, 5289, 1921, 1503, 140, 2075, 95, 850, '0W-20', 8.5, 92, '255/40 R20', 2.6, 2.8, [TrEcuLibrary.mercedesMed40], turbo: true),
    ]),
    CatalogBuilders.model('mb-gla', 'Mercedes-Benz', 'GLA', 'SUV / Crossover', [
      CatalogBuilders.dizel('GLA 180d', 'OM607-GLA', 2015, 2020, 1461, 109, 260, 50, 4424, 1804, 1494, 155, 1445, 75, 680, '5W-30', 4.5, 90, '215/60 R17', 2.4, 2.3, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.benzin('GLA 200', 'M282-GLA', 2015, 2026, 1332, 163, 250, 43, 4410, 1834, 1611, 165, 1485, 70, 640, '5W-30', 5.1, 92, '235/55 R18', 2.4, 2.3, [TrEcuLibrary.mercedesMed40], turbo: true),
    ]),
    CatalogBuilders.model('mb-glb', 'Mercedes-Benz', 'GLB', 'SUV / Crossover', [
      CatalogBuilders.benzin('GLB 200', 'M282-GLB', 2020, 2026, 1332, 163, 250, 52, 4634, 1834, 1658, 175, 1555, 70, 640, '5W-30', 5.1, 92, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.dizel('GLB 200d 4MATIC', 'OM654-GLB', 2020, 2026, 1950, 150, 320, 60, 4634, 1834, 1658, 175, 1735, 80, 740, '5W-30', 6.3, 91, '235/55 R18', 2.5, 2.5, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-eqa', 'Mercedes-Benz', 'EQA', 'SUV / Crossover', [
      CatalogBuilders.elektrik('EQA 250+ (70.5 kWh)', 'MB-EQA', 2022, 2026, 190, 385, 4463, 1834, 1624, 160, 2050, 42, '235/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('EQA 350 4MATIC (66.5 kWh)', 'MB-EQA-350', 2022, 2026, 292, 520, 4463, 1834, 1624, 160, 2105, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('mb-eqb', 'Mercedes-Benz', 'EQB', 'SUV / Crossover', [
      CatalogBuilders.elektrik('EQB 250+ (70.5 kWh)', 'MB-EQB', 2022, 2026, 190, 385, 4684, 1834, 1667, 165, 2115, 42, '235/55 R18', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('EQB 350 4MATIC (66.5 kWh)', 'MB-EQB-350', 2022, 2026, 292, 520, 4684, 1834, 1667, 165, 2175, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('mb-glc', 'Mercedes-Benz', 'GLC', 'SUV / Crossover', [
      CatalogBuilders.benzin('GLC 200 4MATIC', 'M254-GLC', 2023, 2026, 1999, 204, 320, 62, 4716, 1890, 1640, 185, 1910, 75, 680, '0W-20', 6.0, 92, '235/60 R18', 2.5, 2.5, [TrEcuLibrary.mercedesMed40], turbo: true),
      CatalogBuilders.dizel('GLC 220d 4MATIC', 'OM654-GLC', 2015, 2026, 1993, 197, 440, 62, 4716, 1890, 1640, 185, 2000, 85, 780, '0W-30', 6.3, 91, '235/60 R18', 2.5, 2.5, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('GLC 300d 4MATIC', 'OM654M-GLC', 2020, 2026, 1993, 269, 550, 62, 4716, 1890, 1640, 185, 2020, 85, 780, '0W-30', 6.3, 91, '235/55 R19', 2.5, 2.6, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-gle', 'Mercedes-Benz', 'GLE', 'SUV / Crossover', [
      CatalogBuilders.dizel('GLE 300d 4MATIC', 'OM654-GLE', 2019, 2026, 1993, 269, 550, 85, 4924, 1947, 1772, 202, 2245, 90, 820, '0W-30', 6.3, 91, '275/50 R20', 2.5, 2.6, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('GLE 350d 4MATIC', 'OM656-GLE', 2015, 2023, 2925, 272, 600, 85, 4924, 1947, 1772, 202, 2295, 95, 850, '5W-30', 8.0, 91, '275/50 R20', 2.5, 2.6, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-eqe', 'Mercedes-Benz', 'EQE', 'Binek Otomobil', [
      CatalogBuilders.elektrik('EQE 350+ (90.6 kWh)', 'MB-EQE', 2022, 2026, 292, 565, 4946, 1961, 1510, 140, 2385, 42, '255/45 R19', 2.6, 2.7, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('EQE 350 4MATIC (90.6 kWh)', 'MB-EQE-4M', 2023, 2026, 292, 765, 4946, 1961, 1510, 140, 2465, 42, '255/45 R19', 2.6, 2.7, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('mb-vito', 'Mercedes-Benz', 'Vito', 'Hafif Ticari', [
      CatalogBuilders.dizel('111 CDI', 'OM622-VTO', 2014, 2020, 1598, 114, 270, 57, 5140, 1928, 1910, 165, 1965, 85, 760, '5W-30', 6.0, 90, '205/65 R16', 2.9, 3.1, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('114 CDI', 'OM654-V114', 2015, 2026, 1950, 136, 330, 70, 5140, 1928, 1910, 165, 2040, 92, 850, '5W-30', 6.3, 91, '225/55 R17', 2.9, 3.1, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('116 CDI', 'OM654-VTO', 2014, 2026, 1950, 163, 380, 70, 5140, 1928, 1910, 165, 2090, 95, 850, '5W-30', 6.3, 91, '225/55 R17', 2.9, 3.1, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('119 CDI', 'OM654-V119', 2015, 2026, 1950, 190, 440, 70, 5370, 1928, 1910, 165, 2130, 95, 850, '5W-30', 6.3, 91, '245/45 R18', 2.9, 3.1, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-citan', 'Mercedes-Benz', 'Citan', 'Hafif Ticari', [
      CatalogBuilders.dizel('109 CDI', 'OM607-CTN', 2013, 2021, 1461, 90, 200, 60, 4321, 1829, 1816, 160, 1410, 70, 640, '5W-30', 4.5, 90, '195/65 R15', 2.4, 2.7, [TrEcuLibrary.mercedesCrd3]),
      CatalogBuilders.dizel('110 CDI', 'OM608-CTN', 2022, 2026, 1461, 95, 260, 54, 4498, 1859, 1811, 160, 1495, 70, 660, '5W-30', 4.8, 90, '205/60 R16', 2.4, 2.7, [TrEcuLibrary.mercedesCrd3]),
    ]),
    CatalogBuilders.model('mb-sprinter', 'Mercedes-Benz', 'Sprinter', 'Hafif Ticari', [
      CatalogBuilders.dizel('316 CDI', 'OM651-SPR', 2007, 2021, 2143, 163, 360, 71, 5932, 2020, 2616, 185, 2245, 95, 850, '5W-30', 11.5, 91, '235/65 R16', 4.2, 4.6, [TrEcuLibrary.mercedesCrd3, TrEcuLibrary.commercialDieselEdc17]),
      CatalogBuilders.dizel('317 CDI', 'OM654-SPR', 2021, 2026, 1950, 170, 400, 71, 5932, 2020, 2616, 185, 2280, 95, 850, '0W-30', 7.0, 91, '235/65 R16', 4.2, 4.6, [TrEcuLibrary.mercedesCrd3, TrEcuLibrary.commercialDieselEdc17]),
    ]),
    CatalogBuilders.model('smart-fortwo', 'Smart', 'ForTwo', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0', 'M281', 2008, 2020, 999, 71, 91, 35, 2695, 1663, 1555, 130, 880, 45, 400, '5W-30', 3.5, 90, '165/65 R15', 2.0, 2.5, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('0.9 Turbo', 'H4B-SMT', 2015, 2020, 898, 90, 135, 35, 2695, 1663, 1555, 130, 920, 48, 430, '5W-30', 4.1, 91, '185/50 R16', 2.0, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.elektrik('EQ ForTwo (17.6 kWh)', 'SMT-EQ2', 2020, 2024, 82, 160, 2695, 1663, 1555, 130, 1095, 38, '165/65 R15', 2.2, 2.5, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('smart-forfour', 'Smart', 'ForFour', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.0', 'M281-4', 2015, 2020, 999, 71, 91, 35, 3495, 1665, 1554, 132, 975, 45, 400, '5W-30', 3.5, 90, '165/65 R15', 2.0, 2.5, [TrEcuLibrary.boschMed17]),
      CatalogBuilders.benzin('0.9 Turbo', 'H4B-SMT4', 2015, 2020, 898, 90, 135, 35, 3495, 1665, 1554, 132, 995, 48, 430, '5W-30', 4.1, 91, '185/50 R16', 2.0, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
    ]),
    CatalogBuilders.model('smart-1', 'Smart', '#1', 'SUV / Crossover', [
      CatalogBuilders.elektrik('#1 Pro+ (66 kWh)', 'SMT-EV', 2023, 2026, 272, 343, 4270, 1822, 1636, 182, 1800, 42, '235/45 R19', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
    ]),

    // ======================= PORSCHE, LAND ROVER, JAGUAR, VOLVO =======================
    CatalogBuilders.model('porsche-macan', 'Porsche', 'Macan', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 Turbo', 'CYMC', 2014, 2025, 1984, 265, 400, 75, 4726, 1922, 1621, 190, 1845, 85, 760, '0W-20', 5.2, 96, '235/60 R18', 2.4, 2.6, [TrEcuLibrary.porscheVagMg1], turbo: true),
      CatalogBuilders.benzin('3.0 V6 S', 'DLZB-MCN', 2014, 2021, 2995, 354, 480, 75, 4696, 1923, 1624, 190, 1945, 90, 820, '0W-20', 7.6, 96, '235/55 R19', 2.4, 2.6, [TrEcuLibrary.porscheVagMg1], turbo: true),
      CatalogBuilders.dizel('3.0 V6 S Diesel', 'MCD-UD', 2014, 2018, 2967, 258, 580, 75, 4681, 1923, 1624, 190, 1880, 95, 850, '5W-30', 6.7, 92, '235/60 R18', 2.4, 2.6, [TrEcuLibrary.boschEdc17C46]),
      CatalogBuilders.elektrik('Macan Electric (100 kWh)', 'POR-MCN-EV', 2024, 2026, 408, 650, 4784, 1938, 1622, 185, 2330, 42, '255/55 R20', 2.6, 2.8, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('porsche-cayenne', 'Porsche', 'Cayenne', 'SUV / Crossover', [
      CatalogBuilders.benzin('3.0 V6 Turbo', 'DCBE-CYN', 2018, 2026, 2995, 353, 500, 90, 4930, 1983, 1698, 210, 2130, 95, 850, '0W-20', 7.6, 96, '255/55 R20', 2.5, 2.7, [TrEcuLibrary.porscheVagMg1], turbo: true),
      CatalogBuilders.hibrit('3.0 V6 E-Hybrid', 'DCBE-CYN-HYB', 2019, 2026, 2995, 470, 650, 70, 4930, 1983, 1696, 210, 2425, 90, 800, '0W-20', 7.6, 92, '255/55 R20', 2.6, 2.8, [TrEcuLibrary.porscheVagMg1, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('3.0 V6 Diesel', 'MCV-CYN', 2010, 2018, 2967, 262, 580, 85, 4855, 1939, 1705, 210, 2110, 95, 850, '5W-30', 7.7, 92, '255/55 R18', 2.5, 2.7, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('porsche-panamera', 'Porsche', 'Panamera', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.9 V6 Twin-Turbo', 'DGPA-PNM', 2017, 2026, 2894, 353, 500, 75, 5052, 1937, 1423, 130, 1960, 90, 800, '0W-20', 7.5, 96, '265/45 R19', 2.5, 2.7, [TrEcuLibrary.porscheVagMg1], turbo: true),
      CatalogBuilders.hibrit('2.9 V6 4 E-Hybrid', 'DGPB-PNM-HYB', 2017, 2026, 2894, 470, 650, 80, 5052, 1937, 1423, 130, 2230, 85, 760, '0W-20', 7.5, 92, '265/45 R19', 2.6, 2.8, [TrEcuLibrary.porscheVagMg1, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('3.0 V6 Diesel', 'MCR-PNM', 2011, 2016, 2967, 250, 550, 80, 5015, 1931, 1418, 130, 1880, 95, 850, '5W-30', 7.7, 92, '245/50 R18', 2.5, 2.7, [TrEcuLibrary.boschEdc17C46]),
    ]),
    CatalogBuilders.model('porsche-taycan', 'Porsche', 'Taycan', 'Binek Otomobil', [
      CatalogBuilders.elektrik('Performance Battery (89 kWh)', 'POR-TYC-89', 2020, 2026, 408, 410, 4963, 1966, 1379, 128, 2170, 42, '225/55 R19', 2.7, 2.8, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Performance Battery Plus (105 kWh)', 'POR-EV', 2020, 2026, 435, 420, 4963, 1966, 1379, 128, 2245, 42, '245/45 R20', 2.7, 2.8, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('4S Cross Turismo AWD', 'POR-TYC-4S', 2021, 2026, 598, 710, 4974, 1967, 1409, 146, 2355, 42, '245/45 R20', 2.7, 2.9, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('porsche-911', 'Porsche', '911', 'Binek Otomobil', [
      CatalogBuilders.benzin('Carrera 3.0 Twin-Turbo', 'DKK-911', 2016, 2026, 2981, 394, 450, 64, 4542, 1852, 1300, 115, 1520, 75, 680, '0W-40', 8.0, 96, '245/35 R20', 2.3, 2.7, [TrEcuLibrary.porscheVagMg1], turbo: true),
      CatalogBuilders.benzin('Carrera S 3.0 Twin-Turbo', 'DKKA-911S', 2016, 2026, 2981, 450, 530, 64, 4519, 1852, 1300, 115, 1545, 75, 680, '0W-40', 8.0, 96, '245/35 R20', 2.3, 2.7, [TrEcuLibrary.porscheVagMg1], turbo: true),
    ]),
    CatalogBuilders.model('lr-evoque', 'Land Rover', 'Range Rover Evoque', 'SUV / Crossover', [
      CatalogBuilders.hibrit('1.5 P300e PHEV', 'PT153-EVQ', 2021, 2026, 1498, 269, 540, 57, 4371, 1904, 1649, 212, 2157, 80, 720, '0W-20', 5.2, 92, '235/50 R20', 2.5, 2.5, [TrEcuLibrary.jlrBosch, TrEcuLibrary.evVcuController]),
      CatalogBuilders.benzin('2.0 Si4', 'PT204', 2012, 2020, 1997, 240, 340, 68, 4370, 1900, 1635, 212, 1640, 80, 720, '5W-30', 5.4, 94, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.jlrBosch], turbo: true),
      CatalogBuilders.dizel('2.0 TD4 (D165)', '204DTD', 2015, 2026, 1999, 163, 380, 65, 4371, 1904, 1649, 212, 1890, 90, 820, '0W-30', 6.5, 92, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('2.2 SD4', 'DW12-EVQ', 2012, 2015, 2179, 190, 420, 60, 4355, 1900, 1635, 212, 1685, 85, 760, '5W-30', 5.9, 90, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('lr-velar', 'Land Rover', 'Range Rover Velar', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 P250', 'PT204-VLR', 2018, 2025, 1997, 250, 365, 82, 4797, 1930, 1683, 213, 1950, 85, 760, '0W-20', 7.0, 94, '255/55 R19', 2.5, 2.5, [TrEcuLibrary.jlrBosch], turbo: true),
      CatalogBuilders.dizel('2.0 D200', '204DTY-VLR', 2018, 2026, 1998, 204, 430, 68, 4797, 1930, 1683, 213, 2003, 90, 820, '0W-30', 6.5, 92, '255/50 R20', 2.5, 2.5, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('lr-rrsport', 'Land Rover', 'Range Rover Sport', 'SUV / Crossover', [
      CatalogBuilders.hibrit('3.0 P460e PHEV', 'AJ300P-RRS', 2023, 2026, 2996, 460, 660, 71, 4946, 2047, 1820, 216, 2735, 95, 850, '0W-20', 7.2, 92, '275/50 R21', 2.6, 2.7, [TrEcuLibrary.jlrBosch, TrEcuLibrary.evVcuController]),
      CatalogBuilders.dizel('3.0 TDV6', '306DT-RRS', 2010, 2022, 2993, 258, 600, 86, 4879, 1983, 1803, 213, 2180, 95, 850, '5W-30', 6.0, 92, '275/45 R21', 2.5, 2.7, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('3.0 D300 MHEV', 'AJ300D-RRS', 2022, 2026, 2997, 300, 650, 80, 4946, 2047, 1820, 216, 2360, 95, 850, '0W-30', 6.5, 92, '275/50 R21', 2.6, 2.7, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('lr-rr', 'Land Rover', 'Range Rover', 'SUV / Crossover', [
      CatalogBuilders.dizel('3.0 TDV6', '306DT-RR', 2013, 2021, 2993, 258, 600, 86, 5000, 1983, 1869, 220, 2295, 100, 880, '5W-30', 6.0, 92, '275/45 R21', 2.5, 2.7, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('3.0 D350 MHEV', 'AJ300D-RR', 2022, 2026, 2997, 350, 700, 80, 5052, 2047, 1870, 219, 2505, 105, 900, '0W-30', 6.5, 92, '275/50 R21', 2.6, 2.7, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('lr-discovery', 'Land Rover', 'Discovery', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.0 SD4', '204DTA-DSC', 2017, 2020, 1999, 240, 500, 77, 4970, 2073, 1888, 283, 2184, 95, 850, '0W-30', 6.5, 92, '255/55 R20', 2.5, 2.7, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('3.0 D250', 'AJ300D-DSC', 2017, 2026, 2997, 249, 570, 89, 4956, 2073, 1888, 283, 2365, 95, 850, '0W-30', 6.5, 92, '255/55 R20', 2.5, 2.7, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('lr-disc-sport', 'Land Rover', 'Discovery Sport', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.0 D165', '204DTY-DS', 2015, 2026, 1998, 163, 380, 65, 4597, 1904, 1727, 212, 1945, 90, 820, '0W-30', 6.5, 92, '235/60 R18', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('2.0 D200', '204DTY-DS2', 2020, 2026, 1998, 204, 430, 65, 4597, 1904, 1727, 212, 1965, 90, 820, '0W-30', 6.5, 92, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('lr-freelander', 'Land Rover', 'Freelander', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.2 TD4', '224DT-FL2', 2007, 2015, 2179, 150, 420, 68, 4500, 1910, 1740, 210, 1785, 85, 760, '5W-30', 5.9, 90, '235/65 R17', 2.3, 2.3, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('2.2 SD4', 'DW12-FL2', 2011, 2015, 2179, 190, 420, 68, 4500, 1910, 1740, 210, 1805, 85, 760, '5W-30', 5.9, 90, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('lr-defender', 'Land Rover', 'Defender', 'SUV / Crossover', [
      CatalogBuilders.dizel('2.0 D240', '204DTA-DFN', 2020, 2022, 1999, 240, 430, 89, 5018, 2008, 1967, 291, 2248, 95, 850, '0W-30', 6.5, 92, '255/65 R19', 2.5, 2.7, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('3.0 D250', 'AJ300D-DFN', 2021, 2026, 2997, 249, 570, 89, 5018, 2008, 1967, 291, 2415, 95, 850, '0W-30', 6.5, 92, '255/60 R20', 2.5, 2.7, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('3.0 D300', 'AJ300D-DFN3', 2021, 2026, 2997, 300, 650, 89, 5018, 2008, 1967, 291, 2425, 95, 850, '0W-30', 6.5, 92, '255/60 R20', 2.5, 2.7, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('jaguar-xe', 'Jaguar', 'XE', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 P250', 'AJ200P', 2016, 2024, 1997, 250, 365, 62, 4678, 1850, 1416, 130, 1611, 80, 720, '0W-20', 7.0, 94, '225/45 R18', 2.4, 2.4, [TrEcuLibrary.jlrBosch], turbo: true),
      CatalogBuilders.dizel('2.0 D180', 'AJ200D-XE', 2016, 2020, 1999, 180, 430, 56, 4672, 1850, 1416, 130, 1565, 85, 760, '0W-30', 6.5, 92, '225/50 R17', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('2.0 D200', 'AJ200D-JAG', 2021, 2024, 1998, 204, 430, 56, 4678, 1850, 1416, 130, 1690, 85, 780, '0W-30', 6.5, 92, '225/45 R18', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('jaguar-xf', 'Jaguar', 'XF', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 P250', 'AJ200P-XF', 2016, 2024, 1997, 250, 365, 74, 4962, 1880, 1456, 135, 1690, 80, 720, '0W-20', 7.0, 94, '245/45 R18', 2.4, 2.4, [TrEcuLibrary.jlrBosch], turbo: true),
      CatalogBuilders.dizel('2.0 D180', 'AJ200D-XF', 2015, 2020, 1999, 180, 430, 66, 4954, 1880, 1457, 135, 1660, 85, 780, '0W-30', 6.5, 92, '225/55 R17', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('2.0 D200', 'AJ200D-XF2', 2021, 2024, 1998, 204, 430, 66, 4962, 1880, 1456, 135, 1735, 85, 780, '0W-30', 6.5, 92, '245/45 R18', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('jaguar-ep', 'Jaguar', 'E-Pace', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 P250 AWD', 'AJ200P-EP', 2018, 2025, 1997, 249, 365, 68, 4395, 1900, 1648, 204, 1843, 80, 720, '0W-20', 7.0, 94, '235/60 R18', 2.4, 2.4, [TrEcuLibrary.jlrBosch], turbo: true),
      CatalogBuilders.dizel('2.0 D180 AWD', 'AJ200D-EP', 2018, 2021, 1999, 180, 430, 56, 4395, 1900, 1649, 204, 1843, 85, 780, '0W-30', 6.5, 92, '235/60 R18', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('2.0 D200 AWD', 'AJ200D-EP2', 2021, 2025, 1998, 204, 430, 65, 4395, 1900, 1648, 204, 1915, 85, 780, '0W-30', 6.5, 92, '235/55 R19', 2.4, 2.4, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('jaguar-fp', 'Jaguar', 'F-Pace', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 P250 AWD', 'AJ200P-FP', 2017, 2026, 1997, 250, 365, 82, 4747, 1936, 1664, 213, 1897, 85, 760, '0W-20', 7.0, 94, '255/55 R19', 2.4, 2.5, [TrEcuLibrary.jlrBosch], turbo: true),
      CatalogBuilders.dizel('2.0 D180 AWD', 'AJ200D-FP', 2016, 2020, 1999, 180, 430, 60, 4731, 1936, 1652, 213, 1810, 85, 780, '0W-30', 6.5, 92, '255/55 R19', 2.4, 2.5, [TrEcuLibrary.jlrBosch]),
      CatalogBuilders.dizel('2.0 D200 AWD', 'AJ200D-FP2', 2021, 2026, 1998, 204, 430, 62, 4747, 1936, 1664, 213, 1951, 90, 820, '0W-30', 6.5, 92, '255/50 R20', 2.4, 2.5, [TrEcuLibrary.jlrBosch]),
    ]),
    CatalogBuilders.model('volvo-s40', 'Volvo', 'S40', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 16V', 'B4164S3-S40', 2004, 2011, 1596, 100, 150, 55, 4476, 1770, 1454, 135, 1320, 55, 500, '5W-30', 4.0, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.fordEms2204]),
      CatalogBuilders.benzin('1.6 T4', 'B4164T-S40', 2010, 2012, 1596, 180, 240, 55, 4476, 1770, 1454, 135, 1395, 65, 580, '0W-20', 4.1, 92, '205/50 R17', 2.3, 2.2, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.dizel('1.6 D2', 'D4162T-S40', 2005, 2012, 1560, 115, 270, 52, 4476, 1770, 1454, 135, 1355, 70, 640, '5W-30', 3.8, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschEdc16C34, TrEcuLibrary.siemensSid807]),
    ]),
    CatalogBuilders.model('volvo-v40', 'Volvo', 'V40', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 T3', 'B4154T4-V40', 2015, 2019, 1498, 152, 250, 62, 4369, 1802, 1420, 135, 1422, 65, 580, '0W-20', 5.4, 92, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 D2', 'D4162T-V40', 2013, 2016, 1560, 115, 270, 52, 4369, 1802, 1420, 135, 1390, 70, 640, '5W-30', 3.8, 90, '205/55 R16', 2.3, 2.2, [TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('2.0 D2', 'D4204T8-V40', 2015, 2019, 1969, 120, 280, 40, 4369, 1802, 1420, 135, 1455, 74, 680, '0W-20', 5.2, 90, '225/45 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('volvo-s60', 'Volvo', 'S60', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.5 T3', 'B4154T4-S60', 2015, 2018, 1498, 152, 250, 67, 4635, 1865, 1484, 135, 1530, 68, 620, '0W-20', 5.4, 92, '215/55 R16', 2.4, 2.3, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 T5', 'B4204T23-S60', 2015, 2022, 1969, 250, 350, 60, 4761, 1850, 1437, 135, 1680, 75, 680, '0W-20', 5.6, 94, '235/45 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 B5 MHEV', 'B420T2-S60', 2020, 2024, 1969, 250, 350, 60, 4761, 1850, 1437, 135, 1720, 75, 680, '0W-20', 5.6, 92, '235/45 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('1.6 D2', 'D4162T-S60', 2011, 2015, 1560, 115, 270, 67, 4628, 1865, 1484, 135, 1495, 72, 660, '5W-30', 3.8, 90, '215/55 R16', 2.4, 2.3, [TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('2.0 D4', 'D4204T', 2014, 2020, 1969, 190, 400, 67, 4635, 1865, 1484, 135, 1595, 80, 740, '0W-20', 5.2, 90, '235/45 R17', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('volvo-s80', 'Volvo', 'S80', 'Binek Otomobil', [
      CatalogBuilders.benzin('1.6 T4', 'B4164T-S80', 2011, 2015, 1596, 180, 240, 70, 4851, 1861, 1493, 140, 1595, 70, 640, '5W-30', 4.1, 92, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.fordEms2204], turbo: true),
      CatalogBuilders.dizel('1.6 D2', 'D4162T-S80', 2011, 2015, 1560, 115, 270, 70, 4851, 1861, 1493, 140, 1575, 74, 680, '5W-30', 3.8, 90, '225/55 R16', 2.4, 2.3, [TrEcuLibrary.siemensSid807]),
      CatalogBuilders.dizel('2.0 D4', 'D4204T5-S80', 2014, 2016, 1969, 181, 400, 70, 4851, 1861, 1493, 140, 1660, 80, 740, '0W-20', 5.2, 90, '225/50 R17', 2.4, 2.3, [TrEcuLibrary.boschEdc17C60]),
    ]),
    CatalogBuilders.model('volvo-s90', 'Volvo', 'S90', 'Binek Otomobil', [
      CatalogBuilders.benzin('2.0 B5 MHEV', 'B4204T', 2020, 2026, 1969, 250, 350, 60, 4969, 1879, 1440, 152, 1845, 80, 720, '0W-20', 5.6, 92, '245/45 R18', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 D4', 'D4204T14-S90', 2017, 2020, 1969, 190, 400, 55, 4963, 1879, 1443, 152, 1745, 80, 740, '0W-20', 5.2, 90, '245/45 R18', 2.5, 2.5, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.dizel('2.0 D5 AWD', 'D4204T23-S90', 2017, 2020, 1969, 235, 480, 60, 4963, 1879, 1443, 152, 1892, 85, 780, '0W-20', 5.2, 90, '255/40 R19', 2.5, 2.5, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.hibrit('2.0 T8 Recharge AWD', 'B4204T34-S90', 2021, 2026, 1969, 455, 709, 60, 4969, 1879, 1440, 152, 2090, 75, 680, '0W-20', 5.6, 90, '255/40 R19', 2.6, 2.6, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('volvo-xc40', 'Volvo', 'XC40', 'SUV / Crossover', [
      CatalogBuilders.benzin('1.5 T3', 'B3154T-XC40', 2018, 2022, 1477, 163, 265, 54, 4425, 1863, 1652, 211, 1580, 70, 640, '0W-20', 5.2, 92, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.benzin('2.0 B4 MHEV', 'B420T2-XC40', 2021, 2026, 1969, 197, 300, 54, 4440, 1863, 1652, 211, 1685, 75, 680, '0W-20', 5.6, 92, '235/50 R19', 2.4, 2.4, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 D4 AWD', 'D4204T-XC', 2018, 2021, 1969, 190, 400, 54, 4425, 1863, 1652, 211, 1735, 80, 740, '0W-20', 5.2, 90, '235/55 R18', 2.4, 2.4, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.elektrik('Recharge Single Motor EV (69 kWh)', 'VOLVO-XC40-EV', 2022, 2026, 238, 420, 4440, 1863, 1647, 175, 2040, 42, '235/50 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Recharge Twin Motor AWD (82 kWh)', 'VOLVO-XC40-AWD', 2022, 2026, 408, 670, 4440, 1863, 1647, 175, 2180, 42, '235/45 R20', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('volvo-xc60', 'Volvo', 'XC60', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 B5 MHEV AWD', 'B420T2-XC60', 2020, 2026, 1969, 250, 350, 71, 4708, 1902, 1658, 216, 1900, 80, 720, '0W-20', 5.6, 92, '235/55 R19', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 D4 AWD', 'D4204T14-XC60', 2014, 2021, 1969, 190, 400, 60, 4688, 1902, 1658, 216, 1845, 80, 740, '0W-20', 5.2, 90, '235/60 R18', 2.5, 2.5, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.hibrit('2.0 T8 Recharge AWD', 'B4204-HYB', 2018, 2026, 1969, 455, 709, 71, 4708, 1902, 1658, 216, 2150, 75, 680, '0W-20', 5.6, 90, '255/45 R20', 2.6, 2.6, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('volvo-xc90', 'Volvo', 'XC90', 'SUV / Crossover', [
      CatalogBuilders.benzin('2.0 B5 MHEV AWD', 'B420T2-XC90', 2020, 2026, 1969, 250, 350, 71, 4953, 1923, 1776, 238, 2110, 80, 740, '0W-20', 5.6, 92, '275/45 R20', 2.5, 2.5, [TrEcuLibrary.boschMed17], turbo: true),
      CatalogBuilders.dizel('2.0 D5 AWD', 'D4204T23-XC90', 2015, 2020, 1969, 235, 480, 71, 4950, 1923, 1776, 238, 2095, 85, 780, '0W-20', 5.2, 90, '235/55 R19', 2.5, 2.5, [TrEcuLibrary.boschEdc17C60]),
      CatalogBuilders.hibrit('2.0 T8 Recharge AWD', 'B4204-XC90-HYB', 2018, 2026, 1969, 455, 709, 71, 4953, 1923, 1776, 238, 2297, 75, 680, '0W-20', 5.6, 90, '275/45 R20', 2.6, 2.6, [TrEcuLibrary.boschMed17, TrEcuLibrary.evVcuController]),
    ]),
    CatalogBuilders.model('volvo-ex30', 'Volvo', 'EX30', 'SUV / Crossover', [
      CatalogBuilders.elektrik('Single Motor Extended Range (69 kWh)', 'VOLVO-EV', 2024, 2026, 272, 343, 4233, 1837, 1550, 171, 1850, 42, '225/55 R18', 2.5, 2.5, [TrEcuLibrary.evVcuController]),
      CatalogBuilders.elektrik('Twin Motor Performance AWD (69 kWh)', 'VOLVO-EX30-AWD', 2024, 2026, 428, 543, 4233, 1837, 1550, 171, 1960, 42, '245/45 R19', 2.6, 2.6, [TrEcuLibrary.evVcuController]),
    ]),
  ];
}
