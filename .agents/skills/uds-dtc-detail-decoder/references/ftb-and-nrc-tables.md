# UDS `0x19`, SAE J2012-DA FTB, NRC & KWP2000 Reference Tables

## 1. UDS 8-Bit DTC Status Byte (ISO 14229-1)

| Bit | Mask | Name | Turkish Label |
| :-: | :--: | :--- | :--- |
| 0 | `0x01` | `testFailed` | Test Şu An Başarısız (Aktif) |
| 1 | `0x02` | `testFailedThisOperationCycle` | Bu Sürüş Döngüsünde Başarısız |
| 2 | `0x04` | `pendingDTC` | Bekleyen Arıza (Pending) |
| 3 | `0x08` | `confirmedDTC` | Onaylanmış Arıza (Confirmed) |
| 4 | `0x10` | `testNotCompletedSinceLastClear` | Silme Sonrası Test Tamamlanmadı |
| 5 | `0x20` | `testFailedSinceLastClear` | Silme Sonrası En Az 1 Kez Başarısız |
| 6 | `0x40` | `testNotCompletedThisOperationCycle` | Bu Döngüde Test Tamamlanmadı |
| 7 | `0x80` | `warningIndicatorRequested` | Arıza Lambası (MIL) Talebi Aktif |

Filter invariant: `(statusByte & requestedMask) != 0`.

## 2. UDS Negative Response Codes (`7F <SID> <NRC>`)

| NRC | Name | Handling | Turkish Message |
| :-: | :--- | :--- | :--- |
| `0x11` | `serviceNotSupported` | Try KWP2000 `0x18`/`0x17` then OBD-II `03/07/0A` | Modül bu UDS servisini desteklemiyor (`NRC 0x11`). |
| `0x12` | `subFunctionNotSupported` | Mark sub-function unsupported, continue other sub-functions | İstenen alt fonksiyon bu ECU tarafından desteklenmiyor (`NRC 0x12`). |
| `0x13` | `incorrectMessageLengthOrInvalidFormat` | Check request format / protocol | Mesaj uzunluğu veya biçimi ECU tarafından geçersiz sayıldı (`NRC 0x13`). |
| `0x22` | `conditionsNotCorrect` | Map to `securityGatewayLocked` or condition warning (never claim clean) | ECU koşulları uygun değil (kontak/motor durumu veya güvenlik geçidi kilidi — `NRC 0x22`). |
| `0x31` | `requestOutOfRange` | Report unsupported record/DID | İstenen kayıt veya veri tanımlayıcısı kapsam dışı (`NRC 0x31`). |
| `0x33` | `securityAccessDenied` | Map to `securityGatewayLocked` (SGW/SFD) | Güvenlik Geçidi (SGW/SFD) tespit edildi: Erişim yetki gerektirir (`NRC 0x33`). |
| `0x34` | `authenticationRequired` | Map to `securityGatewayLocked` (SFD2/SGW) | Güvenlik Geçidi kimlik doğrulaması gerekli (`NRC 0x34`). |
| `0x78` | `requestCorrectlyReceivedResponsePending` | **WAIT** up to `P2*` (~5000 ms), do not abort | ECU veriyi hazırlıyor, yanıt bekleniyor (`NRC 0x78`). |
| `0x7E` | `subFunctionNotSupportedInActiveSession` | Do NOT auto-send `10 03` during discovery; report `unsupportedNrc` | Alt fonksiyon aktif oturumda desteklenmiyor (`NRC 0x7E`). |
| `0x7F` | `serviceNotSupportedInActiveSession` | Do NOT auto-send `10 03` during discovery; report `unsupportedNrc` | Servis aktif oturumda desteklenmiyor (`NRC 0x7F`). |

## 3. Common SAE J2012-DA Failure Type Bytes (FTB)

| FTB | Category / Meaning | Turkish Description |
| :-: | :--- | :--- |
| `0x00` | No Sub Type Information | Alt Arıza Bilgisi Yok |
| `0x01` | General Electrical Failure | Genel Elektriksel Arıza |
| `0x07` | Mechanical Failures | Mekanik Arıza |
| `0x09` | Component Failures | Bileşen Arızası |
| `0x11` | Circuit Short To Ground | Devrede Şaseye Kısa Devre |
| `0x12` | Circuit Short To Battery | Devrede Aküye (+12V) Kısa Devre |
| `0x13` | Circuit Open | Devre Açık / Kopuk Kablo |
| `0x14` | Circuit Short To Ground Or Open | Şaseye Kısa Devre veya Açık Devre |
| `0x15` | Circuit Short To Battery Or Open | Aküye Kısa Devre veya Açık Devre |
| `0x16` | Circuit Voltage Below Threshold | Devre Voltajı Eşik Altında |
| `0x17` | Circuit Voltage Above Threshold | Devre Voltajı Eşik Üstünde |
| `0x1C` | Circuit Voltage Out Of Range | Devre Voltajı Aralık Dışı |
| `0x21` | Signal Amplitude < Minimum | Sinyal Genliği Minimum Altında |
| `0x22` | Signal Amplitude > Maximum | Sinyal Genliği Maksimum Üstünde |
| `0x29` | Signal Invalid | Geçersiz Sinyal |
| `0x2F` | Signal Erratic | Kararsız / Dalgalı Sinyal |
| `0x49` | Internal Electronic Failure | Modül İç Elektronik Arızası |
| `0x54` | Missing Calibration | Eksik Kalibrasyon |
| `0x55` | Not Configured | Yapılandırılmamış Modül |
| `0x62` | Signal Compare Failure | Sinyal Karşılaştırma / Uyumsuzluk Hatası |
| `0x64` | Signal Plausibility Failure | Sinyal Mantıksallık Hatası |
| `0x71` | Actuator Stuck | Aktüatör Takılı Kalmış |
| `0x72` | Actuator Stuck Open | Aktüatör Açık Konumda Takılı |
| `0x73` | Actuator Stuck Closed | Aktüatör Kapalı Konumda Takılı |
| `0x77` | Commanded Position Not Reachable | İstenen Konuma Ulaşılamıyor |
| `0x87` | Missing Message | Eksik CAN Mesajı (İletişim Kaybı) |
| `0x92` | Performance Or Incorrect Operation | Performans veya Hatalı Çalışma |
| `0x96` | Component Internal Failure | Parça İç Arızası |
| `0x97` | Component Or System Operation Obstructed | Bileşen / Sistem Akışı Tıkalı veya Engelli |
| `0x98` | Component Or System Over Temperature | Bileşen / Sistem Aşırı Sıcaklık |

> **GM / GMLAN Exception:** Pre-Stellantis GM vehicles use high nibble = symptom category (`0x00`..`0x70`) and low nibble = sub-symptom (`0x01`..`0x0F`, e.g., `0x01`=Short to B+, `0x02`=Short to GND, `0x04`=Open, `0x05`=High/Open, `0x06`=Low/Open, `0x08`=Invalid Signal, `0x39`=Internal Electronic). Never blindly apply SAE J2012-DA to GM platforms without surfacing the GM mode indicator.

## 4. UDS `0x59` vs. KWP2000 `0x58` / `0x57` Byte Layout

- **UDS `59 02`:** `[0x59, 0x02, availMask, hi0, mid0, ftb0, status0, hi1, mid1, ftb1, status1, ...]` → **4 bytes per DTC**
- **KWP2000 `58`:** `[0x58, dtcCount, hi0, lo0, status0, hi1, lo1, status1, ...]` → **3 bytes per DTC**
- **KWP2000 `57` (PSA ReadStatusOfDTC):** `[0x57, dtcCount, hi0, lo0, status0, ...]` → **3 bytes per DTC**
