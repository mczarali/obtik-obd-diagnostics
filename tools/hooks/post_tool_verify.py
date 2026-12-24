#!/usr/bin/env python3
"""Antigravity PostToolUse verification hook for Obtik.

Runs fast static analysis and targeted checks after write_file / edit_file:
- For Dart files under lib/ or test/: runs `dart analyze <file>` (never
  `flutter analyze` due to the Turkish non-ASCII path LSP bug) and, when a
  matching unit test file exists, runs it immediately.
- For Python files: runs `py -3 -m py_compile <file>`.

Emits `{}` when clean, or `{"overwriteResult": "..."}` on verification errors.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from typing import Any


def emit(payload: dict[str, Any]) -> None:
    sys.stdout.write(json.dumps(payload, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def find_repo_root(start: Path) -> Path:
    cur = start if start.is_dir() else start.parent
    for candidate in [cur, *cur.parents]:
        if (candidate / "pubspec.yaml").exists():
            return candidate
    return Path.cwd().parent


def run_cmd(args: list[str], cwd: Path, timeout: int = 22) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        args,
        cwd=str(cwd),
        capture_output=True,
        text=True,
        timeout=timeout,
        shell=False,
    )


def verify_dart(target: Path, repo_root: Path) -> str | None:
    rel = target.relative_to(repo_root)
    proc = run_cmd(["dart", "analyze", str(rel)], cwd=repo_root, timeout=20)
    if proc.returncode != 0:
        out = (proc.stdout + "\n" + proc.stderr).strip()
        return f"[PostToolUse] dart analyze hatasi ({rel}):\n{out[:1800]}"

    # If editing a test file directly, run that single test file quickly.
    rel_posix = rel.as_posix()
    if rel_posix.startswith("test/unit/") and rel_posix.endswith("_test.dart"):
        test_proc = run_cmd(["flutter", "test", str(rel)], cwd=repo_root, timeout=25)
        if test_proc.returncode != 0:
            out = (test_proc.stdout + "\n" + test_proc.stderr).strip()
            return f"[PostToolUse] Birim testi basarisiz ({rel}):\n{out[:1800]}"

    return None


def verify_python(target: Path, repo_root: Path) -> str | None:
    proc = run_cmd([sys.executable, "-m", "py_compile", str(target)], cwd=repo_root, timeout=10)
    if proc.returncode != 0:
        out = (proc.stdout + "\n" + proc.stderr).strip()
        return f"[PostToolUse] Python sozdizimi hatasi ({target.name}):\n{out[:1200]}"
    return None


def main() -> int:
    try:
        raw = sys.stdin.read()
        if not raw.strip():
            emit({})
            return 0
        payload = json.loads(raw)
        if payload.get("error"):
            emit({})
            return 0

        tool_call = payload.get("toolCall") or {}
        args = tool_call.get("args") or {}
        path_str = args.get("Path")
        if not path_str:
            emit({})
            return 0

        target = Path(path_str)
        if not target.exists():
            emit({})
            return 0

        repo_root = find_repo_root(target)
        err: str | None = None
        if target.suffix == ".dart":
            try:
                target.relative_to(repo_root)
                err = verify_dart(target, repo_root)
            except ValueError:
                err = None
        elif target.suffix == ".py":
            err = verify_python(target, repo_root)

        if err:
            emit({"overwriteResult": err})
        else:
            emit({})
        return 0
    except Exception as exc:  # noqa: BLE001
        emit({"overwriteResult": f"[PostToolUse] Dogrulama kancasi uyarisi: {exc}"})
        return 0


if __name__ == "__main__":
    raise SystemExit(main())
