#!/usr/bin/env python3
"""Obtik Flutter Web Önizleme Sunucusu (0.0.0.0:8080, yalnızca build/web)."""

from __future__ import annotations

import functools
import http.server
import os
import socketserver
import sys
from pathlib import Path


class _NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self) -> None:
        self.send_header("Cache-Control", "no-cache, no-store, must-revalidate")
        super().end_headers()


class _ThreadingServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


def main() -> int:
    root = Path(__file__).resolve().parent.parent / "build" / "web"
    if not (root / "index.html").exists():
        print(f"ERROR: {root / 'index.html'} bulunamadı.", file=sys.stderr)
        return 1
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
    handler = functools.partial(_NoCacheHandler, directory=str(root))
    srv = _ThreadingServer(("0.0.0.0", port), handler)
    print(f"Obtik Web Preview listening on http://0.0.0.0:{port} (PID={os.getpid()})", flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
