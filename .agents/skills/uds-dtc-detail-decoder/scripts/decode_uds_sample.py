#!/usr/bin/env python3
"""Black-box CLI to decode UDS 0x59 / 0x7F and KWP2000 0x57 / 0x58 hex payloads."""

from __future__ import annotations

import argparse
import json
import sys

PREFIXES = ("P", "C", "B", "U")


def decode_j2012_2b(hi: int, lo: int) -> str:
    prefix = PREFIXES[(hi & 0xC0) >> 6]
    d1 = (hi & 0x30) >> 4
    d2 = hi & 0x0F
    d3 = (lo & 0xF0) >> 4
    d4 = lo & 0x0F
    return f"{prefix}{d1:X}{d2:X}{d3:X}{d4:X}"


def decode_status_bits(status: int) -> dict[str, bool]:
    return {
        "testFailed": bool(status & 0x01),
        "testFailedThisOperationCycle": bool(status & 0x02),
        "pendingDTC": bool(status & 0x04),
        "confirmedDTC": bool(status & 0x08),
        "testNotCompletedSinceLastClear": bool(status & 0x10),
        "testFailedSinceLastClear": bool(status & 0x20),
        "testNotCompletedThisOperationCycle": bool(status & 0x40),
        "warningIndicatorRequested": bool(status & 0x80),
    }


def decode_payload(raw_hex: str, mask: int = 0xFF) -> dict:
    cleaned = raw_hex.replace(" ", "").strip().upper()
    if len(cleaned) < 4 or len(cleaned) % 2 != 0:
        raise ValueError("Hex payload must contain an even number of hex chars (>= 4).")
    data = bytes.fromhex(cleaned)
    sid = data[0]

    if sid == 0x7F and len(data) >= 3:
        return {
            "protocol": "UDS_NRC",
            "rejectedSid": f"0x{data[1]:02X}",
            "nrc": f"0x{data[2]:02X}",
            "responsePending": data[2] == 0x78,
            "securityGateway": data[2] in (0x33, 0x34, 0x22),
        }

    if sid == 0x59 and len(data) >= 3:
        sub = data[1]
        if sub == 0x01 and len(data) >= 6:
            return {
                "protocol": "UDS 0x19",
                "subFunction": "0x01",
                "statusAvailabilityMask": f"0x{data[2]:02X}",
                "dtcFormatIdentifier": f"0x{data[3]:02X}",
                "dtcCount": (data[4] << 8) | data[5],
            }
        if sub in (0x02, 0x0A, 0x15):
            avail = data[2]
            records = []
            for i in range(3, len(data) - 3, 4):
                code = decode_j2012_2b(data[i], data[i + 1])
                ftb = data[i + 2]
                st = data[i + 3]
                if (st & mask) != 0:
                    records.append({
                        "code": code,
                        "ftb": f"{ftb:02X}",
                        "fullCode": f"{code}-{ftb:02X}",
                        "statusByte": f"0x{st:02X}",
                        "flags": decode_status_bits(st),
                    })
            return {
                "protocol": "UDS 0x19",
                "subFunction": f"0x{sub:02X}",
                "statusAvailabilityMask": f"0x{avail:02X}",
                "records": records,
            }

    if sid in (0x57, 0x58) and len(data) >= 2:
        count = data[1]
        records = []
        offset = 2
        while offset + 2 < len(data) and len(records) < count:
            code = decode_j2012_2b(data[offset], data[offset + 1])
            st = data[offset + 2]
            records.append({
                "code": code,
                "kwpStatusByte": f"0x{st:02X}",
            })
            offset += 3
        return {
            "protocol": f"KWP2000 0x{sid - 0x40:02X}",
            "reportedCount": count,
            "records": records,
        }

    return {"protocol": "RAW", "hex": cleaned}


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Decode UDS 0x59/0x7F or KWP2000 0x57/0x58 diagnostic hex payloads."
    )
    parser.add_argument("hex_payload", help="Hex string (spaces allowed), e.g. '59 02 FF 01 71 00 09'")
    parser.add_argument("--mask", default="FF", help="Status filter mask hex (default: FF)")
    args = parser.parse_args()
    result = decode_payload(args.hex_payload, mask=int(args.mask, 16))
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
