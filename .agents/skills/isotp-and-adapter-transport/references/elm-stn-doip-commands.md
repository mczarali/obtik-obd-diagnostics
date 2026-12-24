# ELM327 v1.0–v2.3 + STN Capability Matrix, PSA CAN Table & DoIP Reference

## 1. Read-Only ELM327 / STN Capability Matrix (Zero EEPROM Writes)

> **STRICT BAN:** Never probe `ATPP xx SV yy`, `ATPP xx ON`, or `ATPP xx OFF`.

| Group | Command | Tier | Purpose |
| :---: | :--- | :--- | :--- |
| `v1.0` | `ATI`, `ATZ`, `ATE0`, `ATL0`, `ATS0`, `ATH1`, `ATRV`, `ATDP`, `ATDPN`, `ATSP0`, `ATSH7DF`, `ATST64`, `ATR1`, `ATCF700`, `ATCM700` | **Critical** | Core framing, headers, timeouts, CAN filter/mask |
| `v1.1` | `ATFC SH 7E0`, `ATFC SD 30 00 00`, `ATFC SM 0` | **Critical** | Flow control foundation |
| `v1.1` | `ATPPS` | *Informational* | Read-only PP summary (`PPS KO` / `?` does NOT mean fake clone!) |
| `v1.2` | `ATAT1`, `ATAT2`, `ATKW0`, `ATAR` | **Critical** (`ATAT1`) | Adaptive timing |
| `v1.3` | `ATAL`, `ATNL`, `ATCRA7E8`, `ATCRA`, `ATD0`, `ATD1`, `ATCAF1`, `ATCFC1` | **Critical** (`ATAL`, `ATCRA`, `ATCFC1`) | Long messages (>7B), RX filter, CAN auto flow control |
| `v1.3` | `ATFE`, `ATJS`, `ATJE`, `ATIFR0` | *Informational* | Legacy J1850 / auxiliary flags |
| `v1.4` | `ATCEA`, `ATCP18`, `ATFC SM 1`, `ATFC SM 0`, `ATPB`, `ATSS`, `ATTA` | **Critical Gate (v1.4)** | Manual Flow Control (`RX != TX + 8`), extended addressing |
| `v1.4b` | `ATCSM1`, `ATCRA`, `ATFC SH 752`, `ATFC SD 30 00 00`, `ATFC SM 1` | **Critical Gate (v1.4b)** | PSA/OEM non-standard CAN multi-frame flow control |
| `v2.0` | `ATAMC`, `ATAMT20` | *Informational* | Activity monitor |
| `v2.1` | `ATCTM1`, `ATCTM5` | *Informational* | CAN timeout multiplier |
| `v2.2` | `ATCS`, `ATD`, `ATSP6` | *Informational* | CAN status & protocol checks |
| `v2.3` | `ATFT`, `AT@1`, `AT@2` | *Informational* | Device description / flow control extensions |
| `STN` | `STI`, `STDI`, `STVR`, `STPX` (probe syntax read-only `STP` / `STDI`) | **STN Detector** | Identifies genuine STN1110 / STN2120 (OBDLink / vLinker) |

## 2. Classification Thresholds (`AdapterHardwareClass`)

- **`stnGenuine`**: `STI` responds with `STN11xx` / `STN21xx` / `OBDLink` / `vLinker` AND v1.4/v1.4b critical gates PASS.
- **`pic18FullCommandSet`**: Not STN, ALL v1.4 & v1.4b critical gates (`ATSH`, `ATCRA`, `ATAL`, `ATH1`, `ATS0`, `ATL0`, `ATST`, `ATAT1`, `ATCF`, `ATCM`, `ATFC SH/SD/SM 1`) PASS — even if `ATPPS` (`PPS KO`) or informational v1.3/v2.x commands return `?`.
- **`restrictedClone`**: Basic init works, but one or more v1.4/v1.4b critical gates (`ATFC SM 1`, `ATAL`, `ATCRA`, `ATCF`) fail with `?` — regardless of what `ATI` claims (e.g., fake `"ELM327 v2.1"`).
- **`unstableOrIncompatible`**: `ATZ`/`ATE0`/`ATH1` fails, repeated timeouts, or transport drops.

## 3. PSA (Citroën / Peugeot) Safe Read-Only 11-Bit CAN ID Pairs

| Module | TX ID | RX ID | `RX == TX + 8`? | Manual `ATFC SM 1`? | Protocols |
| :--- | :---: | :---: | :---: | :---: | :--- |
| Motor ECU (ECM) | `7E0` | `7E8` | Yes | Optional | UDS `0x19` → KWP `0x18`/`0x17` → OBD-II |
| Motor ECU (PSA Alt / EDC16-SID807) | `6A8` | `688` | **No** | **Required** | UDS `0x19` → KWP `0x17`/`0x18` |
| Şanzıman (BVA / BMP6 / EAT6) | `7E1` | `7E9` | Yes | Optional | UDS `0x19` → KWP `0x18`/`0x17` |
| Şanzıman (PSA Alt) | `6A9` | `689` | **No** | **Required** | UDS `0x19` → KWP `0x17`/`0x18` |
| BSI (Gövde Kontrol) | `752` | `652` | **No** | **Required** | UDS `0x19` → KWP `0x17`/`0x18` |
| ABS / ESP | `6AD` | `68D` | **No** | **Required** | UDS `0x19` → KWP `0x17`/`0x18` |
| Hava Yastığı (Airbag) | `6AF` | `68F` | **No** | **Required** | UDS `0x19` → KWP `0x17`/`0x18` |
| Elektrikli Direksiyon (DAE) | `6B5` | `695` | **No** | **Required** | UDS `0x19` → KWP `0x17`/`0x18` |
| DPF / FAP Katkı Pompası | `6B2` | `692` | **No** | **Required** | UDS `0x19` → KWP `0x17`/`0x18` |

## 4. DoIP (ISO 13400-2) Header Format (8 Bytes)

`[protocolVersion (0x02), inverseVersion (0xFD), payloadTypeHi, payloadTypeLo, len3, len2, len1, len0, ...payload]`

- `0x0001`: Vehicle Identification Request (UDP `13400`)
- `0x0004`: Vehicle Announcement / ID Response (VIN + Logical Address + EID + GID)
- `0x0005`: Routing Activation Request (TCP `13400`)
- `0x0006`: Routing Activation Response (`0x10` = Success)
- `0x0007` / `0x0008`: Alive Check Request / Response
- `0x8001`: Diagnostic Message (`[srcAddr 2B, tgtAddr 2B, ...udsBytes]`)
- `0x8002` / `0x8003`: Diagnostic Message Positive / Negative ACK
