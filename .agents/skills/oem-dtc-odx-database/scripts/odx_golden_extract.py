#!/usr/bin/env python3
"""Extract golden JSON DTC/DID definitions from .odx/.pdx using odxtools for Dart parity tests."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path


def extract_golden(input_path: Path) -> dict:
    try:
        import odxtools  # type: ignore[import-not-found]
    except ImportError as exc:
        raise RuntimeError(
            "odxtools is not installed in the active Python environment. "
            "Run via .venv-diag/Scripts/python.exe."
        ) from exc

    db = odxtools.load_file(str(input_path))
    dtcs: list[dict] = []
    dids: list[dict] = []
    seen_dtcs: set[tuple[str, str]] = set()
    seen_dids: set[tuple[str, str]] = set()

    layers = list(getattr(db, "diag_layers", []) or [])
    if not layers:
        layers = list(getattr(db, "ecus", []) or [])

    for layer in layers:
        ecu_name = layer.short_name
        dds = getattr(layer, "diag_data_dictionary_spec", None)
        if dds is None:
            continue
        for dtc_dop in getattr(dds, "dtc_dops", []) or []:
            for dtc in getattr(dtc_dop, "dtcs", []) or []:
                tc = getattr(dtc, "trouble_code", None)
                tc_hex = f"{tc:06X}" if isinstance(tc, int) else str(tc).upper()
                key = (ecu_name, tc_hex)
                if key in seen_dtcs:
                    continue
                seen_dtcs.add(key)
                raw_text = getattr(dtc, "text", None)
                text_str = getattr(raw_text, "text", None) if raw_text is not None else ""
                if not text_str and raw_text is not None:
                    text_str = str(raw_text)
                dtcs.append({
                    "ecu": ecu_name,
                    "shortName": getattr(dtc, "short_name", "") or "",
                    "troubleCodeHex": tc_hex,
                    "displayCode": getattr(dtc, "display_trouble_code", None) or "",
                    "text": text_str or "",
                })
        for dop in getattr(dds, "data_object_props", []) or []:
            key = (ecu_name, dop.short_name)
            if key in seen_dids:
                continue
            seen_dids.add(key)
            unit_obj = getattr(dop, "unit", None)
            unit_display = getattr(unit_obj, "display_name", None) or ""
            dct = getattr(dop, "diag_coded_type", None)
            bit_len = getattr(dct, "bit_length", None)
            scale = 1.0
            offset = 0.0
            cm = getattr(dop, "compu_method", None)
            cm_cat = getattr(cm, "category", None)
            cm_cat_str = getattr(cm_cat, "value", str(cm_cat or ""))
            if cm is not None and cm_cat_str == "LINEAR":
                itp = getattr(cm, "compu_internal_to_phys", None)
                scales = getattr(itp, "compu_scales", None) if itp is not None else None
                if scales:
                    c0 = getattr(scales[0], "compu_rational_coeffs", None)
                    if c0 is not None:
                        nums = getattr(c0, "numerators", []) or []
                        dens = getattr(c0, "denominators", []) or [1.0]
                        den = float(dens[0]) if dens else 1.0
                        if len(nums) >= 2 and den != 0:
                            offset = float(nums[0]) / den
                            scale = float(nums[1]) / den
            dids.append({
                "ecu": ecu_name,
                "shortName": dop.short_name,
                "longName": getattr(dop, "long_name", None) or "",
                "unit": unit_display,
                "bitLength": int(bit_len) if isinstance(bit_len, int) else 0,
                "scale": scale,
                "offset": offset,
            })

    return {
        "sourceFile": input_path.name,
        "dtcCount": len(dtcs),
        "didCount": len(dids),
        "dtcs": sorted(dtcs, key=lambda x: (x["ecu"], x["troubleCodeHex"])),
        "dids": sorted(dids, key=lambda x: (x["ecu"], x["shortName"])),
    }


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Extract golden JSON from an ODX/PDX file using odxtools."
    )
    parser.add_argument("input", type=Path, help="Path to .odx or .pdx file")
    parser.add_argument("--output", type=Path, help="Optional output JSON path")
    args = parser.parse_args()

    result = extract_golden(args.input)
    text = json.dumps(result, indent=2, ensure_ascii=False)
    if args.output:
        args.output.write_text(text + "\n", encoding="utf-8")
    else:
        sys.stdout.write(text + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
