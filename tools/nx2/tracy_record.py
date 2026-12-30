#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Rotate native Tracy captures from a local emulator client."""

import argparse
from datetime import datetime, timezone
import os
from pathlib import Path
import signal
import subprocess
import sys
import time


def prune(directory, max_bytes, max_files):
    captures = sorted(directory.glob("*.tracy"), key=lambda path: path.stat().st_mtime)
    total = sum(path.stat().st_size for path in captures)
    while captures and (len(captures) > max_files or total > max_bytes):
        oldest = captures.pop(0)
        total -= oldest.stat().st_size
        oldest.unlink()


def interrupt_capture(process):
    if process.poll() is not None:
        return
    if os.name != "nt":
        os.killpg(process.pid, signal.SIGINT)


def record(capture, directory, seconds, max_bytes, max_files):
    directory.mkdir(parents=True, exist_ok=True)
    while True:
        stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
        output = directory / f"{stamp}.tracy"
        log_path = directory / "capture.log"
        if log_path.is_file() and log_path.stat().st_size > 1024 * 1024:
            log_path.unlink()
        with log_path.open("ab") as log:
            process = subprocess.Popen([str(capture), "-o", str(output), "-a", "127.0.0.1",
                                        "-s", str(seconds)], stdout=log,
                                       stderr=subprocess.STDOUT,
                                       start_new_session=os.name != "nt",
                                       creationflags=(subprocess.CREATE_NEW_PROCESS_GROUP
                                                      if os.name == "nt" else 0))
            try:
                process.wait(timeout=seconds + 30)
            except KeyboardInterrupt:
                interrupt_capture(process)
                try:
                    process.wait(timeout=seconds + 30 if os.name == "nt" else 30)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
                prune(directory, max_bytes, max_files)
                return 0
            except subprocess.TimeoutExpired:
                interrupt_capture(process)
                try:
                    process.wait(timeout=30)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
        prune(directory, max_bytes, max_files)
        if process.returncode:
            print(f"capture exited {process.returncode}; retrying in 5 seconds", file=sys.stderr)
            time.sleep(5)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path, help="matching Tracy v0.12.2 capture executable")
    parser.add_argument("directory", type=Path)
    parser.add_argument("--segment-seconds", type=int, default=60)
    parser.add_argument("--max-mib", type=int, default=1024)
    parser.add_argument("--max-files", type=int, default=64)
    args = parser.parse_args()
    if not args.capture.is_file() or not os.access(args.capture, os.X_OK):
        parser.error("capture executable not found")
    if args.segment_seconds < 1 or args.max_mib < 1 or args.max_files < 1:
        parser.error("limits must be positive")
    try:
        return record(args.capture.resolve(), args.directory.resolve(), args.segment_seconds,
                      args.max_mib * 1024 * 1024, args.max_files)
    except KeyboardInterrupt:
        return 0


if __name__ == "__main__":
    sys.exit(main())
