# SQLite DTC/FTB Catalog & ODX/PDX Schema Reference

## 1. Read-Only Catalog (`assets/db/dtc_ftb_catalog.sqlite`)

```sql
CREATE TABLE catalog_metadata (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE dtc_definitions (
  code TEXT NOT NULL,
  oem_brand TEXT NOT NULL DEFAULT 'GENERIC', -- e.g. GENERIC, PSA, VAG, FIAT, RENAULT, FORD, GM, TOYOTA
  title_tr TEXT NOT NULL,
  title_en TEXT NOT NULL DEFAULT '',
  system_tr TEXT NOT NULL,
  severity TEXT NOT NULL DEFAULT 'moderate', -- critical | moderate | advisory
  source_license TEXT NOT NULL DEFAULT 'CC0',
  PRIMARY KEY (code, oem_brand)
);

CREATE TABLE ftb_definitions (
  ftb_hex TEXT PRIMARY KEY, -- '00'..'FF'
  category_tr TEXT NOT NULL,
  description_tr TEXT NOT NULL,
  description_en TEXT NOT NULL
);

CREATE TABLE gm_ftb_definitions (
  symptom_hex TEXT PRIMARY KEY,
  description_tr TEXT NOT NULL,
  description_en TEXT NOT NULL
);

CREATE TABLE did_definitions (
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

CREATE INDEX idx_dtc_code ON dtc_definitions(code);
CREATE INDEX idx_did_hex ON did_definitions(did_hex);
```

## 2. User Database Migration (`obtik_v1.db` v1 → v2)

Additive `ALTER TABLE` statements inside `onUpgrade(db, oldVersion, newVersion)` when `oldVersion < 2`:

```sql
ALTER TABLE dtc_history ADD COLUMN ftb_hex TEXT;
ALTER TABLE dtc_history ADD COLUMN status_byte INTEGER;
ALTER TABLE dtc_history ADD COLUMN protocol_source TEXT NOT NULL DEFAULT 'OBD-II';
ALTER TABLE dtc_history ADD COLUMN ecu_address TEXT NOT NULL DEFAULT '7E8';
ALTER TABLE dtc_history ADD COLUMN extended_data_json TEXT;
```

## 3. ODX-D (`DIAG-LAYER`) Mapping for Read-Only Import

- `DTCS/DTC`: `TROUBLE-CODE` (24-bit integer → 3-byte DTC + FTB), `DISPLAY-TROUBLE-CODE`, `TEXT` / `LONG-NAME`.
- `DATA-OBJECT-PROPS/DATA-OBJECT-PROP`: `DIAG-CODED-TYPE` (`BIT-LENGTH`, `BASE-DATA-TYPE`), `COMPU-METHOD` (`LINEAR` scale/offset or `TEXTTABLE`).
- `ENV-DATA-DESCS/ENV-DATA-DESC` & `DIAG-DATA-DICTIONARY-SPEC`: Snapshot / Extended Data record-number mapping.
