# Obtik: OBD & Araç Arıza Teşhis

> **by Zaralıoğlu** — Salt-okunur araç güvenliği odaklı, servis düzeyinde OBD-II, UDS (`0x19`), KWP2000 (`0x17`/`0x18`), 11-bit & 29-bit CAN, DoIP (ISO 13400) ve çevrimdışı ODX/PDX teşhis uygulaması.

---

## İndirme ve Kurulum (Android APK)

Son kararlı imzalı Android sürümünü doğrudan GitHub Releases üzerinden indirebilirsiniz:

- **Son Sürüm Sayfası:** https://github.com/mczarali/obtik-obd-diagnostics/releases/latest
- **Doğrudan APK İndirme (v1.0.0):** https://github.com/mczarali/obtik-obd-diagnostics/releases/latest/download/obtik-v1.0.0.apk

> Uygulama kurulduktan sonra her açılışta yeni sürüm kontrolünü arka planda yapar ve güncelleme yayınlandığında tarayıcıya yönlendirmeden doğrudan uygulama içinden (SHA-256 doğrulamalı) indirip kurabilir.

---

## Temel Yetenekler

- **Servis Düzeyinde Arıza Teşhisi:** Standart OBD-II (`03`/`07`/`0A`) + UDS `0x19` (`01`/`02`/`04`/`06`/`0A`/`15`, 3 baytlık DTC + SAE J2012-DA / GM Semptom FTB, 8-bit durum baytı, `19 04` Snapshot, `19 06` Extended Data, `NRC 0x78` bekleme, SGW/SFD `0x33/0x34/0x22` tanıma) + KWP2000 `0x17`/`0x18` geri düşüşü.
- **Katı Marka Yalıtımlı Çoklu OEM Strateji Motoru (10 Profil + Evrensel Çekirdek):** PSA (Citroën/Peugeot/DS), Opel (GM/GMLAN vs. Stellantis iki-dönem ayrımı), Fiat/FCA (29-bit CAN), Ford (HS-CAN / MS-CAN), Honda/Acura (29-bit CAN), VAG, Renault/Dacia, Toyota/Lexus, Hyundai/Kia ve BMW/Mercedes-Benz (DoIP öncelikli).
- **Adaptör Yetenek Testi (`AdapterCapabilityProfiler`):** Yalnızca `ATI` metnine güvenmeden salt-okunur ELM327 v1.0–v2.3 + STN komut matrisini ölçer (`stnGenuine`, `pic18FullCommandSet`, `restrictedClone`, `unstableOrIncompatible`).
- **Bağlantı Kanalları:** Bluetooth Classic (SPP), Bluetooth Low Energy (BLE GATT `FFF0`/`FFE0` + MTU chunking), Wi-Fi TCP (`192.168.0.10:35000`), DoIP Ethernet (ISO 13400 UDP/TCP `13400`) ve yerleşik sanal ECU simülatörü.
- **Canlı Sensör Verileri, Sürüş Testi, Gösterge Modları ve Asistan:** Araca özel ideal değer aralıkları, kalıcı TL yakıt maliyeti sayacı, 3 modlu gösterge paneli (HUD aynalama dâhil), canlı sürüş testi kaydı ve çevrimdışı/çevrimiçi analiz asistanı.
- **Çevrimdışı SQLite DTC/FTB Kataloğu & Güvenli ODX/PDX İçe Aktarma:** Arka plan `Isolate` içinde ZIP-bomb, path-traversal ve XXE korumalı `.odx`/`.pdx` çözümleyici; tanımı olmayan üretici baytlarında sıfır halüsinasyon (şeffaf ham hex).

---

## Salt-Okunur Araç Güvenliği Politikası

Obtik varsayılan olarak **%100 salt-okunur** çalışır (`0x01`, `0x02`, `0x03`, `0x07`, `0x09`, `0x0A`, `0x19`, `0x22`, `0x3E`, KWP2000 `0x17`/`0x18`):

- Yazma, kodlama, flash veya ECU sıfırlama servisleri (`0x11`, `0x2E`, `0x2F`, `0x31`, `0x34`, `0x36`, `0x37`, `0x3D`) ve adaptör EEPROM yazma komutları (`ATPP xx SV/ON/OFF`) çalışma anı güvenlik kapısı (`DiagnosticSecurityGuard`) ve statik Semgrep kurallarıyla engellenir.
- Arıza silme (`0x04` / fiziksel hedefli `0x14 FF FF FF`) yalnızca çift aşamalı onay + *"Araç park halinde, motor kapalı, kontak açık"* onayı ve `RPM == 0` doğrulaması arkasında etkindir.

---

## Geliştirici Kurulumu ve Doğrulama

```powershell
flutter pub get
dart analyze
flutter test
flutter build apk --debug
```

> Kalıcı release imzası için yerel `secrets/obtik-release.jks` ve `android/key.properties` dosyaları `.gitignore` ile korunur; bu dosyalar kesinlikle depoya eklenmez.
