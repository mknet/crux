#!/usr/bin/env python3
"""Read NUCLEO VCP for ~12s and append NDJSON lines to the Cursor debug log."""
from __future__ import annotations

import glob
import json
import sys
import time
from pathlib import Path

LOG_PATH = Path("/Users/marcel/Development/crux/.cursor/debug-cbad1a.log")
SESSION = "cbad1a"
DURATION_S = 12
BAUD = 115200


def emit(run_id: str, hypothesis_id: str, message: str, data: dict) -> None:
    # #region agent log
    entry = {
        "sessionId": SESSION,
        "runId": run_id,
        "hypothesisId": hypothesis_id,
        "timestamp": int(time.time() * 1000),
        "location": "scripts/capture_serial_debug.py",
        "message": message,
        "data": data,
    }
    LOG_PATH.parent.mkdir(parents=True, exist_ok=True)
    with LOG_PATH.open("a", encoding="utf-8") as log:
        log.write(json.dumps(entry) + "\n")
    # #endregion


def main() -> int:
    run_id = f"capture-{int(time.time())}"
    ports = sorted(glob.glob("/dev/tty.usbmodem*"))
    if not ports:
        emit(run_id, "B2", "no_ports_found", {"glob": "/dev/tty.usbmodem*"})
        print("No /dev/tty.usbmodem* found", file=sys.stderr)
        return 1

    port = ports[0]
    emit(run_id, "B2", "capture_start", {"port": port, "baud": BAUD, "duration_s": DURATION_S})
    print(f"Logging from {port} for {DURATION_S}s -> {LOG_PATH}", file=sys.stderr)

    try:
        import serial
    except ImportError as exc:
        emit(run_id, "B3", "pyserial_missing", {"error": str(exc)})
        print("Install pyserial: pip install pyserial", file=sys.stderr)
        return 1

    end = time.time() + DURATION_S
    line_count = 0
    try:
        with serial.Serial(port, BAUD, timeout=0.2) as ser:
            while time.time() < end:
                line = ser.readline()
                if not line:
                    continue
                text = line.decode("utf-8", errors="replace").strip()
                line_count += 1
                emit(run_id, "B1", "uart_line", {"line": text, "port": port})
                print(text)
    except Exception as exc:
        emit(run_id, "B4", "serial_open_or_read_failed", {"port": port, "error": str(exc)})
        print(f"Serial read failed: {exc}", file=sys.stderr)
        return 1

    emit(run_id, "B1", "capture_end", {"port": port, "line_count": line_count})
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
