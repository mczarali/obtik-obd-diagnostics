---
name: virtual-ecu-ci-harness
description: >-
  Runs OS-independent virtual ECU and adapter CI simulations via isolated .venv-diag/:
  ELM327-emulator (TCP 35000), 3-byte UDS DTC JSON scenario server (Scenarios A/B/C/D
  covering PIC18 PPS KO, Clone v2.1, STN2120, PSA KWP2000-over-CAN 17/18), python-can
  virtual + udsoncan + can-isotp fault injection (NRC 0x78, BUFFER FULL, corrupt CF,
  SGW NRC 0x33/0x34), and mock DoIP server.
  Don't use for real vehicle physical writes or UI widget styling.
---

# Virtual ECU & Adapter CI Harness (OS-Independent)

## 1. Isolated Environment (`.venv-diag/`)

All Python simulator and verification packages live strictly inside `.venv-diag/` (pinned in `tools/diag-harness/pyproject.toml` + `uv.lock`, gitignored). Never rely on Linux-only `vcan0` or macOS-only BLE for default CI; use TCP `127.0.0.1` + `python-can` `virtual` bus so Windows/Linux/macOS CI runs identically.

## 2. Core Scenarios (A / B / C / D) & Fault Injection

- **Scenario A (`pic18_psa`):** Genuine PIC18F25K80 (`103/114` green, v1.1 `ATPPS` → `?` / `PPS KO`, 2 non-critical v1.3 `?`, ALL v1.4 & v1.4b critical gates green) + PSA `RX != TX + 8` (`752 -> 652` BSI) requiring `ATFC SM 1` for multi-frame 3-byte UDS `0x19` DTC + Snapshot + Extended Data.
- **Scenario B (`clone_v21`):** Fake clone reporting `ATI = "ELM327 v2.1"` while returning `?` to `ATFC SM 1`, `ATAL`, `ATCF700`.
- **Scenario C (`stn2120`):** Genuine OBDLink / STN2120 responding positively to `STI`, `STDI`, `STVR`, `STPX`.
- **Scenario D (`psa_kwp_can`):** PSA CAN ECU (`6A8 -> 688` / `6AD -> 68D`) rejecting `19 02` with `7F 19 11` and serving 3-byte DTCs via KWP2000-over-CAN `18 02 FF 00` / `17 FF 00`.
- **Fault Injection:** `NRC 0x78` delayed final frame, `BUFFER FULL`, SGW `7F 14 33` / `7F 19 33`, out-of-order / corrupt CF, and abrupt TCP disconnect.

## 3. Black-Box Scripts (`--help` Supported)

- TCP UDS/KWP/ELM327 Scenario Server: `.venv-diag/Scripts/python.exe .agents/skills/virtual-ecu-ci-harness/scripts/uds_tcp_ecu_server.py --help`
- Mock DoIP Server (UDP+TCP `13400`): `.venv-diag/Scripts/python.exe .agents/skills/virtual-ecu-ci-harness/scripts/doip_mock_server.py --help`
- Full Virtual CAN + `udsoncan` + `ELM327-emulator` Suite: `.venv-diag/Scripts/python.exe .agents/skills/virtual-ecu-ci-harness/scripts/run_virtual_ecu_suite.py --help`

## References

- Scenario JSON schema & fault matrix: [ecu-scenarios.md](./references/ecu-scenarios.md)
