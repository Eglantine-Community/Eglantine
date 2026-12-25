#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import base64
import datetime as dt
import hashlib
import hmac
import html
import http.server
import json
import logging
import os
import re
import secrets
import shutil
import signal
import sqlite3
import sys
import threading
import time
import urllib.parse
from collections import deque
from pathlib import Path

SCHEMA_VERSION = 1
POLICY_VERSION = 3
MAX_FRAMES = 64
MAX_SETTINGS = 128
REPORT_ID_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

SETTING_NAMES = frozenset({
    "use_multi_core", "memory_layout_mode", "use_speed_limit", "speed_limit", "fast_cpu_time",
    "fast_gpu_time", "use_docked_mode", "graphics_path", "cpu_backend", "cpu_accuracy",
    "cpuopt_page_tables", "cpuopt_block_linking", "cpuopt_return_stack_buffer",
    "cpuopt_fast_dispatcher", "cpuopt_context_elimination", "cpuopt_const_prop", "cpuopt_misc_ir",
    "cpuopt_reduce_misalign_checks", "cpuopt_fastmem", "cpuopt_fastmem_exclusives",
    "cpuopt_recompile_exclusives", "cpuopt_ignore_memory_aborts", "cpuopt_unsafe_unfuse_fma",
    "cpuopt_unsafe_reduce_fp_error", "cpuopt_unsafe_ignore_standard_fpcr",
    "cpuopt_unsafe_inaccurate_nan", "cpuopt_unsafe_fastmem_check",
    "cpuopt_unsafe_ignore_global_monitor", "renderer_backend", "resolution_setup",
    "use_vsync", "scaling_filter", "upscaler", "anti_aliasing", "aspect_ratio",
    "fullscreen_mode", "vsync_mode", "frame_pacing_mode", "graphics_pipeline_library",
    "use_asynchronous_gpu_emulation", "gpu_accuracy", "dma_accuracy", "gpu_fence_behavior",
    "nvdec_emulation", "max_anisotropy", "accelerate_astc", "astc_recompression",
    "sync_memory_operations", "use_disk_shader_cache", "use_vulkan_driver_pipeline_cache",
    "async_presentation", "use_asynchronous_shaders", "vram_usage_mode", "vram_reserve_mib",
    "frame_gen", "mesh_shader_mode", "enable_compute_pipelines", "use_reactive_flushing",
    "barrier_feedback_loops", "enable_buffer_history", "cold_hint_mode",
    "vertex_input_dynamic_state", "sample_shading_fraction", "emulate_bgr565", "fix_bloom_effects",
    "force_max_clock", "use_video_framerate", "mkw_30fps", "mkw_60fps", "mkw_dynamic_fps",
    "hyrule_dynamic_fps", "hyrule_30fps", "nvidia_dlss", "nvidia_dlss_quality",
    "frame_gen_type", "frame_gen_multiplier", "frame_gen_target_rate", "frame_gen_queue_target",
    "disable_shader_loop_safety_checks", "disable_buffer_reorder", "disable_macro_jit",
    "disable_macro_hle", "debug", "shader_feedback", "nsight_aftermath", "reporting_services",
    "extended_logging", "use_debug_asserts", "enable_fs_access_log", "dump_guest_shaders",
    "dump_macros", "use_dev_keys",
})

THREAD_NAMES = frozenset({
    "main", "AudioManager", "AudioRenderSystemManager", "BugReportUpload", "CPUCore_0",
    "CPUCore_1", "CPUCore_2", "CPUCore_3", "CPUCore_4", "CPUCore_5", "CPUCore_6", "CPUCore_7",
    "CPUCore_8", "CPUCore_9", "CPUCore_10", "CPUCore_11", "CPUCore_12", "CPUCore_13",
    "CPUCore_14", "CPUCore_15", "CPUThread", "DSP_AudioRenderer_Main", "DSP_OpusDecoder_Init",
    "DSP_OpusDecoder_Main", "DebugServer", "DualSenseBTHaptics", "EmuControlThread", "FreezeWatch",
    "GPU", "GPUBack", "GPUFencingThread", "GPURender", "GPUSnapshot", "HostTiming",
    "JoyconInput", "JoyconScanThread", "LogFlush", "NullSinkStream", "NvnLossReport",
    "PlayTimeReport", "ShaderCacheWriter", "ShaderJobsCpu", "ShaderJobsDriver", "ShaderWarmBuild",
    "TextureDecoder", "TimeWorker", "VSyncThread", "VkFragmentBuilder", "VkPipelineSerialization",
    "VulkanPresent", "VulkanPresentWait", "VulkanPresentWatch", "VulkanWorker", "ZeroTrim",
    "nx2:vdec", "Qt", "other", "",
})

MODULE_NAMES = frozenset({
    "eglantine", "guest", "other", "libc", "libstdc++", "libgcc_s", "libpthread", "libm",
    "ld-linux", "libvulkan", "nvidia", "amd", "intel", "mesa", "qt", "display", "audio",
    "openssl", "llvm", "system", "vulkan",
})

SETTING_KEYS = frozenset({
    "schema", "kind", "day", "build", "platform", "game", "state", "hardware", "failure",
    "settings", "consent",
})

TAG_RE = re.compile(r"^(v\d+\.\d+\.\d+(-rc\d+)?|daily-\d{8}|dev)$")
COMMIT_RE = re.compile(r"^[0-9a-f]{40}$")
COMMIT_OR_EMPTY_RE = re.compile(r"^(|[0-9a-f]{40})$")
PROGRAM_RE = re.compile(r"^[0-9A-F]{16}$")
VERSION_RE = re.compile(r"^(|\d{1,5}(\.\d{1,5}){0,3})$")
SAFE_TEXT_RE = re.compile(r"^[A-Za-z0-9 ._+()/,\-]{1,100}$")
SOURCE_RE = re.compile(r"^[a-z0-9_]{1,60}\.(cpp|h|hpp|inc)$")
OFFSET_RE = re.compile(r"^0x[0-9a-fA-F]{1,16}$")
HEX_CODE_RE = re.compile(r"^0x[0-9a-fA-F]{1,16}$")
REPORT_ID_RE = re.compile(r"^ER-[A-Z0-9]{4}-[A-Z0-9]{4}$")
MEMORY_SIZES = frozenset({2, 4, 8, 12, 16, 24, 32, 48, 64, 96, 128, 192, 256, 512})

FAILURE_CODES = {
    "device_lost": frozenset({"device_lost"}),
    "out_of_memory": frozenset({"out_of_memory", "terminate"}),
    "freeze": frozenset({"no_frames", "no_first_frame"}),
    "launch_failed": frozenset({"video_core", "memory", "system_files", "shared_font", "unknown"}),
}
CRASH_CODES = frozenset({
    "SIGSEGV", "SIGBUS", "SIGILL", "SIGFPE", "SIGTRAP", "SIGABRT", "SIGNAL", "terminate",
    "minidump",
})


class ConfigError(ValueError):
    pass


def load_dotenv(path):
    if not path.exists():
        return {}
    values = {}
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        name, value = line.split("=", 1)
        values[name.strip()] = value.strip()
    return values


def env_value(name, default=None, environ=None):
    environ = os.environ if environ is None else environ
    if name in environ:
        return environ[name]
    return default


def env_int(environ, name, default, minimum=0, maximum=1_000_000_000):
    raw = env_value(name, None, environ)
    if raw is None or raw == "":
        return default
    try:
        value = int(raw)
    except ValueError as error:
        raise ConfigError(f"{name} must be an integer") from error
    if value < minimum or value > maximum:
        raise ConfigError(f"{name} must be between {minimum} and {maximum}")
    return value


class Config:
    def __init__(self, environ=None):
        environ = os.environ if environ is None else environ
        dotenv = load_dotenv(Path(env_value("CRASH_REPORTS_ENV_FILE", ".env.server", environ)))
        merged = dict(dotenv)
        merged.update({k: v for k, v in environ.items() if k.startswith("CRASH_REPORTS_")})
        self.data_dir = Path(env_value("CRASH_REPORTS_DATA_DIR", "./data", merged))
        self.max_bytes = env_int(merged, "CRASH_REPORTS_MAX_BYTES", 16_777_216, 1024, 67_108_864)
        self.max_log_bytes = min(
            self.max_bytes,
            env_int(merged, "CRASH_REPORTS_MAX_LOG_BYTES", 524_288, 0, 4_194_304),
        )
        self.max_attachment_bytes = min(
            self.max_bytes,
            env_int(merged, "CRASH_REPORTS_MAX_ATTACHMENT_BYTES", 2_097_152, 1024, 16_777_216),
        )
        self.retention_days = env_int(merged, "CRASH_REPORTS_RETENTION_DAYS", 90, 1, 3650)
        self.daily_limit = env_int(merged, "CRASH_REPORTS_AUTOMATIC_PER_DAY", 2000, 0, 10_000_000)
        self.hourly_per_ip = env_int(merged, "CRASH_REPORTS_HOURLY_PER_IP", 30, 0, 10_000)
        self.min_free_bytes = env_int(merged, "CRASH_REPORTS_MIN_FREE_MIB", 1024, 0, 1_000_000) * 1024 * 1024
        self.paused = env_value("CRASH_REPORTS_PAUSED", "0", merged) in {"1", "true", "yes"}
        self.message = env_value("CRASH_REPORTS_MESSAGE", "", merged)
        self.trust_proxy = env_value("CRASH_REPORTS_TRUST_PROXY", "0", merged) in {"1", "true", "yes"}
        self.public_url = env_value("CRASH_REPORTS_PUBLIC_URL", "https://reports.eglantine-emu.org", merged).rstrip("/")
        self.contact_url = env_value(
            "CRASH_REPORTS_CONTACT",
            "https://github.com/Eglantine-Community/Eglantine/issues",
            merged,
        )
        self.admin_token = env_value("CRASH_REPORTS_ADMIN_TOKEN", "", merged)
        self.upload_host = env_value("CRASH_REPORTS_HOST", "127.0.0.1", merged)
        self.upload_port = env_int(merged, "CRASH_REPORTS_PORT", 8770, 0, 65535)
        self.admin_host = env_value("CRASH_REPORTS_ADMIN_HOST", "127.0.0.1", merged)
        self.admin_port = env_int(merged, "CRASH_REPORTS_ADMIN_PORT", 8780, 0, 65535)
        self.local_login = env_value("CRASH_REPORTS_LOCAL_LOGIN", "0", merged) in {"1", "true", "yes"}
        self.privacy_file = Path(env_value(
            "CRASH_REPORTS_PRIVACY_FILE",
            str(Path(__file__).resolve().parent / "privacy.html"),
            merged,
        ))


class ValidationError(ValueError):
    pass


def require_keys(value, keys, name):
    if not isinstance(value, dict):
        raise ValidationError(f"{name} must be an object")
    if set(value.keys()) != set(keys):
        raise ValidationError(f"{name} has unexpected fields")


def require_string(value, name, pattern=None, maximum=100):
    if not isinstance(value, str) or len(value) > maximum:
        raise ValidationError(f"{name} must be a string")
    if pattern is not None and not pattern.fullmatch(value):
        raise ValidationError(f"{name} has an invalid value")
    return value


def validate_report(report, max_log_bytes=524_288, max_attachment_bytes=2_097_152):
    if not isinstance(report, dict):
        raise ValidationError("report must be an object")
    required = set(SETTING_KEYS)
    allowed = required | {"log", "description", "attachments"}
    if required - set(report.keys()):
        raise ValidationError("report is missing fields")
    if set(report.keys()) - allowed:
        raise ValidationError("report has unexpected fields")
    if "log" in report:
        log = report["log"]
        if not isinstance(log, str) or "\x00" in log:
            raise ValidationError("log must be text")
        if len(log.encode("utf-8")) > max_log_bytes:
            raise ValidationError("log is too large")
    if report["schema"] != SCHEMA_VERSION or isinstance(report["schema"], bool):
        raise ValidationError("unsupported schema")
    kind = report["kind"]
    if kind not in ("crash", "device_lost", "out_of_memory", "freeze", "launch_failed", "manual"):
        raise ValidationError("invalid kind")
    day = require_string(report["day"], "day", re.compile(r"^\d{4}-\d{2}-\d{2}$"), 10)
    try:
        parsed_day = dt.date.fromisoformat(day)
    except ValueError as error:
        raise ValidationError("invalid day") from error
    if parsed_day.year < 2020 or parsed_day.year > 2100:
        raise ValidationError("day out of range")

    consent = report["consent"]
    require_keys(consent, ("granted", "version"), "consent")
    if consent["granted"] is not True or consent["version"] != POLICY_VERSION:
        raise ValidationError("consent missing or out of date")

    build = report["build"]
    require_keys(build, ("tag", "commit", "channel"), "build")
    require_string(build["tag"], "build.tag", TAG_RE, 32)
    require_string(build["commit"], "build.commit", COMMIT_OR_EMPTY_RE, 40)
    if build["channel"] not in ("stable", "rc", "daily", "dev"):
        raise ValidationError("build.channel is invalid")

    platform = report["platform"]
    require_keys(platform, ("os", "os_version", "arch"), "platform")
    if platform["os"] not in ("linux", "windows", "macos", "android"):
        raise ValidationError("platform.os is invalid")
    require_string(platform["os_version"], "platform.os_version", SAFE_TEXT_RE, 64)
    if platform["arch"] not in ("x86_64", "arm64", "other"):
        raise ValidationError("platform.arch is invalid")

    game = report["game"]
    if game is None:
        pass
    else:
        require_keys(game, ("program_id", "version"), "game")
        require_string(game["program_id"], "game.program_id", PROGRAM_RE, 16)
        require_string(game["version"], "game.version", VERSION_RE, 32)

    if report["state"] not in ("menu", "loading", "running"):
        raise ValidationError("state is invalid")

    hardware = report["hardware"]
    require_keys(hardware, ("cpu", "memory_gib", "gpu", "gpu_driver", "gpu_api"), "hardware")
    require_string(hardware["cpu"], "hardware.cpu", SAFE_TEXT_RE, 100)
    if hardware["cpu"] != "other" and not SAFE_TEXT_RE.fullmatch(hardware["cpu"]):
        raise ValidationError("hardware.cpu is invalid")
    if type(hardware["memory_gib"]) is not int or hardware["memory_gib"] not in MEMORY_SIZES:
        raise ValidationError("hardware.memory_gib is invalid")
    if hardware["gpu"]:
        require_string(hardware["gpu"], "hardware.gpu", SAFE_TEXT_RE, 100)
    if hardware["gpu_driver"]:
        require_string(hardware["gpu_driver"], "hardware.gpu_driver", VERSION_RE, 32)
    if hardware["gpu_api"] not in ("", "Vulkan", "OpenGL", "Null"):
        raise ValidationError("hardware.gpu_api is invalid")

    failure = report["failure"]
    allowed_failure = {"code", "where", "thread", "frames"}
    if kind == "freeze":
        allowed_failure.update({"elapsed_s", "still_s"})
    require_keys(failure, allowed_failure, "failure")
    code = require_string(failure["code"], "failure.code", None, 32)
    if kind == "crash":
        if code not in CRASH_CODES and not HEX_CODE_RE.fullmatch(code):
            raise ValidationError("failure.code is invalid")
    elif kind == "manual":
        if code != "":
            raise ValidationError("failure.code is invalid")
    elif code not in FAILURE_CODES[kind]:
        raise ValidationError("failure.code is invalid")
    require_string(failure["where"], "failure.where", None, 64)
    if failure["where"] and not SOURCE_RE.fullmatch(failure["where"]):
        raise ValidationError("failure.where is invalid")
    require_string(failure["thread"], "failure.thread", None, 32)
    if failure["thread"] not in THREAD_NAMES:
        raise ValidationError("failure.thread is invalid")
    frames = failure["frames"]
    if not isinstance(frames, list) or len(frames) > MAX_FRAMES:
        raise ValidationError("failure.frames is invalid")
    cleaned_frames = []
    for frame in frames:
        require_keys(frame, ("module", "offset"), "frame")
        require_string(frame["module"], "frame.module", None, 32)
        if frame["module"] not in MODULE_NAMES:
            raise ValidationError("frame.module is invalid")
        offset = require_string(frame["offset"], "frame.offset", OFFSET_RE, 18)
        cleaned_frames.append({"module": frame["module"], "offset": offset})
    failure["frames"] = cleaned_frames
    if kind == "freeze":
        for field in ("elapsed_s", "still_s"):
            value = failure.get(field)
            if type(value) is not int or value < 0 or value > 86400:
                raise ValidationError(f"failure.{field} is invalid")
        if failure["elapsed_s"] < failure["still_s"]:
            raise ValidationError("failure elapsed_s must not be below still_s")
    if kind == "crash" and not frames:
        raise ValidationError("crash report has no frames")
    if kind == "manual" and frames:
        raise ValidationError("manual report has frames")

    description = report.get("description")
    attachments = report.get("attachments")
    if kind != "manual":
        if description is not None or attachments is not None:
            raise ValidationError("only manual reports may have a description or attachments")
    else:
        if description is not None:
            require_string(description, "description", None, 4000)
            if "\x00" in description:
                raise ValidationError("description must be text")
        if attachments is not None:
            if not isinstance(attachments, list) or len(attachments) > 64:
                raise ValidationError("attachments is invalid")
            total_bytes = 0
            for attachment in attachments:
                require_keys(attachment, ("name", "kind", "mime", "data_base64"), "attachment")
                require_string(attachment["name"], "attachment.name",
                               re.compile(r"^[A-Za-z0-9._-]{1,100}$"), 100)
                if attachment["kind"] not in ("screenshot", "color_attachment", "present"):
                    raise ValidationError("attachment.kind is invalid")
                if attachment["mime"] not in ("image/png", "image/jpeg"):
                    raise ValidationError("attachment.mime is invalid")
                data = require_string(attachment["data_base64"], "attachment.data_base64", None,
                                      ((max_attachment_bytes + 2) // 3) * 4 + 4)
                if len(data) > ((max_attachment_bytes + 2) // 3) * 4 + 4:
                    raise ValidationError("attachment is too large")
                try:
                    raw = base64.b64decode(data, validate=True)
                except Exception as error:
                    raise ValidationError("attachment data is not base64") from error
                if not raw or len(raw) > max_attachment_bytes:
                    raise ValidationError("attachment is too large")
                total_bytes += len(raw)
            if total_bytes > 8 * 1024 * 1024:
                raise ValidationError("attachments are too large")

    settings = report["settings"]
    if not isinstance(settings, dict) or len(settings) > MAX_SETTINGS:
        raise ValidationError("settings is invalid")
    for key, value in settings.items():
        if key not in SETTING_NAMES:
            raise ValidationError("setting is not allowed")
        if not isinstance(value, (bool, int)) or isinstance(value, float):
            raise ValidationError("setting value must be boolean or integer")
        if type(value) is int and (value < -2_147_483_648 or value > 4_294_967_295):
            raise ValidationError("setting integer is out of range")
    return report


class RateLimiter:
    def __init__(self, hourly_per_ip, daily_limit):
        self.hourly_per_ip = hourly_per_ip
        self.daily_limit = daily_limit
        self.lock = threading.Lock()
        self.seed = secrets.token_bytes(32)
        self.per_ip = {}
        self.daily = deque()

    def prune(self, now):
        cutoff_hour = now - 3600
        for key in list(self.per_ip.keys()):
            bucket = self.per_ip[key]
            while bucket and bucket[0] < cutoff_hour:
                bucket.popleft()
            if not bucket:
                del self.per_ip[key]
        cutoff_day = now - 86400
        while self.daily and self.daily[0] < cutoff_day:
            self.daily.popleft()

    def allow(self, address, now=None):
        now = time.time() if now is None else now
        with self.lock:
            self.prune(now)
            if self.daily_limit == 0:
                return False, "report_limit"
            if len(self.daily) >= self.daily_limit:
                return False, "report_limit"
            if self.hourly_per_ip == 0:
                return False, "rate_limited"
            key = hashlib.blake2b(address.encode("utf-8", "replace"), key=self.seed, digest_size=16).hexdigest()
            bucket = self.per_ip.setdefault(key, deque())
            if len(bucket) >= self.hourly_per_ip:
                return False, "rate_limited"
            bucket.append(now)
            self.daily.append(now)
            return True, ""


class Store:
    def __init__(self, data_dir):
        self.data_dir = Path(data_dir)
        self.data_dir.mkdir(parents=True, exist_ok=True, mode=0o700)
        try:
            os.chmod(self.data_dir, 0o700)
        except OSError:
            pass
        self.path = self.data_dir / "reports.sqlite3"
        self.lock = threading.Lock()
        self.db = sqlite3.connect(self.path, check_same_thread=False)
        self.db.execute("PRAGMA journal_mode=WAL")
        self.db.execute("PRAGMA synchronous=NORMAL")
        self.db.execute("""
            CREATE TABLE IF NOT EXISTS reports (
                id TEXT PRIMARY KEY,
                key_hash TEXT NOT NULL,
                received_at INTEGER NOT NULL,
                kind TEXT NOT NULL,
                build_tag TEXT NOT NULL,
                program_id TEXT NOT NULL,
                body TEXT NOT NULL,
                outcome TEXT NOT NULL DEFAULT ''
            )
        """)
        self.db.execute("CREATE INDEX IF NOT EXISTS reports_received ON reports(received_at)")
        self.db.commit()

    def close(self):
        with self.lock:
            self.db.close()

    def new_id(self):
        while True:
            parts = []
            for _ in range(2):
                parts.append("".join(secrets.choice(REPORT_ID_ALPHABET) for _ in range(4)))
            candidate = f"ER-{parts[0]}-{parts[1]}"
            with self.lock:
                row = self.db.execute("SELECT 1 FROM reports WHERE id = ?", (candidate,)).fetchone()
            if row is None:
                return candidate

    def add(self, report, now=None):
        now = int(time.time() if now is None else now)
        report_id = self.new_id()
        delete_key = secrets.token_urlsafe(32)
        key_hash = hashlib.sha256(delete_key.encode("utf-8")).hexdigest()
        game = report.get("game")
        program_id = game["program_id"] if game else ""
        body = json.dumps(report, ensure_ascii=False, separators=(",", ":"), sort_keys=True)
        with self.lock:
            self.db.execute(
                "INSERT INTO reports (id, key_hash, received_at, kind, build_tag, program_id, body) "
                "VALUES (?, ?, ?, ?, ?, ?, ?)",
                (report_id, key_hash, now, report["kind"], report["build"]["tag"], program_id, body),
            )
            self.db.commit()
        return report_id, delete_key

    def get(self, report_id):
        with self.lock:
            row = self.db.execute(
                "SELECT id, key_hash, received_at, kind, build_tag, program_id, body, outcome "
                "FROM reports WHERE id = ?",
                (report_id,),
            ).fetchone()
        if row is None:
            return None
        return {
            "id": row[0],
            "key_hash": row[1],
            "received_at": row[2],
            "kind": row[3],
            "build_tag": row[4],
            "program_id": row[5],
            "body": json.loads(row[6]),
            "outcome": row[7],
        }

    def authorized(self, report_id, key):
        if not isinstance(key, str) or not key:
            return False
        row = self.get(report_id)
        if row is None:
            return False
        digest = hashlib.sha256(key.encode("utf-8")).hexdigest()
        return hmac.compare_digest(digest, row["key_hash"])

    def delete(self, report_id, key):
        if not self.authorized(report_id, key):
            return False
        with self.lock:
            self.db.execute("DELETE FROM reports WHERE id = ?", (report_id,))
            self.db.commit()
        return True

    def list_reports(self):
        with self.lock:
            rows = self.db.execute(
                "SELECT id, received_at, kind, build_tag, program_id, outcome "
                "FROM reports ORDER BY received_at DESC"
            ).fetchall()
        return rows

    def cleanup(self, retention_days, now=None):
        now = int(time.time() if now is None else now)
        cutoff = now - int(retention_days) * 86400
        with self.lock:
            deleted = self.db.execute("DELETE FROM reports WHERE received_at < ?", (cutoff,)).rowcount
            self.db.commit()
        return deleted


class App:
    def __init__(self, config):
        self.config = config
        self.store = Store(config.data_dir)
        self.limiter = RateLimiter(config.hourly_per_ip, config.daily_limit)
        self.started = time.time()
        self.stopped = threading.Event()

    def accepting(self):
        if self.config.paused:
            return False, "paused"
        try:
            free = shutil.disk_usage(self.config.data_dir).free
        except OSError:
            free = 0
        if free < self.config.min_free_bytes:
            return False, "storage_full"
        return True, ""

    def cleanup_loop(self):
        while not self.stopped.wait(3600):
            try:
                self.store.cleanup(self.config.retention_days)
            except Exception as error:
                logging.error("retention cleanup failed: %s", error)

    def privacy_html(self):
        template = self.config.privacy_file.read_text(encoding="utf-8")
        return (
            template.replace("{{RETENTION_DAYS}}", str(self.config.retention_days))
            .replace("{{POLICY_VERSION}}", str(POLICY_VERSION))
            .replace("{{PUBLIC_URL}}", html.escape(self.config.public_url))
            .replace("{{CONTACT_URL}}", html.escape(self.config.contact_url))
            .replace("{{UPDATED}}", dt.date.today().isoformat())
        )


def security_headers(handler, content_type):
    handler.send_header("Content-Type", content_type)
    handler.send_header("X-Content-Type-Options", "nosniff")
    handler.send_header("Referrer-Policy", "no-referrer")
    handler.send_header("Permissions-Policy", "geolocation=(), microphone=(), camera=()")
    handler.send_header("Cache-Control", "no-store")


class UploadHandler(http.server.BaseHTTPRequestHandler):
    server_version = "EglantineCrashReports"
    sys_version = ""
    protocol_version = "HTTP/1.1"

    def log_message(self, format, *args):
        return

    def log_error(self, format, *args):
        return

    @property
    def app(self):
        return self.server.app

    def send_json(self, status, value):
        body = json.dumps(value, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        security_headers(self, "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def send_error_json(self, status, code, message):
        self.send_json(status, {"error": {"code": code, "message": message}})

    def send_html(self, status, text):
        body = text.encode("utf-8")
        self.send_response(status)
        security_headers(self, "text/html; charset=utf-8")
        self.send_header("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def client_address_key(self):
        if self.app.config.trust_proxy:
            forwarded = self.headers.get("X-Real-IP") or self.headers.get("X-Forwarded-For")
            if forwarded:
                return forwarded.split(",", 1)[0].strip()
        return self.client_address[0]

    def read_body(self):
        raw_length = self.headers.get("Content-Length")
        if raw_length is None:
            raise ValidationError("Content-Length is required")
        try:
            length = int(raw_length)
        except ValueError as error:
            raise ValidationError("Content-Length is invalid") from error
        if length < 0 or length > self.app.config.max_bytes:
            raise ValidationError("report too large")
        return self.rfile.read(length)

    def delete_key(self):
        return self.headers.get("X-Delete-Key", "")

    def report_id(self, path):
        suffix = path[len("/v1/reports/"):]
        if not REPORT_ID_RE.fullmatch(suffix):
            return None
        return suffix

    def do_GET(self):
        parsed = urllib.parse.urlsplit(self.path)
        path = parsed.path
        if path == "/healthz":
            self.send_json(200, {"ok": True})
            return
        if path == "/v1/status":
            accepting, reason = self.app.accepting()
            self.send_json(200, {
                "schema": SCHEMA_VERSION,
                "accepting": accepting,
                "reason": reason,
                "max_bytes": self.app.config.max_bytes,
                "retention_days": self.app.config.retention_days,
                "privacy_url": self.app.config.public_url + "/privacy",
                "message": self.app.config.message,
            })
            return
        if path.startswith("/v1/reports/"):
            report_id = self.report_id(path)
            if report_id is None:
                self.send_error_json(404, "not_found", "Report not found.")
                return
            key = self.delete_key() or urllib.parse.parse_qs(parsed.query).get("key", [""])[0]
            if not self.app.store.authorized(report_id, key):
                self.send_error_json(404, "not_found", "Report not found.")
                return
            row = self.app.store.get(report_id)
            received = dt.datetime.fromtimestamp(row["received_at"], tz=dt.UTC).date().isoformat()
            self.send_json(200, {
                "id": row["id"],
                "received_day": received,
                "outcome": row["outcome"],
                "report": row["body"],
            })
            return
        if path == "/privacy":
            self.send_html(200, self.app.privacy_html())
            return
        if path == "/":
            self.send_html(200, (
                "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\">"
                "<title>Eglantine crash and bug reports</title></head><body>"
                "<h1>Eglantine crash and bug reports</h1>"
                "<p>This service receives opt-in crash reports and manual bug reports that "
                "Eglantine users explicitly choose to send. Manual reports can include a "
                "description, a redacted log and frame images; automatic crash reports do not. "
                "Read the privacy notice before sending.</p>"
                f"<p><a href=\"{html.escape(self.app.config.public_url)}/privacy\">Privacy notice</a></p>"
                "</body></html>"
            ))
            return
        self.send_error_json(404, "not_found", "Not found.")

    def do_POST(self):
        parsed = urllib.parse.urlsplit(self.path)
        if parsed.path != "/v1/reports":
            self.send_error_json(404, "not_found", "Not found.")
            return
        try:
            body = self.read_body()
            report = json.loads(body.decode("utf-8"))
            validate_report(report, self.app.config.max_log_bytes, self.app.config.max_attachment_bytes)
        except (ValidationError, UnicodeDecodeError, json.JSONDecodeError) as error:
            self.send_error_json(400, "invalid_report", str(error))
            return
        accepting, reason = self.app.accepting()
        if not accepting:
            self.send_error_json(503, reason or "unavailable", self.app.config.message or "Reports are not accepted right now.")
            return
        allowed, reason = self.app.limiter.allow(self.client_address_key())
        if not allowed:
            self.send_error_json(429 if reason == "rate_limited" else 503, reason, "Please try again later.")
            return
        report_id, delete_key = self.app.store.add(report)
        self.send_response(201)
        security_headers(self, "application/json; charset=utf-8")
        payload = json.dumps({
            "id": report_id,
            "delete_key": delete_key,
            "retention_days": self.app.config.retention_days,
        }).encode("utf-8")
        self.send_header("Location", f"/v1/reports/{report_id}")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_DELETE(self):
        parsed = urllib.parse.urlsplit(self.path)
        if not parsed.path.startswith("/v1/reports/"):
            self.send_error_json(404, "not_found", "Not found.")
            return
        report_id = self.report_id(parsed.path)
        if report_id is None:
            self.send_error_json(404, "not_found", "Report not found.")
            return
        key = self.delete_key() or urllib.parse.parse_qs(parsed.query).get("key", [""])[0]
        if not self.app.store.delete(report_id, key):
            self.send_error_json(404, "not_found", "Report not found.")
            return
        self.send_response(204)
        security_headers(self, "application/json; charset=utf-8")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_PUT(self):
        self.send_error_json(405, "method_not_allowed", "Method not allowed.")

    def do_PATCH(self):
        self.send_error_json(405, "method_not_allowed", "Method not allowed.")


class AdminHandler(http.server.BaseHTTPRequestHandler):
    server_version = "EglantineCrashAdmin"
    sys_version = ""
    protocol_version = "HTTP/1.1"

    def log_message(self, format, *args):
        return

    def log_error(self, format, *args):
        return

    @property
    def app(self):
        return self.server.app

    def authorized(self):
        if self.app.config.admin_token:
            header = self.headers.get("Authorization", "")
            if header.startswith("Bearer "):
                return hmac.compare_digest(header[7:], self.app.config.admin_token)
            if header.startswith("Basic "):
                try:
                    decoded = base64.b64decode(header[6:]).decode("utf-8")
                except Exception:
                    return False
                if ":" in decoded:
                    user, password = decoded.split(":", 1)
                    return user == "admin" and hmac.compare_digest(password, self.app.config.admin_token)
            return False
        if self.app.config.local_login:
            return self.client_address[0] in ("127.0.0.1", "::1")
        return False

    def send_text(self, status, text, content_type="text/plain; charset=utf-8"):
        body = text.encode("utf-8")
        self.send_response(status)
        security_headers(self, content_type)
        self.send_header("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'self'")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def require_auth(self):
        if not self.app.config.admin_token and not self.app.config.local_login:
            self.send_text(503, "admin_disabled\n")
            return False
        if not self.authorized():
            self.send_response(401)
            security_headers(self, "text/plain; charset=utf-8")
            self.send_header("WWW-Authenticate", "Basic realm=\"Eglantine crash reports\"")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return False
        return True

    def do_GET(self):
        if not self.require_auth():
            return
        path = urllib.parse.urlsplit(self.path).path
        if path == "/":
            rows = self.app.store.list_reports()
            items = "".join(
                f"<tr><td><a href=\"/report/{html.escape(r[0])}\">{html.escape(r[0])}</a></td>"
                f"<td>{dt.datetime.fromtimestamp(r[1], tz=dt.UTC).isoformat()}</td>"
                f"<td>{html.escape(r[2])}</td><td>{html.escape(r[3])}</td>"
                f"<td>{html.escape(r[4])}</td><td>{html.escape(r[5])}</td></tr>"
                for r in rows
            )
            page = (
                "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\">"
                "<title>Eglantine crash reports</title>"
                "<style>body{font-family:system-ui,sans-serif;margin:2rem;}table{border-collapse:collapse;}"
                "td,th{border-bottom:1px solid #ddd;padding:.35rem .5rem;text-align:left;}</style>"
                "</head><body><h1>Eglantine crash reports</h1>"
                f"<p>Stored reports: {len(rows)}. Retention: {self.app.config.retention_days} days.</p>"
                "<table><tr><th>ID</th><th>Received</th><th>Kind</th><th>Build</th><th>Game</th><th>Outcome</th></tr>"
                f"{items}</table></body></html>"
            )
            self.send_text(200, page, "text/html; charset=utf-8")
            return
        if path.startswith("/report/"):
            report_id = path[len("/report/"):]
            row = self.app.store.get(report_id)
            if row is None:
                self.send_text(404, "Report not found.\n")
                return
            body_text = json.dumps(row["body"], ensure_ascii=False, indent=2, sort_keys=True)
            page = (
                "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\">"
                "<title>Report</title><style>body{font-family:system-ui,sans-serif;margin:2rem;}"
                "pre{background:#f4f4f6;padding:1rem;overflow:auto;}</style></head><body>"
                f"<p><a href=\"/\">All reports</a></p><h1>{html.escape(report_id)}</h1>"
                f"<p>Kind: {html.escape(row['kind'])} · Build: {html.escape(row['build_tag'])} · "
                f"Received: {dt.datetime.fromtimestamp(row['received_at'], tz=dt.UTC).isoformat()}</p>"
                f"<form method=\"post\" action=\"/delete/{html.escape(report_id)}\">"
                "<button type=\"submit\">Delete report</button></form>"
                f"<pre>{html.escape(body_text)}</pre></body></html>"
            )
            self.send_text(200, page, "text/html; charset=utf-8")
            return
        self.send_text(404, "Not found.\n")

    def do_POST(self):
        if not self.require_auth():
            return
        path = urllib.parse.urlsplit(self.path).path
        if path.startswith("/delete/"):
            report_id = path[len("/delete/"):]
            with self.app.store.lock:
                deleted = self.app.store.db.execute("DELETE FROM reports WHERE id = ?", (report_id,)).rowcount
                self.app.store.db.commit()
            if deleted == 0:
                self.send_text(404, "Report not found.\n")
            else:
                self.send_response(303)
                security_headers(self, "text/plain; charset=utf-8")
                self.send_header("Location", "/")
                self.send_header("Content-Length", "0")
                self.end_headers()
            return
        self.send_text(404, "Not found.\n")


class ThreadedServer(http.server.ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True

    def __init__(self, address, handler, app):
        super().__init__(address, handler)
        self.app = app

    def handle_error(self, request, client_address):
        logging.exception("request failed")


def serve(config, ready=None):
    app = App(config)
    app.store.cleanup(config.retention_days)
    cleanup_thread = threading.Thread(target=app.cleanup_loop, daemon=True)
    cleanup_thread.start()
    upload = ThreadedServer((config.upload_host, config.upload_port), UploadHandler, app)
    admin = ThreadedServer((config.admin_host, config.admin_port), AdminHandler, app)
    threads = [
        threading.Thread(target=upload.serve_forever, daemon=True),
        threading.Thread(target=admin.serve_forever, daemon=True),
    ]
    for thread in threads:
        thread.start()
    if ready is not None:
        ready((upload.server_address, admin.server_address))
    stopping = threading.Event()

    def stop(signum=None, frame=None):
        stopping.set()

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    logging.info("uploads on %s, admin on %s", upload.server_address, admin.server_address)
    if not config.admin_token and not config.local_login:
        logging.info("admin disabled until CRASH_REPORTS_ADMIN_TOKEN is configured")
    try:
        while not stopping.wait(1):
            pass
    finally:
        app.stopped.set()
        upload.shutdown()
        admin.shutdown()
        upload.server_close()
        admin.server_close()
        app.store.close()
    return app


def main(argv):
    logging.basicConfig(level=logging.INFO, format="%(levelname)s: %(message)s")
    try:
        config = Config()
        if len(argv) > 1 and argv[1] == "check":
            App(config).store.close()
            print("configuration ok")
            return 0
        if len(argv) > 1 and argv[1] == "cleanup":
            app = App(config)
            deleted = app.store.cleanup(config.retention_days)
            app.store.close()
            print(f"deleted {deleted} expired reports")
            return 0
    except ConfigError as error:
        logging.error("configuration error: %s", error)
        return 2
    serve(config)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
