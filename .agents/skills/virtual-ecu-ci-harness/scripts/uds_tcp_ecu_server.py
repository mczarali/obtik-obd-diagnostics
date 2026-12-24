#!/usr/bin/env python3
"""TCP ELM327/STN + UDS 0x19 + KWP2000 0x17/0x18 Virtual ECU Server (Scenarios A/B/C/D)."""

from __future__ import annotations

import argparse
import json
import socket
import threading
import time
from dataclasses import dataclass, field


@dataclass
class EcuSessionState:
    scenario: str = "pic18_psa"
    headers: bool = False
    echo: bool = True
    spaces: bool = True
    tx_header: str = "7DF"
    rx_filter: str = ""
    fc_sh: str = ""
    fc_sd: str = ""
    fc_sm: int = 0
    atst_hex: str = "32"
    cmd_count: int = 0
    inject_buffer_full_once: bool = False
    buffer_full_fired: bool = False
    inject_nrc78: bool = False
    inject_sgw: bool = False
    drop_after: int | None = None
    custom_map: dict[str, str] = field(default_factory=dict)


def format_can_iso_tp(rx_id: str, payload: bytes, headers: bool, spaces: bool) -> str:
    sep = " " if spaces else ""
    if not headers:
        return sep.join(f"{b:02X}" for b in payload)
    if len(payload) <= 7:
        frame = bytes([len(payload)]) + payload
        return f"{rx_id}{sep}" + sep.join(f"{b:02X}" for b in frame)
    total = len(payload)
    ff = bytes([0x10 | ((total >> 8) & 0x0F), total & 0xFF]) + payload[:6]
    lines = [f"{rx_id}{sep}" + sep.join(f"{b:02X}" for b in ff)]
    offset = 6
    seq = 1
    while offset < total:
        chunk = payload[offset : offset + 7]
        cf = bytes([0x20 | (seq & 0x0F)]) + chunk
        lines.append(f"{rx_id}{sep}" + sep.join(f"{b:02X}" for b in cf))
        offset += 7
        seq += 1
    return "\r".join(lines)


def handle_command(raw_cmd: str, st: EcuSessionState) -> list[tuple[float, str]]:
    cmd = raw_cmd.replace(" ", "").upper()
    st.cmd_count += 1

    if cmd in st.custom_map:
        return [(0.0, st.custom_map[cmd] + "\r>")]

    # Adapter AT / ST commands
    if cmd == "ATZ":
        st.echo = True
        st.headers = False
        st.spaces = True
        st.tx_header = "7DF"
        st.rx_filter = ""
        st.fc_sm = 0
        banner = {
            "pic18_psa": "ELM327 v1.5",
            "clone_v21": "ELM327 v2.1",
            "stn2120": "ELM327 v1.4b",
            "psa_kwp_can": "ELM327 v1.5",
            "sgw_locked": "ELM327 v1.4b",
            "nrc78_delay": "ELM327 v1.5",
        }.get(st.scenario, "ELM327 v1.5")
        return [(0.0, f"\r{banner}\r>")]

    if cmd == "ATI":
        banner = "ELM327 v2.1" if st.scenario == "clone_v21" else (
            "ELM327 v1.4b" if st.scenario in ("stn2120", "sgw_locked") else "ELM327 v1.5"
        )
        return [(0.0, f"{banner}\r>")]

    if cmd == "STI":
        if st.scenario in ("stn2120", "sgw_locked"):
            return [(0.0, "STN2120 v5.6.5\r>")]
        return [(0.0, "?\r>")]

    if cmd == "STDI":
        if st.scenario in ("stn2120", "sgw_locked"):
            return [(0.0, "OBDLink MX+ r2.0\r>")]
        return [(0.0, "?\r>")]

    if cmd == "STVR":
        if st.scenario in ("stn2120", "sgw_locked"):
            return [(0.0, "STN2120 v5.6.5\r>")]
        return [(0.0, "?\r>")]

    if cmd.startswith("STPX"):
        if st.scenario in ("stn2120", "sgw_locked"):
            return [(0.0, "OK\r>")]
        return [(0.0, "?\r>")]

    if cmd == "ATPPS":
        # Scenario A reference case: genuine PIC18 with PPS KO (?) while v1.4/v1.4b are all OK
        if st.scenario in ("pic18_psa", "clone_v21"):
            return [(0.0, "?\r>")]
        return [(0.0, "00:FF F 01:FF F\r>")]

    if cmd in ("ATFE", "ATJS"):
        # Non-critical v1.3 auxiliary commands returning ? in Scenario A
        if st.scenario in ("pic18_psa", "clone_v21"):
            return [(0.0, "?\r>")]
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATFCSM"):
        if st.scenario == "clone_v21":
            return [(0.0, "?\r>")]
        st.fc_sm = int(cmd[6:] or "0")
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATFCSH"):
        if st.scenario == "clone_v21":
            return [(0.0, "?\r>")]
        st.fc_sh = cmd[6:]
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATFCSD"):
        if st.scenario == "clone_v21":
            return [(0.0, "?\r>")]
        st.fc_sd = cmd[6:]
        return [(0.0, "OK\r>")]

    if cmd == "ATAL":
        if st.scenario == "clone_v21":
            return [(0.0, "?\r>")]
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATCF"):
        if st.scenario == "clone_v21":
            return [(0.0, "?\r>")]
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATCM"):
        if st.scenario == "clone_v21":
            return [(0.0, "?\r>")]
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATCRA"):
        st.rx_filter = cmd[5:]
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATSH"):
        st.tx_header = cmd[4:]
        return [(0.0, "OK\r>")]

    if cmd.startswith("ATST"):
        st.atst_hex = cmd[4:]
        return [(0.0, "OK\r>")]

    if cmd == "ATE0":
        st.echo = False
        return [(0.0, "OK\r>")]
    if cmd == "ATH1":
        st.headers = True
        return [(0.0, "OK\r>")]
    if cmd == "ATH0":
        st.headers = False
        return [(0.0, "OK\r>")]
    if cmd == "ATS0":
        st.spaces = False
        return [(0.0, "OK\r>")]
    if cmd == "ATRV":
        return [(0.0, "12.6V\r>")]
    if cmd == "ATDPN":
        return [(0.0, "A6\r>")]
    if cmd.startswith("AT"):
        return [(0.0, "OK\r>")]

    # Fault injection: BUFFER FULL once
    if st.inject_buffer_full_once and not st.buffer_full_fired and cmd.startswith("19"):
        st.buffer_full_fired = True
        return [(0.0, "BUFFER FULL\r>")]

    # Standard OBD-II baseline handshake
    if cmd == "0100":
        return [(0.0, format_can_iso_tp("7E8", bytes.fromhex("4100BE1FA813"), st.headers, st.spaces) + "\r>")]
    if cmd == "010C":
        return [(0.0, format_can_iso_tp("7E8", bytes.fromhex("410C0000"), st.headers, st.spaces) + "\r>")]
    if cmd == "0902":
        vin_payload = bytes.fromhex("490201") + b"VF7LC9HBXJS123456"
        return [(0.0, format_can_iso_tp("7E8", vin_payload, st.headers, st.spaces) + "\r>")]

    # PSA non-standard CAN ID pair: 752 -> 652 (BSI) requires ATFC SM 1 for multi-frame
    if st.tx_header == "752":
        if cmd.startswith("1901"):
            p = bytes.fromhex("5901FF010002")
            return [(0.0, format_can_iso_tp("652", p, st.headers, st.spaces) + "\r>")]
        if cmd.startswith("1902"):
            if st.fc_sm != 1 or st.fc_sh != "752":
                # Without manual ATFC on RX != TX+8, ELM327 only receives first frame then stalls
                return [(0.0, "652100B5902FF900311\rNO DATA\r>")]
            # 2 DTCs: B1003-11 (0x90 0x03 0x11, status 0x2F) and U1F00-87 (0xDF 0x00 0x87, status 0x09)
            p = bytes.fromhex("5902FF9003112FDF008709")
            return [(0.0, format_can_iso_tp("652", p, st.headers, st.spaces) + "\r>")]
        if cmd.startswith("1904"):
            p = bytes.fromhex("59049003112F0102F4423138F40582")
            return [(0.0, format_can_iso_tp("652", p, st.headers, st.spaces) + "\r>")]
        if cmd.startswith("1906"):
            p = bytes.fromhex("59069003112F0105020A")
            return [(0.0, format_can_iso_tp("652", p, st.headers, st.spaces) + "\r>")]
        return [(0.0, "NO DATA\r>")]

    # Scenario D: PSA KWP2000-over-CAN (6A8 -> 688) rejects UDS 0x19 with NRC 0x11
    if st.tx_header == "6A8" or st.scenario == "psa_kwp_can":
        rx_id = "688" if st.tx_header == "6A8" else "7E8"
        if cmd.startswith("19"):
            p = bytes.fromhex("7F1911")
            return [(0.0, format_can_iso_tp(rx_id, p, st.headers, st.spaces) + "\r>")]
        if cmd.startswith("18"):
            # 2 KWP 3-byte records: P1400 (0x14 0x00, st 0x60) + P0401 (0x04 0x01, st 0xE0)
            p = bytes.fromhex("58021400600401E0")
            return [(0.0, format_can_iso_tp(rx_id, p, st.headers, st.spaces) + "\r>")]
        if cmd.startswith("17"):
            p = bytes.fromhex("5701140060")
            return [(0.0, format_can_iso_tp(rx_id, p, st.headers, st.spaces) + "\r>")]

    # SGW Locked on 0x14
    if cmd.startswith("14") and (st.scenario == "sgw_locked" or st.inject_sgw):
        return [(0.0, format_can_iso_tp("7E8", bytes.fromhex("7F1433"), st.headers, st.spaces) + "\r>")]

    # Standard ECM 7E0 / 7DF UDS 0x19
    if cmd.startswith("1901"):
        p = bytes.fromhex("5901FF010001")
        return [(0.0, format_can_iso_tp("7E8", p, st.headers, st.spaces) + "\r>")]
    if cmd.startswith("1902"):
        p = bytes.fromhex("5902FF04016289")
        if st.scenario == "nrc78_delay" or st.inject_nrc78:
            pending = format_can_iso_tp("7E8", bytes.fromhex("7F1978"), st.headers, st.spaces) + "\r"
            final = format_can_iso_tp("7E8", p, st.headers, st.spaces) + "\r>"
            return [(0.0, pending), (0.15, final)]
        return [(0.0, format_can_iso_tp("7E8", p, st.headers, st.spaces) + "\r>")]
    if cmd.startswith("1904"):
        p = bytes.fromhex("5904040162890102F40C1AF8F40582")
        return [(0.0, format_can_iso_tp("7E8", p, st.headers, st.spaces) + "\r>")]
    if cmd.startswith("1906"):
        p = bytes.fromhex("59060401628901031020")
        return [(0.0, format_can_iso_tp("7E8", p, st.headers, st.spaces) + "\r>")]

    return [(0.0, "NO DATA\r>")]


def serve_client(conn: socket.socket, args: argparse.Namespace, custom_map: dict[str, str]) -> None:
    st = EcuSessionState(
        scenario=args.scenario,
        inject_buffer_full_once=args.inject_buffer_full,
        inject_nrc78=args.inject_nrc78,
        inject_sgw=args.inject_sgw,
        drop_after=args.drop_after,
        custom_map=custom_map,
    )
    buf = ""
    with conn:
        while True:
            data = conn.recv(1024)
            if not data:
                break
            buf += data.decode("ascii", errors="ignore")
            while "\r" in buf or "\n" in buf:
                idx_r = buf.find("\r")
                idx_n = buf.find("\n")
                cut = min(x for x in (idx_r, idx_n) if x >= 0)
                line = buf[:cut].strip()
                buf = buf[cut + 1 :]
                if not line:
                    continue
                if st.drop_after is not None and st.cmd_count >= st.drop_after:
                    return
                for delay_s, resp in handle_command(line, st):
                    if delay_s > 0:
                        time.sleep(delay_s)
                    conn.sendall(resp.encode("ascii"))


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Virtual TCP ELM327/STN + UDS 0x19 + PSA KWP2000 ECU Server."
    )
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=35000)
    parser.add_argument(
        "--scenario",
        choices=["pic18_psa", "clone_v21", "stn2120", "psa_kwp_can", "sgw_locked", "nrc78_delay"],
        default="pic18_psa",
    )
    parser.add_argument("--json-scenario", help="Optional JSON command->response override file")
    parser.add_argument("--inject-buffer-full", action="store_true")
    parser.add_argument("--inject-nrc78", action="store_true")
    parser.add_argument("--inject-sgw", action="store_true")
    parser.add_argument("--drop-after", type=int, default=None)
    parser.add_argument("--once", action="store_true", help="Exit after first client disconnects")
    args = parser.parse_args()

    custom_map: dict[str, str] = {}
    if args.json_scenario:
        with open(args.json_scenario, encoding="utf-8") as fh:
            custom_map = {k.upper(): v for k, v in json.load(fh).items()}

    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind((args.host, args.port))
    actual_port = srv.getsockname()[1]
    srv.listen(5)
    print(json.dumps({"status": "listening", "host": args.host, "port": actual_port, "scenario": args.scenario}), flush=True)

    try:
        while True:
            conn, _ = srv.accept()
            if args.once:
                serve_client(conn, args, custom_map)
                break
            t = threading.Thread(target=serve_client, args=(conn, args, custom_map), daemon=True)
            t.start()
    except KeyboardInterrupt:
        pass
    finally:
        srv.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
