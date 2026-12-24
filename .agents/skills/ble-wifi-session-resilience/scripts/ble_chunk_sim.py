#!/usr/bin/env python3
"""Simulate MTU-aware sequential BLE chunking and validate JSONL session logs."""

from __future__ import annotations

import argparse
import json
from pathlib import Path


def chunk_payload(data: bytes, mtu: int) -> list[bytes]:
    payload_size = max(20, min(mtu - 3, 244)) if mtu > 23 else 20
    return [data[i : i + payload_size] for i in range(0, len(data), payload_size)]


def validate_jsonl(path: Path) -> dict:
    count = 0
    tx = 0
    rx = 0
    for idx, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if not line.strip():
            continue
        obj = json.loads(line)
        for key in ("ts_ms", "dir", "raw"):
            if key not in obj:
                raise ValueError(f"Line {idx} missing required key '{key}'")
        count += 1
        if obj["dir"] == "TX":
            tx += 1
        elif obj["dir"] == "RX":
            rx += 1
    return {"lines": count, "tx": tx, "rx": rx}


def main() -> int:
    parser = argparse.ArgumentParser(description="BLE MTU chunking simulator & JSONL validator.")
    sub = parser.add_subparsers(dest="cmd", required=True)

    c_p = sub.add_parser("chunk", help="Split an ASCII command into sequential BLE MTU chunks.")
    c_p.add_argument("--text", required=True, help="Command payload (e.g. 'ATFC SD 30 00 00\\r')")
    c_p.add_argument("--mtu", type=int, default=23, help="Negotiated BLE ATT MTU (default: 23)")

    v_p = sub.add_parser("validate-jsonl", help="Validate a recorded diagnostic JSONL session file.")
    v_p.add_argument("path", type=Path, help="Path to .jsonl file")

    args = parser.parse_args()
    if args.cmd == "chunk":
        raw = args.text.encode("ascii")
        chunks = chunk_payload(raw, args.mtu)
        print(json.dumps({
            "mtu": args.mtu,
            "chunkCount": len(chunks),
            "chunks": [c.decode("ascii", errors="replace") for c in chunks],
        }, indent=2))
    else:
        print(json.dumps(validate_jsonl(args.path), indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
