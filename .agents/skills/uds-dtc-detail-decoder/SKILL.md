---
name: uds-dtc-detail-decoder
description: >-
  Decodes service-level UDS 0x19 (01/02/04/06/0A/15) 3-byte DTCs with SAE J2012-DA
  Failure Type Byte (FTB), 8-bit status masks, snapshots, extended data, NRC handling
  (including NRC 0x78 P2* wait and SGW/SFD 0x33/0x34/0x22), and KWP2000 0x17/0x18
  3-byte fallback records. Use when implementing or debugging DTC parsers, status bit
  filters, or ECU fault reporting. Don't use for BLE MTU chunking, ISO-TP framing,
  SQLite schema migrations, or ECU flashing/coding/write services.
---

# UDS `0x19` & KWP2000 `0x17/0x18` Service-Level DTC Decoder

## Read-Only Diagnostic Flow (Default)

1. **Count & Availability:** Send `19 01 <mask>` (typically `FF`) → parse `59 01 <statusAvailabilityMask> <dtcFormatId> <countHi> <countLo>`.
2. **DTC + Status List:** Send `19 02 <mask>` → parse `59 02 <statusAvailabilityMask>` followed by **4-byte records**: `[dtcHi, dtcMid, dtcFtb, statusByte]`.
   - **Mandatory bitmask rule:** Filter with `(status & mask) != 0`. Never use `status == mask`.
3. **Snapshot / Freeze Frame (`19 04`):** For each DTC found, send `19 04 <dtcHi> <dtcMid> <dtcFtb> FF` → parse `59 04 <DTC 3B> <status> [<recNum> <numDIDs> (<didHi> <didLo> <rawBytes>)...]`.
   - **Zero hallucination:** Only decode DIDs present in verified catalog/ODX definitions. Display unknown OEM DIDs transparently as `Record #N • DID 0xXXXX • Raw Hex`.
4. **Extended Data (`19 06`):** For each DTC found, send `19 06 <dtcHi> <dtcMid> <dtcFtb> FF` → parse `59 06 <DTC 3B> <status> [<recNum> <rawBytes>...]`.
   - Decode standard counters when verified; otherwise display raw hex + record number without guessing.
5. **Supported / Permanent Records:** Query `19 0A` (Supported DTCs) and `19 15` (Permanent DTCs) when requested/supported.
6. **KWP2000 Fallback (`0x17` / `0x18`):** On ISO 14230 vehicles or CAN/PSA ECUs returning `7F 19 11` (`ServiceNotSupported`), fall back to read-only `17 FF 00` / `18 02 FF 00` / `18 00 FF 00`.
   - **Separate 3-byte parser:** KWP2000 `0x57`/`0x58` responses encode `<count>` followed by **3-byte records** (`[dtcHi, dtcLo, kwpStatus]`), NOT 4-byte UDS records. Always tag protocol source (`UDS 0x19`, `KWP2000 0x18`, `KWP2000 0x17`, `OBD-II`).

## 3-Byte DTC & FTB Decoding

- Prefix from top 2 bits of byte 0: `00=P`, `01=C`, `10=B`, `11=U`.
- Digits: `d1 = (b0 >> 4) & 0x03`, `d2 = b0 & 0x0F`, `d3 = (b1 >> 4) & 0x0F`, `d4 = b1 & 0x0F`.
- Byte 2 (`b2`): **SAE J2012-DA Failure Type Byte (FTB)** (e.g., `P0171-00`, `P0401-62`).
- **GM / GMLAN Exception:** Pre-Stellantis GM platforms (Opel/Chevrolet/Cadillac/Buick/GMC) use GM symptom bytes instead of standard SAE J2012-DA FTB tables; surface the GM symptom table option/warning.

## Negative Response (`7F <SID> <NRC>`) & Explicit ECU Outcomes

- **`NRC 0x78` (`ResponsePending`):** NEVER abort as an error. Continue waiting up to `P2*` (`~5000 ms`, configurable) until final positive or negative response arrives.
- **`NRC 0x33`, `0x34`, `0x22`:** Map to `securityGatewayLocked` (FCA SGW / VAG SFD / Renault Gateway): clearly report *"Güvenlik Geçidi tespit edildi: Arıza detayları salt-okunur okundu, yazma/silme yetki gerektirir"* (or session/condition lock).
- Never catch an error and return an empty DTC list. Every ECU scan must return one of the 6 explicit `EcuScanOutcome` states: `verifiedClean`, `faultsFound`, `noResponseTimeout`, `unsupportedNrc`, `securityGatewayLocked`, `adapterLimitation`.

## References & Tools

- Complete status bit, FTB, GM exception, and Turkish NRC tables: [ftb-and-nrc-tables.md](./references/ftb-and-nrc-tables.md)
- Quick hex payload cross-check CLI: `py -3 .agents/skills/uds-dtc-detail-decoder/scripts/decode_uds_sample.py --help`
