#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Prepare an isolated VTX-HLE application cache and optionally run a foreground test."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import time

RECIPE_NAME = re.compile(r"nvn_pipelines\.k[0-9a-f]{16}\.bin")
DRIVER_NAME = "nvn_pipelines.vkcache"
MODES = {
    "cold": (False, False),
    "recipe-only": (True, False),
    "driver-file-only": (False, True),
    "both": (True, True),
}


def seed_files(args):
    use_recipe, use_driver = MODES[args.mode]
    if (bool(args.recipe), bool(args.driver_file)) != (use_recipe, use_driver):
        raise ValueError(
            f"{args.mode} requires exactly "
            f"{'--recipe' if use_recipe else 'no --recipe'} and "
            f"{'--driver-file' if use_driver else 'no --driver-file'}"
        )
    if use_recipe and not RECIPE_NAME.fullmatch(args.recipe.name):
        raise ValueError("expected recipe filename nvn_pipelines.k<16 lowercase hex digits>.bin")
    if use_driver and args.driver_file.name != DRIVER_NAME:
        raise ValueError(f"expected driver-cache filename {DRIVER_NAME}")
    files = [p for p in (args.recipe, args.driver_file) if p is not None]
    for path in files:
        if path.is_symlink() or not path.is_file() or path.stat().st_size == 0:
            raise ValueError(f"expected a nonempty regular seed file: {path}")
    return files


def copy_seed(src, dest):
    digest = hashlib.sha256()
    count = 0
    with src.open("rb") as incoming, dest.open("xb") as outgoing:
        for block in iter(lambda: incoming.read(1024 * 1024), b""):
            outgoing.write(block)
            digest.update(block)
            count += len(block)
    return {"name": dest.name, "bytes": count, "sha256": digest.hexdigest()}


def write_manifest(run_dir, manifest):
    pending = run_dir / "trial.json.tmp"
    pending.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    pending.replace(run_dir / "trial.json")


def stop_process(process):
    if os.name == "posix":
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        try:
            process.wait(timeout=2)
        except subprocess.TimeoutExpired:
            pass
        # The foreground process may have ended while its worker children are still alive.
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    elif process.poll() is None:
        process.kill()
    process.wait()


def run_trial(args, command):
    seeds = seed_files(args)
    executable = None
    if command:
        executable = shutil.which(command[0])
        if executable is None:
            raise ValueError(f"foreground executable not found: {command[0]}")
        executable = str(Path(executable).resolve())
        if os.name == "nt" and Path(executable).suffix.lower() != ".exe":
            raise ValueError("on Windows, launch the foreground .exe directly")
    # Never reuse a working cache directory, even if the previous run was incomplete.
    run_dir = args.output.absolute()
    run_dir.mkdir(mode=0o700, exist_ok=False)
    cache_dir = run_dir / "nvn-cache"
    cache_dir.mkdir()
    environment = {"EDEN_NX2_NVN_CACHE_DIR": str(cache_dir)}
    if args.disable_mesa_disk_cache:
        environment["MESA_SHADER_CACHE_DISABLE"] = "true"
    manifest = {
        "schema": 1,
        "mode": args.mode,
        "environment_overrides": environment,
        "mesa_disk_cache_disable_effective_env": environment.get(
            "MESA_SHADER_CACHE_DISABLE", os.environ.get("MESA_SHADER_CACHE_DISABLE")
        ),
        "seed_files": [copy_seed(src, cache_dir / src.name) for src in seeds],
        "status": "ready",
    }
    write_manifest(run_dir, manifest)
    if not command:
        return 0

    manifest.update(status="starting", timeout_seconds=args.timeout_seconds,
                    executable=Path(executable).name)
    write_manifest(run_dir, manifest)
    started = time.monotonic()
    result = 1
    try:
        with (run_dir / "child.log").open("xb") as log:
            process = subprocess.Popen(
                [executable, *command[1:]], env={**os.environ, **environment},
                stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT,
                start_new_session=os.name == "posix",
            )
            try:
                result = process.wait(timeout=args.timeout_seconds)
                manifest.update(status="exited", child_exit_code=result)
                if result < 0:
                    result = 128 - result
            except subprocess.TimeoutExpired:
                stop_process(process)
                manifest.update(status="timeout", child_exit_code=process.returncode)
                result = 124
            except KeyboardInterrupt:
                stop_process(process)
                manifest.update(status="interrupted", child_exit_code=process.returncode)
                result = 130
    except OSError:
        manifest["status"] = "process-error"
        raise
    finally:
        manifest["wall_seconds"] = round(time.monotonic() - started, 6)
        write_manifest(run_dir, manifest)
    return result


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog=("The output directory must not exist. Without a command this only prepares files. "
                "To run, append --timeout-seconds N -- EXECUTABLE ARG ...; the executable must "
                "stay in the foreground (no detached launcher). Cold refers only to application "
                "cache files; vendor caches and actual cache hits are not verified."),
    )
    parser.add_argument("--mode", choices=MODES, required=True)
    parser.add_argument("--output", type=Path, required=True,
                        help="new trial directory in an existing parent directory")
    parser.add_argument("--recipe", type=Path, help="one exact portable recipe .bin seed")
    parser.add_argument("--driver-file", type=Path, help=f"exact {DRIVER_NAME} seed")
    parser.add_argument("--disable-mesa-disk-cache", action="store_true")
    parser.add_argument("--timeout-seconds", type=float)
    if "--" in argv:
        i = argv.index("--")
        command = argv[i + 1:]
        argv = argv[:i]
        if not command:
            parser.error("expected an executable after --")
    else:
        command = []
    args = parser.parse_args(argv)
    if command:
        timeout = args.timeout_seconds
        if timeout is None or not 0 < timeout <= 86400:
            parser.error("running a command requires --timeout-seconds greater than 0 and at most 86400")
    elif args.timeout_seconds is not None:
        parser.error("--timeout-seconds requires a command after --")
    try:
        return run_trial(args, command)
    except (OSError, ValueError) as error:
        parser.exit(2, f"{parser.prog}: {error}\n")


if __name__ == "__main__":
    sys.exit(main())
