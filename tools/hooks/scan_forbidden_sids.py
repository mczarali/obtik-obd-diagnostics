#!/usr/bin/env python3
"""Static scanner for forbidden UDS write/reset SIDs and adapter EEPROM ATPP writes.

Mirrors `.agents/semgrep/forbidden-uds-write-sids.yaml` natively on Windows/Linux/macOS
as a deterministic fallback when native `semgrep` CLI is unavailable.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

FORBIDDEN_UDS_STR = re.compile(
    r"""(?:sendRawCommand|sendUdsRequest|sendUds|sendCommand|writeCommand|executeRaw|writeBytes|txHex)\s*\([^)]*?['"](?:11|2[EF]|31|34|36|37|3D)(?:\s*[0-9A-F]{2})*['"]""",
    re.IGNORECASE,
)
FORBIDDEN_UDS_BYTES = re.compile(
    r"""(?:sendRawCommand|sendUdsRequest|sendUds|writeBytes|sendDiagnosticMessage)\s*\([^)]*?\[\s*0x(?:11|2[EF]|31|34|36|37|3D)\b""",
    re.IGNORECASE,
)
FORBIDDEN_EEPROM = re.compile(
    r"""\bAT\s*PP\s*[0-9A-F]{2}\s*(?:SV\s*[0-9A-F]{2}|ON|OFF)\b""",
    re.IGNORECASE,
)

SCAN_DIRS = ("lib", "android/app/src/main", "ios/Runner")
SCAN_EXTS = {".dart", ".kt", ".java", ".swift"}
EXEMPT_SUFFIXES = ("lib/obd/protocol/diagnostic_security_guard.dart",)


def scan_repo(root: Path) -> list[str]:
    findings: list[str] = []
    for rel_dir in SCAN_DIRS:
        base = root / rel_dir
        if not base.exists():
            continue
        for f in sorted(base.rglob("*")):
            if not f.is_file() or f.suffix.lower() not in SCAN_EXTS:
                continue
            rel = f.relative_to(root).as_posix()
            is_exempt = any(rel.endswith(suf) for suf in EXEMPT_SUFFIXES)
            lines = f.read_text(encoding="utf-8", errors="ignore").splitlines()
            for lineno, line in enumerate(lines, start=1):
                s = line.lstrip()
                if s.startswith("//") or s.startswith("///") or s.startswith("*"):
                    continue
                if FORBIDDEN_EEPROM.search(line):
                    findings.append(f"{rel}:{lineno}: FORBIDDEN_EEPROM_WRITE: {line.strip()}")
                if not is_exempt and (FORBIDDEN_UDS_STR.search(line) or FORBIDDEN_UDS_BYTES.search(line)):
                    findings.append(f"{rel}:{lineno}: FORBIDDEN_UDS_WRITE_SID: {line.strip()}")
    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description="Scan production code for forbidden UDS/EEPROM commands.")
    parser.add_argument("--root", type=Path, default=Path("."), help="Project root directory")
    args = parser.parse_args()
    findings = scan_repo(args.root.resolve())
    if findings:
        for item in findings:
            print(item, file=sys.stderr)
        return 1
    print("SECURITY SCAN PASS: 0 forbidden UDS write/reset SIDs and 0 EEPROM ATPP writes found.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
