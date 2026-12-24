# BLE GATT Profiles, MTU Rules & Adapter Quirks

## 1. Standard OBD-II BLE GATT UUIDs

| Priority | Adapter Family | Service UUID | RX (Notify/Indicate) | TX (Write) |
| :-: | :--- | :--- | :--- | :--- |
| 1 | OBDLink CX, Vgate iCar Pro, vLinker MC+, Veepeak | `0000fff0-0000-1000-8000-00805f9b34fb` | `0000fff1-0000-1000-8000-00805f9b34fb` | `0000fff2-0000-1000-8000-00805f9b34fb` |
| 2 | HM-10 / JDY / Generic BLE | `0000ffe0-0000-1000-8000-00805f9b34fb` | `0000ffe1-0000-1000-8000-00805f9b34fb` | `0000ffe1-0000-1000-8000-00805f9b34fb` |
| 3 | Carista / AE00 Dual | `0000ae00-0000-1000-8000-00805f9b34fb` | `0000ae02-...` | `0000ae01-...` |
| 4 | Nordic UART (NUS) | `6e400001-b5a3-f393-e0a9-e50e24dcca9e` | `6e400003-b5a3-f393-e0a9-e50e24dcca9e` | `6e400002-b5a3-f393-e0a9-e50e24dcca9e` |

CCCD Descriptor UUID: `00002902-0000-1000-8000-00805f9b34fb`.

## 2. Hardware Adapter Field Notes

- **OBDLink CX (STN2255):** Does NOT support BLE `QueuedWrites`; multi-chunk writes without per-chunk ACK drop silently or fail with `GATT_BUSY`.
- **Single-Client Lock:** Most BLE ELM327/STN dongles reject a second connection until the previous GATT client cleanly disconnects and closes (`bleGatt.close()`).
- **Android 12+ (API 31+):** Requires `BLUETOOTH_SCAN` (`neverForLocation`) + `BLUETOOTH_CONNECT`; Android 11 and below requires `ACCESS_FINE_LOCATION`.

## 3. JSONL Record & Replay Line Schema

```json
{"ts_ms": 1734950001200, "dir": "TX", "ecu": "752", "raw": "1902FF", "transport": "ble"}
{"ts_ms": 1734950001265, "dir": "RX", "ecu": "652", "raw": "652100A5902FF017100\r652210904016209\r>", "status": "ok", "transport": "ble"}
```
