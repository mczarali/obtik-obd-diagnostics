# Obtik — Değişmez Mühendislik ve Araç Güvenliği Kuralları (`AGENTS.md`)

> Bu dosya proje kökünde yer alır ve her ajan oturumunda otomatik yüklenir. Tüm kod, test, betik ve yapılandırma kararları aşağıdaki değişmez yasalara uymak zorundadır.

---

## 1. Salt-Okunur Araç ve Donanım Güvenliği Yasası (DEĞİŞMEZ)

1. **İzinli Salt-Okunur Teşhis Servisleri (Varsayılan):**
   - Standart OBD-II: `0x01`, `0x02`, `0x03`, `0x07`, `0x09`, `0x0A`
   - UDS (ISO 14229): `0x19` (`01`, `02`, `04`, `06`, `0A`, `15`), `0x22` (ReadDataByIdentifier), `0x3E` (TesterPresent)
   - KWP2000 (ISO 14230 / PSA KWP-over-CAN): `0x17` (ReadStatusOfDTC), `0x18` (ReadDTCByStatus)
2. **Kesin Yasaklı UDS Yazma / Kodlama / Flash / Reset Servisleri:**
   - `0x11` (ECUReset), `0x2E` (WriteDataByIdentifier), `0x2F` (InputOutputControl), `0x31` (RoutineControl), `0x34` / `0x36` / `0x37` (RequestDownload / TransferData / RequestTransferExit), `0x3D` (WriteMemoryByAddress) ve diğer tüm yazma/flash/reset servisleri **kesinlikle yasaktır**.
   - Bu servisler üretim kodunda (`DiagnosticSecurityGuard`), fail-closed `PreToolUse` kancasında ve `.agents/semgrep/forbidden-uds-write-sids.yaml` kuralında 3 katmanlı olarak engellenir.
3. **Kesin Yasaklı Adaptör EEPROM Yazma Komutları:**
   - Adaptörün kalıcı EEPROM ayarını değiştiren `ATPP xx SV yy`, `ATPP xx ON`, `ATPP xx OFF` komutları **kesinlikle yasaktır**. Yalnızca salt-okunur `ATPPS` sorgusu izinlidir.
4. **Kilitli Arıza Silme İstisnası (`0x04` ve Fiziksel Hedefli `0x14 FF FF FF`):**
   - Yalnızca `DtcClearSafetyDialog` çift aşamalı onay + *"Araç park halinde, motor kapalı, kontak açık"* onay kutusu arkasında çalışabilir.
   - Silme öncesinde motor devri (`RPM`) okunabiliyorsa ve `RPM > 0` ise işlem kesinlikle engellenir.
   - UDS `0x14 FF FF FF` kör yayınla değil, yalnızca kilitsiz/destekleyen ECU'lara fiziksel adreslemeyle gönderilir; her ECU'nun gerçek yanıtı ayrı raporlanır ve reddedilen hiçbir modül "temizlendi" gösterilemez.
5. **Zararsız Keşif Yasası (`10 03` Yasağı):**
   - ECU keşfi sırasında hiçbir modüle otomatik `10 03` (ExtendedDiagnosticSession) gönderilmez; varsayılan oturumda salt-okunur tarama yapılır ve `NRC 0x7E`/`0x7F` açık durum koduyla raporlanır.

---

## 2. Halüsinasyon ve Sessiz Hata Yasağı

1. **Sıfır Halüsinasyon:** Doğrulanmış ODX/PDX, SAE J2012-DA veya açık kaynak tanımı bulunmayan üretici DID, Snapshot (`19 04`) veya Extended Data (`19 06`) baytları asla tahmin edilmez/uydurulmaz; kayıt numarası ve ham hex olarak şeffaf biçimde sunulur.
2. **Sessiz Hata Yasağı (`Explicit Result States`):** Hiçbir `catch` bloğu hatayı yutup boş DTC listesi döndüremez. Her ECU sonucu şu 6 açık durumdan biriyle temsil edilir:
   - `verifiedClean` (0 DTC doğrulandı)
   - `faultsFound` (arıza bulundu)
   - `noResponseTimeout` (yanıt yok / zaman aşımı)
   - `unsupportedNrc` (desteklenmiyor / NRC)
   - `securityGatewayLocked` (SGW / SFD kilitli — `NRC 0x33/0x34/0x22`)
   - `adapterLimitation` (adaptör donanım / `ATFC` / tampon sınırı)

---

## 3. Temiz Katman Ayrımı

Katmanlar arasında ters bağımlılık kurulamaz:
1. **Fiziksel / Sanal Taşıma:** `lib/obd/transport/`, `android/.../ObdTransportBridge.kt`, `ios/Runner/ObdTransportBridge.swift`, `DoipObdTransport`, `ReplayObdTransport`, `VirtualElm327Simulator`
2. **Çerçeveleme & Adaptör Profili:** `Elm327Framer`, `AdapterCapabilityProfiler`, `IsoTpReassembler`, `SessionRecorder`
3. **Protokol & Teşhis Motoru:** `DiagnosticSecurityGuard`, `UdsDtcDecoder`, `Kwp2000DtcDecoder`, `EcuDirectoryService`, `ServiceDiagnosticsEngine`, `ObdProtocolEngine`
4. **Çevrimdışı Veri Tabanı & ODX:** `assets/db/dtc_ftb_catalog.sqlite`, `OfflineDtcCatalogRepository`, `LocalDatabase`, `OdxPdxImporter`
5. **Kullanıcı Arayüzü (UI):** `lib/features/`, `lib/app/`

---

## 4. Kalıcı Hafıza, Statik Analiz ve Doğrulama Protokolü

- **Oturum / `/compact` Başlangıcı:** Her bağlam sıkıştırması sonrası önce [DECISIONS.md](DECISIONS.md) ve [PROGRESS.md](PROGRESS.md) dosyalarını oku.
- **Statik Analiz Komutu:** Çalışma alanı klasör adındaki Türkçe `ı` karakteri Flutter CLI analiz sunucusunda bilinen LSP `Content-Length` hatasına yol açtığı için statik analizde mutlaka **`dart analyze`** çalıştır (`flutter test` sorunsuz çalışır).
- **Kapanış Kanıtı:** *"Çalışıyor olmalı"* ifadesi yasaktır. Her görev gerçek komut çıktıları ve `exit 0` kanıtıyla doğrulanır; mevcut 73 testte sıfır regresyon zorunludur.
- **Gizli Dosyalar:** `secrets/`, `.env*`, `*.jks`, `*.keystore`, `*.p12`, `*.pem`, `.venv-diag/` asla Git'e eklenmez ve loglara maskelenmeden yazılmaz.
