# Obtik — Kilitli Mimari ve Güvenlik Kararları (`DECISIONS.md`)

> **Son Güncelleme:** 2026-12-24  
> **Durum:** Faz 0–3 (Q1–Q6 + D8–D11) **%100 TAMAMLANDI, `main` DALINA BİRLEŞTİRİLDİ VE DOĞRULANDI**.  
> **Bağlam Kuralı:** Her `/compact` veya yeni oturum başında `PROGRESS.md` ile birlikte ilk okunacak kalıcı hafıza dosyasıdır.

---

## Baz Durum Bulguları (Faz 0 Kanıtları)
- **Teknoloji Yığını:** Flutter `3.47.5` / Dart `3.13.4` (`obtik`), Android Kotlin (`minSdk = 24`) + iOS Swift (CoreBluetooth BLE).
- **Baz Test & Derleme:**
  - `flutter test`: **73/73 PASS** (`exit 0`, ~4 sn).
  - `dart analyze`: **No issues found!** (`exit 0`).
  - `flutter analyze`: **FAIL (`exit 255`)** — Klasör adındaki `ı` karakterinden (`OBD Tarama uygulaması` → `%C4%B1`) kaynaklı Flutter LSP `Content-Length` hatası. Tüm otomasyon ve kancalarda statik analiz komutu olarak **`dart analyze`** kullanılacaktır.
  - `flutter build apk --debug`: **PASS** (`exit 0`, `build\app\outputs\flutter-apk\app-debug.apk`).
- **Mevcut Kritik Saha Bulguları:**
  - Android `ObdTransportBridge.kt` ve iOS `ObdTransportBridge.swift` içinde `writeBytes` senkron `while` döngüsüyle yazma onayı beklemeden parça basıyor (`GATT_BUSY` / paket kaybı riski).
  - `ObdProtocolEngine.scanAllDtcs()` başarısız çerçevede sessizce `return` edip boş liste döndürüyor (açık ECU sonuç durumu yok).
  - UDS `0x19` / KWP2000 `0x18`, fiziksel hedefleme (`ATSH`/`ATCRA`/`ATFC`), adaptör `ATST` senkronizasyonu, çevrimdışı SQLite DTC/FTB kataloğu, canlı TX/RX JSONL kayıt/tekrar oynatma ve DoIP henüz yok.

---

## Kilitli Kararlar

### D1 (Q1) — Git Deposu, `baseline-v1` Etiketi ve Yalıtılmış Worktree [ONAYLANDI]
- Çalışma alanında yerel Git deposu (`git init`) başlatılacak; mevcut %100 çalışan (73/73 test geçen) durum `main` dalında temiz bir başlangıç commit'i olarak kaydedilip **`baseline-v1`** etiketiyle mühürlenecektir.
- **Kritik Gizli Veri Güvenliği:** İlk `git add` / `git commit` öncesinde `.gitignore` dosyasına `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `.venv-diag/` desenleri eklenecek ve `git status --ignored` çalıştırılarak `secrets/`, `.env*`, API anahtarları, sertifika/keystore ve derleme artıklarının kesinlikle takip dışı olduğu kanıtlanacaktır. Tek bir hassas dosya dahi Git geçmişine giremez.
- Faz 2 geliştirmesi `git worktree` ile yalıtılmış dalda (`feat/uds-service-diagnostics`) yürütülecektir.

### D2 (Q2) — Mevcut `DtcScanView` İçine Geriye Uyumlu Servis Teşhisi Entegrasyonu [ONAYLANDI]
- Mevcut [DtcScanView](lib/features/dtc/dtc_scan_view.dart) ekranı ve 73 mevcut test **bozulmadan** (tüm yeni alanlar güvenli varsayılanlarla eklemeli / additive olacak şekilde) zenginleştirilecektir.
- Ekranın üst bölümünde şunlar yer alacaktır:
  - **Hızlı Tarama** (standart OBD-II `03/07/0A` + Motor ECU UDS `0x19` detay zenginleştirmesi) ve **Tam Modül Taraması** (tüm keşfedilen ECU'lar: ECM, TCM, ABS/ESP, Airbag, BCM, Gateway vb.) seçicisi,
  - Canlı ilerleme göstergesi (o an hangi ECU'nun tarandığı),
  - Tarama işlemini ve komut kuyruğunu kilitlenmeden anında durduran **İptal** düğmesi,
  - ECU bazlı **6 açık durum rozeti** (sessiz `catch` ile boş liste döndürmek kesinlikle yasaktır):
    1. `VerifiedClean` (*Temiz Doğrulandı — 0 DTC*)
    2. `FaultsFound` (*Arıza Bulundu*)
    3. `NoResponseTimeout` (*Yanıt Yok / Zaman Aşımı*)
    4. `UnsupportedNrc` (*Desteklenmiyor / NRC*)
    5. `SecurityGatewayLocked` (*SGW / SFD Kilitli*)
    6. `AdapterLimitation` (*Adaptör Sınırı*)
- **Kademeli Açılan DTC Kartı UX Şartı:**
  - Kapalı üst satır: Ana kod, Türkçe başlık, protokol kaynak rozeti (`UDS 0x19` / `KWP2000 0x18` / `OBD-II`) ve durum etiketi (`Aktif` / `Geçmiş` / `MIL`).
  - Açıldığında (expandable): 3 baytlık ham DTC + SAE J2012-DA FTB açıklaması, 8 bitlik UDS durum baytı bayrak dökümü, `19 04` Snapshot verileri, `19 06` Extended Data sayaçları ve doğrulanmış tanımı olmayan üretici baytları için şeffaf ham hex + kayıt numarası gösterimi (sıfır halüsinasyon).

### D3 (Q3) — Varsayılan Salt-Okunur Araç Güvenliği ve Kilitli `0x14` Politikası [ONAYLANDI]
- Teşhis motoru varsayılan olarak **%100 salt-okunurdur** (`0x01`, `0x02`, `0x03`, `0x07`, `0x09`, `0x0A`, `0x19`, `0x22`, `0x3E`, KWP2000 `0x18`).
- Arıza silme (`0x04` ve UDS `0x14 FF FF FF`), yalnızca mevcut `DtcClearSafetyDialog` içindeki çift aşamalı onay + ek fiziksel onay kutusu (*"Araç park halinde, motor kapalı, kontak açık"*) işaretlendiğinde etkinleşir.
- **Ek Saha Güvenliği Şartları:**
  1. **Motor Çalışıyor Engeli:** Silme öncesi motor devri (`RPM`) okunabiliyorsa ve `RPM > 0` ise işlem kesinlikle engellenir; kullanıcıya *"Arıza silmek için motoru durdurup kontağı açık konuma getirin"* uyarısı gösterilir.
  2. **Fiziksel Hedefleme ve ECU Bazlı Gerçek Sonuç Raporu:** `0x14 FF FF FF` kör yayınla değil, yalnızca kilitsiz/destekleyen hedef ECU'lara fiziksel adreslemeyle gönderilir. Her ECU için gerçek sonuç (`Temizlendi`, `SGW Kilitli - NRC 0x33/0x34`, `Koşullar Uygun Değil - NRC 0x22`, `Desteklenmiyor`) ayrı raporlanır; reddedilen hiçbir modül "temizlendi" gösterilemez.
  3. **3 Katmanlı Kesin Yasaklı SID Koruması:** `0x11` (ECUReset), `0x2E` (WriteDID), `0x2F` (IOControl), `0x31` (RoutineControl), `0x34/0x36/0x37` (Flash/Download), `0x3D` (WriteMemory) ve tüm yazma/kodlama/flash/reset servisleri (a) Dart protokol motorunda, (b) fail-closed `PreToolUse` kancasında ve (c) özel Semgrep kuralında kesinlikle yasaktır.

### D4 (Q4) — Çevrimdışı SQLite DTC/FTB Kataloğu ve `LocalDatabase` v1→v2 Göçü [ONAYLANDI]
- Çevrimdışı DTC + SAE J2012-DA FTB + CC0/MIT açık kaynak (`OBDex` / `dtc-database` şemasıyla uyumlu) kataloğu, kullanıcı veritabanından ayrı bir **salt-okunur paketlenmiş SQLite varlığı** (`assets/db/dtc_ftb_catalog.sqlite`) olarak tutulacaktır.
- Çözümleme katmanı önceliği: (1) mevcut 91 kürasyonlu Türkçe kayıt → (2) salt-okunur SQLite OEM/genel DTC + FTB açıklaması → (3) şeffaf J2012 yapısal yedek (bilinmeyen Snapshot/DID baytları yalnızca ham hex + kayıt no).
- Aktif araç markası eski GM/GMLAN platformuysa (Opel/Chevrolet/Cadillac/Buick/GMC) FTB çözümlemesinde **GM semptom tablosu uyarısı / seçeneği** sunulacaktır.
- Kullanıcı veritabanı (`obtik_v1.db`) `v1 → v2` eklemeli göç (`ALTER TABLE dtc_history ADD COLUMN ...`) ile 3 baytlık DTC, FTB, durum baytı, protokol kaynağı ve snapshot/extended JSON alanlarını mevcut kullanıcı verilerini (araçlar, kalıcı TL yakıt defteri, eski geçmiş) bozmadan saklayacaktır.

### D5 (Q5) — Akıllı Marka Hedefli Çoklu ECU Keşfi, `ATST` Senkronizasyonu ve KWP2000 `0x18` Geri Düşüşü [ONAYLANDI]
1. **Marka Hedefli Keşif & Güvenli Varsayılan:** Önce standart fonksiyonel keşif (`7DF` / 29-bit `18DB33F1`) + `7E0–7E7` çiftleri, ardından `VehicleCatalogService` aktif araç markasının salt-okunur fiziksel CAN ID tablosu taranır. Marka seçili değilse önce VIN (`09 02` / UDS `22 F1 90`) WMI (ilk 3 karakter) ile otomatik tahmin edilir; yine belirlenemezse **asla tüm 11-bit adres aralığı kör taranmaz**, yalnızca güvenli `7DF` + `7E0–7E7` çekirdeği taranır.
2. **Adaptör `ATST` Senkronizasyonu ve Filtre Temizliği:** Keşif sırasında adaptörün kendi `ATST` değeri kısa tutulur (`ATST 32`–`4B`) ve mutlaka `>` istem karakteri alındıktan sonra sonraki ECU'ya geçilir (geciken `NO DATA` karışmasını önlemek için). Yanıt veren ECU'nun `19 02/04/06` detayları okunurken `ATST` güvenli seviyeye geri çekilir ve `NRC 0x78` (`ResponsePending`) için `P2*` (~5 sn) beklenir. Tarama bitiminde veya iptalinde (`try/finally`) mutlaka `ATSH 7DF`, `ATCRA`, `ATFC SM 0` ve varsayılan `ATST` geri yüklenir.
3. **Zararsız Salt-Okunur Keşif:** Keşif sırasında hiçbir ECU'ya otomatik `10 03` (ExtendedDiagnosticSession) gönderilmez; varsayılan oturumda salt-okunur (`19 01` / `19 02`) çalışılır ve `NRC 0x7E/0x7F` zorlanmadan açık durum koduyla raporlanır. Yanıt vermeyen marka modülleri *"Yanıt Yok (Modül araçta bulunmuyor, kontak kapalı veya farklı CAN hattı/MS-CAN gerektiriyor olabilir)"* olarak gösterilir.
4. **KWP2000 `0x18` → OBD-II Geri Düşüşü & 3-Bayt Ayrıştırıcı:** ISO 14230 (KWP2000) veya UDS `0x19`'a `NRC 0x11` dönen CAN modüllerinde salt-okunur `18 02 FF 00` / `18 00 FF 00` yedeğine; desteklenmiyorsa (veya saf ISO 9141-2 ise) OBD-II `03/07/0A` katmanına düşülür. KWP2000 `0x58` yanıtları UDS'den ayrı **3 baytlık (`2B DTC + 1B KWP Status`)** ayrıştırıcıyla çözülür ve UI + modelde protokol kaynağı (`UDS 0x19`, `KWP2000 0x18`, `OBD-II`) açık rozetle gösterilir.

### D6 (Q6) — Aşama 2A Native BLE Sağlamlaştırma, Aşama 2B Saf Dart DoIP/ODX Güvenliği ve İzole `.venv-diag/` [ONAYLANDI]
1. **Aşama 2A (Sıfır Yeni Flutter Eklentisi):**
   - Mevcut Kotlin/Swift native BLE köprüleri sağlamlaştırılır (`FFF0` altında `FFF1` RX / `FFF2` TX öncelikli, `FFE0/FFE1` yedekli).
   - **Android (Kotlin):** Tek kanallı sıralı `BluetoothGatt` işlem kuyruğu, API 33+ (`writeCharacteristic(char, bytes, writeType)`) ve eski API ayrımı, `onCharacteristicWrite` beklenerek sıralı chunking, `requestMtu(512)` sonrası `onMtuChanged` bekleme + zaman aşımında güvenli 20 bayt geri düşüşü.
   - **iOS (Swift):** `maximumWriteValueLength(for:)` ile dinamik parça boyutu; `.withResponse` için `didWriteValueFor` beklemesi, yalnızca `.writeWithoutResponse` destekleyen karakteristiklerde `peripheralIsReady(toSendWriteWithoutResponse:)` veya kısa pacing (sonsuz bekleme yasağı).
2. **Aşama 2B (Saf Dart DoIP + ODX/PDX):**
   - **DoIP (ISO 13400):** Saf Dart `RawDatagramSocket` (UDP `13400`) + `Socket` (TCP `13400`), %100 salt-okunur (`0x0001`/`0x0004`, `0x0005`/`0x0006`, `0x0007`/`0x0008`, `0x8001`, `0x3E`), yerel sahte DoIP sunucusuna karşı uçtan uca testli.
   - **`.odx`/`.pdx` (Saf Dart `xml` + `archive`):** ZIP-bomb sınırları (maks arşiv/açılmış boyut/dosya sayısı), path-traversal (`../`) engeli, DTD/XXE kapalı XML ayrıştırma, arka plan `Isolate` çalışması ve Python `odxtools` golden JSON çıktısıyla otomatik parite testi.
3. **İzole `.venv-diag/` & OS-Bağımsız CI:**
   - Python araçları (`ELM327-emulator`, `obd-simulator`, `python-can`, `udsoncan`, `can-isotp`, `odxtools`, `semgrep`) `.gitignore` içindeki `.venv-diag/` ortamına `uv` ile kurulur ve `tools/diag-harness/pyproject.toml` + `uv.lock` dosyalarına sabitlenir.
   - Varsayılan CI yolu Linux `vcan0` / macOS BLE gerektirmeyen OS-bağımsız `python-can` `virtual` + TCP `35000` hattı üzerine kurulur; yerel Semgrep kısıtlarında fail-closed Python/AST yasaklı SID kancası kesin aktif kalır.

### D7 — Canlı TX/RX Teşhis Konsolu ve JSONL Record & Replay [ONAYLANDI]
- Gizli anahtar maskeli (redacted) sürekli halka tampon üzerinden ham TX/RX oturum kaydı (`ts_ms`, `dir`, `ecu`, `raw`, `status`, `transport`) tutulur.
- Normal sürücü arayüzünü kalabalıklaştırmadan açılıp kapatılabilen geliştirici/teşhis konsolu (`ObdConnectionSheet` ve `DtcScanView` üst çubuğu) üzerinden canlı akış izlenir, zaman damgalı `.jsonl` dışa aktarılır ve `ReplayObdTransport` aracılığıyla hem geliştirici önizlemesinde hem birim/entegrasyon testlerinde "Replay Fixture" olarak doğrudan oynatılır.

### D8 — Dahili Adaptör Yetenek Testi (`AdapterCapabilityProfiler`) ve Arayüz Raporu [ONAYLANDI]
- Yalnızca `ATI` metnine güvenilmeden salt-okunur **ELM327 v1.0 → v2.3 + STN (`STI`, `STDI`, `STVR`, `STPX`)** komut matrisi taranır; her komutun ham yanıtı (`OK`, değer, `?`, `NO DATA`, timeout) ve gidiş-dönüş gecikmesi (ms) ölçülür.
- **EEPROM Koruma Yasası:** Adaptör EEPROM'unu kalıcı değiştiren `ATPP` yazma komutları (`ATPP xx SV yy`, `ATPP xx ON/OFF`) **kesinlikle yasaktır** (kod + `PreToolUse` hook + Semgrep ile engelli). `ATPPS` yalnızca salt-okunur sorgulanabilir; tarama bitince veya iptal edilince adaptör temiz başlatma durumuna (`ATZ` + standart başlatma dizisi) döndürülür.
- **Kritik Kapı Ağırlıklandırması:** Zorunlu servis kapıları (`ATSH`, `ATCRA`, `ATAL`, `ATH1`, `ATS0`, `ATL0`, `ATST`, `ATAT1`, `ATCF`, `ATCM`, **`ATFC SH`, `ATFC SD`, `ATFC SM 1`**, `ATCEA`, `ATCP` — v1.4/v1.4b çekirdeği) ağırlıklı değerlendirilir. `ATPPS` (`PPS KO` — v1.1) veya kullanılmayan v1.3/J1850 komutları `?` dönse dahi v1.4 ve v1.4b kritik kapıları yeşilse adaptör **kesinlikle sahte klon damgalanmaz** ve önemsiz kırmızılar kullanıcıya açıklanır.
- **4'lü Adaptör Sınıflandırması (`AdapterHardwareClass`) & MAC/SSID Önbellekli Dinamik Zamanlama:**
  1. `stnGenuine`: Gerçek STN1110/STN2120 (OBDLink/vLinker) — 2K–4K tampon, `STPX`, minimum gecikme.
  2. `pic18FullCommandSet`: Gerçek PIC18F25K80 / tam v1.4b–v2.2 komut seti — 512B tampon farkındalığı, manuel `ATFC` aktif, kontrollü sıralı snapshot okuma + `BUFFER FULL` kurtarma.
  3. `restrictedClone`: Kısıtlı/sahte klon (`ATFC`/`ATAL`/`ATCF` eksik) — komutlar arası 50–100 ms emniyet gecikmesi, desteklenmeyen alt modüllerde önceden uyarı ve `AdapterLimitation` dönüşü.
  4. `unstableOrIncompatible`: Kritik başlatma/sık `?`/kopma — kullanıcıya açık `AdapterLimitation`.
- **UI Raporu:** Mevcut bağlantı/tarama akışını bozmadan geriye uyumlu **Adaptör Sağlık ve Yetkinlik Raporu** alt sayfası (çip sınıfı rozeti, `103/114` skoru, gecikme, v1.4/v1.4b kritik kapı durumu, marka/modül uyumluluk yorumu, açılır sürüm matrisi ve JSONL dışa aktarma).

### D9 — PSA (Citroën / Peugeot) ve Standart Dışı CAN ID Güçlendirmesi [ONAYLANDI]
- **Otomatik Manuel Akış Kontrolü (`RX != TX + 8`):** Standart dışı CAN ID çiftlerinde (PSA BSI, ABS/ESP, Şanzıman/BVA/BMP6, Airbag, Direksiyon, DPF/FAP katkısı) otomatik `ATSH <tx>` → `ATCRA <rx>` → `ATFC SH <tx>` → `ATFC SD 30 00 00` → `ATFC SM 1` uygulanır; bitiş, hata veya iptalde `try/finally` ile `ATFC SM 0`, `ATCRA`, `ATSH 7DF` temizlenir. Bağlı adaptör `restrictedClone` olup `ATFC SM 1` desteklemiyorsa bozuk okuma yerine açıkça `AdapterLimitation ("Bu modül için ELM327 v1.4 manuel akış kontrolü gerekli")` döndürülür.
- **PSA Hibrit Geri Düşüş Zinciri (UDS → KWP2000-over-CAN → OBD-II):** PSA profilinde (1) UDS `0x19` (`19 02/04/06`), (2) `NRC 0x11`/desteksiz yanıtta KWP2000-over-CAN (`17 FF 00` / `18 02 FF 00` / `18 00 FF 00`, `57`/`58` yanıtları ayrı 3-baytlık kayıt ayrıştırıcısıyla), (3) son yedek standart OBD-II (`03/07/0A`) uygulanır ve kullanılan protokol UI'da rozet olarak gösterilir. PSA alt modül adres tablosu (Motor, Şanzıman, ABS/ESP, BSI, Airbag, Direksiyon, DPF/Katkı) kısa `ATST` profilleriyle eklenir.

### D10 — Tek Uygulama Kuralı, DoIP + ODX/PDX Doğrudan Entegrasyonu ve Faz 3 `main` Birleştirmesi [ONAYLANDI]
1. **Tek Uygulama Kuralı:** Ayrı bir uygulama, ayrı launcher veya bağımsız proje oluşturulmaz. DoIP (ISO 13400) doğrudan mevcut `ObdConnectionType`, `ObdConnectionSheet` ve `ObtikController` akışına bağlanır; tüm DoIP UDS çağrıları `DiagnosticSecurityGuard` salt-okunur kapısından geçer.
2. **ODX/PDX Çözümleme Zinciri:** Kullanıcı cihazdan `.odx`/`.pdx` dosyası seçtiğinde arka plan `Isolate` içinde ZIP-bomb (dosya boyutu ≤ 25 MB, açılmış boyut ≤ 100 MB, dosya sayısı ≤ 500, sıkıştırma oranı ≤ 100×), path-traversal (`../`) ve XXE (`<!DOCTYPE`/`<!ENTITY`) korumalarıyla ayrıştırılır ve doğrudan `DtcKnowledgeService` + `OfflineDtcCatalogRepository` + `DtcDetailCard` çözümleme zincirine bağlanır (**öncelik sırası:** `İçe Aktarılan ODX/PDX → Çevrimdışı SQLite Katalog / Kürasyonlu TR → Şeffaf Ham Hex`). Python `odxtools` golden JSON parite testi zorunludur.
3. **Faz 3 Worktree Birleştirmesi:** Faz 2B ve Faz 3 doğrulama kapıları %100 geçtikten sonra `feat/uds-service-diagnostics` dalı asıl Obtik dizinindeki `main` dalına birleştirilir, geçici `obtik-worktree-uds` worktree klasörü kaldırılır ve son `flutter test` + `flutter build apk --debug` doğrulaması doğrudan asıl Obtik dizininde (`main` üzerinde) çalıştırılıp teslim edilir.

### D11 — Katı Marka Yalıtımlı Çoklu OEM Protokol Strateji Motoru (`OemProtocolProfileRegistry`), 29-Bit CAN ve Demo/Gerçek Araç Yalıtımı [ONAYLANDI]
1. **Katı Marka Yalıtımı (`Zero Cross-Brand Bleed`) & 3 Kademeli Otomatik Platform Tespiti:**
   - Salt-okunur VIN okuma sırası: `09 02` → desteklenmezse (`NRC 0x11/0x12` veya `NO DATA`) UDS `22 F1 90`.
   - Çözümleme önceliği: (1) VIN WMI → (2) `VehicleCatalogService` aktif araç profili (**Opel iki-dönem ayrımı**: GM/GMLAN `Astra H/J/K, Corsa D/E, Insignia A, W0L` vs. Stellantis/PSA `2019+ Corsa F, Astra L, Crossland, Grandland, Mokka B, Combo E, VXK/VR3/VR7`) → (3) Evrensel güvenli çekirdek (`7DF`/`18DB33F1` + `7E0–7E5`).
   - PSA özel KWP2000 `17 FF 00` ve PSA CAN ID çiftleri (`752/652`, `6A8/688` vb.) yalnızca PSA/Stellantis platformunda çalışır; Fiat, Honda, Ford veya Opel-GM üzerinde asla tetiklenmez.
2. **11-Bit + 29-Bit Genişletilmiş CAN Fiziksel Adresleme (`ServiceDiagnosticsEngine`):**
   - 29-bit ECU'larda (`18DA10F1` → `18DAF110`) otomatik `ATCP 18` + `ATSH DA10F1` + `ATCRA 18DAF110` (+ gerekirse 29-bit `ATFC SM 1`) uygulanır; `try/finally` içinde filtreler (`ATFC SM 0`, `ATCRA`, `ATAR`, `ATCM 000`, `ATCF 000`, `ATCP 18`, `ATSH DB33F1`) temizlenir.
   - `ATDPN` protokol bit uzunluğuna göre yalnızca uyumlu hedefler taranır (`6`/`8` → 11-bit, `7`/`9` → 29-bit).
3. **10 Veri Tabanlı Marka Profili & `SecondaryBusRequired`:**
   - `psa`, `opelGm` (`GM Symptom Byte` FTB + SW-CAN bilgilendirmesi), `fiatFca` (29-bit + 11-bit + SGW), `ford` (HS-CAN + MS-CAN `SecondaryBusRequired`), `honda` (29-bit + 11-bit), `vag` (11-bit + DoIP + SFD), `renault` (11-bit + KWP `17/18` + SGW), `toyota`, `hyundaiKia`, `bmwMercedes` (DoIP öncelikli) ve `universal`.
   - `EcuScanOutcomeState.secondaryBusRequired` ile MS-CAN, SW-CAN veya renkli adaptör kablosu gerektiren modüller standart ELM327'de açık donanım açıklamasıyla raporlanır; tarama ekranı üstünde aktif protokol profili tek satırda gösterilir.
4. **Saha Testi Bulguları (2009 Citroën C4 1.6 HDi) & Kesin Demo/Gerçek Yalıtımı:**
   - Fiziksel bağlantı seçildiğinde veya koptuğunda asla otomatik `VirtualElm327Simulator` moduna düşülmez; mod geçişlerinde `clearScanState()` tüm DTC/ECU/snapshot/canlı önbelleği sıfırlar.
   - AppBar'da net kaynak rozeti (`GERÇEK ARAÇ • BT/BLE/Wi-Fi/DoIP` vs. `DEMO / SİMÜLATÖR`) ve `dtc_history` tablosunda `LocalDatabase` `v3 → v4` eklemeli `is_simulated` sütunu ile geçmiş ayrımı sağlanır.
   - UDS `0x19` `NO DATA`/zaman aşımında da aktif profil KWP2000 + OBD-II geri düşüşü uygulanır; OBD-II yanıtı veren hiçbir ECU `Yanıt Yok / Zaman Aşımı` gösterilemez.
   - `P0560–P0563` (`P0561 Sistem Voltajı Kararsız`) ve yaygın `P07xx` kodları hem kürasyonlu Türkçe sözlüğe hem yeniden üretilmiş `assets/db/dtc_ftb_catalog.sqlite` (`dtc_ftb_catalog_v2.sqlite` mobil kopya anahtarı) dosyasına işlenir; ECU etiketleri okunabilir (`7E8 • Motor (ECM)`, `7E9 • Şanzıman (TCM)`) ve araç notları ECU + emisyon yılı (`Euro 4/5/6`) duyarlıdır.

### D12 — Kırılmasız Marka Dönüşümü (`Obtik`), Modern Logo/İkon, ~2 sn Splash (`by Zaralıoğlu`) ve Tam Buton Doğrulaması [ONAYLANDI]
1. **Resmi Görünen Marka Adı ve Veri Koruması:**
   - Android `AndroidManifest.xml`, iOS `Info.plist` (`CFBundleDisplayName`, `CFBundleName`), Flutter `MaterialApp.title` ve tüm görünür başlık/rapor metinleri **`Obtik: OBD & Araç Arıza Teşhis`** (`Obtik` + `by Zaralıoğlu`) olarak güncellenir.
   - Mevcut kullanıcı verilerini (`obtik_v1.db`), Android `applicationId` (`com.zaralioglu.obtik`) değerini ve dahili Dart sınıf adlarını bozmamak için iç tanımlayıcılar korunur.
2. **Modern Otomotiv Logosu & Platform İkonları (`tools/branding/generate_obtik_branding.py`):**
   - Gözlük/optik çağrışımından uzak; koyu otomotiv zemin (`#0B1218`) üzerinde zümrüt-camgöbeği (`#00E5A0 → #00C8FF`) pahlı geometrik **"O"** monogramı + ECU devre uçları + OBD-II 16-pin trapez soket + canlı teşhis nabız çizgisi tasarlanır.
   - `assets/branding/` master SVG + 4 PNG, Android `mipmap-*` (legacy + round) + Adaptive (`%66` güvenli alan + Android 13+ monochrome), Android 12+ `values-v31/styles.xml` koyu splash ve iOS `AppIcon.appiconset` (100% alfa kanalsız düz opak RGB) + koyu `LaunchScreen.storyboard` üretilir.
3. **~2 Saniyelik Kendiliğinden Kapanan Açılış Ekranı (`ObtikSplashGate`):**
   - Gerçek `main.dart` çalışmasında `2000 ms` `Fade+Scale` giriş ve yumuşak `Fade` geçişle `HomeScreen`'e geçer; `dispose()` içinde tüm `Timer`/`AnimationController` kaynakları temizlenir. Kök `ObtikApp` üzerinde yapılandırılabilir `enableSplash`/`splashDuration` desteği sunulur.
4. **Sıfır Ölü Buton Politikası (`all_buttons_navigation_audit_test.dart`):**
   - `WidgetController.hitTestWarningShouldBeFatal = true` ile hem çevrimdışı hem bağlı (Simülatör Senaryo A) modda tüm ekran, alt sayfa, diyalog, kopyalama ve navigasyon butonları otomatik doğrulanır.

### D13 — Herkese Açık GitHub Deposu, Kalıcı Release İmza ve Tarayıcısız Uygulama İçi (In-App) APK Güncelleme Motoru [ONAYLANDI]
1. **Kalıcı Release İmza & Sır Güvenliği:**
   - Yerel `secrets/obtik-release.jks` (RSA 2048, 10000 gün) ve `android/key.properties` `.gitignore` ile takip dışı kilitlenir; `android/app/build.gradle.kts` release görevlerinde kalıcı anahtar yoksa derlemeyi fail-closed durdurur (debug anahtarıyla sahte release imzası engellenir).
2. **Tarayıcısız ve Android `DownloadManager` Olmadan Uygulama İçi Güncelleme (`AppUpdateService`):**
   - Açılışta arka planda (6 sn zaman aşımı, hata/çevrimdışı/403/429 durumlarında sessiz geçiş) `https://api.github.com/repos/mczarali/obtik-obd-diagnostics/releases/latest` uç noktasını sorgular; yalnızca `.apk` + `.sha256` varlıklarını hedefler.
   - İndirme doğrudan saf Dart `HttpClient` akışıyla `cacheDir/updates/obtik-update.apk.part` yoluna yazılır (`followRedirects = true`), akış sırasında `Sha256StreamHasher` ile doğrulama yapar, iptal/uyuşmazlıkta bozuk dosyayı siler.
   - Android `AppUpdateBridge.kt` (`com.zaralioglu.obtik/app_update`) + `FileProvider` (`${applicationId}.fileprovider`) + `file_paths.xml` (`cache-path updates/`) üzerinden `canRequestPackageInstalls()` / `ACTION_MANAGE_UNKNOWN_APP_SOURCES` / `ACTION_VIEW` ile doğrudan paket yükleyiciyi açar; hiçbir adımda tarayıcıya veya GitHub'a yönlendirmez.
3. **Otomatik Release Yayınlama (`tools/release/publish_github_apk_release.py`):**
   - Tek komutla analiz + tüm testler + yasaklı SID taraması + `pubspec.yaml` sürüm artışı + kalıcı anahtarla `flutter build apk --release` + `obtik-v<VERSION>.apk` & `.sha256` üretimi + Git etiket/push + `gh release create` akışını yürütür.

### D14 — Tam Marka Ayrıştırması (`Obtik` / `com.zaralioglu.obtik` / `Zaralıoğlu`) [ONAYLANDI]
- Önceki tüm marka kalıntıları ve eski Git yazar bilgisi proje genelinden, kaynak koddan, paket adlarından (`package:obtik`, `com.zaralioglu.obtik`), veritabanı adından (`obtik_v1.db`), MethodChannel kanallarından (`com.zaralioglu.obtik/*`), eski varlıklardan ve Git geçmişinden sıfır kalıntı hedefiyle tamamen kaldırıldı.
- Yerel ve GitHub Git kimliği `Zaralıoğlu <361524429+mczarali@users.noreply.github.com>` olarak ayarlandı.

### D15 — Üretim Uygulamasından Demo/Simülatör ve Sanal ELM327’nin Tamamen Kaldırılması & Varsayılan Bluetooth Classic (SPP) (`v1.0.1`) [ONAYLANDI]
- `lib/` üretim kodundan `VirtualElm327Simulator`, `SimulatedVehicleProfile`, `ObdConnectionType.virtualSimulator`, `main_web_preview.dart` ve tüm `DEMO / SİMÜLATÖR` / `Senaryo A–D` / sahte sensör-arıza arayüz ve akışları tamamen kaldırıldı.
- `ObdConnectionType` yalnızca gerçek donanım bağlantı türlerini (`Bluetooth Classic (SPP)`, `BLE`, `Wi-Fi`, `DoIP Ethernet`) içerir; `ObdConnectionSheet` açılışta varsayılan olarak **`Bluetooth Classic (SPP)`** ile gelir.
- Çevrimdışı otomatik testlerin kullandığı taşıma sahteleri yalnızca `test/support/` altına izole edildi ve üretim APK’sına hiçbir simülasyon/demo kodu veya verisi derlenmez (`zero_simulator_production_guard_test.dart` ile koruma altında).
- `ObdProtocolEngine.clearDtcs` ve `DtcClearSafetyDialog` artık istisnasız tüm bağlantılarda fiziksel güvenlik onay kutusunu ve `RPM == 0` kontrolünü zorunlu kılar.
