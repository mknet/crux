#!/usr/bin/env python3
"""Serial monitor for NUCLEO-F303RE VCP. Exit by typing quit + Enter."""
from __future__ import annotations

import glob
import sys
import threading

BAUD = 115200
QUIT_WORDS = frozenset({"q", "quit", "exit"})


def find_port() -> str | None:
    ports = sorted(glob.glob("/dev/tty.usbmodem*"))
    return ports[0] if ports else None


def reader(ser) -> None:
    while ser.is_open:
        try:
            chunk = ser.read(256)
        except OSError:
            break
        if chunk:
            sys.stdout.buffer.write(chunk)
            sys.stdout.buffer.flush()


def main() -> int:
    try:
        import serial
    except ImportError:
        print("pyserial fehlt: pip install pyserial", file=sys.stderr)
        return 1

    port = find_port()
    if port is None:
        print("Kein /dev/tty.usbmodem* gefunden.", file=sys.stderr)
        return 1

    print(f"Verbunden mit {port} ({BAUD} baud)", file=sys.stderr)
    print("Beenden: quit + Enter   (oder Ctrl+C, oder: just serial-stop)", file=sys.stderr)
    print("Tasten i / d / r + Enter werden an die Firmware gesendet.", file=sys.stderr)
    print("---", file=sys.stderr)

    with serial.Serial(port, BAUD, timeout=0.05) as ser:
        thread = threading.Thread(target=reader, args=(ser,), daemon=True)
        thread.start()
        try:
            while True:
                line = input()
                if line.strip().lower() in QUIT_WORDS:
                    break
                if line:
                    ser.write(line.encode("utf-8", errors="replace"))
                    if not line.endswith("\n"):
                        ser.write(b"\n")
        except (EOFError, KeyboardInterrupt):
            pass

    print("Beendet.", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
