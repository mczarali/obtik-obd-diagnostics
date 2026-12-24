---
trigger: glob
globs: "lib/obd/**, lib/features/dtc/**, test/**"
description: UDS 0x19, KWP2000 0x17/0x18, ISO-TP, PSA ATFC ve AdapterCapabilityProfiler protokol kuralları.
---

# UDS, KWP2000, ISO-TP ve Adaptör Protokol Kuralları

1. **UDS `0x19` Salt-Okunur Akışı:**
   - Sıra: `19 01 <mask>` → `19 02 <mask>` → her DTC için `19 04 <DTC 3B> FF` (Snapshot) ve `19 06 <DTC 3B> FF` (Extended Data); desteklenen/kalıcı kayıtlar için `19 0A` ve `19 15`.
   - Durum maskesi filtresi **kesinlikle `(status & mask) != 0`** ile uygulanır (`== mask` kesinlikle yasaktır).
   - 3 baytlık DTC çözümlemesi: ilk 2 baytın en yüksek 2 biti (`00=P`, `01=C`, `10=B`, `11=U`), 3. bayt SAE J2012-DA FTB (GM/GMLAN platformlarında semptom tablosu uyarısı/seçeneği ile).
2. **Negatif Yanıt (`7F <SID> <NRC>`) Yönetimi:**
   - **`NRC 0x78` (`ResponsePending`)** hata olarak kesilemez; `P2*` (~5 sn) boyunca yanıt beklenmeye devam edilir.
   - `0x33`, `0x34`, `0x22` yanıtları FCA SGW / VAG SFD / Renault Gateway kilidi olarak şeffaf sınıflandırılır (`securityGatewayLocked`).
3. **KWP2000 (`0x17`/`0x18`) ve PSA Güçlendirmesi:**
   - KWP2000 `0x57`/`0x58` yanıtları UDS gibi 4 bayt değil **3 baytlık (`2B DTC + 1B KWP Status`)** kayıtlar olarak ayrı ayrıştırıcıyla çözülür ve protokol kaynağı rozetle taşınır.
   - `RX != TX + 8` olan tüm OEM/PSA CAN ID çiftlerinde otomatik `ATSH <tx>`, `ATCRA <rx>`, `ATFC SH <tx>`, `ATFC SD 30 00 00`, `ATFC SM 1` uygulanır; bitiş/hata/iptalde `try/finally` içinde `ATFC SM 0`, `ATCRA`, `ATSH 7DF` ve `ATST` geri yüklenir.
   - `restrictedClone` adaptörde `ATFC SM 1` desteklenmiyorsa bozuk okuma yerine `AdapterLimitation` döndürülür.
4. **Adaptör `ATST` Senkronizasyonu ve `>` İstemi:**
   - Her AT/OBD komutu `\r` (`0x0D`) ile biter; sonraki komut mutlaka **`>` (`0x3E`)** alındıktan sonra gönderilir.
   - Keşif fazında `ATST` kısaltılır (`ATST 32`–`4B`); detay okumasında güvenli değere çekilir.
5. **AdapterCapabilityProfiler & EEPROM Koruması:**
   - `ATPP xx SV yy` ve `ATPP xx ON/OFF` yazma komutları kesinlikle yasaktır; yalnızca salt-okunur `ATPPS` sorgulanabilir.
   - `ATPPS` (`PPS KO`) gibi önemsiz kırmızılarda v1.4/v1.4b kritik kapıları (`ATFC SH/SD/SM`, `ATCRA`, `ATAL`, `ATCF`) yeşil olan adaptör asla sahte klon damgalanmaz.
6. **ISO-TP (ISO 15765-2):**
   - SF, 12-bit FF (`1L LL`), 32-bit escape FF (`10 00 LL LL LL LL`, >4095B), CAN FD SF escape (`00 LL`), sırasız CF tamponlama ve `N_As`/`N_Bs`/`N_Cr` (varsayılan `1000 ms`) ile `STmin` (`0x00–0x7F` ms / `0xF1–0xF9` µs) desteklenir.
