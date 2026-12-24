# Virtual ECU Scenarios & Fault Injection Matrix

## 1. Built-In Adapter / ECU Scenarios

| ID | Hardware Class Expected | Key Adapter Behavior | ECU / Protocol Behavior |
| :--- | :--- | :--- | :--- |
| `pic18_psa` | `pic18FullCommandSet` | `ATI`=`ELM327 v1.5`, `ATPPS`→`?`, `ATFE`/`ATJS`→`?`, **v1.4/v1.4b (`ATFC SH/SD/SM 1`, `ATCRA`, `ATAL`, `ATCF`) ALL `OK`** | `7E0->7E8` UDS `0x19` (`P0401-62`), `752->652` PSA BSI requires `ATFC SM 1` for multi-frame `59 02/04/06` (`B1003-11`, `U1F00-87`) |
| `clone_v21` | `restrictedClone` | `ATI`=`ELM327 v2.1`, `ATFC SM 1`→`?`, `ATAL`→`?`, `ATCF700`→`?` | Standard OBD-II `0100`/`03` works; PSA `ATFC` sub-module fails cleanly with `adapterLimitation` |
| `stn2120` | `stnGenuine` | `ATI`=`ELM327 v1.4b`, `STI`=`STN2120 v5.6.5`, `STDI`=`OBDLink MX+`, `STPX` supported | Multi-ECU UDS `0x19` + `19 0A` + `19 15` |
| `psa_kwp_can` | `pic18FullCommandSet` | Full v1.4b+ PIC18 | `6A8->688` returns `7F 19 11` to UDS `0x19`, responds to `18 02 FF 00` (`58 02 14 00 60 04 01 E0`) and `17 FF 00` (`57 ...`) |
| `sgw_locked` | `stnGenuine` | Full STN | `19 02` read-only works; `14 FF FF FF` returns `7F 14 33` (SGW Locked) |
| `nrc78_delay` | `pic18FullCommandSet` | Full PIC18 | First returns `7F 19 78`, then positive `59 02` after configurable delay |

## 2. External Tool Stack (`.venv-diag/`)

1. **`ELM327-emulator`** — Standard TCP `35000` ELM327 emulator for cross-checking baseline OBD-II / ISO-TP / K-Line flows.
2. **`uds_tcp_ecu_server.py`** — JSON-configurable 3-byte UDS DTC + FTB + Snapshot + Extended Data + KWP2000 + Adapter Capability Matrix TCP server (compatible with `obd-simulator` JSON scenario concepts).
3. **`python-can` (`virtual`) + `udsoncan` + `can-isotp`** — In-process ISO-TP + UDS server/client fault-injection runner (`NRC 0x78`, `NRC 0x33`, multi-frame >4095B, corrupt CF).
4. **`doip_mock_server.py`** — Local UDP/TCP DoIP (ISO 13400) mock server for Phase 2B `DoipObdTransport`.
