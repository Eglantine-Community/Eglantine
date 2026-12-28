#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later
"""Record a running emulator with perf and attribute CPU time to project modules.

Linux only. Records user-space cycles with frame-pointer callchains, symbolises the binary's
addresses once through llvm-symbolizer, maps source files to tools/modules.json, and writes a
report table, summary.json and a self-contained flame.html.
"""

import argparse
from collections import Counter, defaultdict, namedtuple
import datetime
import importlib.util
import json
import math
import os
from pathlib import Path
import posixpath
import re
import resource
import shutil
import signal
import subprocess
import sys
import time
import zlib

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MODULES_SCRIPT = ROOT / "tools" / "modules.py"
LAB_CTL_SCRIPT = HERE / "lab_ctl.py"
DEBUG_MCP_SCRIPT = HERE / "debug_mcp.py"

SPECIAL_GUEST = "guest code"
SPECIAL_WAITING = "waiting (spin)"
SPECIAL_KERNEL = "kernel"
SPECIAL_GPU = "gpu driver"
SPECIAL_VIDEO = "video decode"
SPECIAL_SYSTEM = "system"
SPECIAL_THIRD = "third-party"
SPECIAL_UNKNOWN = "unknown"
BUCKET_ROOT = "root"
SPECIAL_ORDER = (
    SPECIAL_GUEST, SPECIAL_WAITING, SPECIAL_KERNEL, SPECIAL_GPU, SPECIAL_VIDEO,
    SPECIAL_SYSTEM, SPECIAL_THIRD, BUCKET_ROOT, SPECIAL_UNKNOWN,
)
SPECIAL_BUCKETS = tuple(name for name in SPECIAL_ORDER if name != BUCKET_ROOT)
ALL_BUCKETS = SPECIAL_ORDER
LIMITING_BUSY = 85.0
DEFAULT_RATE = 199
DEFAULT_SECONDS = 30.0
DEFAULT_MAX_SIZE = "256M"
MERGE_THRESHOLD = 0.001
MAX_TREE_NODES = 60000
THREAD_COMM_LIMIT = 15
GPU_DRIVER_PREFIXES = (
    "libnvidia", "libcuda", "libvulkan", "libglx", "libegl", "libgles", "libgl.so",
    "libgldispatch", "libdrm", "libgallium", "libamdgpu", "libopencl", "libnvoptix",
    "libnvcuvid", "libvdpau", "libva.so", "libva-",
)
VIDEO_DECODE_PREFIXES = (
    "libdav1d", "libavcodec", "libavutil", "libavformat", "libswscale", "libswresample",
)
WAIT_FUNCTIONS = (
    ("src/core/hle/kernel/physical_core.cpp", "PhysicalCore::Idle"),
    ("src/core/cpu_manager.cpp", "CpuManager::MultiCoreRunIdleThread"),
    ("src/core/hle/kernel/k_spin_lock.cpp", "KSpinLock::Lock"),
    ("src/common/helper_team.cpp", "SpinPause"),
    ("src/common/progress_counter.h", "CpuRelax"),
    ("src/common/thread.cpp", "WaitForFlag"),
    ("src/common/thread.cpp", "Event::SpinFor"),
    ("src/video_core/gpu_split.cpp", "Pause"),
    ("src/video_core/gpu_split.cpp", "GpuSplit::Backoff"),
    ("src/common/spin_recursive_mutex.h", "LockContended"),
    ("src/dynarmic/src/dynarmic/common/spin_lock_x64.cpp", "SpinLock::Lock"),
    ("src/dynarmic/src/dynarmic/common/spin_lock_arm64.cpp", "SpinLock::Lock"),
    ("src/dynarmic/src/dynarmic/common/spin_lock_riscv64.cpp", "SpinLock::Lock"),
    ("src/dynarmic/src/dynarmic/common/spin_lock_loongarch64.cpp", "SpinLock::Lock"),
)
PERF_MAP_RE = re.compile(r"(^|/)perf-\d+\.map$")
THREAD_NUMBER_RE = re.compile(r"^(.*?)[\s_.:-]+\d+$")
BLOCK_COUNT = 10

_MODULES_HELPER = None
_LAB_CTL_HELPER = None

PerfFrame = namedtuple("PerfFrame", "ip sym symoff dso dsoff")
RawSample = namedtuple("RawSample", "comm tid time period frames")
ParsedScript = namedtuple("ParsedScript", "samples lost guest_ranges")
Frame = namedtuple("Frame", "function module file", defaults=(None,))
Sample = namedtuple("Sample", "comm tid weight frames time", defaults=(None,))
Analysis = namedtuple("Analysis", "summary samples meta warnings")


class FlameError(Exception):
    pass


def load_local_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise FlameError(f"cannot load {path}")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def modules_helper():
    global _MODULES_HELPER
    if _MODULES_HELPER is None:
        _MODULES_HELPER = load_local_module("eglantine_modules", MODULES_SCRIPT)
    return _MODULES_HELPER


def load_modules_config(root):
    helper = modules_helper()
    return helper.load(root)


def lab_ctl_helper():
    global _LAB_CTL_HELPER
    if _LAB_CTL_HELPER is None:
        _LAB_CTL_HELPER = load_local_module("eglantine_lab_ctl", LAB_CTL_SCRIPT)
    return _LAB_CTL_HELPER


def normalize_dso(path):
    text = str(path or "").strip()
    if text.endswith(" (deleted)"):
        text = text[:-10]
    return text


def basename_dso(path):
    text = normalize_dso(path)
    return text.replace("\\", "/").rsplit("/", 1)[-1].lower()


class ElfInfo:
    __slots__ = ("path", "segments", "build_id", "has_debug_line")

    def __init__(self, path, segments, build_id, has_debug_line):
        self.path = path
        self.segments = segments
        self.build_id = build_id
        self.has_debug_line = has_debug_line

    def offset_to_vaddr(self, offset):
        for p_offset, p_vaddr, p_filesz in self.segments:
            if p_offset <= offset < p_offset + p_filesz:
                return p_vaddr + (offset - p_offset)
        return None


def parse_elf(path):
    path = Path(path)
    try:
        with path.open("rb") as handle:
            ident = handle.read(64)
            if len(ident) < 64 or ident[:4] != b"\x7fELF":
                raise FlameError(f"{path}: not an ELF file")
            elf_class = ident[4]
            data_encoding = ident[5]
            if elf_class != 2 or data_encoding != 1:
                raise FlameError(f"{path}: only little-endian ELF64 is supported")
            e_phoff = int.from_bytes(ident[32:40], "little")
            e_shoff = int.from_bytes(ident[40:48], "little")
            e_phentsize = int.from_bytes(ident[54:56], "little")
            e_phnum = int.from_bytes(ident[56:58], "little")
            e_shentsize = int.from_bytes(ident[58:60], "little")
            e_shnum = int.from_bytes(ident[60:62], "little")
            e_shstrndx = int.from_bytes(ident[62:64], "little")
            segments = []
            note_regions = []
            handle.seek(e_phoff)
            for _ in range(e_phnum):
                header = handle.read(e_phentsize)
                if len(header) < 56:
                    raise FlameError(f"{path}: truncated ELF program headers")
                p_type = int.from_bytes(header[0:4], "little")
                p_offset = int.from_bytes(header[8:16], "little")
                p_vaddr = int.from_bytes(header[16:24], "little")
                p_filesz = int.from_bytes(header[32:40], "little")
                if p_type == 1:
                    segments.append((p_offset, p_vaddr, p_filesz))
                elif p_type == 4:
                    note_regions.append((p_offset, p_filesz))
            sections = {}
            has_debug_line = False
            build_id = None
            if e_shoff and e_shnum and e_shentsize >= 64:
                handle.seek(e_shoff)
                headers = []
                for _ in range(e_shnum):
                    header = handle.read(e_shentsize)
                    if len(header) < 64:
                        break
                    name_offset = int.from_bytes(header[0:4], "little")
                    offset = int.from_bytes(header[24:32], "little")
                    size = int.from_bytes(header[32:40], "little")
                    headers.append((name_offset, offset, size))
                name_bytes = b""
                if 0 <= e_shstrndx < len(headers):
                    _, str_offset, str_size = headers[e_shstrndx]
                    handle.seek(str_offset)
                    name_bytes = handle.read(str_size)
                for index, (name_offset, offset, size) in enumerate(headers):
                    end = name_bytes.find(b"\0", name_offset)
                    name = name_bytes[name_offset:end if end >= 0 else None].decode(
                        "utf-8", "replace")
                    sections[name] = (offset, size)
                    if name == ".debug_line":
                        has_debug_line = True
                    if name == ".note.gnu.build-id":
                        handle.seek(offset)
                        build_id = build_id or parse_build_id(handle.read(size))
            if build_id is None:
                for offset, size in note_regions:
                    handle.seek(offset)
                    build_id = parse_build_id(handle.read(size))
                    if build_id:
                        break
            return ElfInfo(str(path), segments, build_id, has_debug_line)
    except OSError as error:
        raise FlameError(f"cannot read {path}: {error}") from error


def parse_build_id(data):
    position = 0
    while position + 12 <= len(data):
        namesz = int.from_bytes(data[position:position + 4], "little")
        descsz = int.from_bytes(data[position + 4:position + 8], "little")
        note_type = int.from_bytes(data[position + 8:position + 12], "little")
        position += 12
        name_end = position + namesz
        name = data[position:name_end].rstrip(b"\0")
        position = (name_end + 3) & ~3
        desc_end = position + descsz
        desc = data[position:desc_end]
        position = (desc_end + 3) & ~3
        if note_type == 3 and name == b"GNU" and desc:
            return desc.hex()
    return None


def parse_proc_stat(text):
    end = text.rfind(")")
    if end < 0:
        raise ValueError("missing comm terminator")
    start = text.find("(")
    if start < 0 or start > end:
        raise ValueError("missing comm opener")
    comm = text[start + 1:end]
    rest = text[end + 1:].split()
    if len(rest) < 13:
        raise ValueError("short stat line")
    utime = int(rest[11])
    stime = int(rest[12])
    return comm, utime, stime


def clock_ticks():
    try:
        return os.sysconf("SC_CLK_TCK")
    except (AttributeError, ValueError, OSError):
        return 100


def stat_cpu_seconds(utime, stime):
    return (utime + stime) / float(clock_ticks())


def read_proc_stat_file(path):
    try:
        text = Path(path).read_text(encoding="utf-8", errors="replace")
    except OSError:
        return None
    try:
        comm, utime, stime = parse_proc_stat(text)
    except ValueError:
        return None
    return {
        "comm": comm,
        "utime": utime,
        "stime": stime,
        "cpu_seconds": stat_cpu_seconds(utime, stime),
    }


def read_process_stat(pid):
    return read_proc_stat_file(f"/proc/{pid}/stat")


def read_threads(pid):
    base = Path(f"/proc/{pid}/task")
    try:
        entries = sorted(base.iterdir(), key=lambda item: int(item.name))
    except (OSError, ValueError):
        return {}
    result = {}
    for entry in entries:
        if not entry.name.isdigit():
            continue
        stat = read_proc_stat_file(entry / "stat")
        if stat is not None:
            result[int(entry.name)] = stat
    return result


def snapshot_target(pid):
    stamp = time.monotonic()
    return {"monotonic": stamp, "process": read_process_stat(pid), "threads": read_threads(pid)}


def thread_comm(entry, fallback=""):
    name = entry.get("comm") if entry else None
    if not name:
        name = fallback
    return str(name)[:THREAD_COMM_LIMIT]


def merge_thread_stats(before, after, wall_seconds):
    before_threads = before.get("threads") or {}
    after_threads = after.get("threads") or {}
    result = []
    for tid in sorted(set(before_threads) | set(after_threads)):
        old = before_threads.get(tid)
        new = after_threads.get(tid)
        comm = thread_comm(new or old or {}, "")
        entry = {
            "tid": tid,
            "comm": comm,
            "utime_before": None if old is None else old["utime"],
            "stime_before": None if old is None else old["stime"],
            "utime_after": None if new is None else new["utime"],
            "stime_after": None if new is None else new["stime"],
            "cpu_before": None if old is None else old["cpu_seconds"],
            "cpu_after": None if new is None else new["cpu_seconds"],
            "cpu_seconds": None,
            "busy_pct": None,
            "born": old is None and new is not None,
            "ended": old is not None and new is None,
        }
        if new is not None:
            base = old["cpu_seconds"] if old is not None else 0.0
            delta = max(0.0, new["cpu_seconds"] - base)
            entry["cpu_seconds"] = delta
            if wall_seconds > 0:
                entry["busy_pct"] = min(100.0, 100.0 * delta / wall_seconds)
        result.append(entry)
    return result


def process_cpu_delta(before, after, wall_seconds):
    old = before.get("process") or {}
    new = after.get("process") or {}
    before_cpu = old.get("cpu_seconds")
    after_cpu = new.get("cpu_seconds")
    result = {
        "cpu_before": before_cpu,
        "cpu_after": after_cpu,
        "cpu_seconds": None,
        "utime_before": old.get("utime"),
        "stime_before": old.get("stime"),
        "utime_after": new.get("utime"),
        "stime_after": new.get("stime"),
    }
    if after_cpu is not None:
        base = before_cpu if before_cpu is not None else 0.0
        result["cpu_seconds"] = max(0.0, after_cpu - base)
    return result


def thread_base_name(comm):
    name = str(comm or "").strip()[:THREAD_COMM_LIMIT]
    match = THREAD_NUMBER_RE.match(name)
    if match and match.group(1):
        return match.group(1)
    return name


def query_debug_status(timeout=1.5, script=None, runner=None):
    script = Path(script) if script else ROOT / "tools" / "nx2" / "debug_mcp.py"
    result = {
        "available": False,
        "presents": None,
        "graphics_path": None,
        "note": "debug server unavailable",
        "monotonic": None,
    }
    if not script.is_file():
        result["note"] = "debug_mcp.py not found"
        return result
    command = [
        sys.executable, "-I", str(script), "--call",
        '{"method":"status","params":{"fps_window_ms":0}}',
    ]
    run = runner or (lambda cmd: subprocess.run(
        cmd, capture_output=True, text=True, timeout=timeout, cwd=str(ROOT), check=False))
    try:
        completed = run(command)
    except (OSError, subprocess.SubprocessError) as error:
        result["note"] = f"debug server did not answer: {error}"
        return result
    answered_at = time.monotonic()
    stdout = getattr(completed, "stdout", "") or ""
    try:
        payload = json.loads(stdout)
    except ValueError:
        text = (getattr(completed, "stderr", "") or stdout).strip()
        result["note"] = f"debug server did not answer: {text[:160]}"
        return result
    if not isinstance(payload, dict) or payload.get("error"):
        message = payload.get("error") if isinstance(payload, dict) else stdout.strip()
        result["note"] = f"debug server did not answer: {str(message)[:160]}"
        return result
    presents = payload.get("presents")
    graphics_path = payload.get("graphics_path")
    result["available"] = True
    result["presents"] = presents if isinstance(presents, int) and not isinstance(presents, bool) else None
    result["graphics_path"] = graphics_path if isinstance(graphics_path, str) else None
    result["note"] = "debug server answered"
    result["monotonic"] = answered_at
    return result


def conda_prefixes(path_value=None):
    value = os.environ.get("PATH", "") if path_value is None else path_value
    prefixes = []
    for entry in value.split(os.pathsep):
        if not entry:
            continue
        lowered = entry.lower()
        if "conda" not in lowered and "mamba" not in lowered:
            continue
        path = Path(entry)
        prefix = path.parent if path.name in ("bin", "condabin", "Scripts") else path
        text = str(prefix)
        if text not in prefixes:
            prefixes.append(text)
    return prefixes


def build_instructions(path_value=None):
    prefixes = conda_prefixes(path_value)
    ignore = ""
    if prefixes:
        ignore = f" \\\n    -DCMAKE_IGNORE_PREFIX_PATH=\"{';'.join(prefixes)}\""
    return (
        "Build a profiling binary with frame pointers and line tables in a second folder:\n"
        "\n"
        "  cmake -S . -B build-profile -G Ninja -DCMAKE_BUILD_TYPE=Release \\\n"
        "    -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \\\n"
        "    -DCMAKE_C_FLAGS=\"-fno-omit-frame-pointer -gline-tables-only\" \\\n"
        "    -DCMAKE_CXX_FLAGS=\"-fno-omit-frame-pointer -gline-tables-only\" \\\n"
        "    -DYUZU_TESTS=OFF" + ignore + "\n"
        "  ninja -C build-profile -j$(nproc) yuzu eden-cli\n"
        "\n"
        "Then run build-profile/bin/eglantine or build-profile/bin/eden-cli and record that process.\n"
        "The normal build/bin binaries have no frame pointers, so their stacks are mostly one frame.\n"
        "Pass --any-build to record another build anyway; module attribution needs the line tables.\n"
        "If Miniconda or another toolchain is on PATH, add -DCMAKE_IGNORE_PREFIX_PATH=<its prefix>:\n"
        "CMake otherwise takes its fmt library and the link fails with undefined pcre2 symbols."
        + (
            "\nDetected conda on PATH: " + ", ".join(prefixes)
            if prefixes else ""
        )
    )


def command_build_help(args=None):
    print(build_instructions())
    return 0


def default_output_dir():
    base = os.environ.get("XDG_STATE_HOME")
    if not base:
        base = str(Path.home() / ".local" / "state")
    directory = Path(base) / "eglantine" / "flame"
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    candidate = directory / stamp
    counter = 1
    while candidate.exists():
        candidate = directory / f"{stamp}-{counter}"
        counter += 1
    return candidate


def resolve_target(pid):
    if pid is not None:
        if not Path(f"/proc/{pid}").is_dir():
            raise FlameError(f"no process with pid {pid}")
    else:
        running = lab_ctl_helper().running_emulators()
        if not running:
            raise FlameError("no running eglantine or eden-cli process found; start one or pass --pid")
        if len(running) > 1:
            listing = ", ".join(f"{item[0]} ({item[1]})" for item in running)
            raise FlameError(f"several emulator processes are running: {listing}; pass --pid")
        pid = running[0][0]
    try:
        binary = os.readlink(f"/proc/{pid}/exe")
    except OSError as error:
        raise FlameError(f"cannot read executable of pid {pid}: {error}") from error
    if binary.endswith(" (deleted)"):
        binary = binary[:-10]
    if not Path(binary).is_file():
        raise FlameError(f"executable {binary} is missing; rebuild and restart the process")
    return int(pid), binary


def git_commit():
    try:
        result = subprocess.run(
            ["git", "rev-parse", "HEAD"], cwd=str(ROOT), capture_output=True,
            text=True, timeout=5, check=False)
    except (OSError, subprocess.SubprocessError):
        return None
    if result.returncode != 0:
        return None
    commit = result.stdout.strip()
    return commit or None


def read_perf_cpu(pid):
    stat = read_proc_stat_file(f"/proc/{pid}/stat")
    return None if stat is None else stat["cpu_seconds"]


def stop_perf_process(proc, last_cpu):
    if proc.poll() is None:
        try:
            proc.send_signal(signal.SIGINT)
        except (OSError, ProcessLookupError):
            pass
        stop_deadline = time.monotonic() + 8.0
        while proc.poll() is None and time.monotonic() < stop_deadline:
            cpu = read_perf_cpu(proc.pid)
            if cpu is not None:
                last_cpu = cpu
            time.sleep(0.01)
        if proc.poll() is None:
            proc.kill()
    try:
        stderr = proc.stderr.read() if proc.stderr is not None else ""
        returncode = proc.wait(timeout=5)
    except (OSError, subprocess.SubprocessError):
        stderr = ""
        returncode = proc.wait()
    return last_cpu, stderr or "", returncode


def wait_perf_record(proc, seconds, on_stop=None):
    start = time.monotonic()
    deadline = start + seconds
    last_cpu = 0.0
    timed_out = False
    interrupted = False
    stopped_at = None
    try:
        while True:
            returncode = proc.poll()
            cpu = read_perf_cpu(proc.pid)
            if cpu is not None:
                last_cpu = cpu
            if returncode is not None:
                stopped_at = time.monotonic()
                break
            now = time.monotonic()
            if now >= deadline:
                timed_out = True
                stopped_at = now
                break
            time.sleep(0.02)
    except KeyboardInterrupt:
        interrupted = True
        stopped_at = time.monotonic()
    after_capture = on_stop() if on_stop is not None else None
    last_cpu, stderr, returncode = stop_perf_process(proc, last_cpu)
    ended = stopped_at if stopped_at is not None else time.monotonic()
    return {
        "wall_seconds": max(0.0, ended - start),
        "perf_cpu_seconds": last_cpu,
        "stderr": stderr,
        "returncode": returncode,
        "timed_out": timed_out,
        "interrupted": interrupted,
        "after_capture": after_capture,
    }


def count_lost_samples(perf_data, runner=None):
    command = [
        "perf", "script", "-i", str(perf_data), "--show-lost-events",
        "-F", "comm,tid,time,period", "-G",
    ]
    run = runner or (lambda cmd: subprocess.run(
        cmd, capture_output=True, text=True, check=False))
    try:
        completed = run(command)
    except (OSError, subprocess.SubprocessError):
        return None
    if getattr(completed, "returncode", 1) != 0:
        return None
    total = 0
    for line in (getattr(completed, "stdout", "") or "").splitlines():
        if "PERF_RECORD_LOST" not in line:
            continue
        fields = line.rsplit(None, 1)
        if fields and fields[-1].isdigit():
            total += int(fields[-1])
    return total


def run_record(args):
    pid, binary = resolve_target(args.pid)
    try:
        elf = parse_elf(binary)
    except FlameError as error:
        print(f"flame: {error}", file=sys.stderr)
        return 1
    if not elf.has_debug_line and not args.any_build:
        print(
            f"flame: {binary} has no line tables (.debug_line), so it is not the "
            "frame-pointer profiling build.\n",
            file=sys.stderr)
        print(build_instructions(), file=sys.stderr)
        return 1
    seconds = float(args.seconds)
    if seconds <= 0:
        print("flame: --seconds must be positive", file=sys.stderr)
        return 1
    rate = int(args.rate)
    if rate <= 0:
        print("flame: --rate must be positive", file=sys.stderr)
        return 1
    out = Path(args.out).expanduser() if args.out else default_output_dir()
    out.mkdir(parents=True, exist_ok=True)
    perf_data = out / "perf.data"
    warnings = []
    if args.any_build and not elf.has_debug_line:
        warnings.append(
            "recorded with --any-build on a binary without .debug_line: module attribution is poor")
        print(
            "flame: warning: binary has no line tables; recording anyway because of --any-build",
            file=sys.stderr)
    if elf.build_id is None:
        warnings.append("binary has no build id")
    status_before = query_debug_status()
    before = snapshot_target(pid)
    command = [
        "perf", "record", "-p", str(pid), "-e", "cycles:u", "-F", str(rate),
        "--user-callchains", "-g", "-o", str(perf_data), f"--max-size={args.max_size}",
    ]
    children_before = resource.getrusage(resource.RUSAGE_CHILDREN)
    try:
        proc = subprocess.Popen(
            command, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
    except OSError as error:
        print(f"flame: cannot start perf: {error}", file=sys.stderr)
        return 1
    result = wait_perf_record(proc, seconds, on_stop=lambda: snapshot_target(pid))
    children_after = resource.getrusage(resource.RUSAGE_CHILDREN)
    perf_cpu = max(
        float(result.get("perf_cpu_seconds") or 0.0),
        (children_after.ru_utime + children_after.ru_stime)
        - (children_before.ru_utime + children_before.ru_stime))
    result["perf_cpu_seconds"] = perf_cpu
    interrupted = bool(result.get("interrupted"))
    after = result.get("after_capture") or snapshot_target(pid)
    if after.get("process") is None:
        warnings.append("target exited before the end snapshot; thread busy percentages are incomplete")
    status_after = query_debug_status()
    stderr = result["stderr"]
    size_limit_hit = "size limit reached" in stderr.lower()
    if result["returncode"] not in (0, None) and not perf_data.exists():
        print(f"flame: perf record failed: {stderr.strip()}", file=sys.stderr)
        return 1
    if not perf_data.exists() or perf_data.stat().st_size == 0:
        print(f"flame: perf did not write {perf_data}: {stderr.strip()}", file=sys.stderr)
        return 1
    if size_limit_hit:
        warnings.append(f"perf.data reached the size limit {args.max_size}; recording ended early")
    if interrupted:
        warnings.append("recording ended early by Ctrl+C")
    wall_seconds = result["wall_seconds"]
    snapshot_before_mono = before.get("monotonic")
    snapshot_after_mono = after.get("monotonic")
    snapshot_seconds = None
    if snapshot_before_mono is not None and snapshot_after_mono is not None:
        snapshot_seconds = max(0.0, snapshot_after_mono - snapshot_before_mono)
    if not snapshot_seconds:
        snapshot_seconds = wall_seconds
    status_before_mono = status_before.get("monotonic")
    status_after_mono = status_after.get("monotonic")
    status_seconds = None
    if status_before_mono is not None and status_after_mono is not None:
        status_seconds = max(0.0, status_after_mono - status_before_mono)
    threads = merge_thread_stats(before, after, snapshot_seconds)
    process = process_cpu_delta(before, after, snapshot_seconds)
    lost = count_lost_samples(perf_data)
    if lost is None:
        warnings.append("could not read lost sample count from perf.data")
    presents_before = status_before.get("presents")
    presents_after = status_after.get("presents")
    presents = None
    if isinstance(presents_before, int) and isinstance(presents_after, int) \
            and presents_after >= presents_before:
        presents = presents_after - presents_before
    debug_server = {
        "available": bool(status_before.get("available") or status_after.get("available")),
        "presents_before": presents_before,
        "presents_after": presents_after,
        "presents": presents,
        "graphics_path_before": status_before.get("graphics_path"),
        "graphics_path_after": status_after.get("graphics_path"),
        "note": status_after.get("note") if not status_after.get("available")
        else status_before.get("note"),
    }
    if not debug_server["available"]:
        debug_server["note"] = status_after.get("note") or status_before.get("note")
    meta = {
        "version": 1,
        "recorded_at": datetime.datetime.now().isoformat(timespec="seconds"),
        "wall_seconds": wall_seconds,
        "rate": rate,
        "pid": pid,
        "binary": binary,
        "build_id": elf.build_id,
        "has_line_tables": elf.has_debug_line,
        "any_build": bool(args.any_build),
        "repo_root": str(ROOT),
        "git_commit": git_commit(),
        "perf_cpu_seconds": result["perf_cpu_seconds"],
        "lost_samples": lost,
        "max_size": args.max_size,
        "size_limit_hit": size_limit_hit,
        "interrupted": bool(interrupted),
        "timing": {
            "snapshot_before_monotonic": snapshot_before_mono,
            "snapshot_after_monotonic": snapshot_after_mono,
            "snapshot_seconds": snapshot_seconds,
            "status_before_monotonic": status_before_mono,
            "status_after_monotonic": status_after_mono,
            "status_seconds": status_seconds,
        },
        "process": process,
        "threads": threads,
        "debug_server": debug_server,
        "warnings": warnings,
    }
    (out / "meta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {out}")
    print(f"binary: {binary}")
    print(f"wall: {wall_seconds:.2f} s, rate: {rate} Hz, lost samples: {lost}")
    cpu_text = (
        f"{process['cpu_seconds']:.2f} s" if process["cpu_seconds"] is not None else "unavailable")
    print(f"process CPU: {cpu_text}, perf CPU: {result['perf_cpu_seconds']:.2f} s")
    if debug_server["available"]:
        presents_text = presents if presents is not None else "unavailable"
        print(f"presents: {presents_text}")
    else:
        print(f"presents: unavailable ({debug_server['note']})")
    if size_limit_hit:
        print(f"warning: perf.data hit the size limit {args.max_size}")
    print(f"next: python3 -I tools/nx2/flame.py report {out}")
    return 0


def perf_script_error(perf_data, stderr):
    detail = (stderr or "").strip()
    return (
        f"cannot read {perf_data}: perf.data is missing, empty, truncated or not a valid "
        f"perf.data file ({detail or 'no detail'})")


def read_perf_script(perf_data, runner=None):
    path = Path(perf_data)
    if not path.exists():
        raise FlameError(f"cannot read {path}: perf.data is missing or truncated")
    if path.stat().st_size == 0:
        raise FlameError(f"cannot read {path}: perf.data is empty or truncated")
    command = [
        "perf", "script", "-i", str(path), "--no-inline", "--show-lost-events",
        "-F", "comm,tid,time,period,ip,sym,symoff,dso,dsoff",
    ]
    run = runner or (lambda cmd: subprocess.run(
        cmd, capture_output=True, text=True, check=False))
    try:
        completed = run(command)
    except (OSError, subprocess.SubprocessError) as error:
        raise FlameError(f"cannot run perf script: {error}") from error
    returncode = getattr(completed, "returncode", 0)
    stdout = getattr(completed, "stdout", "") or ""
    stderr = getattr(completed, "stderr", "") or ""
    if returncode != 0:
        raise FlameError(perf_script_error(path, stderr or stdout))
    lowered = stderr.lower()
    if "truncated" in lowered or "incomplete" in lowered:
        raise FlameError(perf_script_error(path, stderr))
    return stdout


def parse_perf_script(text):
    samples = []
    lost = 0
    guest_ranges = []
    current = None
    for raw_line in text.splitlines():
        line = raw_line.rstrip("\r\n")
        if not line.strip():
            if current is not None:
                samples.append(RawSample(current["comm"], current["tid"], current["time"],
                                         current["period"], tuple(current["frames"])))
                current = None
            continue
        if line[0].isspace():
            if current is None:
                continue
            frame = parse_perf_frame(line)
            if frame is not None:
                current["frames"].append(frame)
            continue
        if current is not None:
            samples.append(RawSample(current["comm"], current["tid"], current["time"],
                                     current["period"], tuple(current["frames"])))
            current = None
        match = re.match(r"^(.*?)\s+(\d+)\s+(\d+\.\d+):\s*(.*)$", line)
        if not match:
            continue
        comm = match.group(1).strip()
        tid = int(match.group(2))
        timestamp = float(match.group(3))
        rest = match.group(4).strip()
        if rest.startswith("PERF_RECORD_LOST"):
            numbers = re.search(r"lost\s+(\d+)", rest)
            if numbers:
                lost += int(numbers.group(1))
            continue
        if rest.startswith("PERF_RECORD_MMAP2"):
            entry = parse_mmap_event(rest)
            if entry is not None:
                guest_ranges.append(entry)
            continue
        if rest.startswith("PERF_RECORD_"):
            continue
        period = 1
        if rest:
            token = rest.split()[0]
            if token.isdigit():
                period = int(token)
        current = {"comm": comm, "tid": tid, "time": timestamp, "period": period, "frames": []}
    if current is not None:
        samples.append(RawSample(current["comm"], current["tid"], current["time"],
                                 current["period"], tuple(current["frames"])))
    return ParsedScript(samples, lost, guest_ranges)


def parse_perf_frame(line):
    text = line.strip()
    match = re.match(r"^([0-9a-fA-F]+)\s+(.*)$", text)
    if not match:
        return None
    ip = int(match.group(1), 16)
    rest = match.group(2)
    open_paren = rest.rfind(" (")
    if open_paren < 0:
        return None
    sym_part = rest[:open_paren].strip()
    dso_part = rest[open_paren + 2:].strip()
    if dso_part.endswith(")"):
        dso_part = dso_part[:-1]
    if dso_part == "inlined":
        return None
    dsoff = None
    dso_match = re.match(r"^(.*)\+0x([0-9a-fA-F]+)$", dso_part)
    if dso_match:
        dso_part = dso_match.group(1)
        dsoff = int(dso_match.group(2), 16)
    symoff = 0
    sym = sym_part
    sym_match = re.match(r"^(.*)\+0x([0-9a-fA-F]+)$", sym_part)
    if sym_match:
        sym = sym_match.group(1)
        symoff = int(sym_match.group(2), 16)
    return PerfFrame(ip, sym.strip(), symoff, dso_part.strip(), dsoff)


def parse_mmap_event(rest):
    match = re.match(
        r"PERF_RECORD_MMAP2\s+\d+/\d+:\s+\[(0x[0-9a-fA-F]+)\((0x[0-9a-fA-F]+)\)[^\]]*\]:\s*(\S+)\s*(.*)$",
        rest)
    if not match:
        return None
    start = int(match.group(1), 16)
    size = int(match.group(2), 16)
    perms = match.group(3)
    name = match.group(4).strip()
    if "x" not in perms:
        return None
    if name == "//anon" or name.startswith("/memfd:") or name == "[anon]":
        return (start, start + size, name)
    return None


def find_symbolizer():
    path = shutil.which("llvm-symbolizer")
    if path:
        return path
    for candidate in ("/usr/bin/llvm-symbolizer", "/usr/local/bin/llvm-symbolizer"):
        if Path(candidate).is_file():
            return candidate
    raise FlameError("llvm-symbolizer not found; install LLVM or add llvm-symbolizer to PATH")


def symbolize_addresses(binary, addresses, symbolizer=None):
    if not addresses:
        return {}
    tool = symbolizer or find_symbolizer()
    command = [
        tool, f"--obj={binary}", "--inlines", "--demangle", "--output-style=JSON",
    ]
    text = "\n".join(hex(address) for address in addresses) + "\n"
    try:
        completed = subprocess.run(
            command, input=text, capture_output=True, text=True, check=False, timeout=600)
    except (OSError, subprocess.SubprocessError) as error:
        raise FlameError(f"llvm-symbolizer failed: {error}") from error
    if completed.returncode != 0 and not completed.stdout.strip():
        raise FlameError(
            f"llvm-symbolizer failed on {binary}: {completed.stderr.strip()}")
    result = {}
    lines = [line for line in completed.stdout.splitlines() if line.strip()]
    parsed = []
    for line in lines:
        try:
            payload = json.loads(line)
        except ValueError:
            continue
        parsed.append(payload)
    for index, address in enumerate(addresses):
        payload = parsed[index] if index < len(parsed) else None
        if payload is None:
            for candidate in parsed:
                try:
                    if int(candidate.get("Address", "0"), 16) == address:
                        payload = candidate
                        break
                except (TypeError, ValueError):
                    continue
        if payload is None:
            result[address] = []
            continue
        frames = []
        for item in payload.get("Symbol") or []:
            function = str(item.get("FunctionName") or "").strip()
            filename = str(item.get("FileName") or "").strip()
            if function in ("?", "??"):
                function = ""
            if filename in ("?", "??"):
                filename = ""
            if not function and not filename:
                continue
            frames.append((function, filename))
        result[address] = frames
    return result


def is_binary_dso(dso, binary):
    if not binary:
        return False
    clean = normalize_dso(dso)
    wanted = normalize_dso(binary)
    if clean == wanted:
        return True
    try:
        return os.path.realpath(clean) == os.path.realpath(wanted)
    except OSError:
        return False


def is_gpu_driver_dso(dso):
    base = basename_dso(dso)
    return any(base.startswith(prefix) for prefix in GPU_DRIVER_PREFIXES)


def is_video_decode_dso(dso):
    base = basename_dso(dso)
    return any(base.startswith(prefix) for prefix in VIDEO_DECODE_PREFIXES)


def is_guest_dso(dso):
    clean = normalize_dso(dso)
    if clean in ("//anon", "[anon]", "[JIT]"):
        return True
    if clean.startswith("/memfd:") or "/memfd:" in clean:
        return True
    if PERF_MAP_RE.search(clean):
        return True
    return False


def in_guest_range(ip, guest_ranges):
    for start, end, _name in guest_ranges:
        if start <= ip < end:
            return True
    return False


def dso_bucket(dso, ip=None, guest_ranges=()):
    clean = normalize_dso(dso)
    if is_guest_dso(clean) or (ip is not None and in_guest_range(ip, guest_ranges or ())):
        return SPECIAL_GUEST
    if clean in ("", "[unknown]") or clean.endswith("[unknown]"):
        return SPECIAL_UNKNOWN
    if is_gpu_driver_dso(clean):
        return SPECIAL_GPU
    if is_video_decode_dso(clean):
        return SPECIAL_VIDEO
    if clean in ("[vdso]", "[vsyscall]"):
        return SPECIAL_SYSTEM
    if clean.startswith("[") and clean.endswith("]"):
        return SPECIAL_UNKNOWN
    if "/" in clean or ".so" in clean.lower() or "\\" in clean:
        return SPECIAL_SYSTEM
    return SPECIAL_UNKNOWN


def classified_source_path(root, file_name):
    if not file_name:
        return None
    path = str(file_name).replace("\\", "/").strip()
    if not path or path in ("?", "??"):
        return None
    root_posix = Path(root).resolve().as_posix().rstrip("/")
    if path.startswith("/"):
        normalized = posixpath.normpath(path)
        if normalized.startswith(root_posix + "/"):
            return normalized[len(root_posix) + 1:]
        if normalized == root_posix:
            return ""
        return None
    normalized = posixpath.normpath(path)
    if normalized == ".." or normalized.startswith("../"):
        return None
    return normalized


def classify_source(root, modules, file_name):
    if not file_name:
        return SPECIAL_UNKNOWN
    helper = modules_helper()
    path = str(file_name).replace("\\", "/").strip()
    if not path or path in ("?", "??"):
        return SPECIAL_UNKNOWN
    normalized = posixpath.normpath(path) if path.startswith("/") else path
    if normalized == "/usr" or normalized.startswith("/usr/"):
        return SPECIAL_SYSTEM
    module = helper.module_for(root, path, modules=modules)
    if module is not None:
        return module["name"]
    relative = classified_source_path(root, path)
    if relative is None:
        return SPECIAL_THIRD
    if relative == "src" or relative.startswith("src/"):
        return BUCKET_ROOT
    return SPECIAL_THIRD


def classify_main_symbol(function, file_name, root, modules):
    base = frame_function_base(function)
    if not file_name and base in ("_init", "_fini"):
        return SPECIAL_SYSTEM
    return classify_source(root, modules, file_name)


def default_function_for_bucket(bucket):
    if bucket == SPECIAL_GUEST:
        return "[guest code]"
    return "[unknown]"


def frame_function_base(function):
    text = str(function or "").strip()
    if not text:
        return ""
    for index, char in enumerate(text):
        if char == "(" and index > 0:
            previous = text[index - 1]
            if previous.isalnum() or previous in (">", "_", "~"):
                depth = 0
                prefix = text[:index]
                if prefix.endswith("operator"):
                    continue
                return prefix
    return text


def frame_is_wait_function(frame, root):
    relative = classified_source_path(root, frame.file)
    if relative is None:
        return False
    base = frame_function_base(frame.function)
    for path, name in WAIT_FUNCTIONS:
        if relative != path:
            continue
        leaf = name.split("::")[-1]
        if base == name or base.endswith("::" + name) or base == leaf \
                or base.endswith("::" + leaf):
            return True
    return False


def symbol_query_address(vaddr, is_return):
    if is_return:
        return max(0, vaddr - 1)
    return vaddr


def charged_module_basic(frames, real_modules):
    if not frames:
        return SPECIAL_UNKNOWN
    innermost = frames[0].module
    has_video = False
    for frame in frames:
        bucket = frame.module
        if bucket == SPECIAL_VIDEO:
            has_video = True
        if bucket in real_modules:
            return bucket
        if bucket == SPECIAL_GUEST:
            return bucket
    if has_video:
        return SPECIAL_VIDEO
    return innermost


def classify_charged(frames, real_modules, root=None):
    would_be = charged_module_basic(frames, real_modules)
    if not frames:
        return SPECIAL_UNKNOWN, would_be
    root = Path(root or ROOT)
    for frame in frames:
        if frame_is_wait_function(frame, root):
            return SPECIAL_WAITING, would_be
        bucket = frame.module
        if bucket in real_modules:
            return bucket, None
        if bucket == SPECIAL_GUEST:
            return bucket, None
    return would_be, None


def charged_module(frames, real_modules, root=None):
    return classify_charged(frames, real_modules, root)[0]


def attribute_script(meta, parsed, root=None, modules=None, symbolizer=None, runner=None):
    root = Path(root or meta.get("repo_root") or ROOT)
    if modules is None:
        modules = load_modules_config(root)
    binary = meta.get("binary")
    if not binary or not Path(binary).is_file():
        raise FlameError(
            f"recorded binary not found: {binary}; keep the same build to symbolize and report")
    try:
        elf = parse_elf(binary)
    except FlameError:
        elf = None
    main_offsets = set()
    binary_cache = {}
    def frame_is_binary(dso):
        cached = binary_cache.get(dso)
        if cached is None:
            cached = is_binary_dso(dso, binary)
            binary_cache[dso] = cached
        return cached
    if elf is not None:
        for sample in parsed.samples:
            for index, frame in enumerate(sample.frames):
                if frame.dsoff is None or not frame_is_binary(frame.dso):
                    continue
                vaddr = elf.offset_to_vaddr(frame.dsoff)
                if vaddr is not None:
                    main_offsets.add(symbol_query_address(vaddr, index > 0))
    symbols = {}
    if main_offsets:
        if symbolizer is not None:
            symbols = symbolizer(binary, sorted(main_offsets))
        else:
            symbols = symbolize_addresses(binary, sorted(main_offsets))
    source_cache = {}
    class_cache = {}
    def source_bucket(function, filename):
        key = (function, filename)
        if key not in class_cache:
            class_cache[key] = classify_main_symbol(function, filename, root, modules)
        return class_cache[key]
    lookup_cache = {}
    attributed = []
    for sample in parsed.samples:
        frames = []
        for index, perd in enumerate(sample.frames):
            if elf is not None and perd.dsoff is not None and frame_is_binary(perd.dso):
                vaddr = elf.offset_to_vaddr(perd.dsoff)
                is_return = index > 0
                if vaddr is None:
                    frames.append(Frame(perd.sym or "[unknown]", SPECIAL_UNKNOWN))
                    continue
                key = (vaddr, is_return)
                if key not in lookup_cache:
                    query = symbol_query_address(vaddr, is_return)
                    lookup_cache[key] = symbols.get(query)
                entries = lookup_cache[key]
                if entries:
                    for function, filename in entries:
                        name = function or perd.sym or "[unknown]"
                        frames.append(Frame(name, source_bucket(function, filename), filename))
                    continue
                frames.append(Frame(perd.sym or "[unknown]", SPECIAL_UNKNOWN))
                continue
            bucket = dso_bucket(perd.dso, perd.ip, parsed.guest_ranges)
            name = perd.sym if perd.sym and perd.sym != "[unknown]" else \
                default_function_for_bucket(bucket)
            frames.append(Frame(name, bucket))
        weight = sample.period if sample.period and sample.period > 0 else 1
        attributed.append(Sample(sample.comm, sample.tid, weight, tuple(frames), sample.time))
    return attributed, modules


def meta_sources(meta):
    debug = meta.get("debug_server") or {}
    threads = meta.get("threads") or []
    return {
        "binary": meta.get("binary"),
        "build_id": meta.get("build_id"),
        "git_commit": meta.get("git_commit"),
        "rate": meta.get("rate"),
        "has_line_tables": meta.get("has_line_tables"),
        "any_build": meta.get("any_build"),
        "frames": debug.get("presents"),
        "graphics_path": debug.get("graphics_path_after") or debug.get("graphics_path_before"),
        "lost_samples": meta.get("lost_samples"),
        "size_limit_hit": meta.get("size_limit_hit"),
        "wall_seconds": meta.get("wall_seconds"),
        "threads": threads,
    }


def thread_group_for(comm):
    display = str(comm or "").strip()[:THREAD_COMM_LIMIT]
    return display, thread_base_name(display)


def thread_group_map(meta, samples):
    meta_comms = {}
    for entry in meta.get("threads") or []:
        tid = entry.get("tid")
        if tid is not None and entry.get("comm"):
            meta_comms[int(tid)] = str(entry["comm"])[:THREAD_COMM_LIMIT]
    sample_comms = {}
    for sample in samples:
        if sample.comm:
            sample_comms.setdefault(sample.tid, str(sample.comm)[:THREAD_COMM_LIMIT])
    group_by_tid = {}
    for tid in set(meta_comms) | set(sample_comms):
        comm = meta_comms.get(tid) or sample_comms.get(tid) or "thread"
        group_by_tid[tid] = thread_group_for(comm)[1]
    return group_by_tid


def meta_cpu_seconds(meta, threads):
    process = meta.get("process") or {}
    if process.get("cpu_seconds") is not None:
        return float(process["cpu_seconds"])
    values = [entry.get("cpu_seconds") for entry in threads if entry.get("cpu_seconds") is not None]
    if values:
        return float(sum(values))
    return 0.0


def meta_timing(meta):
    wall = float(meta.get("wall_seconds") or 0.0)
    timing = meta.get("timing") or {}
    snapshot = timing.get("snapshot_seconds")
    status = timing.get("status_seconds")
    if not isinstance(snapshot, (int, float)) or isinstance(snapshot, bool) or snapshot <= 0:
        snapshot = wall
    if not isinstance(status, (int, float)) or isinstance(status, bool) or status <= 0:
        status = wall
    return {"wall_seconds": wall, "snapshot_seconds": float(snapshot),
            "status_seconds": float(status)}


def thread_utime_stime(entry):
    cpu = entry.get("cpu_seconds")
    if cpu is None:
        return None, None
    ticks = float(clock_ticks())
    ub, ua = entry.get("utime_before"), entry.get("utime_after")
    sb, sa = entry.get("stime_before"), entry.get("stime_after")
    if ua is not None or ub is not None:
        utime = max(0.0, ((ua or 0) - (ub or 0)) / ticks)
        stime = max(0.0, ((sa or 0) - (sb or 0)) / ticks)
        if utime + stime > 0 or cpu <= 0:
            return utime, stime
    return max(0.0, float(cpu)), 0.0


def block_stdev(values):
    if not values or len(values) < 2:
        return None
    mean = sum(values) / len(values)
    variance = sum((value - mean) ** 2 for value in values) / (len(values) - 1)
    return math.sqrt(max(0.0, variance))


def allocate_thread_records(meta, samples):
    total_weight = 0.0
    total_samples = 0
    sample_comm_by_tid = {}
    samples_by_tid = defaultdict(list)
    for index, sample in enumerate(samples):
        weight = float(sample.weight) if sample.weight and sample.weight > 0 else 1.0
        total_weight += weight
        total_samples += 1
        if sample.comm:
            sample_comm_by_tid.setdefault(sample.tid, str(sample.comm)[:THREAD_COMM_LIMIT])
        samples_by_tid[sample.tid].append((index, sample, weight))
    meta_comm_by_tid = {}
    for entry in meta.get("threads") or []:
        tid_raw = entry.get("tid")
        if tid_raw is not None and entry.get("comm"):
            meta_comm_by_tid[int(tid_raw)] = str(entry["comm"])[:THREAD_COMM_LIMIT]
    records = {}
    for entry in meta.get("threads") or []:
        tid_raw = entry.get("tid")
        if tid_raw is None or entry.get("cpu_seconds") is None:
            continue
        tid = int(tid_raw)
        utime, stime = thread_utime_stime(entry)
        if utime is None:
            continue
        comm = thread_comm(entry, sample_comm_by_tid.get(tid, "thread"))
        sample_list = samples_by_tid.get(tid, [])
        records[tid] = {
            "tid": tid,
            "comm": comm,
            "utime": utime,
            "stime": stime,
            "total": utime + stime,
            "ghost": False,
            "samples": sample_list,
            "weight": sum(weight for _, _, weight in sample_list),
            "sample_count": len(sample_list),
            "group": thread_group_for(comm)[1],
        }
    process = meta.get("process") or {}
    process_cpu_raw = process.get("cpu_seconds")
    known_sum = sum(record["total"] for record in records.values())
    process_total = float(process_cpu_raw) if process_cpu_raw is not None else known_sum
    if known_sum > process_total and known_sum > 0:
        scale = max(0.0, process_total) / known_sum
        for record in records.values():
            record["utime"] *= scale
            record["stime"] *= scale
            record["total"] *= scale
        known_sum = sum(record["total"] for record in records.values())
    remainder = max(0.0, process_total - known_sum)
    ghost_tids = [tid for tid in samples_by_tid if tid not in records]
    ghost_weight_by_tid = {
        tid: sum(weight for _, _, weight in samples_by_tid[tid]) for tid in ghost_tids
    }
    ghost_weight = sum(ghost_weight_by_tid.values())
    remainder_unattributed = remainder
    if ghost_tids:
        if ghost_weight > 0 and remainder > 0:
            remainder_unattributed = 0.0
        for tid in ghost_tids:
            alloc = remainder * ghost_weight_by_tid[tid] / ghost_weight \
                if ghost_weight > 0 and remainder > 0 else 0.0
            comm = meta_comm_by_tid.get(tid) or sample_comm_by_tid.get(tid, "thread")
            sample_list = samples_by_tid[tid]
            records[tid] = {
                "tid": tid,
                "comm": comm,
                "utime": alloc,
                "stime": 0.0,
                "total": alloc,
                "ghost": True,
                "samples": sample_list,
                "weight": ghost_weight_by_tid[tid],
                "sample_count": len(sample_list),
                "group": thread_group_for(comm)[1],
            }
    if remainder_unattributed > 0:
        records["remainder"] = {
            "tid": "remainder",
            "comm": "(remainder)",
            "utime": remainder_unattributed,
            "stime": 0.0,
            "total": remainder_unattributed,
            "ghost": True,
            "samples": [],
            "weight": 0.0,
            "sample_count": 0,
            "group": "(remainder)",
        }
    return records, total_weight, total_samples, known_sum, process_total


def build_summary(meta, samples, lost=0, warnings=None, root=None, modules=None):
    root = Path(root or meta.get("repo_root") or ROOT)
    if modules is None:
        modules = load_modules_config(root)
    real_modules = {module["name"] for module in (modules or [])}
    warning_list = list(warnings or []) + list(meta.get("warnings") or [])
    if meta.get("any_build") and not meta.get("has_line_tables"):
        warning_list.append(
            "recorded with --any-build on a binary without .debug_line: module attribution is poor")
    if meta.get("size_limit_hit"):
        warning_list.append(
            f"perf.data reached the size limit {meta.get('max_size', DEFAULT_MAX_SIZE)}; "
            "recording ended early")
    if lost and lost > 0:
        warning_list.append(f"{lost} samples lost in perf.data; results are approximate")
    if meta.get("interrupted"):
        warning_list.append("recording ended early by Ctrl+C")
    if meta.get("lost_samples") is None and lost is None:
        warning_list.append("lost sample count is unavailable")
    seen = set()
    deduped = []
    for item in warning_list:
        if item not in seen:
            seen.add(item)
            deduped.append(item)
    warning_list = deduped
    timing = meta_timing(meta)
    wall = timing["wall_seconds"]
    snapshot_seconds = timing["snapshot_seconds"]
    status_seconds = timing["status_seconds"]
    debug = meta.get("debug_server") or {}
    frames = debug.get("presents")
    if not isinstance(frames, int) or isinstance(frames, bool):
        frames = None
    process = meta.get("process") or {}
    records, total_weight, total_samples, known_sum, process_total = \
        allocate_thread_records(meta, samples)
    total_cpu = sum(record["total"] for record in records.values())
    if total_cpu <= 0 and process_total > 0:
        total_cpu = process_total
    timestamps = [sample.time for sample in samples
                  if isinstance(sample.time, (int, float))]
    use_blocks = bool(timestamps) and max(timestamps) > min(timestamps)
    time_min = min(timestamps) if timestamps else 0.0
    time_span = (max(timestamps) - time_min) if timestamps else 0.0
    block_totals = [0.0] * BLOCK_COUNT
    block_modules = defaultdict(lambda: {
        "charged": [0.0] * BLOCK_COUNT, "self": [0.0] * BLOCK_COUNT,
    })
    block_threads = defaultdict(lambda: [0.0] * BLOCK_COUNT)

    def block_index(timestamp):
        if not use_blocks or timestamp is None or time_span <= 0:
            return 0
        index = int((float(timestamp) - time_min) / time_span * BLOCK_COUNT)
        return max(0, min(BLOCK_COUNT - 1, index))

    def add_module_time(bucket, kind, seconds, sample_count=0):
        stats = module_stats[bucket]
        stats[kind + "_seconds"] += seconds
        stats[kind + "_samples"] += sample_count

    def add_block_time(bucket, kind, seconds, block):
        if use_blocks:
            block_modules[bucket][kind][block] += seconds

    module_stats = defaultdict(lambda: {
        "charged_seconds": 0.0, "self_seconds": 0.0,
        "charged_samples": 0, "self_samples": 0,
    })
    waiting_seconds = 0.0
    waiting_by_bucket = defaultdict(lambda: {"seconds": 0.0, "samples": 0})
    thread_stats = defaultdict(lambda: {
        "charged": defaultdict(float),
        "self": defaultdict(float),
        "charged_samples": Counter(),
        "self_samples": Counter(),
        "samples": 0,
        "weight": 0.0,
    })
    record_infos = []
    for record in records.values():
        group = record["group"]
        sample_list = record["samples"]
        utime = record["utime"]
        stime = record["stime"]
        record_waiting = 0.0
        group_stats = thread_stats[group]
        if sample_list and record["weight"] > 0:
            weight_sum = record["weight"]
            for sample_index, sample, weight in sample_list:
                user_seconds = utime * weight / weight_sum
                kernel_seconds = stime * weight / weight_sum
                self_bucket = sample.frames[0].module if sample.frames else SPECIAL_UNKNOWN
                charged_bucket, would_be = classify_charged(sample.frames, real_modules, root)
                add_module_time(charged_bucket, "charged", user_seconds, 1)
                add_module_time(self_bucket, "self", user_seconds, 1)
                add_module_time(SPECIAL_KERNEL, "charged", kernel_seconds, 0)
                add_module_time(SPECIAL_KERNEL, "self", kernel_seconds, 0)
                group_stats["charged"][charged_bucket] += user_seconds
                group_stats["self"][self_bucket] += user_seconds
                group_stats["charged"][SPECIAL_KERNEL] += kernel_seconds
                group_stats["self"][SPECIAL_KERNEL] += kernel_seconds
                group_stats["charged_samples"][charged_bucket] += 1
                group_stats["self_samples"][self_bucket] += 1
                group_stats["samples"] += 1
                group_stats["weight"] += weight
                if charged_bucket == SPECIAL_WAITING:
                    waiting_seconds += user_seconds
                    record_waiting += user_seconds
                    would = would_be or SPECIAL_UNKNOWN
                    waiting_by_bucket[would]["seconds"] += user_seconds
                    waiting_by_bucket[would]["samples"] += 1
                block = block_index(sample.time)
                if use_blocks:
                    block_totals[block] += user_seconds + kernel_seconds
                    block_modules[charged_bucket]["charged"][block] += user_seconds
                    block_modules[self_bucket]["self"][block] += user_seconds
                    block_modules[SPECIAL_KERNEL]["charged"][block] += kernel_seconds
                    block_modules[SPECIAL_KERNEL]["self"][block] += kernel_seconds
                    block_threads[group][block] += user_seconds + kernel_seconds
        else:
            if utime > 0:
                add_module_time(SPECIAL_UNKNOWN, "charged", utime, 0)
                add_module_time(SPECIAL_UNKNOWN, "self", utime, 0)
                group_stats["charged"][SPECIAL_UNKNOWN] += utime
                group_stats["self"][SPECIAL_UNKNOWN] += utime
            if stime > 0:
                add_module_time(SPECIAL_KERNEL, "charged", stime, 0)
                add_module_time(SPECIAL_KERNEL, "self", stime, 0)
                group_stats["charged"][SPECIAL_KERNEL] += stime
                group_stats["self"][SPECIAL_KERNEL] += stime
            if use_blocks:
                for block in range(BLOCK_COUNT):
                    share_u = utime / BLOCK_COUNT
                    share_s = stime / BLOCK_COUNT
                    block_totals[block] += share_u + share_s
                    if share_u > 0:
                        block_modules[SPECIAL_UNKNOWN]["charged"][block] += share_u
                        block_modules[SPECIAL_UNKNOWN]["self"][block] += share_u
                    if share_s > 0:
                        block_modules[SPECIAL_KERNEL]["charged"][block] += share_s
                        block_modules[SPECIAL_KERNEL]["self"][block] += share_s
                    block_threads[group][block] += share_u + share_s
        busy_pct = 100.0 * record["total"] / snapshot_seconds if snapshot_seconds > 0 else 0.0
        waiting_pct = 100.0 * record_waiting / snapshot_seconds if snapshot_seconds > 0 else 0.0
        record_infos.append({
            "record": record,
            "waiting_seconds": record_waiting,
            "busy_pct": busy_pct,
            "waiting_pct": waiting_pct,
        })
    if use_blocks and sum(block_totals) <= 0:
        use_blocks = False
    blocks = None
    if use_blocks:
        blocks = {"count": BLOCK_COUNT, "totals": block_totals, "modules": {}, "threads": {}}
        for name, data in block_modules.items():
            blocks["modules"][name] = {
                kind: [
                    (data[kind][block] / block_totals[block]) if block_totals[block] > 0 else 0.0
                    for block in range(BLOCK_COUNT)
                ]
                for kind in ("charged", "self")
            }
        for group, values in block_threads.items():
            blocks["threads"][group] = [
                (values[block] / block_totals[block]) if block_totals[block] > 0 else 0.0
                for block in range(BLOCK_COUNT)
            ]
    cpu_rate = total_cpu / snapshot_seconds if snapshot_seconds > 0 else 0.0
    cpu_ms_per_s = cpu_rate * 1000.0
    frame_rate = None
    if isinstance(frames, int) and frames > 0 and status_seconds > 0:
        frame_rate = frames / status_seconds
    ms_per_frame = None
    if frame_rate is not None and frame_rate > 0:
        ms_per_frame = cpu_rate / frame_rate * 1000.0
    if ms_per_frame is not None:
        metric_unit = "ms per frame"
        base_metric = ms_per_frame
    else:
        metric_unit = "CPU ms per second"
        base_metric = cpu_ms_per_s
    modules_list = []
    for name, stats in module_stats.items():
        charged_seconds = stats["charged_seconds"]
        self_seconds = stats["self_seconds"]
        if charged_seconds <= 0 and self_seconds <= 0 and total_cpu > 0:
            continue
        charged_share = charged_seconds / total_cpu if total_cpu > 0 else 0.0
        self_share = self_seconds / total_cpu if total_cpu > 0 else 0.0
        modules_list.append({
            "name": name,
            "special": name in SPECIAL_ORDER,
            "charged_seconds": charged_seconds,
            "self_seconds": self_seconds,
            "charged_pct": 100.0 * charged_share,
            "self_pct": 100.0 * self_share,
            "charged_ms": base_metric * charged_share,
            "self_ms": base_metric * self_share,
            "charged_samples": stats["charged_samples"],
            "self_samples": stats["self_samples"],
        })
    project_modules = [item for item in modules_list if not item["special"]]
    project_modules.sort(key=lambda item: (
        -item["charged_seconds"], -item["self_seconds"], item["name"]))
    special_modules = [item for item in modules_list if item["special"]]
    order = {name: index for index, name in enumerate(SPECIAL_ORDER)}
    special_modules.sort(key=lambda item: (order.get(item["name"], len(SPECIAL_ORDER)),
                                          item["name"]))
    modules_list = project_modules + special_modules
    waiting_by_module = []
    for name, stats in waiting_by_bucket.items():
        seconds = stats["seconds"]
        share = seconds / total_cpu if total_cpu > 0 else 0.0
        waiting_by_module.append({
            "name": name,
            "seconds": seconds,
            "pct": 100.0 * share,
            "ms": base_metric * share,
            "samples": stats["samples"],
        })
    waiting_by_module.sort(key=lambda item: (-item["seconds"], item["name"]))
    waiting_share = waiting_seconds / total_cpu if total_cpu > 0 else 0.0
    group_records = defaultdict(list)
    for info in record_infos:
        group_records[info["record"]["group"]].append(info)
    thread_groups = []
    for group_name, infos in group_records.items():
        records_in_group = [info["record"] for info in infos]
        cpu_seconds = sum(record["total"] for record in records_in_group)
        sample_count = sum(record["sample_count"] for record in records_in_group)
        if cpu_seconds <= 0 and sample_count == 0:
            continue
        busy_sum = sum(info["busy_pct"] for info in infos)
        waiting_sum = sum(info["waiting_pct"] for info in infos)
        max_busy = max((info["busy_pct"] for info in infos), default=0.0)
        max_useful = max((info["busy_pct"] - info["waiting_pct"] for info in infos), default=0.0)
        stats = thread_stats[group_name]
        top = []
        for name, seconds in sorted(stats["charged"].items(),
                                    key=lambda item: (-item[1], item[0]))[:3]:
            local_share = seconds / cpu_seconds if cpu_seconds > 0 else 0.0
            global_share = seconds / total_cpu if total_cpu > 0 else 0.0
            top.append({
                "name": name,
                "charged_pct": 100.0 * local_share,
                "charged_ms": base_metric * global_share,
                "charged_seconds": seconds,
                "charged_samples": int(stats["charged_samples"].get(name, 0)),
            })
        waiting_group_seconds = sum(info["waiting_seconds"] for info in infos)
        thread_groups.append({
            "name": group_name,
            "count": len(records_in_group),
            "busy_pct": busy_sum,
            "waiting_pct": waiting_sum,
            "max_busy_pct": max_busy,
            "max_useful_pct": max_useful,
            "limiting": bool(max_useful >= LIMITING_BUSY),
            "cpu_seconds": cpu_seconds,
            "user_seconds": sum(record["utime"] for record in records_in_group),
            "kernel_seconds": sum(record["stime"] for record in records_in_group),
            "waiting_seconds": waiting_group_seconds,
            "samples": sample_count,
            "weight": sum(record["weight"] for record in records_in_group),
            "top": top,
        })
    thread_groups.sort(key=lambda item: (-item["busy_pct"], -item["weight"], item["name"]))
    summary = {
        "version": 1,
        "directory": str(meta.get("directory")) if meta.get("directory") else None,
        "meta": meta,
        "warnings": warning_list,
        "timing": {
            "wall_seconds": wall,
            "snapshot_seconds": snapshot_seconds,
            "status_seconds": status_seconds,
        },
        "samples": {
            "total": total_samples,
            "weight": total_weight,
            "lost": lost,
        },
        "cpu": {
            "total_seconds": total_cpu,
            "total_ms": total_cpu * 1000.0,
            "wall_seconds": wall,
            "snapshot_seconds": snapshot_seconds,
            "status_seconds": status_seconds,
            "cpu_rate": cpu_rate,
            "cpu_ms_per_s": cpu_ms_per_s,
            "frames": frames,
            "frame_rate": frame_rate,
            "ms_per_frame": ms_per_frame,
            "perf_cpu_seconds": meta.get("perf_cpu_seconds"),
            "process": process,
            "known_thread_seconds": known_sum,
            "remainder_seconds": max(0.0, process_total - known_sum),
        },
        "metric": metric_unit,
        "base_metric": base_metric,
        "modules": modules_list,
        "threads": thread_groups,
        "waiting": {
            "seconds": waiting_seconds,
            "pct": 100.0 * waiting_share,
            "ms": base_metric * waiting_share,
            "by_module": waiting_by_module,
        },
        "blocks": blocks,
        "debug_server": debug,
    }
    return summary


def analyze_directory(directory, runner=None, symbolizer=None):
    directory = Path(directory)
    meta_path = directory / "meta.json"
    if not meta_path.is_file():
        raise FlameError(f"no meta.json in {directory}; run record first")
    try:
        meta = json.loads(meta_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise FlameError(f"cannot read {meta_path}: {error}") from error
    meta = dict(meta)
    meta["directory"] = str(directory)
    text = read_perf_script(directory / "perf.data", runner=runner)
    parsed = parse_perf_script(text)
    attributed, modules = attribute_script(
        meta, parsed, root=meta.get("repo_root") or ROOT, symbolizer=symbolizer)
    summary = build_summary(
        meta, attributed, lost=parsed.lost, warnings=meta.get("warnings") or [],
        root=meta.get("repo_root") or ROOT, modules=modules)
    summary["directory"] = str(directory)
    return Analysis(summary, attributed, meta, summary["warnings"])


def format_seconds(value):
    if value is None:
        return "-"
    return f"{value:.2f} s"


def format_ms(value, digits=2):
    if value is None:
        return "-"
    if abs(value) >= 1000.0:
        return f"{value:.0f} ms"
    return f"{value:.{digits}f} ms"


def format_pct(value, digits=1):
    if value is None:
        return "-"
    return f"{value:.{digits}f}%"


def table_text(rows, headers, right_align=None):
    right_align = set(right_align or ())
    widths = [len(header) for header in headers]
    for row in rows:
        for index, cell in enumerate(row):
            widths[index] = max(widths[index], len(str(cell)))
    lines = []
    header_line = "  ".join(
        str(cell).rjust(widths[index]) if headers[index] in right_align
        else str(cell).ljust(widths[index])
        for index, cell in enumerate(headers))
    lines.append(header_line)
    lines.append("  ".join("-" * width for width in widths))
    for row in rows:
        lines.append("  ".join(
            str(cell).rjust(widths[index]) if headers[index] in right_align
            else str(cell).ljust(widths[index])
            for index, cell in enumerate(row)))
    return "\n".join(lines)


def report_text(summary, show_all=False):
    meta = summary.get("meta") or {}
    debug = meta.get("debug_server") or {}
    lines = []
    lines.append(f"flame report: {summary.get('directory') or meta.get('directory') or ''}".rstrip())
    binary = meta.get("binary") or "unknown binary"
    build_id = meta.get("build_id") or "no build id"
    commit = meta.get("git_commit") or "unknown commit"
    lines.append(f"binary: {binary} (build id {build_id}, commit {commit})")
    lines.append(
        f"wall: {format_seconds(meta.get('wall_seconds'))}, rate: {meta.get('rate')} Hz, "
        f"samples: {summary['samples']['total']}, lost: {summary['samples']['lost']}")
    lines.append(
        f"CPU: {format_seconds(summary['cpu']['total_seconds'])}, "
        f"perf: {format_seconds(meta.get('perf_cpu_seconds'))}")
    frames = summary["cpu"].get("frames")
    if isinstance(frames, int) and frames > 0:
        lines.append(
            f"presents: {frames} frames, {summary['cpu']['ms_per_frame']:.2f} CPU ms per frame")
    else:
        if debug.get("available"):
            lines.append("presents: no usable frame count from the debug server; using CPU ms/s")
        else:
            lines.append(
                f"presents: unavailable ({debug.get('note') or 'debug server did not answer'}); "
                "using CPU ms/s")
    if summary["base_metric"]:
        lines.append(f"metric: {summary['metric']} ({summary['base_metric']:.2f})")
    if summary.get("warnings"):
        lines.append("warnings:")
        for warning in summary["warnings"]:
            lines.append(f"  - {warning}")
    modules = summary.get("modules") or []
    if not modules:
        lines.append("no samples recorded")
    else:
        unit = summary["metric"]
        headers = ["module", "charged %", "self %", f"charged {unit}", f"self {unit}",
                   "charged samples"]
        project_rows = []
        special_rows = []
        hidden = 0
        for item in modules:
            if not show_all and max(item["charged_pct"], item["self_pct"]) < 0.05:
                hidden += 1
                continue
            row = [
                item["name"],
                f"{item['charged_pct']:.1f}%",
                f"{item['self_pct']:.1f}%",
                format_ms(item["charged_ms"]),
                format_ms(item["self_ms"]),
                str(item["charged_samples"]),
            ]
            if item.get("special"):
                special_rows.append(row)
            else:
                project_rows.append(row)
        lines.append("")
        lines.append("project modules:")
        if project_rows:
            lines.append(table_text(project_rows, headers, right_align=headers[1:]))
        else:
            lines.append("none shown")
        lines.append("")
        lines.append("special buckets:")
        if special_rows:
            lines.append(table_text(special_rows, headers, right_align=headers[1:]))
        else:
            lines.append("none shown")
        if hidden:
            lines.append(f"{hidden} more, --all shows them")
        waiting = summary.get("waiting") or {}
        by_module = waiting.get("by_module") or []
        if by_module:
            charged_to = ", ".join(f"{item['name']} {item['pct']:.1f}%" for item in by_module)
        else:
            charged_to = "none"
        lines.append(
            f"waiting (spin): {waiting.get('pct', 0.0):.1f}% of CPU "
            f"({format_ms(waiting.get('ms', 0.0))}) — would have been charged to: {charged_to}")
    threads = summary.get("threads") or []
    if threads:
        lines.append("")
        thread_rows = []
        hidden_threads = 0
        limiting_shown = False
        for item in threads:
            busy = item.get("busy_pct")
            if not show_all and (busy is None or busy < 1.0):
                hidden_threads += 1
                continue
            if item["limiting"]:
                limiting_shown = True
            name = item["name"]
            if item["count"] > 1:
                name = f"{name} x{item['count']}"
            if item["limiting"]:
                name = f"{name} *"
            top = ", ".join(
                f"{entry['name']} {entry['charged_pct']:.0f}%" for entry in item["top"])
            thread_rows.append([
                name,
                format_pct(busy),
                format_pct(item.get("waiting_pct", 0.0)),
                format_pct(item["max_busy_pct"]) if item["count"] > 1 else "",
                top,
            ])
        headers = ["thread", "busy %", "waiting %", "max busy %", "top modules (charged)"]
        lines.append(table_text(thread_rows, headers, right_align=headers[1:4]))
        if hidden_threads:
            lines.append(f"{hidden_threads} more, --all shows them")
        if limiting_shown:
            lines.append("")
            lines.append(
                "* busy minus waiting above about 85%: this thread looks busy enough to limit "
                "the frame. The busiest module does not automatically limit FPS; a frame waits "
                "for its slowest thread or the GPU, and waiting is not in this CPU recording.")
    else:
        lines.append("")
        lines.append("no thread CPU samples")
    return "\n".join(lines) + "\n"


def module_color(name):
    fixed = {
        SPECIAL_GUEST: "hsl(279, 62%, 47%)",
        SPECIAL_WAITING: "hsl(38, 85%, 42%)",
        SPECIAL_KERNEL: "hsl(355, 62%, 43%)",
        SPECIAL_GPU: "hsl(24, 78%, 46%)",
        SPECIAL_VIDEO: "hsl(202, 72%, 42%)",
        SPECIAL_SYSTEM: "hsl(210, 12%, 45%)",
        SPECIAL_THIRD: "hsl(172, 65%, 35%)",
        SPECIAL_UNKNOWN: "hsl(0, 0%, 50%)",
        BUCKET_ROOT: "hsl(48, 70%, 40%)",
        "other": "hsl(220, 12%, 35%)",
        "thread": "hsl(215, 40%, 42%)",
    }
    if name in fixed:
        return fixed[name]
    hue = zlib.crc32(str(name).encode("utf-8")) % 360
    return f"hsl({hue}, 62%, 45%)"


def escape_html(value):
    text = str(value)
    return (text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
            .replace('"', "&quot;").replace("'", "&#39;"))


def json_for_script(value):
    text = json.dumps(value, separators=(",", ":"), ensure_ascii=False)
    return (text.replace("&", "\\u0026").replace("<", "\\u003c").replace(">", "\\u003e")
            .replace("\u2028", "\\u2028").replace("\u2029", "\\u2029"))


class TreeNode:
    __slots__ = ("name", "module", "weight", "children")

    def __init__(self, name, module):
        self.name = name
        self.module = module
        self.weight = 0.0
        self.children = {}


def build_tree(meta, samples):
    records, _cycle_weight, _sample_count, _known, _process = \
        allocate_thread_records(meta, samples)
    roots = {}
    for record in records.values():
        if record["total"] <= 0 and record["sample_count"] == 0:
            continue
        group_name = record["group"]
        node = roots.get(group_name)
        if node is None:
            node = TreeNode(group_name, "thread")
            roots[group_name] = node
        node.weight += record["total"]
        sample_list = record["samples"]
        weight_sum = record["weight"]
        if sample_list and weight_sum > 0:
            for _index, sample, weight in sample_list:
                user_seconds = record["utime"] * weight / weight_sum
                if user_seconds <= 0:
                    continue
                chain = list(reversed(sample.frames)) if sample.frames else [
                    Frame("(no call stack)", SPECIAL_UNKNOWN)]
                current = node
                for frame in chain:
                    key = (frame.function, frame.module)
                    child = current.children.get(key)
                    if child is None:
                        child = TreeNode(frame.function, frame.module)
                        current.children[key] = child
                    child.weight += user_seconds
                    current = child
        elif record["utime"] > 0:
            key = ("(no samples)", SPECIAL_UNKNOWN)
            child = node.children.get(key)
            if child is None:
                child = TreeNode("(no samples)", SPECIAL_UNKNOWN)
                node.children[key] = child
            child.weight += record["utime"]
        if record["stime"] > 0:
            key = ("(kernel)", SPECIAL_KERNEL)
            child = node.children.get(key)
            if child is None:
                child = TreeNode("(kernel)", SPECIAL_KERNEL)
                node.children[key] = child
            child.weight += record["stime"]
    total_time = sum(node.weight for node in roots.values())
    return roots, total_time


def prune_into(node, total_weight, threshold):
    if not node.children:
        return 1
    kept = []
    other_weight = 0.0
    for child in node.children.values():
        if child.weight / total_weight < threshold:
            other_weight += child.weight
        else:
            kept.append(child)
    new_children = {}
    count = 1
    for child in sorted(kept, key=lambda item: (-item.weight, item.name)):
        count += prune_into(child, total_weight, threshold)
        new_children[(child.name, child.module)] = child
    if other_weight > 0:
        other = TreeNode("(other)", "other")
        other.weight = other_weight
        new_children[(other.name, other.module)] = other
        count += 1
    node.children = new_children
    return count


def clone_tree(node):
    copy = TreeNode(node.name, node.module)
    copy.weight = node.weight
    for child in node.children.values():
        clone = clone_tree(child)
        copy.children[(clone.name, clone.module)] = clone
    return copy


def prune_roots(roots, total_weight, threshold=MERGE_THRESHOLD, max_nodes=MAX_TREE_NODES):
    current_threshold = threshold
    best = None
    for _ in range(16):
        cloned = {name: clone_tree(node) for name, node in roots.items()}
        count = 0
        for root in cloned.values():
            count += prune_into(root, total_weight, current_threshold)
        best = (cloned, count)
        if count <= max_nodes:
            return cloned, count
        current_threshold *= 2.0
    return best


def node_to_list(node):
    return [
        node.name,
        node.module,
        node.weight,
        [node_to_list(child) for child in sorted(
            node.children.values(), key=lambda item: (-item.weight, item.name))],
    ]


def collect_tree_modules(roots):
    modules = set()
    stack = list(roots.values())
    while stack:
        node = stack.pop()
        modules.add(node.module)
        stack.extend(node.children.values())
    return modules


def render_html(summary, samples):
    roots, total_weight = build_tree(summary.get("meta") or {}, samples)
    roots, node_count = prune_roots(roots, total_weight, MERGE_THRESHOLD, MAX_TREE_NODES)
    sorted_roots = sorted(roots.values(), key=lambda item: (-item.weight, item.name))
    top_nodes = [node_to_list(node) for node in sorted_roots]
    all_modules = {item["name"] for item in summary.get("modules") or []}
    all_modules.update(collect_tree_modules(roots))
    all_modules.update(("thread", "other"))
    colors = {name: module_color(name) for name in sorted(all_modules)}
    payload = {
        "total_weight": total_weight,
        "total_cpu_ms": summary["cpu"]["total_ms"],
        "metric": summary["metric"],
        "base_metric": summary["base_metric"],
        "top": top_nodes,
        "colors": colors,
        "threads": summary.get("threads") or [],
    }
    bars = []

    def module_bar_rows(items):
        rows = []
        for item in items:
            color = module_color(item["name"])
            charged_width = max(0.0, min(100.0, item["charged_pct"]))
            self_width = max(0.0, min(100.0, item["self_pct"]))
            rows.append(
                "<div class=\"modrow\">"
                f"<div class=\"modname\"><span class=\"swatch\" style=\"background:{color}\"></span>"
                f"{escape_html(item['name'])}</div>"
                "<div class=\"barbox\">"
                f"<div class=\"bar charged\" style=\"width:{charged_width:.3f}%;background:{color}\" "
                f"title=\"charged {item['charged_pct']:.2f}% {format_ms(item['charged_ms'])}\"></div>"
                "</div>"
                f"<div class=\"num\">{item['charged_pct']:.1f}% {escape_html(format_ms(item['charged_ms']))}</div>"
                "<div class=\"barbox\">"
                f"<div class=\"bar self\" style=\"width:{self_width:.3f}%;background:{color}\" "
                f"title=\"self {item['self_pct']:.2f}% {format_ms(item['self_ms'])}\"></div>"
                "</div>"
                f"<div class=\"num\">{item['self_pct']:.1f}% {escape_html(format_ms(item['self_ms']))}</div>"
                "</div>"
            )
        return rows

    if summary["modules"]:
        project_items = [item for item in summary["modules"] if not item.get("special")]
        special_items = [item for item in summary["modules"] if item.get("special")]
        bar_headers = (
            "<div class=\"modhead\">module</div><div class=\"modhead\">charged</div>"
            "<div class=\"modhead\"></div><div class=\"modhead\">self</div>"
            "<div class=\"modhead\"></div>"
        )
        bars.append("<div class=\"modblock\">Project modules</div>")
        bars.append(bar_headers)
        if project_items:
            bars.extend(module_bar_rows(project_items))
        else:
            bars.append("<div class=\"empty\">none</div>")
        bars.append("<div class=\"modblock\">Special buckets</div>")
        bars.append(bar_headers)
        if special_items:
            bars.extend(module_bar_rows(special_items))
        else:
            bars.append("<div class=\"empty\">none</div>")
    else:
        bars.append("<p class=\"empty\">No samples recorded.</p>")
    thread_options = ["<option value=\"__all__\">All threads</option>"]
    for item in summary.get("threads") or []:
        label = item["name"]
        if item["count"] > 1:
            label = f"{label} x{item['count']}"
        if item["busy_pct"] is not None:
            label = f"{label} ({item['busy_pct']:.0f}% busy)"
        thread_options.append(
            f"<option value=\"{escape_html(item['name'])}\">{escape_html(label)}</option>")
    meta = summary.get("meta") or {}
    debug = meta.get("debug_server") or {}
    info_parts = []
    info_parts.append(f"binary {meta.get('binary') or 'unknown'}")
    info_parts.append(f"build {meta.get('build_id') or 'no build id'}")
    info_parts.append(f"commit {meta.get('git_commit') or 'unknown'}")
    info_parts.append(f"wall {format_seconds(meta.get('wall_seconds'))}")
    info_parts.append(f"rate {meta.get('rate')} Hz")
    info_parts.append(f"samples {summary['samples']['total']}")
    info_parts.append(f"lost {summary['samples']['lost']}")
    if summary["cpu"].get("frames"):
        info_parts.append(f"{summary['cpu']['frames']} frames")
        info_parts.append(f"{summary['cpu']['ms_per_frame']:.2f} CPU ms/frame")
    else:
        info_parts.append(f"presents unavailable ({debug.get('note') or 'no answer'})")
        if summary["cpu"].get("cpu_ms_per_s") is not None:
            info_parts.append(f"{summary['cpu']['cpu_ms_per_s']:.2f} CPU ms/s")
    info_parts.append(f"CPU {format_seconds(summary['cpu']['total_seconds'])}")
    waiting = summary.get("waiting") or {}
    info_parts.append(f"waiting {waiting.get('pct', 0.0):.1f}%")
    warnings_html = ""
    if summary.get("warnings"):
        warnings_html = "<ul class=\"warnings\">" + "".join(
            f"<li>{escape_html(item)}</li>" for item in summary["warnings"]) + "</ul>"
    html = HTML_TEMPLATE
    html = html.replace("__TITLE__", escape_html(f"Flame report - {meta.get('binary') or 'Eglantine'}"))
    html = html.replace("__INFO__", escape_html(" · ".join(info_parts)))
    html = html.replace("__WARNINGS__", warnings_html)
    html = html.replace("__BARS__", "\n".join(bars))
    html = html.replace("__THREAD_OPTIONS__", "\n".join(thread_options))
    html = html.replace("__PAYLOAD__", json_for_script(payload))
    html = html.replace("__METRIC__", escape_html(summary["metric"]))
    return html


HTML_TEMPLATE = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>__TITLE__</title>
<style>
:root{--bg:#fff;--fg:#151515;--muted:#555;--panel:#f3f4f6;--border:#d1d5db;--track:#e5e7eb;--tip:#fff;--blue:#2563eb}
@media (prefers-color-scheme:dark){:root{--bg:#111418;--fg:#e8eaed;--muted:#aab0b8;--panel:#1b2027;--border:#343b45;--track:#2a3038;--tip:#1f242c;--blue:#7aa2ff}}
*{box-sizing:border-box}
body{margin:0;padding:18px;font:14px/1.45 system-ui,-apple-system,Segoe UI,Roboto,sans-serif;background:var(--bg);color:var(--fg)}
h1{font-size:20px;margin:0 0 6px}
h2{font-size:16px;margin:22px 0 8px}
.meta{color:var(--muted);font-size:12px;word-break:break-all}
.warnings{color:#b45309;margin:8px 0;padding-left:20px}
@media (prefers-color-scheme:dark){.warnings{color:#fbbf24}}
.controls{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:12px 0}
select,input,button{font:inherit;padding:4px 8px;border:1px solid var(--border);border-radius:4px;background:var(--panel);color:var(--fg)}
input{min-width:180px}
#flamewrap{position:relative;border:1px solid var(--border);border-radius:6px;background:var(--panel);padding:4px;overflow:auto}
#flame{display:block;width:100%}
.modbars{display:grid;grid-template-columns:minmax(120px,220px) 1fr 150px 1fr 150px;gap:4px 10px;align-items:center}
.modhead{color:var(--muted);font-size:12px}
.modblock{grid-column:1/-1;font-weight:600;margin-top:8px}
.modrow{display:contents}
.modname{display:flex;align-items:center;gap:6px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.swatch{width:10px;height:10px;border-radius:2px;flex:0 0 auto}
.barbox{height:16px;background:var(--track);border-radius:3px;overflow:hidden}
.bar{height:100%;border-radius:3px;opacity:.9}
.bar.self{opacity:.55}
.num{font-variant-numeric:tabular-nums;font-size:12px;color:var(--muted);white-space:nowrap}
#tooltip{position:fixed;pointer-events:none;display:none;z-index:10;background:var(--tip);color:var(--fg);border:1px solid var(--border);border-radius:5px;padding:6px 8px;font-size:12px;max-width:520px;box-shadow:0 4px 14px rgba(0,0,0,.18)}
#tooltip b{display:block;margin-bottom:2px;word-break:break-all}
#status{color:var(--muted);font-size:12px}
.empty{color:var(--muted);font-style:italic}
#flame rect{stroke:var(--border);stroke-width:.6}
#flame text{pointer-events:none;font-size:11px;fill:#fff;paint-order:stroke;stroke:rgba(0,0,0,.55);stroke-width:2px}
</style>
</head>
<body>
<h1>Flame report</h1>
<div class="meta">__INFO__</div>
__WARNINGS__
<h2>Module CPU (charged and self, __METRIC__)</h2>
<div class="modbars">
__BARS__
</div>
<h2>Flame graph</h2>
<div class="controls">
<label>Thread <select id="threadsel">__THREAD_OPTIONS__</select></label>
<button id="resetbtn" type="button">Reset zoom</button>
<label>Search <input id="search" type="search" placeholder="function or module"></label>
<span id="status"></span>
</div>
<div id="flamewrap"><svg id="flame" xmlns="http://www.w3.org/2000/svg"></svg></div>
<div id="tooltip"></div>
<script>
var DATA=__PAYLOAD__;
var state={group:"__all__",view:null,zoomName:"",zoomStack:[],matches:[]};
var svg=document.getElementById("flame");
var tip=document.getElementById("tooltip");
var statusEl=document.getElementById("status");
function colorFor(node){var m=node[1];return DATA.colors[m]||DATA.colors["other"]||"#888"}
function nameOf(node){return String(node[0])}
function weightOf(node){return Number(node[2])||0}
function childrenOf(node){return node[3]||[]}
function baseNodes(){
  if(state.group==="__all__"){return DATA.top}
  for(var i=0;i<DATA.top.length;i++){if(DATA.top[i][0]===state.group){return DATA.top[i][3]||[]}}
  return [];
}
function pctText(part,whole){return whole>0?(100*part/whole).toFixed(1):"0.0"}
function msText(w){return DATA.total_weight>0?(DATA.base_metric*w/DATA.total_weight):0}
function makeRect(x,y,w,h,node,viewTotal){
  var r=document.createElementNS("http://www.w3.org/2000/svg","rect");
  r.setAttribute("x",x.toFixed(2));r.setAttribute("y",y);r.setAttribute("width",Math.max(0.1,w).toFixed(2));r.setAttribute("height",h);
  r.setAttribute("fill",colorFor(node));
  r.style.cursor="pointer";
  r._node=node;r._w=w;
  r.addEventListener("mouseenter",function(ev){showTip(ev,node,viewTotal)});
  r.addEventListener("mousemove",function(ev){moveTip(ev)});
  r.addEventListener("mouseleave",hideTip);
  r.addEventListener("click",function(){if(childrenOf(node).length){state.view=[node];state.zoomStack.push(nameOf(node));state.zoomName=nameOf(node);render();}});
  svg.appendChild(r);
  state.matches.push({node:node,rect:r});
  if(w>34){
    var label=nameOf(node);
    var maxChars=Math.max(2,Math.floor(w/7));
    if(label.length>maxChars){label=label.slice(0,maxChars-1)+"…"}
    var t=document.createElementNS("http://www.w3.org/2000/svg","text");
    t.setAttribute("x",(x+3).toFixed(2));t.setAttribute("y",y+h-5);
    t.textContent=label;
    svg.appendChild(t);
  }
}
function render(){
  var nodes=state.view||baseNodes();
  while(svg.firstChild){svg.removeChild(svg.firstChild)}
  state.matches=[];
  var total=0;
  for(var i=0;i<nodes.length;i++){total+=weightOf(nodes[i])}
  if(!nodes.length||total<=0){statusEl.textContent="No samples for this selection";svg.setAttribute("height","20");return}
  var wrap=document.getElementById("flamewrap");
  var W=Math.max(320,Math.floor((wrap.clientWidth||1004)-8));
  var rowH=20,maxDepth=0;
  function measure(node,d){if(d>maxDepth)maxDepth=d;var ch=childrenOf(node);for(var i=0;i<ch.length;i++)measure(ch[i],d+1)}
  for(var i=0;i<nodes.length;i++){measure(nodes[i],1)}
  var H=(maxDepth+1)*rowH+4;
  svg.setAttribute("viewBox","0 0 "+W+" "+H);svg.setAttribute("height",H);
  function place(node,x,w,d){
    makeRect(x,d*rowH+2,w,rowH-3,node,total);
    var ch=childrenOf(node);
    if(!ch.length)return;
    var childTotal=0;
    for(var i=0;i<ch.length;i++){childTotal+=weightOf(ch[i])}
    if(childTotal<=0)return;
    var fullWeight=Math.max(weightOf(node),childTotal);
    var cx=x;
    for(var i=0;i<ch.length;i++){
      var cw=w*weightOf(ch[i])/fullWeight;
      place(ch[i],cx,cw,d+1);
      cx+=cw;
    }
  }
  var x=0;
  for(var i=0;i<nodes.length;i++){
    var w=W*weightOf(nodes[i])/total;
    place(nodes[i],x,w,0);
    x+=w;
  }
  var zoom=state.zoomStack.length?" · zoom: "+escapeText(state.zoomStack.join(" > ")):"";
  statusEl.textContent=nodes.length+" top frames"+zoom;
  applySearch();
}
function escapeText(text){return text}
function showTip(ev,node,viewTotal){
  var w=weightOf(node);
  tip.textContent="";
  var title=document.createElement("b");title.textContent=nameOf(node);tip.appendChild(title);
  var l2=document.createElement("div");l2.textContent="module: "+node[1];tip.appendChild(l2);
  var l3=document.createElement("div");
  l3.textContent=pctText(w,viewTotal)+"% of view · "+pctText(w,DATA.total_weight)+"% of all · "+msText(w).toFixed(2)+" "+DATA.metric;
  tip.appendChild(l3);
  tip.style.display="block";moveTip(ev);
}
function moveTip(ev){tip.style.left=Math.min(window.innerWidth-260,ev.clientX+14)+"px";tip.style.top=Math.min(window.innerHeight-90,ev.clientY+14)+"px"}
function hideTip(){tip.style.display="none"}
function applySearch(){
  var q=document.getElementById("search").value.trim().toLowerCase();
  var hits=0;
  for(var i=0;i<state.matches.length;i++){
    var item=state.matches[i];
    var match=!q||nameOf(item.node).toLowerCase().indexOf(q)>=0||String(item.node[1]).toLowerCase().indexOf(q)>=0;
    if(match&&q)hits++;
    item.rect.style.opacity=match?"1":"0.22";
    item.rect.style.stroke=match&&q?"#000":"";
    item.rect.style.strokeWidth=match&&q?"2.5":"";
  }
  if(q){statusEl.textContent=hits+" matches"}
}
document.getElementById("threadsel").addEventListener("change",function(ev){
  state.group=ev.target.value;state.view=null;state.zoomStack=[];state.zoomName="";render();
});
document.getElementById("resetbtn").addEventListener("click",function(){
  state.view=null;state.zoomStack=[];state.zoomName="";render();
});
document.getElementById("search").addEventListener("input",applySearch);
window.addEventListener("resize",function(){render()});
render();
</script>
</body>
</html>
"""


def write_report_files(directory, summary, samples):
    directory = Path(directory)
    (directory / "summary.json").write_text(
        json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    (directory / "flame.html").write_text(render_html(summary, samples), encoding="utf-8")


def run_report(args):
    directory = Path(args.directory)
    try:
        analysis = analyze_directory(directory)
    except FlameError as error:
        print(f"flame: {error}", file=sys.stderr)
        return 1
    summary = analysis.summary
    write_report_files(directory, summary, analysis.samples)
    if args.json:
        print(json.dumps(summary, indent=2))
    else:
        sys.stdout.write(report_text(summary, show_all=args.all))
    return 0


def valid_frames(summary):
    frames = summary.get("cpu", {}).get("frames")
    return isinstance(frames, int) and not isinstance(frames, bool) and frames > 0


def metric_for_summary(summary, use_frame_unit):
    cpu = summary.get("cpu") or {}
    if use_frame_unit:
        if valid_frames(summary):
            return cpu.get("ms_per_frame")
        return None
    value = cpu.get("cpu_ms_per_s")
    if value is not None:
        return value
    wall = cpu.get("wall_seconds") or 0.0
    total = cpu.get("total_ms")
    if total is not None and wall > 0:
        return total / wall
    return None


def poisson_share_sigma(samples, total_samples):
    if total_samples is None or total_samples <= 0:
        return None
    count = samples if isinstance(samples, int) and samples > 0 else 0
    return math.sqrt(count) / float(total_samples)


def module_share(summary, item, kind):
    if item is None:
        return 0.0
    if item.get(kind + "_seconds") is not None:
        total = summary.get("cpu", {}).get("total_seconds") or 0.0
        if total > 0:
            return item[kind + "_seconds"] / total
    return (item.get(kind + "_pct") or 0.0) / 100.0


def thread_share(summary, item):
    if item is None:
        return 0.0
    cpu_seconds = item.get("cpu_seconds")
    total = summary.get("cpu", {}).get("total_seconds") or 0.0
    if cpu_seconds is not None and total > 0:
        return cpu_seconds / total
    weight = item.get("weight") or 0.0
    total_weight = summary.get("samples", {}).get("weight") or 0.0
    if total_weight > 0:
        return weight / total_weight
    return 0.0


def block_share_values(summary, name, kind, thread=False):
    blocks = summary.get("blocks")
    if not blocks:
        return None
    totals = blocks.get("totals") or []
    if thread:
        values = (blocks.get("threads") or {}).get(name)
    else:
        entry = (blocks.get("modules") or {}).get(name)
        values = entry.get(kind) if isinstance(entry, dict) else None
    if values is None:
        values = [0.0] * len(totals)
    if len(values) != len(totals):
        values = list(values)
    selected = []
    for index, value in enumerate(values):
        if index < len(totals) and totals[index] > 0:
            selected.append(value)
    return selected


def sigma_share_from(summary, block_values, samples):
    total_samples = summary.get("samples", {}).get("total") or 0
    poisson = poisson_share_sigma(samples, total_samples) if total_samples > 0 else None
    block_sigma = block_stdev(block_values) if block_values and len(block_values) >= 2 else None
    candidates = [value for value in (poisson, block_sigma) if value is not None]
    if not candidates:
        return None
    return max(candidates)


def combined_noise(total_a, total_b, sigma_a, sigma_b):
    if sigma_a is None and sigma_b is None:
        return None
    return 3.0 * math.hypot(total_a * (sigma_a or 0.0), total_b * (sigma_b or 0.0))


def compare_summaries(summary_a, summary_b):
    frames_a = summary_a.get("cpu", {}).get("frames")
    frames_b = summary_b.get("cpu", {}).get("frames")
    both_frames = valid_frames(summary_a) and valid_frames(summary_b)
    if both_frames:
        unit = "ms per frame"
    else:
        unit = "CPU ms per second"
    total_a = metric_for_summary(summary_a, both_frames) or 0.0
    total_b = metric_for_summary(summary_b, both_frames) or 0.0
    warnings = []
    meta_a = summary_a.get("meta") or {}
    meta_b = summary_b.get("meta") or {}
    source_a = meta_sources(meta_a)
    source_b = meta_sources(meta_b)
    if source_a["binary"] != source_b["binary"]:
        warnings.append(f"binary differs: A {source_a['binary']} vs B {source_b['binary']}")
    if source_a["build_id"] != source_b["build_id"]:
        warnings.append(
            f"build id differs: A {source_a['build_id']} vs B {source_b['build_id']}")
    if source_a["git_commit"] != source_b["git_commit"]:
        warnings.append(
            f"git commit differs: A {source_a['git_commit']} vs B {source_b['git_commit']}")
    if source_a["has_line_tables"] != source_b["has_line_tables"]:
        warnings.append(
            "line-table build mode differs: A "
            f"{source_a['has_line_tables']} vs B {source_b['has_line_tables']}")
    if source_a["any_build"] or source_b["any_build"]:
        warnings.append(
            "at least one side used --any-build: "
            f"A {source_a['any_build']} vs B {source_b['any_build']}")
    if source_a["rate"] != source_b["rate"]:
        warnings.append(f"sample rate differs: A {source_a['rate']} vs B {source_b['rate']}")
    if source_a["graphics_path"] != source_b["graphics_path"]:
        warnings.append(
            f"graphics mode differs: A {source_a['graphics_path']} vs "
            f"B {source_b['graphics_path']}")
    if not both_frames:
        warnings.append(
            "frame counts are not available on both sides (A "
            f"{frames_a} vs B {frames_b}); comparing CPU ms per second instead of ms per frame")
    total_samples_a = summary_a.get("samples", {}).get("total") or 0
    total_samples_b = summary_b.get("samples", {}).get("total") or 0
    modules_a = {item["name"]: item for item in summary_a.get("modules") or []}
    modules_b = {item["name"]: item for item in summary_b.get("modules") or []}
    module_rows = []
    for name in sorted(set(modules_a) | set(modules_b)):
        item_a = modules_a.get(name)
        item_b = modules_b.get(name)
        share_a = module_share(summary_a, item_a, "charged")
        share_b = module_share(summary_b, item_b, "charged")
        self_share_a = module_share(summary_a, item_a, "self")
        self_share_b = module_share(summary_b, item_b, "self")
        a_charged = total_a * share_a
        b_charged = total_b * share_b
        a_self = total_a * self_share_a
        b_self = total_b * self_share_b
        charged_diff = b_charged - a_charged
        self_diff = b_self - a_self
        a_charged_samples = int(item_a.get("charged_samples", 0)) if item_a else 0
        b_charged_samples = int(item_b.get("charged_samples", 0)) if item_b else 0
        a_self_samples = int(item_a.get("self_samples", 0)) if item_a else 0
        b_self_samples = int(item_b.get("self_samples", 0)) if item_b else 0
        sigma_a = sigma_share_from(
            summary_a, block_share_values(summary_a, name, "charged"), a_charged_samples)
        sigma_b = sigma_share_from(
            summary_b, block_share_values(summary_b, name, "charged"), b_charged_samples)
        noise = combined_noise(total_a, total_b, sigma_a, sigma_b)
        within = None if noise is None else abs(charged_diff) <= noise + 1e-12
        sigma_self_a = sigma_share_from(
            summary_a, block_share_values(summary_a, name, "self"), a_self_samples)
        sigma_self_b = sigma_share_from(
            summary_b, block_share_values(summary_b, name, "self"), b_self_samples)
        self_noise = combined_noise(total_a, total_b, sigma_self_a, sigma_self_b)
        self_within = None if self_noise is None else abs(self_diff) <= self_noise + 1e-12
        module_rows.append({
            "name": name,
            "a_charged": a_charged,
            "b_charged": b_charged,
            "charged_diff": charged_diff,
            "charged_noise": noise,
            "charged_within_noise": within,
            "a_self": a_self,
            "b_self": b_self,
            "self_diff": self_diff,
            "self_noise": self_noise,
            "self_within_noise": self_within,
            "a_charged_samples": a_charged_samples,
            "b_charged_samples": b_charged_samples,
            "a_self_samples": a_self_samples,
            "b_self_samples": b_self_samples,
        })
    module_rows.sort(key=lambda item: (-abs(item["charged_diff"]), item["name"]))
    threads_a = {item["name"]: item for item in summary_a.get("threads") or []}
    threads_b = {item["name"]: item for item in summary_b.get("threads") or []}
    thread_rows = []
    for name in sorted(set(threads_a) | set(threads_b)):
        item_a = threads_a.get(name)
        item_b = threads_b.get(name)
        share_a = thread_share(summary_a, item_a)
        share_b = thread_share(summary_b, item_b)
        value_a = total_a * share_a
        value_b = total_b * share_b
        diff = value_b - value_a
        a_samples = int(item_a.get("samples", 0)) if item_a else 0
        b_samples = int(item_b.get("samples", 0)) if item_b else 0
        sigma_a = sigma_share_from(
            summary_a, block_share_values(summary_a, name, "", thread=True), a_samples)
        sigma_b = sigma_share_from(
            summary_b, block_share_values(summary_b, name, "", thread=True), b_samples)
        noise = combined_noise(total_a, total_b, sigma_a, sigma_b)
        no_samples = a_samples == 0 and b_samples == 0
        within = None if noise is None or no_samples else abs(diff) <= noise + 1e-12
        a_busy = item_a.get("busy_pct") if item_a else None
        b_busy = item_b.get("busy_pct") if item_b else None
        busy_diff = (b_busy - a_busy) if a_busy is not None and b_busy is not None else None
        thread_rows.append({
            "name": name,
            "a_busy_pct": a_busy,
            "b_busy_pct": b_busy,
            "busy_diff": busy_diff,
            "a_value": value_a,
            "b_value": value_b,
            "diff": diff,
            "noise": noise,
            "within_noise": within,
            "a_samples": a_samples,
            "b_samples": b_samples,
            "a_count": item_a.get("count") if item_a else 0,
            "b_count": item_b.get("count") if item_b else 0,
            "a_limiting": bool(item_a.get("limiting")) if item_a else False,
            "b_limiting": bool(item_b.get("limiting")) if item_b else False,
        })
    thread_rows.sort(key=lambda item: (-abs(item["diff"]), item["name"]))
    return {
        "a": summary_a.get("directory"),
        "b": summary_b.get("directory"),
        "unit": unit,
        "both_have_frames": both_frames,
        "caveat": "One pair of runs is weak evidence; scenes must match.",
        "warnings": warnings,
        "modules": module_rows,
        "threads": thread_rows,
    }


def compare_text(result):
    lines = []
    lines.append(f"compare A: {result['a']}")
    lines.append(f"compare B: {result['b']}")
    lines.append(f"unit: {result['unit']}")
    lines.append("note: one pair of runs is weak evidence; scenes must match.")
    if result["warnings"]:
        lines.append("warnings:")
        for warning in result["warnings"]:
            lines.append(f"  - {warning}")
    lines.append("")
    rows = []
    for item in result["modules"]:
        noise_text = "-" if item["charged_noise"] is None else f"±{item['charged_noise']:.2f}"
        flag = "within noise" if item["charged_within_noise"] else (
            "change" if item["charged_within_noise"] is False else "-")
        rows.append([
            item["name"], f"{item['a_charged']:.2f}", f"{item['b_charged']:.2f}",
            f"{item['charged_diff']:+.2f}", noise_text, flag,
            f"{item['a_self']:.2f}", f"{item['b_self']:.2f}", f"{item['self_diff']:+.2f}",
        ])
    headers = ["module", "A charged", "B charged", "diff", "3σ noise", "note",
               "A self", "B self", "self diff"]
    if rows:
        lines.append(table_text(rows, headers, right_align=headers[1:5] + headers[6:9]))
    else:
        lines.append("no module samples")
    lines.append("")
    thread_rows = []
    for item in result["threads"]:
        noise_text = "-" if item["noise"] is None else f"±{item['noise']:.2f}"
        flag = "within noise" if item["within_noise"] else (
            "change" if item["within_noise"] is False else "-")
        a_busy = "-" if item["a_busy_pct"] is None else f"{item['a_busy_pct']:.1f}%"
        b_busy = "-" if item["b_busy_pct"] is None else f"{item['b_busy_pct']:.1f}%"
        thread_rows.append([
            item["name"], a_busy, b_busy, f"{item['a_value']:.2f}", f"{item['b_value']:.2f}",
            f"{item['diff']:+.2f}", noise_text, flag,
        ])
    headers = ["thread", "A busy", "B busy", "A value", "B value", "diff", "3σ noise", "note"]
    lines.append(f"threads (value in {result['unit']})")
    if thread_rows:
        lines.append(table_text(thread_rows, headers, right_align=headers[1:7]))
    else:
        lines.append("no thread samples")
    lines.append("")
    lines.append(
        "'within noise' means |diff| <= 3 sigma combined from block-to-block spread (10 equal "
        "time blocks) and Poisson sample counts; otherwise 'change'.")
    return "\n".join(lines) + "\n"


def run_compare(args):
    try:
        analysis_a = analyze_directory(Path(args.a))
        analysis_b = analyze_directory(Path(args.b))
    except FlameError as error:
        print(f"flame: {error}", file=sys.stderr)
        return 1
    result = compare_summaries(analysis_a.summary, analysis_b.summary)
    result["a"] = str(args.a)
    result["b"] = str(args.b)
    if args.json:
        print(json.dumps(result, indent=2))
    else:
        sys.stdout.write(compare_text(result))
    return 0


def build_parser():
    parser = argparse.ArgumentParser(prog="flame.py", description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    record = sub.add_parser("record", help="attach perf to a running emulator and save a recording")
    record.add_argument("--pid", type=int, default=None)
    record.add_argument("--seconds", type=float, default=DEFAULT_SECONDS)
    record.add_argument("--rate", type=int, default=DEFAULT_RATE)
    record.add_argument("--out", default=None)
    record.add_argument("--any-build", action="store_true")
    record.add_argument("--max-size", default=DEFAULT_MAX_SIZE)
    report = sub.add_parser("report", help="print the module table and write flame.html/summary.json")
    report.add_argument("directory")
    report.add_argument("--json", action="store_true")
    report.add_argument("--all", action="store_true")
    compare = sub.add_parser("compare", help="compare two recordings by module and thread")
    compare.add_argument("a")
    compare.add_argument("b")
    compare.add_argument("--json", action="store_true")
    sub.add_parser("build-help", help="print the profiling build commands")
    return parser


def main(argv=None):
    args = build_parser().parse_args(argv)
    try:
        if args.command == "record":
            return run_record(args)
        if args.command == "report":
            return run_report(args)
        if args.command == "compare":
            return run_compare(args)
        if args.command == "build-help":
            return command_build_help(args)
    except FlameError as error:
        print(f"flame: {error}", file=sys.stderr)
        return 1
    return 1


if __name__ == "__main__":
    sys.exit(main())
