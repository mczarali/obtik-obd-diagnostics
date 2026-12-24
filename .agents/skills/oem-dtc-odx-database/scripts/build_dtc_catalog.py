#!/usr/bin/env python3
"""Reproducible builder/verifier for assets/db/dtc_ftb_catalog.sqlite."""

from __future__ import annotations

import argparse
import sqlite3
from pathlib import Path

SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS catalog_metadata (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS dtc_definitions (
  code TEXT NOT NULL,
  oem_brand TEXT NOT NULL DEFAULT 'GENERIC',
  title_tr TEXT NOT NULL,
  title_en TEXT NOT NULL DEFAULT '',
  system_tr TEXT NOT NULL,
  severity TEXT NOT NULL DEFAULT 'moderate',
  source_license TEXT NOT NULL DEFAULT 'CC0',
  PRIMARY KEY (code, oem_brand)
);
CREATE TABLE IF NOT EXISTS ftb_definitions (
  ftb_hex TEXT PRIMARY KEY,
  category_tr TEXT NOT NULL,
  description_tr TEXT NOT NULL,
  description_en TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS gm_ftb_definitions (
  symptom_hex TEXT PRIMARY KEY,
  description_tr TEXT NOT NULL,
  description_en TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS did_definitions (
  did_hex TEXT NOT NULL,
  oem_brand TEXT NOT NULL DEFAULT 'GENERIC',
  name_tr TEXT NOT NULL,
  unit TEXT NOT NULL DEFAULT '',
  scale REAL NOT NULL DEFAULT 1.0,
  offset_val REAL NOT NULL DEFAULT 0.0,
  byte_length INTEGER NOT NULL DEFAULT 1,
  signed INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (did_hex, oem_brand)
);
CREATE INDEX IF NOT EXISTS idx_dtc_code ON dtc_definitions(code);
CREATE INDEX IF NOT EXISTS idx_did_hex ON did_definitions(did_hex);
"""

SAE_J2012_DA_FTB: list[tuple[str, str, str, str]] = [
    ("00", "Genel", "Alt Arıza Bilgisi Yok", "No Sub Type Information"),
    ("01", "Elektriksel", "Genel Elektriksel Arıza", "General Electrical Failure"),
    ("02", "Sinyal", "Genel Sinyal Arızası", "General Signal Failure"),
    ("04", "Sistem", "Sistem İç Arızası", "System Internal Failure"),
    ("07", "Mekanik", "Mekanik Arıza", "Mechanical Failures"),
    ("08", "Veri Yolu", "Veri Yolu Sinyal / Mesaj Arızası", "Bus Signal / Message Failures"),
    ("09", "Bileşen", "Bileşen Arızası", "Component Failures"),
    ("11", "Devre", "Şaseye Kısa Devre", "Circuit Short To Ground"),
    ("12", "Devre", "Aküye (+12V) Kısa Devre", "Circuit Short To Battery"),
    ("13", "Devre", "Devre Açık / Kopuk Kablo", "Circuit Open"),
    ("14", "Devre", "Şaseye Kısa Devre veya Açık Devre", "Circuit Short To Ground Or Open"),
    ("15", "Devre", "Aküye Kısa Devre veya Açık Devre", "Circuit Short To Battery Or Open"),
    ("16", "Voltaj", "Devre Voltajı Eşik Altında", "Circuit Voltage Below Threshold"),
    ("17", "Voltaj", "Devre Voltajı Eşik Üstünde", "Circuit Voltage Above Threshold"),
    ("18", "Akım", "Devre Akımı Eşik Altında", "Circuit Current Below Threshold"),
    ("19", "Akım", "Devre Akımı Eşik Üstünde", "Circuit Current Above Threshold"),
    ("1A", "Direnç", "Devre Direnci Eşik Altında", "Circuit Resistance Below Threshold"),
    ("1B", "Direnç", "Devre Direnci Eşik Üstünde", "Circuit Resistance Above Threshold"),
    ("1C", "Voltaj", "Devre Voltajı Aralık Dışı", "Circuit Voltage Out Of Range"),
    ("1D", "Akım", "Devre Akımı Aralık Dışı", "Circuit Current Out Of Range"),
    ("1E", "Direnç", "Devre Direnci Aralık Dışı", "Circuit Resistance Out Of Range"),
    ("21", "Sinyal", "Sinyal Genliği Minimum Altında", "Signal Amplitude < Minimum"),
    ("22", "Sinyal", "Sinyal Genliği Maksimum Üstünde", "Signal Amplitude > Maximum"),
    ("23", "Sinyal", "Sinyal Düşük Seviyede Takılı", "Signal Stuck Low"),
    ("24", "Sinyal", "Sinyal Yüksek Seviyede Takılı", "Signal Stuck High"),
    ("29", "Sinyal", "Geçersiz Sinyal", "Signal Invalid"),
    ("2F", "Sinyal", "Kararsız / Dalgalı Sinyal", "Signal Erratic"),
    ("49", "Elektronik", "Modül İç Elektronik Arızası", "Internal Electronic Failure"),
    ("54", "Kalibrasyon", "Eksik Kalibrasyon", "Missing Calibration"),
    ("55", "Yapılandırma", "Yapılandırılmamış Modül", "Not Configured"),
    ("62", "Mantık", "Sinyal Karşılaştırma / Uyumsuzluk Hatası", "Signal Compare Failure"),
    ("64", "Mantık", "Sinyal Mantıksallık Hatası", "Signal Plausibility Failure"),
    ("68", "Olay", "Olay Bilgisi Kaydedildi", "Event Information"),
    ("71", "Aktüatör", "Aktüatör Takılı Kalmış", "Actuator Stuck"),
    ("72", "Aktüatör", "Aktüatör Açık Konumda Takılı", "Actuator Stuck Open"),
    ("73", "Aktüatör", "Aktüatör Kapalı Konumda Takılı", "Actuator Stuck Closed"),
    ("77", "Aktüatör", "İstenen Konuma Ulaşılamıyor", "Commanded Position Not Reachable"),
    ("78", "Mekanik", "Hizalama veya Ayar Hatalı", "Alignment Or Adjustment Incorrect"),
    ("81", "Ağ", "Geçersiz Seri Veri Alındı", "Invalid Serial Data Received"),
    ("82", "Ağ", "Canlılık / Sayaç Hatası", "Alive / Sequence Counter Incorrect"),
    ("87", "Ağ", "Eksik CAN Mesajı (İletişim Kaybı)", "Missing Message"),
    ("92", "Performans", "Performans veya Hatalı Çalışma", "Performance Or Incorrect Operation"),
    ("96", "Bileşen", "Parça İç Arızası", "Component Internal Failure"),
    ("97", "Bileşen", "Bileşen / Sistem Akışı Tıkalı", "Component Or System Operation Obstructed"),
    ("98", "Sıcaklık", "Bileşen / Sistem Aşırı Sıcaklık", "Component Or System Over Temperature"),
]

GM_GMLAN_SYMPTOMS: list[tuple[str, str, str]] = [
    ("00", "GM Semptom Belirtilmedi", "No Symptom"),
    ("01", "GM: Aküye (+12V) Kısa Devre", "Short to Battery"),
    ("02", "GM: Şaseye Kısa Devre", "Short to Ground"),
    ("04", "GM: Açık Devre", "Open Circuit"),
    ("05", "GM: Aküye Kısa veya Açık Devre", "High Voltage / Open"),
    ("06", "GM: Şaseye Kısa veya Açık Devre", "Low Voltage / Open"),
    ("08", "GM: Performans / Geçersiz Sinyal", "Performance / Signal Invalid"),
    ("39", "GM: Modül İç Elektronik Arızası", "Internal Electronic Malfunction"),
    ("5A", "GM: Mantıksız Veri / Uyumsuzluk", "Not Plausible"),
    ("71", "GM: Geçersiz Seri Veri", "Invalid Serial Data Received"),
]

STANDARD_DIDS: list[tuple[str, str, str, str, float, float, int, int]] = [
    ("F190", "GENERIC", "Şasi Numarası (VIN)", "", 1.0, 0.0, 17, 0),
    ("F187", "GENERIC", "Üretici Parça Numarası", "", 1.0, 0.0, 16, 0),
    ("F189", "GENERIC", "ECU Yazılım Sürümü", "", 1.0, 0.0, 16, 0),
    ("F404", "GENERIC", "Hesaplanan Motor Yükü", "%", 0.39215686, 0.0, 1, 0),
    ("F405", "GENERIC", "Motor Soğutma Suyu Sıcaklığı", "°C", 1.0, -40.0, 1, 0),
    ("F40B", "GENERIC", "Emme Manifoldu Basıncı (MAP)", "kPa", 1.0, 0.0, 1, 0),
    ("F40C", "GENERIC", "Motor Devri", "RPM", 0.25, 0.0, 2, 0),
    ("F40D", "GENERIC", "Araç Hızı", "km/s", 1.0, 0.0, 1, 0),
    ("F442", "GENERIC", "Kontrol Modülü Voltajı", "V", 0.001, 0.0, 2, 0),
]

SEED_OEM_AND_GENERIC_DTCS: list[tuple[str, str, str, str, str, str, str]] = [
    ("P0401", "GENERIC", "Egzoz Gazı Geri Dönüşüm (EGR) Akışı Yetersiz", "Exhaust Gas Recirculation Flow Insufficient", "Emisyon / EGR Sistemi", "moderate", "CC0"),
    ("P0171", "GENERIC", "Sistem Çok Fakir (Bank 1)", "System Too Lean (Bank 1)", "Yakıt ve Hava Ölçüm Sistemi", "moderate", "CC0"),
    ("P0299", "GENERIC", "Turbo / Süperşarj Düşük Basınç", "Turbocharger/Supercharger Underboost", "Turbo ve Hava Besleme", "moderate", "CC0"),
    ("P0300", "GENERIC", "Rastgele / Çoklu Silindir Tekleme", "Random/Multiple Cylinder Misfire Detected", "Ateşleme Sistemi", "critical", "CC0"),
    ("P2002", "GENERIC", "Dizel Partikül Filtresi (DPF) Verimliliği Eşik Altında", "Diesel Particulate Filter Efficiency Below Threshold", "Egzoz ve DPF Sistemi", "moderate", "CC0"),
    ("P1400", "PSA", "DPF Fark Basınç Sensörü / EGR Kontrol Devresi", "DPF Differential Pressure / EGR Circuit", "PSA Emisyon / DPF Sistemi", "moderate", "CC0"),
    ("P1434", "PSA", "DPF / FAP Katkı Pompası Arızası", "Multiplexed Additive Pump Fault", "PSA DPF / FAP Katkı Sistemi", "moderate", "CC0"),
    ("P1435", "PSA", "DPF / FAP Katkı Sistemi (CAN İletişim / Pompa)", "Multiplexed Additive Pump CAN Network Fault", "PSA DPF / FAP Katkı Sistemi", "moderate", "CC0"),
    ("P1445", "PSA", "FAP / DPF Katkı Miktarı Maksimum Eşiği Aştı", "Additive Quantity Added Exceeded Maximum Threshold", "PSA DPF / FAP Katkı Sistemi", "moderate", "CC0"),
    ("B1003", "PSA", "BSI Güvenli Yapılandırma / Bellek Uyumsuzluğu", "BSI Configuration / Secure Memory Fault", "PSA Gövde Kontrol (BSI)", "advisory", "CC0"),
    ("U1F00", "PSA", "BSI Arıza Olayı Kaydedilemedi (CAN İletişim)", "Fault Event Not Recorded in BSI", "PSA CAN-Bus Ağı", "advisory", "CC0"),
    ("C1380", "PSA", "ABS / ESP Devridaim Pompası Arızası", "ABS/ESP Recirculation Pump Fault", "PSA Şasi / Fren (ABS/ESP)", "critical", "CC0"),
    ("P0606", "GENERIC", "ECU İşlemci İç Arızası", "ECM/PCM Processor Fault", "Kontrol Modülü", "critical", "CC0"),
    ("C0035", "GENERIC", "Sol Ön Tekerlek Hız Sensörü Devresi", "Left Front Wheel Speed Sensor Circuit", "Şasi / Fren (ABS/ESP)", "critical", "CC0"),
    ("B1000", "GENERIC", "Kontrol Modülü İç Elektronik Hatası", "ECU Malfunction", "Gövde / Güvenlik Sistemi", "critical", "CC0"),
    ("U0100", "GENERIC", "Motor Kontrol Modülü (ECM) ile İletişim Kaybı", "Lost Communication With ECM/PCM A", "CAN-Bus Ağı", "critical", "CC0"),
    ("U0121", "GENERIC", "ABS Kontrol Modülü ile İletişim Kaybı", "Lost Communication With ABS Control Module", "CAN-Bus Ağı", "critical", "CC0"),
    ("P0016", "VAG", "Krank / Eksantrik Konum Senkronizasyon Sapması", "Crankshaft-Camshaft Position Correlation", "VAG Zamanlama Sistemi", "critical", "CC0"),
    ("P2015", "VAG", "Emme Manifoldu Klape Konum Sensörü Aralık/Performans", "Intake Manifold Runner Position Sensor Range/Performance", "VAG Emme Sistemi", "moderate", "CC0"),
    ("P0670", "FIAT", "Kızdırma Bujisi Kontrol Modülü Devresi", "Glow Plug Module Control Circuit", "Fiat Dizel Ön Isıtma", "moderate", "CC0"),
    ("P0380", "RENAULT", "Kızdırma Bujisi / Isıtıcı Devre A Arızası", "Glow Plug/Heater Circuit A", "Renault Dizel Ön Isıtma", "moderate", "CC0"),
    ("P0234", "FORD", "Turbo Aşırı Basınç Durumu", "Turbocharger Overboost Condition", "Ford Turbo Sistemi", "critical", "CC0"),
    ("P0170", "GM", "Yakıt Düzeltme Arızası (Bank 1)", "Fuel Trim Malfunction (Bank 1)", "GM Yakıt Sistemi", "moderate", "CC0"),
    ("P0500", "GENERIC", "Araç Hız Sensörü (VSS) Devre Arızası", "Vehicle Speed Sensor A Malfunction", "Hız ve Aktarma Sistemi", "moderate", "CC0"),
    ("P0504", "GENERIC", "Fren Pedalı Anahtarı A/B Korelasyon Hatası", "Brake Switch A/B Correlation", "Fren ve Sürüş Kontrolü", "moderate", "CC0"),
    ("P0505", "GENERIC", "Rölanti Hava Kontrol Sistemi Arızası", "Idle Air Control System", "Rölanti ve Emme Sistemi", "moderate", "CC0"),
    ("P0506", "GENERIC", "Rölanti Devri Beklenenden Düşük", "Idle Air Control System RPM Lower Than Expected", "Rölanti ve Emme Sistemi", "moderate", "CC0"),
    ("P0507", "GENERIC", "Rölanti Devri Beklenenden Yüksek", "Idle Air Control System RPM Higher Than Expected", "Rölanti ve Emme Sistemi", "moderate", "CC0"),
    ("P0560", "GENERIC", "Sistem Voltajı Arızası", "System Voltage Malfunction", "Akü ve Şarj Sistemi", "critical", "CC0"),
    ("P0561", "GENERIC", "Sistem Voltajı Kararsız", "System Voltage Unstable", "Akü ve Şarj Sistemi", "moderate", "CC0"),
    ("P0562", "GENERIC", "Sistem Voltajı Düşük", "System Voltage Low", "Akü ve Şarj Sistemi", "critical", "CC0"),
    ("P0563", "GENERIC", "Sistem Voltajı Yüksek", "System Voltage High", "Akü ve Şarj Sistemi", "critical", "CC0"),
    ("P0700", "GENERIC", "Şanzıman Kontrol Sistemi (MIL Talebi)", "Transmission Control System (MIL Request)", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0705", "GENERIC", "Vites Konum Sensörü (PRNDL) Devre Arızası", "Transmission Range Sensor Circuit Malfunction", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0710", "GENERIC", "Şanzıman Yağı Sıcaklık Sensörü Devre Arızası", "Transmission Fluid Temperature Sensor Circuit", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0715", "GENERIC", "Şanzıman Giriş / Türbin Hız Sensörü Arızası", "Input/Turbine Speed Sensor Circuit", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0720", "GENERIC", "Şanzıman Çıkış Hız Sensörü Devre Arızası", "Output Speed Sensor Circuit", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0725", "GENERIC", "Şanzıman Motor Devir Giriş Devresi Arızası", "Engine Speed Input Circuit", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0730", "GENERIC", "Hatalı Vites Oranı (Şanzıman Kayması)", "Incorrect Gear Ratio", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0731", "GENERIC", "1. Vites Oranı Hatalı", "Gear 1 Incorrect Ratio", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0732", "GENERIC", "2. Vites Oranı Hatalı", "Gear 2 Incorrect Ratio", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0733", "GENERIC", "3. Vites Oranı Hatalı", "Gear 3 Incorrect Ratio", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0734", "GENERIC", "4. Vites Oranı Hatalı", "Gear 4 Incorrect Ratio", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P0740", "GENERIC", "Tork Konvertörü Kavrama Devresi Arızası", "Torque Converter Clutch Circuit Malfunction", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0741", "GENERIC", "Tork Konvertörü Kavrama Performansı / Kapalı Takılı", "Torque Converter Clutch Circuit Performance or Stuck Off", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0750", "GENERIC", "Vites Selenoidi A Arızası", "Shift Solenoid A Malfunction", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0755", "GENERIC", "Vites Selenoidi B Arızası", "Shift Solenoid B Malfunction", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0760", "GENERIC", "Vites Selenoidi C Arızası", "Shift Solenoid C Malfunction", "Otomatik Şanzıman (TCM)", "moderate", "CC0"),
    ("P0780", "GENERIC", "Vites Geçiş Arızası", "Shift Error", "Otomatik Şanzıman (TCM)", "critical", "CC0"),
    ("P1351", "PSA", "Ön Isıtma Rölesi Kontrol / Kızdırma Bujisi Besleme Hatası", "Preheating Relay Circuit / Glow Plugs Not Supplied", "PSA Dizel Ön Isıtma Sistemi", "advisory", "CC0"),
]


def build_catalog(out_path: Path) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    if out_path.exists():
        out_path.unlink()
    conn = sqlite3.connect(str(out_path))
    try:
        conn.executescript(SCHEMA_SQL)
        conn.executemany(
            "INSERT OR REPLACE INTO dtc_definitions VALUES (?, ?, ?, ?, ?, ?, ?)",
            SEED_OEM_AND_GENERIC_DTCS,
        )
        conn.executemany(
            "INSERT OR REPLACE INTO ftb_definitions VALUES (?, ?, ?, ?)",
            SAE_J2012_DA_FTB,
        )
        conn.executemany(
            "INSERT OR REPLACE INTO gm_ftb_definitions VALUES (?, ?, ?)",
            GM_GMLAN_SYMPTOMS,
        )
        conn.executemany(
            "INSERT OR REPLACE INTO did_definitions VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
            STANDARD_DIDS,
        )
        conn.executemany(
            "INSERT OR REPLACE INTO catalog_metadata VALUES (?, ?)",
            [
                ("schema_version", "1"),
                ("ftb_standard", "SAE J2012-DA"),
                ("gm_exception_supported", "true"),
                ("dtc_seed_count", str(len(SEED_OEM_AND_GENERIC_DTCS))),
            ],
        )
        conn.commit()
    finally:
        conn.close()


def main() -> int:
    parser = argparse.ArgumentParser(description="Build or inspect Obtik offline DTC/FTB SQLite catalog.")
    parser.add_argument("--output", type=Path, required=True, help="Output SQLite file path")
    args = parser.parse_args()
    build_catalog(args.output)
    print(f"Built DTC/FTB catalog at {args.output} ({len(SAE_J2012_DA_FTB)} FTBs, {len(GM_GMLAN_SYMPTOMS)} GM symptoms)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
