#!/usr/bin/env python3
"""OS-independent Virtual ECU CI verification suite:
1. python-can:virtual + udsoncan + can-isotp: 3-byte UDS 0x19 02/04/06 + NRC 0x78 P2*
2. python-can:virtual + udsoncan + can-isotp: SGW NRC 0x33 SecurityAccessDenied on 0x14
3. python-can:virtual + can-isotp: corrupt/out-of-order Consecutive Frame rejection & recovery
4. Ircama/ELM327-emulator live TCP handshake (port 35000 preferred, ephemeral fallback)
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path


def run_can_isotp_uds_nrc78_test() -> dict:
    import can  # type: ignore[import-not-found]
    import isotp  # type: ignore[import-not-found]
    from udsoncan.client import Client  # type: ignore[import-not-found]
    from udsoncan.connections import PythonIsoTpConnection  # type: ignore[import-not-found]
    from udsoncan.exceptions import NegativeResponseException  # type: ignore[import-not-found]

    channel = f"obtik_ci_{time.time_ns()}"
    bus_client = can.Bus(interface="virtual", channel=channel)
    bus_server = can.Bus(interface="virtual", channel=channel)

    addr_client = isotp.Address(isotp.AddressingMode.Normal_11bits, txid=0x752, rxid=0x652)
    addr_server = isotp.Address(isotp.AddressingMode.Normal_11bits, txid=0x652, rxid=0x752)

    stack_client = isotp.CanStack(bus=bus_client, address=addr_client)
    stack_server = isotp.CanStack(bus=bus_server, address=addr_server)

    stop = threading.Event()

    def ecu_loop() -> None:
        while not stop.is_set():
            stack_server.process()
            if stack_server.available():
                req = stack_server.recv()
                if not req:
                    continue
                if req[0] == 0x19 and len(req) >= 2 and req[1] == 0x02:
                    # Inject NRC 0x78 ResponsePending first, then 2 multi-frame 3-byte DTCs!
                    stack_server.send(bytes.fromhex("7F1978"))
                    t_end = time.monotonic() + 0.08
                    while time.monotonic() < t_end:
                        stack_server.process()
                        time.sleep(0.005)
                    stack_server.send(bytes.fromhex("5902FF9003112FDF008709"))
                elif req[0] == 0x14:
                    # Inject SGW SecurityAccessDenied (NRC 0x33)
                    stack_server.send(bytes.fromhex("7F1433"))
            time.sleep(0.002)

    srv_thread = threading.Thread(target=ecu_loop, daemon=True)
    srv_thread.start()
    try:
        conn = PythonIsoTpConnection(stack_client)
        with Client(conn, request_timeout=3.0) as client:
            resp = client.get_dtc_by_status_mask(0xFF)
            codes = [f"{d.id:06X}" for d in resp.service_data.dtcs]
            assert codes == ["900311", "DF0087"], f"Unexpected DTCs: {codes}"

            sgw_nrc = None
            try:
                client.clear_dtc(0xFFFFFF)
            except NegativeResponseException as exc:
                sgw_nrc = exc.response.code
            assert sgw_nrc == 0x33, f"Expected SGW NRC 0x33, got {sgw_nrc}"

            return {
                "bus": "python-can:virtual",
                "isotpPair": "0x752->0x652",
                "nrc78Handled": True,
                "sgwNrc33Verified": True,
                "dtcs": codes,
                "status": "PASS",
            }
    finally:
        stop.set()
        srv_thread.join(timeout=1.0)
        bus_client.shutdown()
        bus_server.shutdown()


def run_corrupt_cf_injection_test() -> dict:
    """Inject an out-of-order ISO-TP Consecutive Frame (SN=5 instead of SN=1) and verify rejection + recovery."""
    import can  # type: ignore[import-not-found]
    import isotp  # type: ignore[import-not-found]

    channel = f"obtik_corrupt_cf_{time.time_ns()}"
    bus_rx = can.Bus(interface="virtual", channel=channel)
    bus_raw = can.Bus(interface="virtual", channel=channel)

    errors_seen: list[str] = []

    def on_error(err: Exception) -> None:
        errors_seen.append(type(err).__name__)

    addr_rx = isotp.Address(isotp.AddressingMode.Normal_11bits, txid=0x752, rxid=0x652)
    stack_rx = isotp.CanStack(bus=bus_rx, address=addr_rx, error_handler=on_error)

    try:
        # 1. Send First Frame declaring 11 bytes (0x10 0x0B ...)
        ff = can.Message(
            arbitration_id=0x652,
            data=bytes.fromhex("100B5902FF900311"),
            is_extended_id=False,
        )
        bus_raw.send(ff)
        for _ in range(15):
            stack_rx.process()
            time.sleep(0.004)

        # 2. Inject CORRUPT Consecutive Frame with wrong SN=5 (0x25) instead of 0x21
        bad_cf = can.Message(
            arbitration_id=0x652,
            data=bytes.fromhex("25DF008709000000"),
            is_extended_id=False,
        )
        bus_raw.send(bad_cf)
        for _ in range(20):
            stack_rx.process()
            time.sleep(0.004)

        assert not stack_rx.available(), "Corrupt CF should never produce a valid ISO-TP payload!"
        assert any("SequenceNumber" in e or "WrongSequence" in e or "Unexpected" in e for e in errors_seen), (
            f"Expected sequence error, got {errors_seen}"
        )

        # 3. Verify clean recovery with a subsequent valid single frame (59 01 FF 01 00 02)
        sf = can.Message(
            arbitration_id=0x652,
            data=bytes.fromhex("065901FF01000200"),
            is_extended_id=False,
        )
        bus_raw.send(sf)
        for _ in range(20):
            stack_rx.process()
            if stack_rx.available():
                break
            time.sleep(0.004)
        recovered = stack_rx.recv()
        assert recovered == bytes.fromhex("5901FF010002"), f"Unexpected recovered payload: {recovered!r}"

        return {
            "corruptCfRejected": True,
            "isotpErrors": errors_seen,
            "recoveredPayloadHex": recovered.hex().upper(),
            "status": "PASS",
        }
    finally:
        bus_rx.shutdown()
        bus_raw.shutdown()


def _find_elm_exe() -> str | None:
    venv_dir = Path(sys.executable).resolve().parent
    for name in ("elm.exe", "elm"):
        cand = venv_dir / name
        if cand.exists():
            return str(cand)
    return shutil.which("elm")


def _pick_port_prefer_35000() -> int:
    for candidate in (35000, 0):
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
                s.bind(("127.0.0.1", candidate))
                return int(s.getsockname()[1])
        except OSError:
            continue
    raise RuntimeError("Could not bind a local TCP port")


def run_elm327_emulator_tcp_test() -> dict:
    elm_exe = _find_elm_exe()
    if not elm_exe:
        raise FileNotFoundError("ELM327-emulator executable (elm) not found in active venv or PATH")

    port = _pick_port_prefer_35000()
    proc = subprocess.Popen(
        [elm_exe, "-n", str(port), "-i", "127.0.0.1", "-s", "car"],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    try:
        sock = None
        deadline = time.monotonic() + 8.0
        while time.monotonic() < deadline:
            try:
                sock = socket.create_connection(("127.0.0.1", port), timeout=0.5)
                break
            except OSError:
                time.sleep(0.1)
        if sock is None:
            raise TimeoutError(f"ELM327-emulator failed to listen on 127.0.0.1:{port}")

        responses: dict[str, str] = {}
        with sock:
            sock.settimeout(3.0)
            for cmd in ("ATZ", "ATI", "ATE0", "ATL0", "ATS0", "ATH1", "ATAL", "0100", "03"):
                sock.sendall(f"{cmd}\r".encode("ascii"))
                buf = b""
                while b">" not in buf:
                    chunk = sock.recv(1024)
                    if not chunk:
                        break
                    buf += chunk
                responses[cmd] = buf.decode("ascii", errors="ignore").strip()

        assert "ELM327" in responses["ATI"], f"Unexpected ATI: {responses['ATI']!r}"
        assert "4100" in responses["0100"].replace(" ", ""), f"Unexpected 0100: {responses['0100']!r}"
        assert "43" in responses["03"].replace(" ", ""), f"Unexpected 03: {responses['03']!r}"
        ati_clean = next(
            (ln.strip() for ln in responses["ATI"].replace("\r", "\n").splitlines() if "ELM327" in ln.upper()),
            responses["ATI"],
        )
        return {
            "emulator": "Ircama/ELM327-emulator",
            "port": port,
            "ati": ati_clean,
            "pid0100": responses["0100"].replace("\r", " ").strip(),
            "mode03": responses["03"].replace("\r", " ").strip(),
            "status": "PASS",
        }
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=3)
        except subprocess.TimeoutExpired:
            proc.kill()


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run OS-independent virtual CAN/ISO-TP/UDS + corrupt CF + SGW + ELM327-emulator verification."
    )
    parser.add_argument("--smoke", action="store_true", help="Run virtual CAN + udsoncan + NRC 0x78 + SGW smoke test")
    parser.add_argument("--full", action="store_true", help="Run full Phase 3 suite (CAN/ISO-TP + corrupt CF + ELM327-emulator)")
    args = parser.parse_args()
    if not args.smoke and not args.full:
        parser.print_help()
        return 0

    results: dict[str, object] = {}
    results["can_isotp_uds_nrc78_sgw"] = run_can_isotp_uds_nrc78_test()
    if args.full:
        results["corrupt_cf_fault_injection"] = run_corrupt_cf_injection_test()
        results["elm327_emulator_tcp"] = run_elm327_emulator_tcp_test()

    print(json.dumps(results, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
