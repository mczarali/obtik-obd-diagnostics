#!/usr/bin/env python3
"""Deterministic verifier for Phase 1 Antigravity infrastructure gates."""

from __future__ import annotations

import json
import pathlib
import re
import subprocess
import sys


def main() -> int:
    root = pathlib.Path(".").resolve()

    # 1. JSON configs
    for rel in (".agents/hooks.json", ".agents/mcp_config.json", ".vscode/extensions.json"):
        json.loads((root / rel).read_text(encoding="utf-8"))
        print(f"JSON OK: {rel}")

    # 2. Rules (single level depth, snake_case trigger, string-only scalar frontmatter, <24KB)
    rules_dir = root / ".agents" / "rules"
    valid_triggers = {"always_on", "model_decision", "glob", "manual"}
    for f in sorted(rules_dir.rglob("*")):
        assert f.parent == rules_dir, f"Nested rule forbidden: {f}"
        txt = f.read_text(encoding="utf-8")
        m = re.search(r"^trigger:\s*(\S+)", txt, re.M)
        assert m and m.group(1) in valid_triggers, f"Invalid trigger in {f}"
        fm_match = re.match(r"^---\s*\n(.*?)\n---", txt, re.S)
        assert fm_match, f"Missing YAML frontmatter in {f}"
        assert not re.search(r"^\s*-\s+", fm_match.group(1), re.M), f"YAML sequence (!!seq) forbidden in rule frontmatter: {f}"
        assert f.stat().st_size < 24000, f"Rule > 24KB: {f}"
        print(f"RULE OK: {f.name} trigger={m.group(1)} bytes={f.stat().st_size}")

    # 3. 5 custom automotive skills (<500 lines, <24KB, negative trigger)
    custom = (
        "uds-dtc-detail-decoder",
        "isotp-and-adapter-transport",
        "ble-wifi-session-resilience",
        "oem-dtc-odx-database",
        "virtual-ecu-ci-harness",
    )
    for name in custom:
        sf = root / ".agents" / "skills" / name / "SKILL.md"
        txt = sf.read_text(encoding="utf-8")
        lines = txt.splitlines()
        assert len(lines) < 500, f"Too many lines in {name}: {len(lines)}"
        assert sf.stat().st_size < 24000, f"Too large in {name}: {sf.stat().st_size}"
        assert "Don't use for" in txt, f"Missing negative trigger in {name}"
        print(f"SKILL OK: {name} lines={len(lines)} bytes={sf.stat().st_size}")

    # 4. Customization budget estimate (AGENTS.md + rules + all skill frontmatters)
    budget_chars = (root / "AGENTS.md").stat().st_size
    for f in rules_dir.glob("*.md"):
        budget_chars += f.stat().st_size
    skill_count = 0
    for sf in (root / ".agents" / "skills").glob("*/SKILL.md"):
        skill_count += 1
        txt = sf.read_text(encoding="utf-8", errors="ignore")
        fm = txt.split("---")[1] if txt.startswith("---") else ""
        budget_chars += len(fm)
    est_tokens = budget_chars // 4
    assert est_tokens < 20000, f"Exceeded 20,000 token budget: ~{est_tokens}"
    print(f"BUDGET OK: {skill_count} skills, ~{est_tokens} tokens ({budget_chars} chars, cap 20000)")

    # 5. All custom skill scripts support --help
    scripts = [
        ".agents/skills/uds-dtc-detail-decoder/scripts/decode_uds_sample.py",
        ".agents/skills/isotp-and-adapter-transport/scripts/verify_isotp_frames.py",
        ".agents/skills/ble-wifi-session-resilience/scripts/ble_chunk_sim.py",
        ".agents/skills/oem-dtc-odx-database/scripts/build_dtc_catalog.py",
        ".agents/skills/oem-dtc-odx-database/scripts/odx_golden_extract.py",
        ".agents/skills/virtual-ecu-ci-harness/scripts/uds_tcp_ecu_server.py",
        ".agents/skills/virtual-ecu-ci-harness/scripts/doip_mock_server.py",
        ".agents/skills/virtual-ecu-ci-harness/scripts/run_virtual_ecu_suite.py",
    ]
    for s in scripts:
        proc = subprocess.run([sys.executable, str(root / s), "--help"], capture_output=True, text=True)
        assert proc.returncode == 0, f"--help failed for {s}: {proc.stderr}"
    print(f"SCRIPTS --help OK: {len(scripts)}/{len(scripts)} passed")

    print("PHASE 1 STATIC GATES PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
