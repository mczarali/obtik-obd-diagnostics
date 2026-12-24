---
name: oem-dtc-odx-database
description: >-
  Manages the offline read-only SQLite DTC + SAE J2012-DA FTB + GM/GMLAN catalog
  (assets/db/dtc_ftb_catalog.sqlite), LocalDatabase v1->v2 additive dtc_history
  migration, zero-hallucination raw hex formatting for unknown OEM DIDs/snapshots,
  and safe offline .odx/.pdx parsing (ZIP-bomb, path-traversal, XXE-disabled Isolate
  + odxtools golden parity). Don't use for UDS wire framing, BLE MTU chunking, or
  ELM327 adapter probing.
---

# Offline SQLite DTC/FTB Catalog & Safe ODX/PDX Integration

## 1. Dual-Database Architecture

- **Bundled Read-Only Catalog (`assets/db/dtc_ftb_catalog.sqlite`):** Separate from user data so catalog updates never risk losing vehicles, persistent TL fuel ledger, or DTC history. Schema aligns with `Wal33D/dtc-database` and CC0 `foerbsnavi/OBDex` plus SAE J2012-DA FTB and GM/GMLAN symptom tables.
- **User Database (`obtik_v1.db` — `schemaVersion: 2`):** Additive `onUpgrade` (`v1 -> v2`) adds `ftb_hex`, `status_byte`, `protocol_source`, `ecu_address`, `extended_data_json` to `dtc_history` without touching existing rows or other tables.

## 2. Layered Lookup & Zero Hallucination Law

1. Exact Turkish curated entry (`DtcKnowledgeService` 91 TR entries).
2. Read-only SQLite catalog match (`(code, oem_brand)` → generic `code`) enriched with FTB description.
   - **GM/GMLAN Switch:** When active vehicle make is Opel/Chevrolet/Cadillac/Buick/GMC (pre-Stellantis GM platforms), surface GM symptom table option/warning instead of blindly applying SAE J2012-DA.
3. Transparent SAE J2012 structural fallback.
4. **Unknown Snapshot/DID/Extended Data Bytes:** NEVER invent or guess labels/units. Render transparently as `Record #N • DID 0xXXXX • Ham Hex: AA BB CC`.

## 3. Safe `.odx` / `.pdx` Import (Phase 2B)

- Pure Dart (`xml` + `archive`) executed in a background `Isolate` (never blocks UI).
- **Mandatory Security Limits:**
  - Reject archive size `> 25 MB`, total uncompressed bytes `> 100 MB`, or entry count `> 500` (ZIP-bomb protection).
  - Reject any archive path containing `..`, leading `/`, or drive letters (path-traversal protection).
  - Reject XML containing `<!DOCTYPE` or `<!ENTITY` (XXE / billion-laughs protection).
- **Golden Parity Gate:** Verify Dart `OdxPdxImporter` output matches Python `odxtools` golden JSON 1:1 on fixture `.odx`/`.pdx` files.

## References & Tools

- SQLite DDL & ODX XML mapping: [sqlite-odx-schema.md](./references/sqlite-odx-schema.md)
- Reproducible catalog builder: `py -3 .agents/skills/oem-dtc-odx-database/scripts/build_dtc_catalog.py --help`
- ODX/PDX golden extractor (`odxtools`): `py -3 .agents/skills/oem-dtc-odx-database/scripts/odx_golden_extract.py --help`
