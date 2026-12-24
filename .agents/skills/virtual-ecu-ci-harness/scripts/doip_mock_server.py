#!/usr/bin/env python3
"""Read-only mock DoIP (ISO 13400) UDP/TCP server for CI end-to-end verification."""

from __future__ import annotations

import argparse
import json
import socket
import struct
import threading

DOIP_VER = 0x02
DOIP_INV = 0xFD


def pack_doip(payload_type: int, payload: bytes) -> bytes:
    return struct.pack("!BBHI", DOIP_VER, DOIP_INV, payload_type, len(payload)) + payload


def handle_uds_readonly(uds: bytes) -> bytes:
    if not uds:
        return bytes.fromhex("7F0013")
    sid = uds[0]
    if sid == 0x3E:
        sub = uds[1] if len(uds) > 1 else 0x00
        if (sub & 0x80) != 0:
            return b""  # suppressPosRspMsgIndicationBit
        return bytes([0x7E, sub])
    if sid == 0x01 and len(uds) >= 2:
        pid = uds[1]
        if pid == 0x00:
            return bytes.fromhex("4100BE3FA813")
        if pid == 0x01:
            return bytes.fromhex("410181076500")
        if pid == 0x0C:
            return bytes.fromhex("410C0000")
    if sid == 0x03:
        return bytes.fromhex("43010401")
    if sid == 0x07:
        return bytes.fromhex("4700")
    if sid == 0x0A:
        return bytes.fromhex("4A00")
    if sid == 0x09 and len(uds) >= 2 and uds[1] == 0x02:
        return bytes.fromhex("490201") + b"VF7DOIPTEST000001"
    if sid == 0x19 and len(uds) >= 2:
        sub = uds[1]
        if sub == 0x01:
            return bytes.fromhex("5901FF010001")
        if sub == 0x02:
            return bytes.fromhex("5902FF04016289")
        if sub == 0x04:
            return bytes.fromhex("5904040162890101F40C1AF8")
        if sub == 0x06:
            return bytes.fromhex("5906040162890103")
        if sub == 0x0A:
            return bytes.fromhex("590AFF04016289")
        if sub == 0x15:
            return bytes.fromhex("5915FF")
    if sid == 0x22 and len(uds) >= 3 and uds[1:3] == bytes.fromhex("F190"):
        return bytes.fromhex("62F190") + b"VF7DOIPTEST000001"
    # Reject any write/unsupported SID safely
    return bytes([0x7F, sid, 0x11])


def udp_loop(sock: socket.socket, stop_event: threading.Event) -> None:
    sock.settimeout(0.5)
    try:
        while not stop_event.is_set():
            try:
                data, addr = sock.recvfrom(1024)
            except TimeoutError:
                continue
            if len(data) >= 8:
                _, _, ptype, _ = struct.unpack("!BBHI", data[:8])
                if ptype == 0x0001:
                    vin = b"VF7DOIPTEST000001"
                    logical_addr = struct.pack("!H", 0x0E00)
                    eid = bytes.fromhex("001122334455")
                    gid = bytes.fromhex("AABBCCDDEEFF")
                    further = b"\x00\x00"
                    resp = pack_doip(0x0004, vin + logical_addr + eid + gid + further)
                    sock.sendto(resp, addr)
    finally:
        sock.close()


def handle_tcp_client(
    conn: socket.socket,
    inject_nrc78: bool = False,
    send_alive_check: bool = False,
) -> None:
    alive_sent = False
    nrc78_injected = False
    with conn:
        while True:
            hdr = b""
            while len(hdr) < 8:
                chunk = conn.recv(8 - len(hdr))
                if not chunk:
                    return
                hdr += chunk
            _, _, ptype, plen = struct.unpack("!BBHI", hdr)
            payload = b""
            while len(payload) < plen:
                chunk = conn.recv(plen - len(payload))
                if not chunk:
                    return
                payload += chunk

            if ptype == 0x0005 and len(payload) >= 2:
                sa = payload[:2]
                ea = struct.pack("!H", 0x0E00)
                resp_payload = sa + ea + b"\x10" + b"\x00\x00\x00\x00"
                conn.sendall(pack_doip(0x0006, resp_payload))
                if send_alive_check and not alive_sent:
                    alive_sent = True
                    conn.sendall(pack_doip(0x0007, b""))
            elif ptype == 0x0007:
                conn.sendall(pack_doip(0x0008, struct.pack("!H", 0x0E00)))
            elif ptype == 0x0008:
                # Alive Check Response from tester acknowledged
                continue
            elif ptype == 0x8001 and len(payload) >= 5:
                sa, ta = payload[:2], payload[2:4]
                uds_req = payload[4:]
                conn.sendall(pack_doip(0x8002, ta + sa + b"\x00"))
                if inject_nrc78 and not nrc78_injected and len(uds_req) >= 2 and uds_req[0] == 0x19 and uds_req[1] == 0x02:
                    nrc78_injected = True
                    conn.sendall(pack_doip(0x8001, ta + sa + bytes([0x7F, 0x19, 0x78])))
                uds_resp = handle_uds_readonly(uds_req)
                if uds_resp:
                    conn.sendall(pack_doip(0x8001, ta + sa + uds_resp))


def main() -> int:
    parser = argparse.ArgumentParser(description="Mock DoIP (ISO 13400) UDP/TCP server.")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=13400)
    parser.add_argument("--udp-port", type=int, default=None)
    parser.add_argument("--inject-nrc78", action="store_true")
    parser.add_argument("--send-alive-check", action="store_true")
    parser.add_argument("--once", action="store_true")
    args = parser.parse_args()

    tcp = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    tcp.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    tcp.bind((args.host, args.port))
    tcp.listen(5)
    actual_tcp_port = tcp.getsockname()[1]

    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    udp.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    udp_bind_port = args.udp_port if args.udp_port is not None else actual_tcp_port
    try:
        udp.bind((args.host, udp_bind_port))
    except OSError:
        udp.bind((args.host, 0))
    actual_udp_port = udp.getsockname()[1]

    stop = threading.Event()
    udp_t = threading.Thread(target=udp_loop, args=(udp, stop), daemon=True)
    udp_t.start()

    print(
        json.dumps({
            "status": "listening",
            "protocol": "DoIP",
            "host": args.host,
            "port": actual_tcp_port,
            "udp_port": actual_udp_port,
        }),
        flush=True,
    )
    try:
        while True:
            conn, _ = tcp.accept()
            if args.once:
                handle_tcp_client(conn, args.inject_nrc78, args.send_alive_check)
                break
            threading.Thread(
                target=handle_tcp_client,
                args=(conn, args.inject_nrc78, args.send_alive_check),
                daemon=True,
            ).start()
    except KeyboardInterrupt:
        pass
    finally:
        stop.set()
        tcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
