---
name: ble-wifi-session-resilience
description: >-
  Guides BLE GATT service/characteristic resolution (FFF0/FFF1/FFF2 and FFE0/FFE1),
  Android sequential GATT queues with requestMtu(512) and onCharacteristicWrite chunking,
  iOS CoreBluetooth dynamic MTU and writeWithoutResponse pacing, Wi-Fi TCP timeout/recovery,
  single-channel command queues, cancellation, and JSONL Record/Replay fixtures.
  Don't use for UDS 0x19 bitmask parsing, SAE J2012-DA FTB decoding, or SQLite schema migrations.
---

# BLE, Wi-Fi Session Resilience & JSONL Record/Replay

## 1. BLE GATT Profile Priority

- **Primary:** Service `0000FFF0-...` → RX/Notify `0000FFF1-...`, TX/Write `0000FFF2-...`.
- **Fallback:** Service `0000FFE0-...` → `0000FFE1-...`, then `AE00` / Nordic UART `6E400001-...`.
- Never pair BLE adapters via classic OS Bluetooth Settings; connect directly via GATT/CoreBluetooth.

## 2. Android (`ObdTransportBridge.kt`) Sequential GATT Queue

- Serialize ALL `BluetoothGatt` calls (`requestMtu`, `discoverServices`, `writeDescriptor`, `writeCharacteristic`) through a single-channel queue.
- Request `requestMtu(512)` on connect; wait for `onMtuChanged` with a timeout (e.g., `2500 ms`). If the adapter does not reply, fall back safely to `20`-byte payload chunks.
- Split any write exceeding `negotiatedPayloadSize` (`min(mtu - 3, 244)`, minimum `20`).
- **Critical:** Wait for `onCharacteristicWrite` before sending chunk `N+1` (prevents `GATT_BUSY` / dropped frames on adapters without `QueuedWrites` like OBDLink CX).
- Separate Android 13+ (`Build.VERSION.SDK_INT >= TIRAMISU`) `writeCharacteristic(char, chunk, writeType)` from legacy `writeCharacteristic(char)`.
- Release single-client GATT connections cleanly (`disconnect()` + delayed/callback `close()`).

## 3. iOS (`ObdTransportBridge.swift`) CoreBluetooth Pacing

- Compute chunk size dynamically via `peripheral.maximumWriteValueLength(for: writeType)` (floor `20`).
- If using `.withResponse`, await `peripheral(_:didWriteValueFor:error:)` per chunk before sending the next chunk.
- If the TX characteristic ONLY supports `.writeWithoutResponse`, NEVER wait forever for `didWriteValueFor` — use `peripheral.canSendWriteWithoutResponse` + `peripheralIsReady(toSendWriteWithoutResponse:)` with a safe fallback pacing timer.

## 4. Wi-Fi TCP & Single-Channel Queue + Cancellation

- Default Wi-Fi endpoint: `192.168.0.10:35000` with `SocketOption.tcpNoDelay`, connect timeout, and clean socket teardown on error/done.
- All UI callers share ONE sequential command queue inside `ObdProtocolEngine`; a `ScanCancellationToken` aborts active scans cleanly and restores adapter filters (`ATFC SM 0`, `ATCRA`, `ATSH 7DF`) without deadlocking the queue.

## 5. JSONL Record & Replay

- Wrap any `ObdTransport` with `SessionRecorder` emitting redacted JSONL records (`ts_ms`, `dir`: `TX|RX|EVENT`, `ecu`, `raw`, `status`, `transport`).
- Feed saved `.jsonl` logs directly into `ReplayObdTransport` as deterministic unit/integration test fixtures and developer console replay sessions.

## References & Tools

- GATT UUIDs & hardware adapter quirks: [ble-gatt-profiles.md](./references/ble-gatt-profiles.md)
- Chunking & replay validator CLI: `py -3 .agents/skills/ble-wifi-session-resilience/scripts/ble_chunk_sim.py --help`
