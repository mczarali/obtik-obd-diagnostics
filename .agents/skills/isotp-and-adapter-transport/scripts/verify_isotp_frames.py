#!/usr/bin/env python3
"""Verify ISO 15765-2 SF/FF/CF reassembly (including >4095B and CAN FD SF escapes)."""

from __future__ import annotations

import argparse
import json


def reassemble_can_frames(frames: list[list[int]]) -> list[int]:
    buf: list[int] = []
    expected_len = 0
    expected_seq = 1
    ooo: dict[int, list[int]] = {}
    in_multi = False

    for f in frames:
        if not f:
            continue
        pci = f[0]
        ftype = (pci & 0xF0) >> 4
        if ftype == 0:
            sf_len = pci & 0x0F
            if sf_len == 0 and len(f) >= 2:
                # CAN FD SF escape: 0x00 <LEN> <data...>
                fd_len = f[1]
                return f[2 : 2 + fd_len]
            return f[1 : 1 + sf_len]
        if ftype == 1:
            len12 = ((pci & 0x0F) << 8) | f[1]
            if len12 == 0 and len(f) >= 6:
                # 32-bit FF escape (>4095 bytes)
                expected_len = (f[2] << 24) | (f[3] << 16) | (f[4] << 8) | f[5]
                buf = list(f[6:])
            else:
                expected_len = len12
                buf = list(f[2:])
            in_multi = True
            expected_seq = 1
            ooo.clear()
        elif ftype == 2 and in_multi:
            seq = pci & 0x0F
            chunk = f[1:]
            if seq == (expected_seq & 0x0F):
                buf.extend(chunk)
                expected_seq += 1
                while (expected_seq & 0x0F) in ooo:
                    buf.extend(ooo.pop(expected_seq & 0x0F))
                    expected_seq += 1
            else:
                ooo[seq] = chunk
        # Ignore FC (ftype == 3)

    return buf[:expected_len] if expected_len > 0 else buf


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify ISO-TP CAN / CAN FD reassembly.")
    parser.add_argument(
        "--frames",
        nargs="+",
        required=True,
        help="Hex frames separated by spaces, e.g. '100B5902FF017100' '210904016209'",
    )
    args = parser.parse_args()
    parsed = [list(bytes.fromhex(fr.replace(" ", ""))) for fr in args.frames]
    out = reassemble_can_frames(parsed)
    print(json.dumps({"length": len(out), "hex": bytes(out).hex().upper()}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
