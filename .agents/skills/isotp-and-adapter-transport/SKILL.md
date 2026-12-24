---
name: isotp-and-adapter-transport
description: >-
  Guides ISO 15765-2 multi-frame reassembly (SF/FF/CF/FC, >4095B and CAN FD escapes),
  ELM327/STN initialization, read-only AdapterCapabilityProfiler (v1.0-v2.3 + STN matrix
  with EEPROM ATPP write ban), PSA non-standard CAN ID manual ATFC and KWP2000-over-CAN
  17/18 fallback, ATST synchronization, and DoIP (ISO 13400) framing. Don't use for
  BLE GATT MTU chunking, SQLite DTC catalog queries, or UI styling.
---

# ISO-TP, ELM327/STN Adapter Profiling, PSA `ATFC` & DoIP Transport

## 1. ISO 15765-2 Multi-Frame Rules

- **Single Frame (SF):** Classical CAN `0x0L` (`L=1..7`); CAN FD escape `0x00 <L>` (`L=8..62`).
- **First Frame (FF):** 12-bit `0x1L LL` (`L=8..4095`); 32-bit escape `0x10 0x00 <L3> <L2> <L1> <L0>` (`L > 4095`).
- **Consecutive Frame (CF):** `0x2N` (`N=1..F, 0..F` wrap-around); tolerate out-of-order frames and ignore Flow Control (`0x30/0x31/0x32`).
- **Configurable Timers:** `N_As = 1000 ms`, `N_Bs = 1000 ms`, `N_Cr = 1000 ms`; `STmin` `0x00–0x7F` (ms) and `0xF1–0xF9` (`100–900 µs`).

## 2. ELM327 / STN Prompt Discipline & Init

- Every AT/OBD command terminates with `\r` (`0x0D`); NEVER send the next command until the **`>` (`0x3E`)** prompt arrives.
- Clean init sequence: `ATZ` → wait `>= 1000 ms` (configurable in tests) → `ATE0`, `ATL0`, `ATS0`, `ATH1`, `ATAL`, `ATCFC1`.
- **ATST Synchronization:** During multi-ECU discovery, lower adapter timeout (`ATST 32`–`4B`, i.e., ~200–300 ms) and wait for `>` before switching ECU; restore safe `ATST` before reading `19 02/04/06` details so `NO DATA` never bleeds into the next ECU.

## 3. Dahili Adaptör Yetenek Testi (`AdapterCapabilityProfiler`)

- Never trust `ATI` version text alone. Run the read-only **v1.0 → v2.3 + STN (`STI`, `STDI`, `STVR`, `STPX`)** matrix.
- **EEPROM Safety Law:** NEVER transmit EEPROM-mutating `ATPP xx SV yy` or `ATPP xx ON/OFF`. Only read-only `ATPPS` is permitted. Always restore clean state (`ATZ` + init) on completion or cancel.
- **Weighted Critical Gates:** Prioritize v1.4/v1.4b service gates (`ATSH`, `ATCRA`, `ATAL`, `ATH1`, `ATS0`, `ATL0`, `ATST`, `ATAT1`, `ATCF`, `ATCM`, **`ATFC SH`, `ATFC SD`, `ATFC SM 1`**, `ATCEA`, `ATCP`). Never misclassify an adapter as a fake clone solely because non-critical commands like `ATPPS` (`PPS KO` v1.1) or legacy v1.3/J1850 commands return `?`.
- **4 Hardware Classes (`AdapterHardwareClass`) & MAC/SSID Cache:**
  1. `stnGenuine`: STN1110/2120 — 2K–4K buffer, `STPX`, minimal pacing.
  2. `pic18FullCommandSet`: Genuine PIC18F25K80 / full v1.4b–v2.2 — 512B buffer awareness, manual `ATFC` enabled, controlled sequential snapshot reads + `BUFFER FULL` recovery.
  3. `restrictedClone`: Missing `ATFC`/`ATAL`/`ATCF` — 50–100 ms inter-command safety delay, warn before sub-module scans, return `adapterLimitation` instead of corrupt reads.
  4. `unstableOrIncompatible`: Frequent `?`, disconnects, or failed init.

## 4. Physical Addressing & PSA (`RX != TX + 8`) Hardening

- For any ECU pair where `rxId != txId + 8` (PSA BSI, ABS/ESP, BVA/BMP6, Airbag, Power Steering, DPF/FAP additive), automatically run:
  `ATSH <tx>` → `ATCRA <rx>` → `ATFC SH <tx>` → `ATFC SD 30 00 00` → `ATFC SM 1`.
- Always restore in `try/finally` (even on error/cancel): `ATFC SM 0` → `ATCRA` → `ATSH 7DF` → default `ATST`.
- If connected adapter is `restrictedClone` (no `ATFC SM 1`), immediately return `adapterLimitation` (*"Bu modül için ELM327 v1.4 manuel akış kontrolü gerekli"*).
- On PSA CAN modules rejecting UDS `0x19` (`NRC 0x11`), automatically fall back to KWP2000-over-CAN `17 FF 00` / `18 02 FF 00` / `18 00 FF 00` (3-byte records), then OBD-II `03/07/0A`.

## 5. DoIP (ISO 13400 — Phase 2B)

- Read-only transport over UDP `13400` (`0x0001`/`0x0004` Vehicle ID) and TCP `13400` (`0x0005`/`0x0006` Routing Activation, `0x0007`/`0x0008` Alive Check, `0x8001`/`0x8002`/`0x8003` Diagnostic Message, `0x3E 80` TesterPresent).

## References & Tools

- Full ELM327 v1.0–v2.3 + STN matrix, PSA CAN ID pairs, and DoIP headers: [elm-stn-doip-commands.md](./references/elm-stn-doip-commands.md)
- ISO-TP verification script: `py -3 .agents/skills/isotp-and-adapter-transport/scripts/verify_isotp_frames.py --help`
