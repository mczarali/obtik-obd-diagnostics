#!/usr/bin/env python3
"""Fail-closed Antigravity PreToolUse safety guard for Obtik.

Blocks:
1. Destructive shell commands & unauthorized external secret exfiltration.
2. Forbidden UDS write/coding/flash/reset SIDs (0x11, 0x2E, 0x2F, 0x31,
   0x34, 0x36, 0x37, 0x3D) transmitted in production source files.
3. Adapter EEPROM-mutating commands (ATPP xx SV yy / ATPP xx ON|OFF).
4. Accidental writes to secrets/ or staging secrets in Git.

Fail-closed contract: ANY unhandled exception or malformed input outputs
`{"decision": "deny", "reason": "..."}` to stdout and exits 0.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path
from typing import Any


DANGEROUS_SHELL_PATTERNS: list[tuple[str, re.Pattern[str]]] = [
    ("Destructive rm -rf command", re.compile(r"\brm\s+-[a-zA-Z]*r[a-zA-Z]*f\b|\brm\s+-[a-zA-Z]*f[a-zA-Z]*r\b", re.IGNORECASE)),
    ("Destructive Remove-Item on critical path", re.compile(r"Remove-Item\b.*(-Recurse|-Force).*(\.git|\blib\b|\btest\b|C:\\\\|\.\.)", re.IGNORECASE)),
    ("Destructive git reset --hard or force push", re.compile(r"\bgit\s+(reset\s+--hard|push\s+.*--force|push\s+-f\b|clean\s+-[a-zA-Z]*f)", re.IGNORECASE)),
    ("Direct git add of secrets/env/keystores", re.compile(r"\bgit\s+add\b.*\b(secrets|\.env|keystore|\.jks|\.p12|\.pem)\b", re.IGNORECASE)),
    ("Disk/system format or wipe command", re.compile(r"\b(format\s+[a-zA-Z]:|diskpart|cipher\s+/w)\b", re.IGNORECASE)),
    ("Unauthorized external HTTP exfiltration of secrets", re.compile(r"\b(curl|wget|Invoke-WebRequest|Invoke-RestMethod|iwr|irm)\b.*(secrets|\.env|AI_API_KEY|API_KEY|Bearer\s+)", re.IGNORECASE)),
]

# Production directories where sending forbidden UDS write SIDs or EEPROM writes is strictly banned.
PRODUCTION_PATH_MARKERS = (
    "/lib/",
    "/android/app/src/main/",
    "/ios/runner/",
)

# Files that legitimately define the static blocklist constants (never transmit commands).
BLOCKLIST_DEFINITION_EXEMPT = (
    "/lib/obd/protocol/diagnostic_security_guard.dart",
)

# Matches actual command/frame TX invocations with forbidden UDS write/reset SIDs:
# 0x11 ECUReset, 0x2E WriteDID, 0x2F IOControl, 0x31 RoutineControl,
# 0x34 RequestDownload, 0x36 TransferData, 0x37 RequestTransferExit, 0x3D WriteMemory.
FORBIDDEN_UDS_TX_STRING_RE = re.compile(
    r"""(?:sendRawCommand|sendUdsRequest|sendUds|sendCommand|writeCommand|executeRaw|writeBytes|txHex)\s*\([^)]*?['"](?:11|2[EF]|31|34|36|37|3D)(?:\s*[0-9A-F]{2})*['"]""",
    re.IGNORECASE,
)

FORBIDDEN_UDS_TX_BYTES_RE = re.compile(
    r"""(?:sendRawCommand|sendUdsRequest|sendUds|writeBytes|sendDiagnosticMessage)\s*\([^)]*?\[\s*0x(?:11|2[EF]|31|34|36|37|3D)\b""",
    re.IGNORECASE,
)

# Adapter EEPROM write commands: ATPP xx SV yy, ATPP xx ON, ATPP xx OFF (ATPPS read-only is allowed).
FORBIDDEN_EEPROM_WRITE_RE = re.compile(
    r"""\bAT\s*PP\s*[0-9A-F]{2}\s*(?:SV\s*[0-9A-F]{2}|ON|OFF)\b""",
    re.IGNORECASE,
)

# Hard block on direct edits to secrets/ files.
SECRETS_PATH_RE = re.compile(r"(^|/)secrets(/|$)|(^|/)\.env(\.|$)", re.IGNORECASE)


def emit(decision: str, reason: str | None = None) -> None:
    payload: dict[str, Any] = {"decision": decision}
    if reason:
        payload["reason"] = reason
    sys.stdout.write(json.dumps(payload, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def normalize_path(raw_path: str) -> str:
    return raw_path.replace("\\", "/").lower()


def is_production_code_path(norm_path: str) -> bool:
    return any(marker in norm_path for marker in PRODUCTION_PATH_MARKERS)


def is_blocklist_exempt(norm_path: str) -> bool:
    return any(norm_path.endswith(suffix) for suffix in BLOCKLIST_DEFINITION_EXEMPT)


def strip_line_comments(text: str) -> str:
    cleaned_lines: list[str] = []
    for line in text.splitlines():
        stripped = line.lstrip()
        if stripped.startswith("//") or stripped.startswith("///") or stripped.startswith("*"):
            continue
        cleaned_lines.append(line)
    return "\n".join(cleaned_lines)


def inspect_command(cmd: str) -> str | None:
    for label, pattern in DANGEROUS_SHELL_PATTERNS:
        if pattern.search(cmd):
            return f"Yasakli kabuk komutu engellendi ({label})."
    return None


def inspect_file_write(path_str: str, content_fragments: list[str]) -> str | None:
    norm = normalize_path(path_str)
    if SECRETS_PATH_RE.search(norm):
        return f"Gizli yapilandirma dosyasina yazma engellendi: {path_str}"

    if not is_production_code_path(norm):
        return None

    combined = "\n".join(content_fragments)
    code_only = strip_line_comments(combined)

    if FORBIDDEN_EEPROM_WRITE_RE.search(code_only):
        return (
            "Adaptör EEPROM yazma komutu (ATPP xx SV yy / ON / OFF) uretim kodunda "
            "kesinlikle yasaktir. Yalnizca salt-okunur ATPPS izinlidir."
        )

    if not is_blocklist_exempt(norm):
        if FORBIDDEN_UDS_TX_STRING_RE.search(code_only) or FORBIDDEN_UDS_TX_BYTES_RE.search(code_only):
            return (
                "Yasakli UDS yazma/kodlama/flash/reset SID gonderimi (0x11, 0x2E, 0x2F, "
                "0x31, 0x34, 0x36, 0x37, 0x3D) uretim kodunda kesinlikle yasaktir."
            )

    return None


def evaluate(payload: dict[str, Any]) -> tuple[str, str | None]:
    tool_call = payload.get("toolCall")
    if not isinstance(tool_call, dict):
        return ("deny", "Fail-closed: PreToolUse girdisinde gecerli toolCall nesnesi yok.")

    tool_name = str(tool_call.get("name", "")).strip()
    args = tool_call.get("args")
    if not isinstance(args, dict):
        return ("deny", f"Fail-closed: {tool_name} araci icin gecerli args nesnesi yok.")

    if tool_name == "run_command":
        cmd = str(args.get("CommandLine", ""))
        violation = inspect_command(cmd)
        if violation:
            return ("deny", violation)
        return ("allow", None)

    if tool_name in ("write_file", "edit_file"):
        path_str = str(args.get("Path", ""))
        fragments: list[str] = []
        if "Content" in args and isinstance(args["Content"], str):
            fragments.append(args["Content"])
        if "Replacement" in args and isinstance(args["Replacement"], str):
            fragments.append(args["Replacement"])
        if "Edits" in args and isinstance(args["Edits"], list):
            for edit in args["Edits"]:
                if isinstance(edit, dict) and isinstance(edit.get("Replacement"), str):
                    fragments.append(edit["Replacement"])
        violation = inspect_file_write(path_str, fragments)
        if violation:
            return ("deny", violation)
        return ("allow", None)

    return ("allow", None)


def main() -> int:
    try:
        raw = sys.stdin.read()
        if not raw.strip():
            emit("deny", "Fail-closed: PreToolUse kancasi bos stdin aldi.")
            return 0
        payload = json.loads(raw)
        if not isinstance(payload, dict):
            emit("deny", "Fail-closed: PreToolUse JSON koku nesne degil.")
            return 0
        decision, reason = evaluate(payload)
        emit(decision, reason)
        return 0
    except BaseException as exc:  # noqa: BLE001 - intentional fail-closed guard
        emit("deny", f"Fail-closed ic hata: {type(exc).__name__}: {exc}")
        return 0


if __name__ == "__main__":
    raise SystemExit(main())
