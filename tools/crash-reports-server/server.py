#!/usr/bin/env python3
# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import base64
import datetime as dt
import hashlib
import hmac
import html
import http.cookies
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
import urllib.error
import urllib.parse
import urllib.request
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
LOG_LEVEL_RE = re.compile(
    r"^\[[^\]\r\n]*\]\s+\S+\s+<(?P<level>Trace|Debug|Info|Warning|Error|Critical)>"
)
MEMORY_SIZES = frozenset({2, 4, 8, 12, 16, 24, 32, 48, 64, 96, 128, 192, 256, 512})
REPORT_KINDS = ("crash", "freeze", "manual", "device_lost", "out_of_memory", "launch_failed")
REPORT_STATUSES = ("unreviewed", "not_fixed", "fixed_untested", "fixed", "finished")
REPORT_STATUS_LABELS = {
    "unreviewed": "Unreviewed",
    "not_fixed": "Not fixed",
    "fixed_untested": "Fixed, untested",
    "fixed": "Fixed",
    "finished": "Finished",
}
REPORT_STATUS_ORDER = {status: index for index, status in enumerate(REPORT_STATUSES)}
DEFAULT_REPORT_STATUS = "unreviewed"
MAX_MESSAGE_CHARS = 4000
MAX_MESSAGE_BYTES = 16384
MAX_MESSAGE_REQUEST_BYTES = 32768
GITHUB_LOGIN_RE = re.compile(r"^[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?$")
REPORT_SUMMARY_FIELDS = (
    "id", "received_at", "kind", "build_tag", "program_id", "game_title", "outcome",
    "status", "status_label", "assignee", "message_count", "unread_messages",
    "description", "attachment_count", "size_bytes", "os", "os_version", "arch", "gpu",
    "gpu_driver", "gpu_api", "cpu", "memory_gib", "state", "build_channel", "log_bytes",
    "log_warnings", "log_errors", "log_criticals", "log_nvn_lines",
)
REPORT_STRING_FILTERS = {
    "kind": "kind",
    "status": "status",
    "assignee": "assignee",
    "os": "os",
    "os_version": "os_version",
    "arch": "arch",
    "gpu": "gpu",
    "gpu_driver": "gpu_driver",
    "gpu_api": "gpu_api",
    "cpu": "cpu",
    "state": "state",
    "build": "build_tag",
    "channel": "build_channel",
    "program_id": "program_id",
    "game_title": "game_title",
    "outcome": "outcome",
    "id": "id",
}
REPORT_MIN_FILTERS = {
    "min_images": "attachment_count",
    "min_errors": "log_errors",
    "min_criticals": "log_criticals",
    "min_warnings": "log_warnings",
    "min_nvn": "log_nvn_lines",
    "min_log_bytes": "log_bytes",
    "min_size": "size_bytes",
    "min_memory": "memory_gib",
}
REPORT_MAX_FILTERS = {
    "max_images": "attachment_count",
    "max_errors": "log_errors",
    "max_criticals": "log_criticals",
    "max_warnings": "log_warnings",
    "max_nvn": "log_nvn_lines",
    "max_log_bytes": "log_bytes",
    "max_size": "size_bytes",
    "max_memory": "memory_gib",
}
REPORT_BOOL_FILTERS = {
    "has_log": "log_bytes",
    "has_images": "attachment_count",
    "has_warnings": "log_warnings",
    "has_errors": "log_errors",
    "has_criticals": "log_criticals",
    "has_nvn": "log_nvn_lines",
    "has_assignee": "assignee",
    "has_messages": "message_count",
    "has_unread_messages": "unread_messages",
}
REPORT_SORT_FIELDS = {
    "id": "id",
    "received": "received_at",
    "kind": "kind",
    "status": "status",
    "assignee": "assignee",
    "build": "build_tag",
    "channel": "build_channel",
    "os": "os",
    "os_version": "os_version",
    "arch": "arch",
    "gpu": "gpu",
    "gpu_driver": "gpu_driver",
    "gpu_api": "gpu_api",
    "cpu": "cpu",
    "memory": "memory_gib",
    "game": "game_title",
    "game_id": "program_id",
    "state": "state",
    "description": "description",
    "images": "attachment_count",
    "warnings": "log_warnings",
    "errors": "log_errors",
    "criticals": "log_criticals",
    "nvn": "log_nvn_lines",
    "log": "log_bytes",
    "messages": "message_count",
    "unread": "unread_messages",
    "size": "size_bytes",
    "outcome": "outcome",
}
LOG_TYPES = ("all", "warning", "error", "critical", "nvn")
LOG_SORTS = {
    "time": "time",
    "oldest": "time",
    "newest": "newest",
    "latest": "newest",
    "type": "type",
}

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


def normalize_admin_path(value):
    value = (value or "").strip()
    if not value or value == "/":
        return ""
    if not value.startswith("/"):
        value = "/" + value
    return value.rstrip("/")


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
        self.message_hourly_per_ip = env_int(
            merged, "CRASH_REPORTS_MESSAGE_HOURLY_PER_IP", 60, 0, 100_000
        )
        self.min_free_bytes = env_int(merged, "CRASH_REPORTS_MIN_FREE_MIB", 1024, 0, 1_000_000) * 1024 * 1024
        self.paused = env_value("CRASH_REPORTS_PAUSED", "0", merged) in {"1", "true", "yes"}
        self.message = env_value("CRASH_REPORTS_MESSAGE", "", merged)
        self.trust_proxy = env_value("CRASH_REPORTS_TRUST_PROXY", "0", merged) in {"1", "true", "yes"}
        self.public_url = env_value("CRASH_REPORTS_PUBLIC_URL", "https://reports.eglantine-emu.org", merged).rstrip("/")
        self.discord_webhook = env_value("CRASH_REPORTS_DISCORD_WEBHOOK", "", merged).strip()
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
        self.admin_path = normalize_admin_path(env_value("CRASH_REPORTS_ADMIN_PATH", "", merged))
        self.github_client_id = env_value("CRASH_REPORTS_GITHUB_CLIENT_ID", "", merged)
        self.github_client_secret = env_value("CRASH_REPORTS_GITHUB_CLIENT_SECRET", "", merged)
        self.github_orgs = [
            org.strip()
            for org in env_value(
                "CRASH_REPORTS_GITHUB_ORGS", "Eglantine-Community", merged
            ).split(",")
            if org.strip()
        ]
        self.github_api = env_value(
            "CRASH_REPORTS_GITHUB_API", "https://api.github.com", merged
        ).rstrip("/")
        self.github_oauth = env_value(
            "CRASH_REPORTS_GITHUB_OAUTH",
            "https://github.com/login/oauth/access_token",
            merged,
        )
        self.github_authorize = env_value(
            "CRASH_REPORTS_GITHUB_AUTHORIZE",
            "https://github.com/login/oauth/authorize",
            merged,
        )
        self.session_secret = (
            env_value("CRASH_REPORTS_SESSION_SECRET", "", merged)
            or self.admin_token
            or secrets.token_urlsafe(32)
        )
        self.github_enabled = bool(
            self.github_client_id and self.github_client_secret and self.github_orgs
        )
        self.local_login = env_value("CRASH_REPORTS_LOCAL_LOGIN", "0", merged) in {"1", "true", "yes"}
        self.privacy_file = Path(env_value(
            "CRASH_REPORTS_PRIVACY_FILE",
            str(Path(__file__).resolve().parent / "privacy.html"),
            merged,
        ))
        self.game_titles_file = Path(env_value(
            "CRASH_REPORTS_GAME_TITLES",
            str(Path(__file__).resolve().parent / "game_titles.json"),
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


def normalize_status(value, strict=True):
    if not isinstance(value, str):
        raise ValidationError("status must be a string")
    raw = value.strip()
    if raw in REPORT_STATUSES:
        return raw
    folded = raw.casefold()
    for key, label in REPORT_STATUS_LABELS.items():
        if folded in (key.casefold(), label.casefold()):
            return key
    normalized = re.sub(r"[^a-z0-9]+", "_", folded).strip("_")
    if normalized in REPORT_STATUSES:
        return normalized
    if strict:
        raise ValidationError("status is invalid")
    return ""


def normalize_assignee(value):
    if not isinstance(value, str):
        raise ValidationError("assignee must be a string")
    value = value.strip()
    if not value:
        return ""
    if not GITHUB_LOGIN_RE.fullmatch(value):
        raise ValidationError("assignee is invalid")
    return value


def resolve_assignee(value, identity):
    if isinstance(value, str) and value.strip() == "me":
        login = identity.get("login", "") if isinstance(identity, dict) else ""
        if login:
            return login
    return normalize_assignee(value)


def validate_message_body(value):
    if not isinstance(value, str):
        raise ValidationError("message body must be a string")
    if "\x00" in value:
        raise ValidationError("message body must be text")
    if len(value) > MAX_MESSAGE_CHARS or len(value.encode("utf-8")) > MAX_MESSAGE_BYTES:
        raise ValidationError("message is too long")
    if not value.strip():
        raise ValidationError("message must not be empty")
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


def log_line_level(line):
    match = LOG_LEVEL_RE.match(line)
    return match.group("level") if match is not None else ""


def analyze_log(log):
    lines = log.splitlines() if isinstance(log, str) and log else []
    counts = {
        "bytes": len(log.encode("utf-8")) if isinstance(log, str) else 0,
        "warnings": 0,
        "errors": 0,
        "criticals": 0,
        "nvn_lines": 0,
    }
    findings = []
    for number, line in enumerate(lines, 1):
        if "nvn" in line.casefold():
            counts["nvn_lines"] += 1
        level = log_line_level(line)
        if level == "Warning":
            counts["warnings"] += 1
            findings.append((number, level, line))
        elif level == "Error":
            counts["errors"] += 1
            findings.append((number, level, line))
        elif level == "Critical":
            counts["criticals"] += 1
            findings.append((number, level, line))
    return counts, findings, lines


def normalize_log_options(query):
    log_type = query.get("log_type", ["all"])[0].strip().lower()
    if log_type not in LOG_TYPES:
        log_type = "all"
    raw_sort = query.get("log_sort", ["time"])[0].strip().lower()
    return log_type, LOG_SORTS.get(raw_sort, "time")


def select_log_lines(log_lines, log_type, log_sort):
    entries = []
    for number, line in enumerate(log_lines, 1):
        level = log_line_level(line)
        is_nvn = "nvn" in line.casefold()
        if log_type == "warning" and level != "Warning":
            continue
        if log_type == "error" and level != "Error":
            continue
        if log_type == "critical" and level != "Critical":
            continue
        if log_type == "nvn" and not is_nvn:
            continue
        entries.append((number, line, level))
    if log_sort == "newest":
        entries.reverse()
    elif log_sort == "type":
        order = {"Critical": 0, "Error": 1, "Warning": 2, "Info": 3, "Debug": 4,
                 "Trace": 5}
        entries.sort(key=lambda entry: order.get(entry[2], 6))
    return entries


def query_optional_bool(query, name):
    raw = query.get(name, [""])[0].strip().lower()
    if raw in ("1", "true", "yes", "on"):
        return True
    if raw in ("0", "false", "no", "off"):
        return False
    return None


def parse_time_bound(raw, end_of_day=False):
    raw = raw.strip()
    if not raw:
        return None
    try:
        if re.fullmatch(r"\d{4}-\d{2}-\d{2}", raw):
            day = dt.date.fromisoformat(raw)
            moment = dt.datetime(day.year, day.month, day.day, tzinfo=dt.UTC)
            if end_of_day:
                moment += dt.timedelta(days=1)
            return moment.timestamp()
        text = raw[:-1] + "+00:00" if raw.endswith(("Z", "z")) else raw
        moment = dt.datetime.fromisoformat(text)
        if moment.tzinfo is None:
            moment = moment.replace(tzinfo=dt.UTC)
        return moment.timestamp()
    except ValueError:
        return None


def attachment_metadata(attachment):
    metadata = {key: value for key, value in attachment.items() if key != "data_base64"}
    data = attachment.get("data_base64")
    if isinstance(data, str):
        try:
            metadata["bytes"] = len(base64.b64decode(data, validate=True))
        except Exception:
            metadata["bytes"] = 0
    return metadata


def log_metrics(counts, total_lines):
    return {
        "bytes": counts["bytes"],
        "total_lines": total_lines,
        "warnings": counts["warnings"],
        "errors": counts["errors"],
        "criticals": counts["criticals"],
        "nvn_lines": counts["nvn_lines"],
    }


def format_message(message, public=False):
    view = {
        "id": message["id"],
        "author": message["author"],
        "author_login": message["author_login"] if message["author"] == "maintainer" else "",
        "body": message["body"],
        "created_at": dt.datetime.fromtimestamp(message["created_at"], tz=dt.UTC).isoformat(),
    }
    if public:
        view["read"] = (
            bool(message["read_by_sender"]) if message["author"] == "maintainer" else True
        )
    else:
        view["read_by_sender"] = bool(message["read_by_sender"])
        view["read_by_maintainer"] = bool(message["read_by_maintainer"])
    return view


def load_game_titles(path):
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    if not isinstance(data, dict):
        return {}
    return {
        key.upper(): value
        for key, value in data.items()
        if isinstance(key, str) and isinstance(value, str)
        and re.fullmatch(r"[0-9A-Fa-f]{16}", key)
        and value.strip()
    }


def report_notification(report_id, report, report_url, game_title=""):
    kind = report.get("kind", "")
    build = report.get("build") if isinstance(report.get("build"), dict) else {}
    platform = report.get("platform") if isinstance(report.get("platform"), dict) else {}
    hardware = report.get("hardware") if isinstance(report.get("hardware"), dict) else {}
    game = report.get("game") if isinstance(report.get("game"), dict) else {}
    failure = report.get("failure") if isinstance(report.get("failure"), dict) else {}
    attachments = report.get("attachments")
    image_count = len(attachments) if isinstance(attachments, list) else 0
    labels = {
        "crash": "crash",
        "freeze": "freeze",
        "manual": "bug",
        "device_lost": "device loss",
        "out_of_memory": "out of memory",
        "launch_failed": "launch failure",
    }
    colors = {
        "crash": 15548997,
        "freeze": 3447003,
        "manual": 5763719,
        "device_lost": 15158332,
        "out_of_memory": 15158332,
        "launch_failed": 15105570,
    }
    system = " ".join(
        str(part) for part in (
            platform.get("os"), platform.get("os_version"), platform.get("arch")
        ) if part
    )
    gpu = " ".join(
        str(part) for part in (
            hardware.get("gpu"), hardware.get("gpu_driver"), hardware.get("gpu_api")
        ) if part
    )
    game_text = ""
    if game.get("program_id") or game_title:
        game_text = game_title or str(game.get("program_id"))
        if game.get("version"):
            game_text += f" · {game['version']}"
    fields = [
        {"name": "Kind", "value": kind or "unknown", "inline": True},
        {"name": "Build", "value": str(build.get("tag") or "unknown"), "inline": True},
    ]
    if system:
        fields.append({"name": "System", "value": system[:1024], "inline": False})
    if gpu:
        fields.append({"name": "GPU", "value": gpu[:1024], "inline": False})
    if game_text:
        fields.append({"name": "Game", "value": game_text[:1024], "inline": True})
    if failure.get("code"):
        fields.append({"name": "Code", "value": str(failure["code"])[:1024], "inline": True})
    if image_count:
        fields.append({"name": "Images", "value": str(image_count), "inline": True})
    label = labels.get(kind, kind or "report")
    return {
        "allowed_mentions": {"parse": []},
        "embeds": [
            {
                "title": f"New {label} report {report_id}",
                "url": report_url,
                "color": colors.get(kind, 8421504),
                "fields": fields,
                "timestamp": dt.datetime.now(dt.UTC).replace(microsecond=0).isoformat()
                .replace("+00:00", "Z"),
                "footer": {"text": "Eglantine crash reports"},
            }
        ],
    }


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
            if self.daily_limit is not None:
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
            if self.daily_limit is not None:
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
        self.db.execute("PRAGMA foreign_keys=ON")
        self.db.execute("""
            CREATE TABLE IF NOT EXISTS reports (
                id TEXT PRIMARY KEY,
                key_hash TEXT NOT NULL,
                received_at INTEGER NOT NULL,
                kind TEXT NOT NULL,
                build_tag TEXT NOT NULL,
                program_id TEXT NOT NULL,
                body TEXT NOT NULL,
                outcome TEXT NOT NULL DEFAULT '',
                description TEXT NOT NULL DEFAULT '',
                attachment_count INTEGER NOT NULL DEFAULT 0,
                log_bytes INTEGER NOT NULL DEFAULT 0,
                log_warnings INTEGER NOT NULL DEFAULT 0,
                log_errors INTEGER NOT NULL DEFAULT 0,
                log_criticals INTEGER NOT NULL DEFAULT 0,
                log_nvn_lines INTEGER NOT NULL DEFAULT 0,
                status TEXT NOT NULL DEFAULT 'unreviewed',
                assignee TEXT NOT NULL DEFAULT ''
            )
        """)
        self.db.execute("""
            CREATE TABLE IF NOT EXISTS messages (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                report_id TEXT NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
                author TEXT NOT NULL CHECK(author IN ('maintainer', 'sender')),
                author_login TEXT NOT NULL DEFAULT '',
                body TEXT NOT NULL,
                created_at INTEGER NOT NULL,
                read_by_sender INTEGER NOT NULL DEFAULT 0,
                read_by_maintainer INTEGER NOT NULL DEFAULT 0
            )
        """)
        columns = {row[1] for row in self.db.execute("PRAGMA table_info(reports)")}
        if "description" not in columns:
            self.db.execute("ALTER TABLE reports ADD COLUMN description TEXT NOT NULL DEFAULT ''")
        if "attachment_count" not in columns:
            self.db.execute(
                "ALTER TABLE reports ADD COLUMN attachment_count INTEGER NOT NULL DEFAULT 0"
            )
        added_log_columns = False
        for name in ("log_bytes", "log_warnings", "log_errors", "log_criticals",
                     "log_nvn_lines"):
            if name not in columns:
                self.db.execute(
                    f"ALTER TABLE reports ADD COLUMN {name} INTEGER NOT NULL DEFAULT 0"
                )
                added_log_columns = True
        if "status" not in columns:
            self.db.execute(
                "ALTER TABLE reports ADD COLUMN status TEXT NOT NULL DEFAULT 'unreviewed'"
            )
        if "assignee" not in columns:
            self.db.execute("ALTER TABLE reports ADD COLUMN assignee TEXT NOT NULL DEFAULT ''")
        if added_log_columns:
            self.backfill_log_metrics()
        self.db.execute("CREATE INDEX IF NOT EXISTS reports_received ON reports(received_at)")
        self.db.execute("CREATE INDEX IF NOT EXISTS reports_status ON reports(status)")
        self.db.execute("CREATE INDEX IF NOT EXISTS messages_report ON messages(report_id, id)")
        self.db.commit()

    def backfill_log_metrics(self):
        rows = self.db.execute("SELECT id, body FROM reports").fetchall()
        updates = []
        for report_id, raw_body in rows:
            try:
                report = json.loads(raw_body)
            except (TypeError, ValueError):
                continue
            log = report.get("log") if isinstance(report, dict) else None
            counts, _, _ = analyze_log(log)
            updates.append(
                (
                    counts["bytes"],
                    counts["warnings"],
                    counts["errors"],
                    counts["criticals"],
                    counts["nvn_lines"],
                    report_id,
                )
            )
        if updates:
            self.db.executemany(
                "UPDATE reports SET log_bytes = ?, log_warnings = ?, log_errors = ?, "
                "log_criticals = ?, log_nvn_lines = ? WHERE id = ?",
                updates,
            )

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
        description = report.get("description", "")
        if not isinstance(description, str):
            description = ""
        attachments = report.get("attachments")
        attachment_count = len(attachments) if isinstance(attachments, list) else 0
        log_counts, _, _ = analyze_log(report.get("log"))
        with self.lock:
            self.db.execute(
                "INSERT INTO reports (id, key_hash, received_at, kind, build_tag, program_id, body, "
                "description, attachment_count, log_bytes, log_warnings, log_errors, "
                "log_criticals, log_nvn_lines) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                (
                    report_id,
                    key_hash,
                    now,
                    report["kind"],
                    report["build"]["tag"],
                    program_id,
                    body,
                    description,
                    attachment_count,
                    log_counts["bytes"],
                    log_counts["warnings"],
                    log_counts["errors"],
                    log_counts["criticals"],
                    log_counts["nvn_lines"],
                ),
            )
            self.db.commit()
        return report_id, delete_key

    def get(self, report_id):
        with self.lock:
            row = self.db.execute(
                "SELECT id, key_hash, received_at, kind, build_tag, program_id, body, outcome, "
                "status, assignee FROM reports WHERE id = ?",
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
            "status": row[8] or DEFAULT_REPORT_STATUS,
            "assignee": row[9] or "",
        }

    def update_triage(self, report_id, status=None, assignee=None):
        assignments = []
        parameters = []
        if status is not None:
            assignments.append("status = ?")
            parameters.append(status)
        if assignee is not None:
            assignments.append("assignee = ?")
            parameters.append(assignee)
        if not assignments:
            return False
        parameters.append(report_id)
        with self.lock:
            changed = self.db.execute(
                "UPDATE reports SET " + ", ".join(assignments) + " WHERE id = ?",
                parameters,
            ).rowcount
            self.db.commit()
        return changed != 0

    def add_message(self, report_id, author, author_login, body, now=None):
        now = int(time.time() if now is None else now)
        read_by_sender = 1 if author == "sender" else 0
        read_by_maintainer = 1 if author == "maintainer" else 0
        with self.lock:
            exists = self.db.execute(
                "SELECT 1 FROM reports WHERE id = ?", (report_id,)
            ).fetchone()
            if exists is None:
                return None
            cursor = self.db.execute(
                "INSERT INTO messages (report_id, author, author_login, body, created_at, "
                "read_by_sender, read_by_maintainer) VALUES (?, ?, ?, ?, ?, ?, ?)",
                (
                    report_id,
                    author,
                    author_login,
                    body,
                    now,
                    read_by_sender,
                    read_by_maintainer,
                ),
            )
            message_id = cursor.lastrowid
            self.db.commit()
        return {
            "id": message_id,
            "report_id": report_id,
            "author": author,
            "author_login": author_login,
            "body": body,
            "created_at": now,
            "read_by_sender": bool(read_by_sender),
            "read_by_maintainer": bool(read_by_maintainer),
        }

    def list_messages(self, report_id, mark_read=None):
        with self.lock:
            marked = 0
            if mark_read == "sender":
                marked = self.db.execute(
                    "UPDATE messages SET read_by_sender = 1 "
                    "WHERE report_id = ? AND author = 'maintainer' AND read_by_sender = 0",
                    (report_id,),
                ).rowcount
            elif mark_read == "maintainer":
                marked = self.db.execute(
                    "UPDATE messages SET read_by_maintainer = 1 "
                    "WHERE report_id = ? AND author = 'sender' AND read_by_maintainer = 0",
                    (report_id,),
                ).rowcount
            if marked:
                self.db.commit()
            rows = self.db.execute(
                "SELECT id, author, author_login, body, created_at, read_by_sender, "
                "read_by_maintainer FROM messages WHERE report_id = ? "
                "ORDER BY created_at ASC, id ASC",
                (report_id,),
            ).fetchall()
        messages = [
            {
                "id": row[0],
                "author": row[1],
                "author_login": row[2],
                "body": row[3],
                "created_at": row[4],
                "read_by_sender": bool(row[5]),
                "read_by_maintainer": bool(row[6]),
            }
            for row in rows
        ]
        unread_from_sender = sum(
            1
            for message in messages
            if message["author"] == "sender" and not message["read_by_maintainer"]
        )
        unread_from_maintainer = sum(
            1
            for message in messages
            if message["author"] == "maintainer" and not message["read_by_sender"]
        )
        return messages, marked, unread_from_sender, unread_from_maintainer

    def message_counts(self, report_id):
        with self.lock:
            row = self.db.execute(
                "SELECT count(*), "
                "coalesce(sum(CASE WHEN author = 'sender' AND read_by_maintainer = 0 "
                "THEN 1 ELSE 0 END), 0), "
                "coalesce(sum(CASE WHEN author = 'maintainer' AND read_by_sender = 0 "
                "THEN 1 ELSE 0 END), 0) "
                "FROM messages WHERE report_id = ?",
                (report_id,),
            ).fetchone()
        return {
            "total": row[0],
            "unread_from_sender": row[1],
            "unread_from_maintainer": row[2],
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
            self.db.execute("DELETE FROM messages WHERE report_id = ?", (report_id,))
            self.db.execute("DELETE FROM reports WHERE id = ?", (report_id,))
            self.db.commit()
        return True

    def list_reports(self):
        with self.lock:
            rows = self.db.execute(
                "SELECT id, received_at, kind, build_tag, program_id, outcome, description, "
                "attachment_count, length(body), "
                "coalesce(json_extract(body, '$.platform.os'), ''), "
                "coalesce(json_extract(body, '$.platform.os_version'), ''), "
                "coalesce(json_extract(body, '$.platform.arch'), ''), "
                "coalesce(json_extract(body, '$.hardware.gpu'), ''), "
                "coalesce(json_extract(body, '$.hardware.gpu_driver'), ''), "
                "coalesce(json_extract(body, '$.hardware.gpu_api'), ''), "
                "coalesce(json_extract(body, '$.hardware.cpu'), ''), "
                "json_extract(body, '$.hardware.memory_gib'), "
                "coalesce(json_extract(body, '$.state'), ''), "
                "coalesce(json_extract(body, '$.build.channel'), ''), "
                "log_bytes, log_warnings, log_errors, log_criticals, log_nvn_lines, "
                "status, assignee, "
                "(SELECT count(*) FROM messages m WHERE m.report_id = reports.id), "
                "(SELECT count(*) FROM messages m WHERE m.report_id = reports.id "
                "AND m.author = 'sender' AND m.read_by_maintainer = 0) "
                "FROM reports ORDER BY received_at DESC"
            ).fetchall()
        return rows

    def count(self):
        with self.lock:
            return self.db.execute("SELECT count(*) FROM reports").fetchone()[0]

    def delete_by_id(self, report_id):
        with self.lock:
            deleted = self.db.execute(
                "SELECT 1 FROM reports WHERE id = ?", (report_id,)
            ).fetchone()
            if deleted is None:
                return False
            self.db.execute("DELETE FROM messages WHERE report_id = ?", (report_id,))
            self.db.execute("DELETE FROM reports WHERE id = ?", (report_id,))
            self.db.commit()
        return True

    def cleanup(self, retention_days, now=None):
        now = int(time.time() if now is None else now)
        cutoff = now - int(retention_days) * 86400
        with self.lock:
            self.db.execute(
                "DELETE FROM messages WHERE report_id IN "
                "(SELECT id FROM reports WHERE received_at < ?)",
                (cutoff,),
            )
            deleted = self.db.execute(
                "DELETE FROM reports WHERE received_at < ?", (cutoff,)
            ).rowcount
            self.db.commit()
        return deleted


class GitHubAuthError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message


class GitHubAuth:
    def __init__(self, config):
        self.config = config
        self.lock = threading.Lock()
        self.cache = {}

    def request(self, method, url, data=None, headers=None):
        all_headers = {
            "Accept": "application/vnd.github+json",
            "User-Agent": "EglantineCrashReports",
        }
        all_headers.update(headers or {})
        request = urllib.request.Request(url, data=data, headers=all_headers, method=method)
        try:
            with urllib.request.urlopen(request, timeout=8) as response:
                return response.status, response.read(2_000_000)
        except urllib.error.HTTPError as error:
            try:
                return error.code, error.read(2_000_000)
            except Exception:
                return error.code, b""
            finally:
                error.close()
        except Exception:
            return 0, b""

    def json_request(self, method, url, data=None, headers=None):
        status, raw = self.request(method, url, data=data, headers=headers)
        try:
            value = json.loads(raw.decode("utf-8"))
        except Exception:
            value = None
        return status, value

    def exchange_code(self, code, redirect_uri):
        body = urllib.parse.urlencode(
            {
                "client_id": self.config.github_client_id,
                "client_secret": self.config.github_client_secret,
                "code": code,
                "redirect_uri": redirect_uri,
            }
        ).encode("utf-8")
        status, value = self.json_request(
            "POST",
            self.config.github_oauth,
            data=body,
            headers={
                "Accept": "application/json",
                "Content-Type": "application/x-www-form-urlencoded",
            },
        )
        if status != 200 or not isinstance(value, dict):
            raise GitHubAuthError(502, "GitHub login could not be completed.")
        if value.get("error"):
            raise GitHubAuthError(401, "GitHub refused the login request.")
        token = value.get("access_token")
        if not isinstance(token, str) or not token or len(token) > 512:
            raise GitHubAuthError(401, "GitHub returned no access token.")
        return token

    def verify_token(self, token):
        if not isinstance(token, str) or not token or len(token) > 512:
            raise GitHubAuthError(401, "GitHub token is missing or invalid.")
        if not re.fullmatch(r"(gh[pousr]_[A-Za-z0-9_]+|github_pat_[A-Za-z0-9_]+)", token):
            raise GitHubAuthError(401, "GitHub token is missing or invalid.")
        key = hashlib.sha256(token.encode("utf-8")).hexdigest()
        now = time.time()
        with self.lock:
            cached = self.cache.get(key)
            if cached and cached[0] > now:
                if isinstance(cached[1], GitHubAuthError):
                    raise cached[1]
                return dict(cached[1])
        headers = {"Authorization": f"Bearer {token}"}
        try:
            status, user = self.json_request(
                "GET", self.config.github_api + "/user", headers=headers
            )
            if status in (401, 403):
                raise GitHubAuthError(401, "GitHub token is invalid.")
            if status != 200 or not isinstance(user, dict):
                raise GitHubAuthError(502, "GitHub could not verify the account.")
            login = user.get("login")
            if not isinstance(login, str) or not login or len(login) > 100:
                raise GitHubAuthError(502, "GitHub returned an invalid account.")
            matched = []
            for org in self.config.github_orgs:
                status, membership = self.json_request(
                    "GET",
                    self.config.github_api
                    + "/user/memberships/orgs/"
                    + urllib.parse.quote(org, safe=""),
                    headers=headers,
                )
                if status == 200 and isinstance(membership, dict) and membership.get("state") == "active":
                    matched.append(org)
            if not matched:
                status, listed = self.json_request(
                    "GET",
                    self.config.github_api + "/user/orgs?per_page=100",
                    headers=headers,
                )
                if status == 200 and isinstance(listed, list):
                    names = {
                        item.get("login", "").casefold()
                        for item in listed
                        if isinstance(item, dict) and isinstance(item.get("login"), str)
                    }
                    for org in self.config.github_orgs:
                        if org.casefold() in names and org not in matched:
                            matched.append(org)
            if not matched:
                raise GitHubAuthError(
                    403,
                    f"GitHub account {login} is not a member of an allowed organization.",
                )
            identity = {"via": "github", "login": login, "orgs": matched}
            with self.lock:
                self.cache[key] = (now + 120, identity)
            return dict(identity)
        except GitHubAuthError as error:
            with self.lock:
                self.cache[key] = (now + 60, error)
            raise


class App:
    def __init__(self, config):
        self.config = config
        self.store = Store(config.data_dir)
        self.limiter = RateLimiter(config.hourly_per_ip, config.daily_limit)
        self.message_limiter = RateLimiter(config.message_hourly_per_ip, None)
        self.github = GitHubAuth(config)
        self.game_titles = load_game_titles(config.game_titles_file)
        self.started = time.time()
        self.stopped = threading.Event()

    def game_title(self, program_id):
        if not program_id:
            return ""
        return self.game_titles.get(str(program_id).upper(), "")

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

    def notify_report(self, report_id, report):
        if not self.config.discord_webhook:
            return
        report_url = (
            f"{self.config.public_url}{self.config.admin_path}/report/"
            f"{urllib.parse.quote(report_id)}"
        )
        game = report.get("game") if isinstance(report.get("game"), dict) else {}
        game_title = self.game_title(game.get("program_id"))
        payload = report_notification(report_id, report, report_url, game_title)
        threading.Thread(target=self.post_webhook, args=(payload,), daemon=True).start()

    def post_webhook(self, payload):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        request = urllib.request.Request(
            self.config.discord_webhook,
            data=body,
            headers={
                "Content-Type": "application/json",
                "User-Agent": "EglantineCrashReports",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(request, timeout=8) as response:
                response.read(4096)
        except Exception as error:
            logging.warning("report notification failed: %s", error)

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
    handler.send_header("X-Frame-Options", "DENY")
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
        self.send_header("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def client_address_key(self):
        if self.app.config.trust_proxy:
            forwarded = self.headers.get("X-Real-IP") or self.headers.get("X-Forwarded-For")
            if forwarded:
                return forwarded.split(",", 1)[0].strip()
        return self.client_address[0]

    def read_body(self, maximum=None):
        raw_length = self.headers.get("Content-Length")
        if raw_length is None:
            raise ValidationError("Content-Length is required")
        try:
            length = int(raw_length)
        except ValueError as error:
            raise ValidationError("Content-Length is invalid") from error
        limit = self.app.config.max_bytes if maximum is None else min(
            maximum, self.app.config.max_bytes
        )
        if length < 0 or length > limit:
            raise ValidationError("request too large")
        return self.rfile.read(length)

    def delete_key(self):
        return self.headers.get("X-Delete-Key", "")

    def report_id(self, path):
        suffix = path[len("/v1/reports/"):]
        if not REPORT_ID_RE.fullmatch(suffix):
            return None
        return suffix

    def report_path(self, path):
        if not path.startswith("/v1/reports/"):
            return None, None
        parts = path[len("/v1/reports/"):].split("/")
        if not parts[0] or not REPORT_ID_RE.fullmatch(parts[0]):
            return None, None
        return parts[0], parts[1:]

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
            report_id, extra = self.report_path(path)
            if report_id is None:
                self.send_error_json(404, "not_found", "Report not found.")
                return
            query = urllib.parse.parse_qs(parsed.query)
            key = self.delete_key() or query.get("key", [""])[0]
            if not self.app.store.authorized(report_id, key):
                self.send_error_json(404, "not_found", "Report not found.")
                return
            row = self.app.store.get(report_id)
            if row is None:
                self.send_error_json(404, "not_found", "Report not found.")
                return
            if extra == ["messages"]:
                mark_read = query_optional_bool(query, "mark_read") is True
                messages, marked, _, unread = self.app.store.list_messages(
                    report_id, mark_read="sender" if mark_read else None
                )
                self.send_json(200, {
                    "report_id": report_id,
                    "status": row["status"],
                    "status_label": REPORT_STATUS_LABELS.get(row["status"], row["status"]),
                    "unread_messages": unread,
                    "marked_read": marked,
                    "messages": [format_message(message, public=True) for message in messages],
                })
                return
            if extra:
                self.send_error_json(404, "not_found", "Report not found.")
                return
            received = dt.datetime.fromtimestamp(row["received_at"], tz=dt.UTC).date().isoformat()
            counts = self.app.store.message_counts(report_id)
            self.send_json(200, {
                "id": row["id"],
                "received_day": received,
                "status": row["status"],
                "status_label": REPORT_STATUS_LABELS.get(row["status"], row["status"]),
                "outcome": row["outcome"],
                "message_count": counts["total"],
                "unread_messages": counts["unread_from_maintainer"],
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
        if parsed.path.startswith("/v1/reports/"):
            report_id, extra = self.report_path(parsed.path)
            if report_id is None:
                self.send_error_json(404, "not_found", "Report not found.")
                return
            query = urllib.parse.parse_qs(parsed.query)
            key = self.delete_key() or query.get("key", [""])[0]
            if not self.app.store.authorized(report_id, key):
                self.send_error_json(404, "not_found", "Report not found.")
                return
            if extra != ["messages"]:
                self.send_error_json(404, "not_found", "Report not found.")
                return
            allowed, reason = self.app.message_limiter.allow(self.client_address_key())
            if not allowed:
                self.send_error_json(
                    429 if reason == "rate_limited" else 503,
                    reason,
                    "Please try again later.",
                )
                return
            try:
                body = self.read_body(MAX_MESSAGE_REQUEST_BYTES)
                payload = json.loads(body.decode("utf-8"))
                require_keys(payload, ("body",), "message")
                text = validate_message_body(payload["body"])
            except (ValidationError, UnicodeDecodeError, json.JSONDecodeError) as error:
                self.send_error_json(400, "invalid_message", str(error))
                return
            message = self.app.store.add_message(report_id, "sender", "", text)
            if message is None:
                self.send_error_json(404, "not_found", "Report not found.")
                return
            self.send_json(201, {"message": format_message(message, public=True)})
            return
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
        self.app.notify_report(report_id, report)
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
    session_cookie = "eglantine_reports_session"
    state_cookie = "eglantine_reports_oauth_state"

    def log_message(self, format, *args):
        return

    def log_error(self, format, *args):
        return

    @property
    def app(self):
        return self.server.app

    @property
    def config(self):
        return self.app.config

    @property
    def identity(self):
        return getattr(self, "_identity", None) or {"via": "none", "login": "", "orgs": []}

    def admin_url(self, path):
        return self.config.admin_path + path

    def callback_url(self):
        return self.config.public_url + self.config.admin_path + "/auth/github/callback"

    def is_proxied(self):
        return bool(
            self.headers.get("X-Real-IP")
            or self.headers.get("X-Forwarded-For")
            or self.headers.get("X-Eglantine-Admin-Proxy")
        )

    def send_bytes(self, status, body, content_type, extra_headers=None, csp=None, head_only=False):
        self.send_response(status)
        security_headers(self, content_type)
        if csp is not None:
            self.send_header("Content-Security-Policy", csp)
        for name, value in extra_headers or ():
            self.send_header(name, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if not head_only:
            self.wfile.write(body)

    def send_text(self, status, text, content_type="text/plain; charset=utf-8"):
        self.send_bytes(
            status,
            text.encode("utf-8"),
            content_type,
            csp="default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'",
        )

    def send_html(self, status, text):
        self.send_bytes(
            status,
            text.encode("utf-8"),
            "text/html; charset=utf-8",
            csp="default-src 'none'; style-src 'unsafe-inline'; img-src data:; base-uri 'none'; form-action 'self'; frame-ancestors 'none'",
        )

    def send_json(self, status, value, extra_headers=None):
        body = json.dumps(value, ensure_ascii=False).encode("utf-8")
        self.send_bytes(status, body, "application/json; charset=utf-8", extra_headers=extra_headers)

    def send_error_json(self, status, code, message):
        self.send_json(status, {"error": {"code": code, "message": message}})

    def send_redirect(self, location, extra_cookies=None, status=302):
        self.send_response(status)
        security_headers(self, "text/plain; charset=utf-8")
        self.send_header("Location", location)
        for cookie in extra_cookies or ():
            self.send_header("Set-Cookie", cookie)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def cookie_value(self, name):
        raw = self.headers.get("Cookie", "")
        if not raw:
            return ""
        jar = http.cookies.SimpleCookie()
        try:
            jar.load(raw)
        except Exception:
            return ""
        morsel = jar.get(name)
        return morsel.value if morsel is not None else ""

    def cookie_header(self, name, value, max_age):
        path = self.config.admin_path or "/"
        secure = "; Secure" if self.config.public_url.startswith("https://") else ""
        return f"{name}={value}; Path={path}; Max-Age={max_age}; HttpOnly; SameSite=Lax{secure}"

    def session_token(self, identity):
        payload = {
            "login": identity["login"],
            "orgs": identity["orgs"],
            "via": "github",
            "exp": int(time.time()) + 12 * 3600,
        }
        raw = json.dumps(payload, separators=(",", ":"), sort_keys=True).encode("utf-8")
        data = base64.urlsafe_b64encode(raw).decode("ascii").rstrip("=")
        signature = hmac.new(
            self.config.session_secret.encode("utf-8"), data.encode("ascii"), hashlib.sha256
        ).hexdigest()
        return data + "." + signature

    def session_identity(self):
        token = self.cookie_value(self.session_cookie)
        if not token or "." not in token:
            return None
        data, signature = token.rsplit(".", 1)
        expected = hmac.new(
            self.config.session_secret.encode("utf-8"), data.encode("ascii"), hashlib.sha256
        ).hexdigest()
        if not hmac.compare_digest(signature, expected):
            return None
        try:
            padded = data + "=" * (-len(data) % 4)
            payload = json.loads(base64.urlsafe_b64decode(padded).decode("utf-8"))
        except Exception:
            return None
        if not isinstance(payload, dict) or payload.get("via") != "github":
            return None
        if not isinstance(payload.get("login"), str) or not isinstance(payload.get("orgs"), list):
            return None
        expires = payload.get("exp")
        if not isinstance(expires, int) or expires < time.time():
            return None
        return {
            "via": "github",
            "login": payload["login"],
            "orgs": [org for org in payload["orgs"] if isinstance(org, str)],
        }

    def admin_header_token(self):
        if self.is_proxied() or not self.config.admin_token:
            return False
        header = self.headers.get("Authorization", "")
        if header.startswith("Bearer "):
            return hmac.compare_digest(header[7:], self.config.admin_token)
        if header.startswith("Basic "):
            try:
                decoded = base64.b64decode(header[6:]).decode("utf-8")
            except Exception:
                return False
            if ":" in decoded:
                user, password = decoded.split(":", 1)
                return user == "admin" and hmac.compare_digest(password, self.config.admin_token)
        return False

    def auth_identity(self):
        session = self.session_identity()
        if session:
            self._auth_source = "session"
            return session, None
        if self.admin_header_token():
            self._auth_source = "admin_token"
            return {"via": "admin", "login": "admin", "orgs": []}, None
        if (
            not self.is_proxied()
            and self.config.local_login
            and self.client_address[0] in ("127.0.0.1", "::1")
        ):
            self._auth_source = "local"
            return {"via": "local", "login": "local", "orgs": []}, None
        header = self.headers.get("Authorization", "")
        if header.startswith("Bearer ") and self.config.github_enabled:
            token = header[7:].strip()
            if self.config.admin_token and hmac.compare_digest(token, self.config.admin_token):
                return None, (
                    403,
                    "forbidden",
                    "Admin token access is limited to localhost.",
                )
            try:
                self._auth_source = "github_token"
                return self.app.github.verify_token(token), None
            except GitHubAuthError as error:
                code = "invalid_github_token" if error.status == 401 else "github_forbidden"
                return None, (error.status, code, error.message)
        return None, None

    def require_mutation_origin(self, json_api=False, browser_form=False):
        require_origin = self._auth_source == "session" or (
            browser_form and self.identity.get("via") == "github"
        )
        if not require_origin:
            return True
        origin = self.headers.get("Origin", "")
        if origin and hmac.compare_digest(origin, self.config.public_url):
            return True
        if json_api:
            self.send_error_json(
                403, "cross_origin", "Cross-origin request is not allowed."
            )
        else:
            self.send_text(403, "Cross-origin form submission is not allowed.\n")
        return False

    def read_raw_body(self, maximum):
        raw_length = self.headers.get("Content-Length")
        if raw_length is None:
            raise ValidationError("Content-Length is required")
        try:
            length = int(raw_length)
        except ValueError as error:
            raise ValidationError("Content-Length is invalid") from error
        if length < 0 or length > maximum:
            raise ValidationError("request too large")
        return self.rfile.read(length)

    def read_json_body(self, maximum=MAX_MESSAGE_REQUEST_BYTES):
        raw = self.read_raw_body(maximum)
        try:
            value = json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as error:
            raise ValidationError("invalid JSON") from error
        if not isinstance(value, dict):
            raise ValidationError("body must be an object")
        return value

    def read_form_body(self, maximum=MAX_MESSAGE_REQUEST_BYTES):
        raw = self.read_raw_body(maximum)
        try:
            text = raw.decode("utf-8")
        except UnicodeDecodeError as error:
            raise ValidationError("invalid form") from error
        parsed = urllib.parse.parse_qs(text, keep_blank_values=True)
        return {key: values[0] if values else "" for key, values in parsed.items()}

    def require_auth(self, json_api=False):
        self._identity = None
        self._auth_source = ""
        if not (self.config.admin_token or self.config.local_login or self.config.github_enabled):
            if json_api:
                self.send_error_json(503, "admin_disabled", "The admin interface is disabled.")
            else:
                self.send_text(503, "admin_disabled\n")
            return False
        identity, failure = self.auth_identity()
        if identity is not None:
            self._identity = identity
            return True
        if failure is not None:
            status, code, message = failure
            if json_api:
                self.send_json(
                    status,
                    {"error": {"code": code, "message": message}},
                    extra_headers=(("WWW-Authenticate", "Bearer"),),
                )
            else:
                self.send_text(status, message + "\n")
            return False
        if self.config.github_enabled:
            if json_api:
                self.send_json(
                    401,
                    {
                        "error": {
                            "code": "auth_required",
                            "message": "A GitHub token for an allowed organization member is required.",
                        }
                    },
                    extra_headers=(("WWW-Authenticate", "Bearer"),),
                )
            elif self.command == "GET":
                self.send_redirect(self.admin_url("/auth/github/login"))
            else:
                self.send_text(401, "GitHub authentication required.\n")
            return False
        if self.is_proxied():
            if not self.config.github_enabled:
                if json_api:
                    self.send_error_json(
                        503, "github_login_disabled", "GitHub login is not configured."
                    )
                else:
                    self.send_text(503, "GitHub login is not configured.\n")
                return False
            if json_api:
                self.send_error_json(403, "forbidden", "Admin token access is limited to localhost.")
            else:
                self.send_text(403, "Admin token access is limited to localhost.\n")
            return False
        if json_api:
            self.send_json(
                401,
                {"error": {"code": "auth_required", "message": "Authentication is required."}},
                extra_headers=(("WWW-Authenticate", 'Basic realm="Eglantine crash reports"'),),
            )
        else:
            self.send_response(401)
            security_headers(self, "text/plain; charset=utf-8")
            self.send_header("WWW-Authenticate", 'Basic realm="Eglantine crash reports"')
            self.send_header("Content-Length", "0")
            self.end_headers()
        return False

    def handle_github_login(self):
        if not self.config.github_enabled:
            self.send_text(503, "GitHub login is not configured.\n")
            return
        state = secrets.token_urlsafe(24)
        query = urllib.parse.urlencode(
            {
                "client_id": self.config.github_client_id,
                "redirect_uri": self.callback_url(),
                "scope": "read:org",
                "state": state,
                "allow_signup": "false",
            }
        )
        self.send_redirect(
            self.config.github_authorize + "?" + query,
            extra_cookies=(self.cookie_header(self.state_cookie, state, 600),),
        )

    def handle_github_callback(self, query):
        if not self.config.github_enabled:
            self.send_text(503, "GitHub login is not configured.\n")
            return
        clear_state = self.cookie_header(self.state_cookie, "", 0)
        state = query.get("state", [""])[0]
        expected = self.cookie_value(self.state_cookie)
        if not state or not expected or not hmac.compare_digest(state, expected):
            self.send_bytes(
                400,
                b"Invalid GitHub login state.\n",
                "text/plain; charset=utf-8",
                extra_headers=(("Set-Cookie", clear_state),),
            )
            return
        if query.get("error"):
            self.send_bytes(
                403,
                b"GitHub login was cancelled.\n",
                "text/plain; charset=utf-8",
                extra_headers=(("Set-Cookie", clear_state),),
            )
            return
        code = query.get("code", [""])[0]
        if not code or len(code) > 256:
            self.send_bytes(
                400,
                b"GitHub login code is missing.\n",
                "text/plain; charset=utf-8",
                extra_headers=(("Set-Cookie", clear_state),),
            )
            return
        try:
            token = self.app.github.exchange_code(code, self.callback_url())
            identity = self.app.github.verify_token(token)
        except GitHubAuthError as error:
            self.send_bytes(
                error.status,
                (error.message + "\n").encode("utf-8"),
                "text/plain; charset=utf-8",
                extra_headers=(("Set-Cookie", clear_state),),
            )
            return
        session = self.session_token(identity)
        self.send_redirect(
            self.admin_url("/"),
            extra_cookies=(
                clear_state,
                self.cookie_header(self.session_cookie, session, 12 * 3600),
            ),
        )

    def handle_github_logout(self):
        clear_session = self.cookie_header(self.session_cookie, "", 0)
        self.send_redirect(self.admin_url("/"), extra_cookies=(clear_session,))

    def report_summaries(self, query):
        q = query.get("q", [""])[0].strip().casefold()
        sort = query.get("sort", ["received"])[0].strip()
        if sort not in REPORT_SORT_FIELDS:
            sort = "received"
        direction = query.get("dir", [""])[0].strip().lower()
        if direction not in ("asc", "desc"):
            direction = "desc" if sort == "received" else "asc"
        string_filters = {}
        for query_name, field in REPORT_STRING_FILTERS.items():
            raw = query.get(query_name, [""])[0].strip()
            if not raw:
                continue
            if query_name == "status":
                value = normalize_status(raw, strict=False) or raw.casefold()
            else:
                value = raw.casefold()
            string_filters[field] = value
        min_filters = {}
        for query_name, field in REPORT_MIN_FILTERS.items():
            raw = query.get(query_name, [""])[0].strip()
            if raw:
                try:
                    min_filters[field] = int(raw)
                except ValueError:
                    pass
        max_filters = {}
        for query_name, field in REPORT_MAX_FILTERS.items():
            raw = query.get(query_name, [""])[0].strip()
            if raw:
                try:
                    max_filters[field] = int(raw)
                except ValueError:
                    pass
        bool_filters = {}
        for query_name, field in REPORT_BOOL_FILTERS.items():
            flag = query_optional_bool(query, query_name)
            if flag is not None:
                bool_filters[field] = flag
        since = parse_time_bound(query.get("since", [""])[0])
        until = parse_time_bound(query.get("until", [""])[0], end_of_day=True)
        rows = self.app.store.list_reports()
        items = []
        for row in rows:
            received_ts = row[1]
            if since is not None and received_ts < since:
                continue
            if until is not None and received_ts >= until:
                continue
            status = row[24] or DEFAULT_REPORT_STATUS
            summary = {
                "id": row[0],
                "received_at": dt.datetime.fromtimestamp(row[1], tz=dt.UTC).isoformat(),
                "kind": row[2],
                "build_tag": row[3],
                "program_id": row[4],
                "game_title": self.app.game_title(row[4]),
                "outcome": row[5],
                "status": status,
                "status_label": REPORT_STATUS_LABELS.get(status, status),
                "assignee": row[25] or "",
                "message_count": row[26] or 0,
                "unread_messages": row[27] or 0,
                "description": row[6] or "",
                "attachment_count": row[7] or 0,
                "size_bytes": row[8] or 0,
                "os": row[9] or "",
                "os_version": row[10] or "",
                "arch": row[11] or "",
                "gpu": row[12] or "",
                "gpu_driver": row[13] or "",
                "gpu_api": row[14] or "",
                "cpu": row[15] or "",
                "memory_gib": row[16],
                "state": row[17] or "",
                "build_channel": row[18] or "",
                "log_bytes": row[19] or 0,
                "log_warnings": row[20] or 0,
                "log_errors": row[21] or 0,
                "log_criticals": row[22] or 0,
                "log_nvn_lines": row[23] or 0,
            }
            if any(
                summary[field].casefold() != expected
                for field, expected in string_filters.items()
            ):
                continue
            if any(
                (summary[field] is None or summary[field] < minimum)
                for field, minimum in min_filters.items()
            ):
                continue
            if any(
                summary[field] is not None and summary[field] > maximum
                for field, maximum in max_filters.items()
            ):
                continue
            if any(
                bool(summary[field]) != wanted
                for field, wanted in bool_filters.items()
            ):
                continue
            if q:
                haystack = " ".join(
                    str(summary[key])
                    for key in (
                        "id", "kind", "build_tag", "program_id", "game_title", "outcome",
                        "status", "status_label", "assignee", "description", "os",
                        "os_version", "arch", "gpu", "gpu_driver", "gpu_api", "cpu",
                        "state", "build_channel",
                    )
                ).casefold()
                if q not in haystack:
                    continue
            items.append(summary)
        field = REPORT_SORT_FIELDS[sort]

        def sort_key(item):
            if field == "game_title":
                value = item["game_title"] or item["program_id"]
            elif field == "status":
                return REPORT_STATUS_ORDER.get(item["status"], len(REPORT_STATUSES))
            else:
                value = item[field]
            if isinstance(value, str):
                return value.casefold()
            return 0 if value is None else value

        items.sort(key=sort_key, reverse=direction == "desc")
        return items

    def format_received(self, value):
        if isinstance(value, (int, float)):
            moment = dt.datetime.fromtimestamp(value, tz=dt.UTC)
        else:
            try:
                moment = dt.datetime.fromisoformat(str(value))
            except ValueError:
                return str(value)
        return moment.astimezone(dt.UTC).strftime("%Y-%m-%d %H:%M:%S UTC")

    def page_shell(self, title, content, active=""):
        login = self.identity.get("login", "")
        via = self.identity.get("via", "")
        account = ""
        if via == "github":
            account = (
                f'<span class="account">Signed in as {html.escape(login)} · '
                f'<a href="{html.escape(self.admin_url("/auth/logout"))}">Sign out</a></span>'
            )
        nav_items = [
            ("reports", "Reports", self.admin_url("/")),
            ("status", "Status", self.admin_url("/status")),
            ("agent", "Agent API", self.admin_url("/agent")),
        ]
        view_items = [
            ("view-crash", "Crashes", self.admin_url("/?kind=crash")),
            ("view-freeze", "Freezes", self.admin_url("/?kind=freeze")),
            ("view-manual", "Bug reports", self.admin_url("/?kind=manual")),
            ("view-errors", "With errors", self.admin_url("/?min_errors=1")),
            ("view-critical", "With critical", self.admin_url("/?min_criticals=1")),
            ("view-nvn", "With NVN log", self.admin_url("/?min_nvn=1")),
        ]
        status_items = [
            (
                "view-status-" + status,
                REPORT_STATUS_LABELS[status],
                self.admin_url("/?status=" + status),
            )
            for status in REPORT_STATUSES
        ]

        def side_button(key, label, url):
            css = "side-button active" if active == key else "side-button"
            return (
                f'<a class="{css}" href="{html.escape(url)}">{html.escape(label)}</a>'
            )

        sidebar = (
            '<nav class="sidebar" aria-label="Admin pages">'
            + "".join(side_button(key, label, url) for key, label, url in nav_items)
            + '<div class="sidebar-title">Report views</div>'
            + "".join(side_button(key, label, url) for key, label, url in view_items)
            + '<div class="sidebar-title">Status</div>'
            + "".join(side_button(key, label, url) for key, label, url in status_items)
            + '<div class="sidebar-title">Links</div>'
            + side_button("privacy", "Privacy notice", self.config.public_url + "/privacy")
            + "</nav>"
        )
        return (
            "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\">"
            "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
            f"<title>{html.escape(title)}</title><style>"
            "*{box-sizing:border-box;}"
            "body{font-family:system-ui,-apple-system,'Segoe UI',sans-serif;margin:0;"
            "background:#f3f4f7;color:#1b1b1f;line-height:1.45;}"
            "main{max-width:96rem;margin:0 auto;padding:1.25rem 1.5rem 3rem;}"
            "header{display:flex;justify-content:space-between;align-items:baseline;gap:1rem;"
            "flex-wrap:wrap;margin-bottom:1rem;}"
            ".layout{display:grid;grid-template-columns:12.5rem minmax(0,1fr);gap:1.5rem;"
            "align-items:start;}"
            ".sidebar{position:sticky;top:1rem;display:flex;flex-direction:column;gap:.3rem;"
            "background:#fff;border:1px solid #e0e1e8;border-radius:10px;padding:.55rem;"
            "box-shadow:0 1px 2px rgba(0,0,0,.04);}"
            ".sidebar-title{font-size:.7rem;text-transform:uppercase;letter-spacing:.05em;"
            "color:#777;padding:.55rem .5rem .15rem;}"
            ".side-button{display:block;padding:.42rem .55rem;border-radius:6px;color:#1b1b1f;"
            "font-size:.88rem;font-weight:600;}"
            ".side-button:hover{text-decoration:none;background:#f3f4f7;}"
            ".side-button.active{background:#9f2d5a;color:#fff;}"
            ".page{min-width:0;}"
            "@media(max-width:52rem){.layout{grid-template-columns:1fr;}.sidebar{position:static;"
            "flex-direction:row;flex-wrap:wrap;align-items:center;}"
            ".sidebar-title{width:100%;padding:.25rem .4rem 0;}}"
            "h1{font-size:1.4rem;margin:0;letter-spacing:-.01em;}"
            "h2{font-size:1.05rem;margin:1.5rem 0 .55rem;}"
            "a{color:#9f2d5a;text-decoration:none;}a:hover{text-decoration:underline;}"
            "table{border-collapse:separate;border-spacing:0;width:100%;background:#fff;font-size:.88rem;}"
            "th,td{padding:.5rem .6rem;text-align:left;vertical-align:top;border-bottom:1px solid #e7e7ec;}"
            "th{background:#eceef3;font-size:.78rem;text-transform:uppercase;letter-spacing:.03em;"
            "color:#444;white-space:nowrap;position:sticky;top:0;z-index:1;}"
            "th a{color:inherit;}tr:hover td{background:#faf7fa;}tr:last-child td{border-bottom:0;}"
            ".table-wrap{overflow:auto;max-height:calc(100vh - 15rem);border:1px solid #e0e1e8;"
            "border-radius:10px;background:#fff;box-shadow:0 1px 2px rgba(0,0,0,.04);}"
            ".desc{max-width:22rem;overflow-wrap:anywhere;}.muted{color:#666;}"
            ".sub{display:block;color:#777;font-size:.78rem;line-height:1.25;margin-top:.15rem;}"
            ".mono{font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;font-size:.85em;}"
            ".nowrap{white-space:nowrap;}.account{font-size:.9rem;color:#555;}"
            ".bar{display:flex;flex-wrap:wrap;gap:.6rem;align-items:center;margin:1rem 0;}"
            ".bar form{display:flex;flex-wrap:wrap;gap:.5rem;align-items:center;flex:1;}"
            "input[type=search],input[type=text],select,textarea{padding:.42rem .55rem;"
            "border:1px solid #bbb;border-radius:6px;background:#fff;font:inherit;font-size:.9rem;}"
            "input[type=search]{min-width:16rem;flex:1 1 16rem;max-width:26rem;}"
            "input[type=text]{min-width:12rem;}"
            "textarea{width:100%;min-height:5rem;resize:vertical;}"
            ".triage-form{display:flex;flex-wrap:wrap;gap:.7rem 1.2rem;align-items:center;"
            "margin:.6rem 0;}"
            ".message{border:1px solid #e0e1e8;border-radius:8px;padding:.65rem .8rem;margin:.6rem 0;"
            "background:#fafafc;}"
            ".message-maintainer{border-left:4px solid #9f2d5a;}"
            ".message-sender{border-left:4px solid #174a7c;}"
            ".message-head{display:flex;flex-wrap:wrap;gap:.5rem;align-items:baseline;"
            "font-size:.82rem;color:#555;margin-bottom:.3rem;}"
            ".message-body{white-space:pre-wrap;overflow-wrap:anywhere;}"
            "button{padding:.42rem .8rem;border:1px solid #aaa;border-radius:6px;background:#fff;"
            "cursor:pointer;font:inherit;font-size:.9rem;}"
            "button:hover{background:#f7f7f9;}button.danger{border-color:#c33;color:#a11;}"
            ".button{display:inline-block;padding:.45rem .9rem;border:1px solid #aaa;border-radius:6px;"
            "background:#fff;color:#1b1b1f;font-size:.9rem;font-weight:600;}"
            ".button:hover{text-decoration:none;background:#f7f7f9;}"
            ".button.danger{border-color:#c33;color:#a11;background:#fff5f5;}"
            ".button.danger:hover{background:#fdecec;}"
            ".detail-top{display:flex;justify-content:space-between;align-items:center;gap:2rem;"
            "margin:0 0 .75rem;}"
            ".delete-zone{margin-left:auto;padding-left:2rem;border-left:1px solid #e0e1e8;}"
            ".badge{display:inline-block;padding:.12rem .45rem;border-radius:999px;font-size:.75rem;"
            "font-weight:600;background:#e8e8ef;color:#333;white-space:nowrap;}"
            ".badge.crash{background:#fde4e4;color:#8b1d1d;}"
            ".badge.freeze{background:#e0ecfb;color:#174a7c;}"
            ".badge.manual{background:#e3f5e8;color:#1c6633;}"
            ".badge.device_lost,.badge.out_of_memory,.badge.launch_failed{background:#fdf0d5;color:#7a5200;}"
            ".badge.warning{background:#fdf0d5;color:#7a5200;}"
            ".badge.error{background:#fde4e4;color:#8b1d1d;}"
            ".badge.critical{background:#f3d6ee;color:#7a1464;}"
            ".badge.nvn{background:#e0ecfb;color:#174a7c;}"
            ".badge.status-unreviewed{background:#e8e8ef;color:#333;}"
            ".badge.status-not_fixed{background:#fde4e4;color:#8b1d1d;}"
            ".badge.status-fixed_untested{background:#fdf0d5;color:#7a5200;}"
            ".badge.status-fixed{background:#e3f5e8;color:#1c6633;}"
            ".badge.status-finished{background:#e0ecfb;color:#174a7c;}"
            ".badge.unread{background:#9f2d5a;color:#fff;}"
            ".arrow{font-size:.7rem;opacity:.75;}"
            ".log-line{display:block;min-height:1.2em;padding:0 .2rem;border-radius:3px;}"
            ".log-warning{background:#fff8e6;color:#6d4c00;}"
            ".log-error{background:#fdecec;color:#8b1d1d;font-weight:600;}"
            ".log-critical{background:#f8d7f0;color:#7a1464;font-weight:600;}"
            ".log-issues ul{margin:.4rem 0 0;padding-left:1.2rem;}"
            ".log-issues li{margin:.25rem 0;overflow-wrap:anywhere;"
            "font-family:ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;"
            "font-size:.8rem;white-space:pre-wrap;}"
            ".log-counts{display:inline-flex;gap:.35rem;flex-wrap:wrap;margin-left:.4rem;"
            "vertical-align:middle;}"
            ".log-controls{display:flex;flex-wrap:wrap;gap:.6rem 1.2rem;align-items:center;"
            "margin:.45rem 0 .8rem;}"
            ".log-tabs,.log-sort{display:inline-flex;flex-wrap:wrap;gap:.35rem;align-items:center;}"
            ".pill{display:inline-block;padding:.25rem .6rem;border:1px solid #ccc;border-radius:999px;"
            "background:#fff;color:#333;font-size:.8rem;}"
            ".pill:hover{text-decoration:none;background:#f7f7f9;}"
            ".pill.active{background:#1b1b1f;color:#fff;border-color:#1b1b1f;}"
            ".pill-count{opacity:.75;margin-left:.15rem;}"
            ".card{background:#fff;border:1px solid #e0e1e8;border-radius:10px;padding:1rem 1.1rem;"
            "margin:.8rem 0;box-shadow:0 1px 2px rgba(0,0,0,.04);}"
            ".meta{display:flex;flex-wrap:wrap;gap:.4rem 1.2rem;font-size:.9rem;align-items:center;}"
            ".facts{display:grid;grid-template-columns:repeat(auto-fit,minmax(13rem,1fr));gap:.75rem 1.5rem;}"
            ".fact .label{display:block;font-size:.72rem;text-transform:uppercase;letter-spacing:.04em;"
            "color:#777;margin-bottom:.1rem;}"
            ".fact .value{font-weight:600;overflow-wrap:anywhere;}"
            ".notice{background:#fff8e6;border:1px solid #f0dca6;border-radius:8px;padding:.65rem .8rem;"
            "margin:.8rem 0;color:#5f4a13;font-size:.9rem;}"
            "pre{background:#f0f1f5;padding:.8rem;border-radius:6px;overflow:auto;"
            "white-space:pre-wrap;overflow-wrap:anywhere;font-size:.85rem;}"
            ".attachments{display:grid;grid-template-columns:repeat(auto-fit,minmax(18rem,1fr));gap:1rem;}"
            "figure{margin:0;background:#fff;border:1px solid #e0e0e6;border-radius:8px;padding:.6rem;}"
            "figure img{display:block;max-width:100%;max-height:28rem;margin:0 auto;border-radius:4px;"
            "background:#222;}"
            "figcaption{font-size:.85rem;margin-top:.4rem;color:#555;}"
            "</style></head><body><main><header><h1>"
            f"{html.escape(title)}</h1>{account}</header>"
            f'<div class="layout">{sidebar}<div class="page">{content}</div></div>'
            "</main></body></html>"
        )

    def handle_index(self, query):
        summaries = self.report_summaries(query)
        q = query.get("q", [""])[0]
        kind = query.get("kind", [""])[0]
        os_filter = query.get("os", [""])[0]
        status_filter = query.get("status", [""])[0]
        assignee_filter = query.get("assignee", [""])[0]
        sort = query.get("sort", ["received"])[0]
        if sort not in REPORT_SORT_FIELDS:
            sort = "received"
        direction = query.get("dir", [""])[0].strip().lower()
        if direction not in ("asc", "desc"):
            direction = "desc" if sort == "received" else "asc"
        active = "reports"
        if kind in REPORT_KINDS:
            active = "view-" + kind
        elif query.get("min_errors", [""])[0].strip() in ("1", "true", "yes"):
            active = "view-errors"
        elif query.get("min_criticals", [""])[0].strip() in ("1", "true", "yes"):
            active = "view-critical"
        elif query.get("min_nvn", [""])[0].strip() in ("1", "true", "yes"):
            active = "view-nvn"
        elif status_filter.strip():
            status_key = normalize_status(status_filter, strict=False)
            if status_key:
                active = "view-status-" + status_key
        base = {}
        for key, values in query.items():
            if key in ("sort", "dir"):
                continue
            value = values[0].strip() if values else ""
            if value:
                base[key] = value

        def sort_header(label, key):
            params = dict(base)
            params["sort"] = key
            if sort == key:
                params["dir"] = "asc" if direction == "desc" else "desc"
            else:
                params["dir"] = "desc" if key == "received" else "asc"
            url = self.admin_url("/") + "?" + urllib.parse.urlencode(params)
            indicator = ""
            if sort == key:
                arrow = "▼" if direction == "desc" else "▲"
                indicator = f' <span class="arrow">{arrow}</span>'
            return (
                f'<th><a href="{html.escape(url)}">{html.escape(label)}{indicator}</a></th>'
            )

        def select(name, label, current, options):
            rendered = "".join(
                f'<option value="{html.escape(value)}"'
                f'{" selected" if value == current else ""}>{html.escape(text)}</option>'
                for value, text in options
            )
            return (
                f'<label class="muted">{html.escape(label)} '
                f'<select name="{html.escape(name)}">{rendered}</select></label>'
            )

        def log_count(value, css):
            if value:
                return f'<span class="badge {css}">{value}</span>'
            return '<span class="muted">0</span>'

        rows = []
        for item in summaries:
            link = self.admin_url("/report/" + urllib.parse.quote(item["id"]))
            os_detail = " · ".join(
                part for part in (item["os_version"], item["arch"]) if part
            )
            gpu_detail = " · ".join(
                part for part in (item["gpu_driver"], item["gpu_api"]) if part
            )
            description = (
                html.escape(item["description"])
                if item["description"]
                else '<span class="muted">—</span>'
            )
            outcome = (
                html.escape(item["outcome"])
                if item["outcome"]
                else '<span class="muted">—</span>'
            )
            if item["game_title"]:
                game = (
                    f'<span title="{html.escape(item["program_id"])}">'
                    f'{html.escape(item["game_title"])}</span>'
                )
            elif item["program_id"]:
                game = f'<span class="mono">{html.escape(item["program_id"])}</span>'
            else:
                game = '<span class="muted">—</span>'
            status_html = (
                f'<span class="badge status-{html.escape(item["status"])}">'
                f'{html.escape(item["status_label"])}</span>'
            )
            assignee = (
                html.escape(item["assignee"])
                if item["assignee"]
                else '<span class="muted">—</span>'
            )
            messages = str(item["message_count"])
            if item["unread_messages"]:
                messages += (
                    f' <span class="badge unread" title="Unread messages from sender">'
                    f'{item["unread_messages"]} new</span>'
                )
            rows.append(
                f'<tr><td class="nowrap"><a class="mono" href="{html.escape(link)}">'
                f'{html.escape(item["id"])}</a></td>'
                f'<td class="nowrap"><time datetime="{html.escape(item["received_at"])}">'
                f'{html.escape(self.format_received(item["received_at"]))}</time></td>'
                f'<td><span class="badge {html.escape(item["kind"])}">'
                f'{html.escape(item["kind"])}</span></td>'
                f'<td>{status_html}</td>'
                f'<td>{assignee}</td>'
                f'<td>{html.escape(item["build_tag"])}</td>'
                f'<td>{html.escape(item["os"] or "—")}'
                + (f'<span class="sub">{html.escape(os_detail)}</span>' if os_detail else "")
                + "</td>"
                f'<td>{html.escape(item["gpu"] or "—")}'
                + (f'<span class="sub">{html.escape(gpu_detail)}</span>' if gpu_detail else "")
                + "</td>"
                f'<td>{game}</td>'
                f'<td class="desc">{description}</td>'
                f'<td>{item["attachment_count"]}</td>'
                f'<td>{log_count(item["log_warnings"], "warning")}</td>'
                f'<td>{log_count(item["log_errors"], "error")}</td>'
                f'<td>{log_count(item["log_criticals"], "critical")}</td>'
                f'<td>{log_count(item["log_nvn_lines"], "nvn")}</td>'
                f'<td>{outcome}</td>'
                f'<td>{messages}</td></tr>'
            )
        kind_options = [("", "Any kind")] + [(value, value) for value in REPORT_KINDS]
        status_options = [("", "Any status")] + [
            (value, REPORT_STATUS_LABELS[value]) for value in REPORT_STATUSES
        ]
        os_options = [("", "Any OS"), ("linux", "linux"), ("windows", "windows"),
                      ("macos", "macos"), ("android", "android")]
        hidden_sort = (
            f'<input type="hidden" name="sort" value="{html.escape(sort)}">'
            f'<input type="hidden" name="dir" value="{html.escape(direction)}">'
        )
        extra_hidden = "".join(
            f'<input type="hidden" name="{html.escape(key)}" '
            f'value="{html.escape(value)}">'
            for key, value in base.items()
            if key not in ("q", "kind", "os", "status", "assignee")
        )
        reset = (
            f'<a href="{html.escape(self.admin_url("/"))}">Clear filters</a>' if base else ""
        )
        status_current = normalize_status(status_filter, strict=False) or status_filter
        headers = (
            sort_header("ID", "id")
            + sort_header("Received", "received")
            + sort_header("Kind", "kind")
            + sort_header("Status", "status")
            + sort_header("Assignee", "assignee")
            + sort_header("Build", "build")
            + sort_header("OS", "os")
            + sort_header("GPU", "gpu")
            + sort_header("Game", "game")
            + sort_header("Description", "description")
            + sort_header("Images", "images")
            + sort_header("Warn", "warnings")
            + sort_header("Errors", "errors")
            + sort_header("Critical", "criticals")
            + sort_header("NVN log", "nvn")
            + sort_header("Outcome", "outcome")
            + sort_header("Messages", "messages")
        )
        total = self.app.store.count()
        content = (
            f'<p class="muted">Stored reports: {total} · Showing: {len(summaries)} · Retention: '
            f'{self.config.retention_days} days. These reports are private to maintainers.</p>'
            f'<div class="bar"><form method="get" action="{html.escape(self.admin_url("/"))}">'
            f'<input type="search" name="q" value="{html.escape(q)}" '
            'placeholder="Search ID, OS, GPU, game, status, assignee, description...">'
            + select("kind", "Kind", kind, kind_options)
            + select("status", "Status", status_current, status_options)
            + f'<label class="muted">Assignee <input type="text" name="assignee" '
            f'value="{html.escape(assignee_filter)}" placeholder="GitHub login" maxlength="39">'
            "</label>"
            + select("os", "OS", os_filter, os_options)
            + extra_hidden
            + hidden_sort
            + '<button type="submit">Apply</button></form>'
            + reset
            + "</div>"
            '<p class="muted">Images appear only on manual bug reports (Help → Report a Bug...); '
            "automatic crash and freeze reports never include screenshots.</p>"
            '<div class="table-wrap"><table><thead><tr>'
            + headers
            + "</tr></thead><tbody>"
            + "".join(rows)
            + "</tbody></table></div>"
        )
        self.send_html(200, self.page_shell("Eglantine crash reports", content, active))

    def handle_status_page(self):
        accepting, reason = self.app.accepting()
        total = self.app.store.count()
        facts = [
            ("Stored reports", str(total)),
            ("Retention", f"{self.config.retention_days} days"),
            ("Accepting reports", "yes" if accepting else f"no ({reason})"),
            ("Report webhook", "configured" if self.config.discord_webhook else "disabled"),
            ("GitHub login", "configured" if self.config.github_enabled else "disabled"),
            ("Game titles loaded", str(len(self.app.game_titles))),
            ("Public URL", self.config.public_url),
            ("Admin path", self.config.admin_path or "/"),
        ]
        fact_html = "".join(
            f'<div class="fact"><span class="label">{html.escape(label)}</span>'
            f'<span class="value">{html.escape(value)}</span></div>'
            for label, value in facts
        )
        content = (
            "<h2>Status</h2>"
            f'<div class="card facts">{fact_html}</div>'
            f'<p><a href="{html.escape(self.config.public_url)}/v1/status">Public /v1/status JSON</a></p>'
        )
        self.send_html(200, self.page_shell("Status", content, "status"))

    def handle_agent_page(self):
        base = f"{self.config.public_url}{self.config.admin_path}/api"
        string_filters = ", ".join(f"<code>{html.escape(name)}</code>" for name in REPORT_STRING_FILTERS)
        min_filters = ", ".join(f"<code>{html.escape(name)}</code>" for name in REPORT_MIN_FILTERS)
        max_filters = ", ".join(f"<code>{html.escape(name)}</code>" for name in REPORT_MAX_FILTERS)
        bool_filters = ", ".join(f"<code>{html.escape(name)}</code>" for name in REPORT_BOOL_FILTERS)
        sort_fields = ", ".join(f"<code>{html.escape(name)}</code>" for name in REPORT_SORT_FIELDS)
        summary_fields = ", ".join(f"<code>{html.escape(name)}</code>" for name in REPORT_SUMMARY_FIELDS)
        kinds = ", ".join(f"<code>{html.escape(name)}</code>" for name in REPORT_KINDS)
        log_types = ", ".join(f"<code>{html.escape(name)}</code>" for name in LOG_TYPES)
        log_sorts = ", ".join(
            f"<code>{html.escape(name)}</code>" for name in ("time", "newest", "type")
        )
        statuses = ", ".join(
            f"<code>{html.escape(key)}</code> ({html.escape(REPORT_STATUS_LABELS[key])})"
            for key in REPORT_STATUSES
        )
        content = (
            "<h2>Agent API</h2>"
            f"<p>Base URL: <code>{html.escape(base)}</code>. Authenticate with "
            "<code>Authorization: Bearer &lt;github-token&gt;</code>. Agents use the same JSON "
            "API as maintainers; state-changing calls require PATCH, POST or DELETE.</p>"
            "<h3>Endpoints</h3>"
            '<div class="table-wrap"><table><thead><tr>'
            "<th>Method</th><th>Path</th><th>Purpose</th></tr></thead><tbody>"
            "<tr><td><code>GET</code></td><td><code>/api/me</code></td>"
            "<td>Authenticated login and organizations.</td></tr>"
            "<tr><td><code>GET</code></td><td><code>/api/capabilities</code></td>"
            "<td>Available filters, sort keys, summary fields, statuses, log modes and kinds.</td></tr>"
            "<tr><td><code>GET</code></td><td><code>/api/reports</code></td>"
            "<td>List summaries with filters, sorting, field selection and pagination.</td></tr>"
            "<tr><td><code>GET</code></td><td><code>/api/reports/&lt;id&gt;</code></td>"
            "<td>Full report; supports <code>include_log</code>, "
            "<code>include_attachments</code>, <code>log_type</code> and <code>log_sort</code>.</td></tr>"
            "<tr><td><code>PATCH</code></td><td><code>/api/reports/&lt;id&gt;</code></td>"
            "<td>Update <code>status</code> and/or <code>assignee</code> with a JSON body.</td></tr>"
            "<tr><td><code>GET</code></td><td><code>/api/reports/&lt;id&gt;/messages</code></td>"
            "<td>Conversation with the sender; <code>mark_read=1</code> marks sender messages read.</td></tr>"
            "<tr><td><code>POST</code></td><td><code>/api/reports/&lt;id&gt;/messages</code></td>"
            "<td>Send a maintainer message to the report sender (JSON <code>body</code>).</td></tr>"
            "<tr><td><code>GET</code></td><td><code>/api/reports/&lt;id&gt;/log</code></td>"
            "<td>Log lines with severity, line numbers, counts, filtering, sorting and "
            "<code>limit</code>/<code>offset</code>.</td></tr>"
            "<tr><td><code>GET</code></td><td><code>/api/reports/&lt;id&gt;/attachments/&lt;n&gt;</code></td>"
            "<td>Raw PNG/JPEG attachment bytes.</td></tr>"
            "<tr><td><code>DELETE</code></td><td><code>/api/reports/&lt;id&gt;</code></td>"
            "<td>Delete a report, its messages and attachments.</td></tr>"
            "</tbody></table></div>"
            "<h3>List filters</h3>"
            f"<p><code>q</code> (free-text search); kinds: {kinds}.</p>"
            f"<p>String filters: {string_filters}. Date filters: <code>since</code>, "
            "<code>until</code> (ISO date or timestamp; <code>until</code> is exclusive, a "
            "date-only value covers that whole UTC day).</p>"
            f"<p>Minimum counts: {min_filters}. Maximum counts: {max_filters}.</p>"
            f"<p>Boolean filters (<code>1</code>/<code>0</code>): {bool_filters}.</p>"
            f"<p>Sort keys: {sort_fields}; <code>dir=asc|desc</code>; "
            "<code>limit</code> (1-500, default 100); <code>offset</code>.</p>"
            f"<p><code>fields</code>: comma-separated subset of {summary_fields}.</p>"
            "<h3>Status and assignee</h3>"
            f"<p>Statuses: {statuses}. The default is <code>unreviewed</code>. "
            "<code>assignee</code> is a GitHub login, empty to unassign, or <code>me</code> to "
            "assign to the authenticated account.</p>"
            "<h3>Detail and log options</h3>"
            "<p><code>include_log=0</code> omits the log text; "
            "<code>include_attachments=0</code> replaces base64 image data with metadata "
            "including decoded <code>bytes</code>.</p>"
            f"<p>Log types: {log_types}. Log sorts: {log_sorts} "
            "(aliases <code>oldest</code> and <code>latest</code> are accepted).</p>"
            "<h3>Sender messages</h3>"
            "<p>The report sender can read and answer maintainer messages with the report ID "
            "and deletion key via <code>GET|POST " + html.escape(self.config.public_url) +
            "/v1/reports/&lt;id&gt;/messages</code>. Messages are private and never sent to Discord.</p>"
            "<h3>Example</h3>"
            "<pre>curl -H \"Authorization: Bearer $GITHUB_TOKEN\" \\\n"
            f"  '{html.escape(base)}/reports?kind=crash&amp;os=windows&amp;min_errors=1"
            "&amp;fields=id,received_at,status,assignee,os,gpu,log_errors,log_criticals&amp;sort=errors&amp;dir=desc'\n"
            f"curl -X PATCH -H \"Authorization: Bearer $GITHUB_TOKEN\" \\\n"
            f"  -H 'Content-Type: application/json' -d '{{\"status\":\"fixed_untested\",\"assignee\":\"me\"}}' \\\n"
            f"  '{html.escape(base)}/reports/ER-ABCD-EFGH'</pre>"
        )
        self.send_html(200, self.page_shell("Agent API", content, "agent"))

    def handle_delete_confirm(self, report_id):
        row = self.app.store.get(report_id)
        if row is None:
            self.send_text(404, "Report not found.\n")
            return
        report_link = self.admin_url("/report/" + urllib.parse.quote(report_id))
        attachments = row["body"].get("attachments")
        attachment_count = len(attachments) if isinstance(attachments, list) else 0
        received = self.format_received(row["received_at"])
        content = (
            f'<p><a href="{html.escape(report_link)}">← Cancel and return to report</a></p>'
            f"<h2>Delete report {html.escape(report_id)}?</h2>"
            '<div class="card">'
            "<p><strong>This permanently deletes the report, its log, description and attachments. "
            "It cannot be undone.</strong></p>"
            f'<p class="muted">Kind: {html.escape(row["kind"])} · '
            f'Build: {html.escape(row["build_tag"])} · Received: {html.escape(received)} · '
            f'Images: {attachment_count}</p>'
            f'<form method="post" action="{html.escape(self.admin_url("/delete/" + report_id))}">'
            '<button class="danger" type="submit">Yes, delete report permanently</button> '
            f'<a class="button" href="{html.escape(report_link)}">Cancel</a>'
            "</form></div>"
        )
        self.send_html(200, self.page_shell("Delete report " + report_id, content, "reports"))

    def handle_detail(self, report_id, query=None):
        query = query or {}
        row = self.app.store.get(report_id)
        if row is None:
            self.send_text(404, "Report not found.\n")
            return
        body = row["body"]
        platform = body.get("platform") if isinstance(body.get("platform"), dict) else {}
        hardware = body.get("hardware") if isinstance(body.get("hardware"), dict) else {}
        build = body.get("build") if isinstance(body.get("build"), dict) else {}
        game = body.get("game") if isinstance(body.get("game"), dict) else {}
        failure = body.get("failure") if isinstance(body.get("failure"), dict) else {}

        def fact(label, value):
            text = "" if value is None else str(value)
            return (
                f'<div class="fact"><span class="label">{html.escape(label)}</span>'
                f'<span class="value">{html.escape(text or "—")}</span></div>'
            )

        def fact_section(title, facts):
            return (
                f"<h2>{html.escape(title)}</h2>"
                f'<div class="card facts">{"".join(facts)}</div>'
            )

        memory = hardware.get("memory_gib")
        memory_text = f"{memory} GiB" if memory is not None else ""
        system_html = fact_section(
            "System",
            [
                fact("Operating system", platform.get("os")),
                fact("OS version", platform.get("os_version")),
                fact("Architecture", platform.get("arch")),
                fact("CPU", hardware.get("cpu")),
                fact("Memory", memory_text),
                fact("GPU", hardware.get("gpu")),
                fact("GPU driver", hardware.get("gpu_driver")),
                fact("Graphics API", hardware.get("gpu_api")),
            ],
        )
        game_title = self.app.game_title(game.get("program_id"))
        build_html = fact_section(
            "Game and build",
            [
                fact("Game", game_title or game.get("program_id")),
                fact("Game version", game.get("version")),
                fact("State", body.get("state")),
                fact("Build channel", build.get("channel")),
                fact("Commit", build.get("commit")),
            ],
        )
        failure_html = ""
        if row["kind"] != "manual" and failure:
            frames = failure.get("frames") if isinstance(failure.get("frames"), list) else []
            failure_facts = [
                fact("Code", failure.get("code")),
                fact("Thread", failure.get("thread")),
                fact("Where", failure.get("where")),
                fact("Stack frames", len(frames) if frames else None),
            ]
            if "elapsed_s" in failure:
                failure_facts.append(fact("Elapsed seconds", failure.get("elapsed_s")))
            if "still_s" in failure:
                failure_facts.append(fact("Still seconds", failure.get("still_s")))
            failure_html = fact_section("Failure", failure_facts)
        attachments = body.get("attachments")
        attachment_html = ""
        if isinstance(attachments, list) and attachments:
            figures = []
            for attachment in attachments:
                if not isinstance(attachment, dict):
                    continue
                name = attachment.get("name", "")
                kind = attachment.get("kind", "")
                mime = attachment.get("mime", "")
                data = attachment.get("data_base64", "")
                if mime not in ("image/png", "image/jpeg") or not isinstance(data, str):
                    continue
                if not re.fullmatch(r"[A-Za-z0-9+/=]+", data):
                    continue
                figures.append(
                    f'<figure><img src="data:{mime};base64,{data}" alt="{html.escape(str(name))}">'
                    f'<figcaption>{html.escape(str(kind))} · {html.escape(str(name))} · '
                    f'{len(data) * 3 // 4} bytes</figcaption></figure>'
                )
            if figures:
                attachment_html = (
                    '<h2>Attachments</h2><div class="attachments">'
                    + "".join(figures)
                    + "</div>"
                )
        description = body.get("description")
        description_html = ""
        if isinstance(description, str) and description:
            description_html = f"<h2>Description</h2><pre>{html.escape(description)}</pre>"
        log = body.get("log")
        log_html = ""
        if isinstance(log, str) and log:
            counts, findings, log_lines = analyze_log(log)
            log_type, log_sort = normalize_log_options(query)
            report_link = self.admin_url("/report/" + urllib.parse.quote(report_id))

            def log_url(type_key, sort_key):
                params = {}
                if type_key != "all":
                    params["log_type"] = type_key
                if sort_key != "time":
                    params["log_sort"] = sort_key
                suffix = "?" + urllib.parse.urlencode(params) if params else ""
                return report_link + suffix

            def pill(label, url, active, count=None):
                count_html = (
                    f'<span class="pill-count">{count}</span>' if count is not None else ""
                )
                cls = "pill active" if active else "pill"
                return (
                    f'<a class="{cls}" href="{html.escape(url)}">'
                    f"{html.escape(label)}{count_html}</a>"
                )

            entries = select_log_lines(log_lines, log_type, log_sort)
            displayed_numbers = {number for number, line, level in entries}
            rendered_lines = []
            for number, line, level in entries:
                css = (
                    " log-" + level.lower()
                    if level in ("Warning", "Error", "Critical")
                    else ""
                )
                rendered_lines.append(
                    f'<span class="log-line{css}" id="log-{number}">{html.escape(line)}</span>'
                )
            errors = [item for item in findings if item[1] in ("Error", "Critical")]
            counts_parts = []
            if counts["criticals"]:
                counts_parts.append(
                    f'<span class="badge critical">{counts["criticals"]} critical</span>'
                )
            if counts["errors"]:
                counts_parts.append(
                    f'<span class="badge error">{counts["errors"]} error'
                    f'{"s" if counts["errors"] != 1 else ""}</span>'
                )
            if counts["warnings"]:
                counts_parts.append(
                    f'<span class="badge warning">{counts["warnings"]} warning'
                    f'{"s" if counts["warnings"] != 1 else ""}</span>'
                )
            if counts["nvn_lines"]:
                counts_parts.append(
                    f'<span class="badge nvn">{counts["nvn_lines"]} NVN</span>'
                )
            counts_html = (
                f'<span class="log-counts">{"".join(counts_parts)}</span>'
                if counts_parts
                else ""
            )
            if errors:
                items = []
                for number, level, line in errors[:50]:
                    if number in displayed_numbers:
                        target = f"#log-{number}"
                    else:
                        target = log_url("all", log_sort) + f"#log-{number}"
                    items.append(
                        f'<li class="log-{level.lower()}"><a href="{html.escape(target)}">'
                        f'Line {number}</a>: {html.escape(line)}</li>'
                    )
                if len(errors) > 50:
                    items.append(
                        f'<li class="muted">... and {len(errors) - 50} more error/critical lines</li>'
                    )
                issues_html = (
                    f'<h2>Errors in log <span class="muted">({len(errors)})</span></h2>'
                    f'<div class="card log-issues"><ul>{"".join(items)}</ul></div>'
                )
            elif counts["warnings"]:
                issues_html = (
                    '<p class="muted">No Error or Critical log entries; '
                    f'{counts["warnings"]} warning line(s) are highlighted in the log.</p>'
                )
            else:
                issues_html = (
                    '<p class="muted">No Warning, Error or Critical log entries were found.</p>'
                )
            tabs = (
                pill("All", log_url("all", log_sort), log_type == "all", len(log_lines))
                + pill("Warnings", log_url("warning", log_sort), log_type == "warning",
                       counts["warnings"])
                + pill("Errors", log_url("error", log_sort), log_type == "error",
                       counts["errors"])
                + pill("Critical", log_url("critical", log_sort), log_type == "critical",
                       counts["criticals"])
                + pill("NVN", log_url("nvn", log_sort), log_type == "nvn",
                       counts["nvn_lines"])
            )
            sorts = (
                '<span class="muted">Sort:</span>'
                + pill("Oldest → latest", log_url(log_type, "time"), log_sort == "time")
                + pill("Latest → oldest", log_url(log_type, "newest"), log_sort == "newest")
                + pill("Sort by type", log_url(log_type, "type"), log_sort == "type")
            )
            controls_html = (
                '<div class="log-controls"><span class="log-tabs">'
                + tabs
                + '</span><span class="log-sort">'
                + sorts
                + "</span></div>"
            )
            shown_note = ""
            if log_type != "all":
                shown_note = (
                    f'<p class="muted">Showing {len(entries)} of {len(log_lines)} lines '
                    f'({html.escape(log_type)}).</p>'
                )
            if rendered_lines:
                log_pre = f'<pre>{"".join(rendered_lines)}</pre>'
            else:
                log_pre = '<p class="notice">No log lines match this type.</p>'
            log_html = (
                issues_html
                + f'<h2>Log <span class="muted">({counts["bytes"]} bytes, '
                f'{len(log_lines)} lines)</span>{counts_html}</h2>'
                + controls_html
                + shown_note
                + log_pre
            )
        display = dict(body)
        display.pop("log", None)
        if isinstance(display.get("attachments"), list):
            display["attachments"] = [
                {
                    **{key: value for key, value in item.items() if key != "data_base64"},
                    "data_base64": f"<{len(item.get('data_base64', ''))} base64 characters omitted>",
                }
                if isinstance(item, dict)
                else item
                for item in display["attachments"]
            ]
        raw = json.dumps(display, ensure_ascii=False, indent=2, sort_keys=True)
        notice = ""
        if row["kind"] != "manual":
            notice = (
                '<p class="notice">Automatic reports never include screenshots or frame images. '
                "Only manual bug reports can attach them.</p>"
            )
        kind_badge = (
            f'<span class="badge {html.escape(row["kind"])}">{html.escape(row["kind"])}</span>'
        )
        status_label = REPORT_STATUS_LABELS.get(row["status"], row["status"])
        status_badge = (
            f'<span class="badge status-{html.escape(row["status"])}">'
            f'{html.escape(status_label)}</span>'
        )
        received = self.format_received(row["received_at"])
        report_link = self.admin_url("/report/" + urllib.parse.quote(report_id))
        messages, _, _, _ = self.app.store.list_messages(report_id, mark_read="maintainer")
        rendered_messages = []
        for message in messages:
            if message["author"] == "maintainer":
                author = "Maintainer"
                if message["author_login"]:
                    author += f" · {message['author_login']}"
                css = "message message-maintainer"
            else:
                author = "Reporter"
                css = "message message-sender"
            timestamp = dt.datetime.fromtimestamp(message["created_at"], tz=dt.UTC)
            rendered_messages.append(
                f'<div class="{css}">'
                f'<div class="message-head"><strong>{html.escape(author)}</strong>'
                f'<time datetime="{html.escape(timestamp.isoformat())}">'
                f'{html.escape(self.format_received(message["created_at"]))}</time></div>'
                f'<div class="message-body">{html.escape(message["body"])}</div>'
                "</div>"
            )
        thread_html = (
            "".join(rendered_messages)
            if rendered_messages
            else '<p class="muted">No messages yet.</p>'
        )
        status_options_html = "".join(
            f'<option value="{html.escape(status)}"'
            f'{" selected" if status == row["status"] else ""}>'
            f'{html.escape(REPORT_STATUS_LABELS[status])}</option>'
            for status in REPORT_STATUSES
        )
        triage_html = (
            "<h2>Triage</h2>"
            '<div class="card">'
            f'<form class="triage-form" method="post" '
            f'action="{html.escape(report_link + "/status")}">'
            f'<label>Status <select name="status">{status_options_html}</select></label>'
            '<button type="submit">Save status</button></form>'
            f'<form class="triage-form" method="post" '
            f'action="{html.escape(report_link + "/assignee")}">'
            f'<label>Assignee <input type="text" name="assignee" '
            f'value="{html.escape(row["assignee"])}" '
            'placeholder="GitHub login (empty to unassign)" maxlength="39"></label>'
            '<button type="submit">Save assignee</button></form>'
            "</div>"
        )
        messages_html = (
            f'<h2>Messages <span class="muted">({len(messages)})</span></h2>'
            '<div class="card">'
            '<p class="muted">Private conversation with the report sender. Only maintainers and '
            "the sender with their deletion key can read these messages; they are never sent to "
            "Discord.</p>"
            f"{thread_html}"
            f'<form method="post" action="{html.escape(report_link + "/messages")}">'
            '<label class="muted" for="message-body">Message to sender</label>'
            '<textarea id="message-body" name="body" maxlength="4000" required></textarea>'
            '<p><button type="submit">Send message</button></p></form>'
            "</div>"
        )
        delete_link = self.admin_url("/delete/" + urllib.parse.quote(report_id))
        content = (
            '<div class="detail-top">'
            f'<a href="{html.escape(self.admin_url("/"))}">← All reports</a>'
            f'<span class="delete-zone"><a class="button danger" '
            f'href="{html.escape(delete_link)}">Delete report</a></span>'
            "</div>"
            f"<h2>{html.escape(report_id)}</h2>"
            f"{system_html}"
            f'<div class="card meta">'
            f'<span>Kind: {kind_badge}</span>'
            f'<span>Status: {status_badge}</span>'
            f'<span>Assignee: <strong>{html.escape(row["assignee"] or "—")}</strong></span>'
            f'<span>Build: <strong>{html.escape(row["build_tag"])}</strong></span>'
            f'<span>Received: <strong>{html.escape(received)}</strong></span>'
            f'<span>Outcome: <strong>{html.escape(row["outcome"] or "—")}</strong></span>'
            f'<span>Messages: <strong>{len(messages)}</strong></span>'
            "</div>"
            f"{triage_html}{messages_html}"
            f"{notice}{build_html}{failure_html}{description_html}{attachment_html}{log_html}"
            "<h2>Report fields</h2>"
            f"<details><summary>Show JSON</summary><pre>{html.escape(raw)}</pre></details>"
        )
        self.send_html(200, self.page_shell("Report " + report_id, content, "reports"))

    def handle_api_me(self):
        self.send_json(
            200,
            {
                "login": self.identity.get("login", ""),
                "via": self.identity.get("via", ""),
                "orgs": self.identity.get("orgs", []),
            },
        )

    def handle_api_capabilities(self):
        self.send_json(
            200,
            {
                "summary_fields": list(REPORT_SUMMARY_FIELDS),
                "string_filters": list(REPORT_STRING_FILTERS),
                "min_filters": list(REPORT_MIN_FILTERS),
                "max_filters": list(REPORT_MAX_FILTERS),
                "bool_filters": list(REPORT_BOOL_FILTERS),
                "date_filters": ["since", "until"],
                "sort_fields": list(REPORT_SORT_FIELDS),
                "default_sort": {"sort": "received", "dir": "desc"},
                "log_types": list(LOG_TYPES),
                "log_sorts": ["time", "newest", "type"],
                "kinds": list(REPORT_KINDS),
                "statuses": list(REPORT_STATUSES),
                "status_labels": dict(REPORT_STATUS_LABELS),
                "default_status": DEFAULT_REPORT_STATUS,
                "message_max_length": MAX_MESSAGE_CHARS,
            },
        )

    def handle_api_list(self, query):
        summaries = self.report_summaries(query)
        fields = None
        raw_fields = query.get("fields", [""])[0].strip()
        if raw_fields and raw_fields.lower() != "all":
            requested = [name.strip() for name in raw_fields.split(",") if name.strip()]
            if not requested:
                self.send_error_json(400, "invalid_request", "fields must not be empty")
                return
            unknown = [name for name in requested if name not in REPORT_SUMMARY_FIELDS]
            if unknown:
                self.send_error_json(
                    400,
                    "invalid_request",
                    "Unknown fields: " + ", ".join(unknown),
                )
                return
            fields = requested
        try:
            limit = int(query.get("limit", ["100"])[0])
        except ValueError:
            limit = 100
        try:
            offset = int(query.get("offset", ["0"])[0])
        except ValueError:
            offset = 0
        limit = max(1, min(limit, 500))
        offset = max(0, offset)
        page = summaries[offset : offset + limit]
        if fields is not None:
            page = [{name: item[name] for name in fields} for item in page]
        response = {
            "reports": page,
            "total": len(summaries),
            "limit": limit,
            "offset": offset,
        }
        if fields is not None:
            response["fields"] = fields
        self.send_json(200, response)

    def handle_api_detail(self, report_id, query):
        row = self.app.store.get(report_id)
        if row is None:
            self.send_error_json(404, "not_found", "Report not found.")
            return
        report = dict(row["body"])
        log = report.get("log")
        counts, _, log_lines = analyze_log(log)
        log_type, log_sort = normalize_log_options(query)
        entries = select_log_lines(log_lines, log_type, log_sort)
        include_log = query_optional_bool(query, "include_log")
        if include_log is False:
            report.pop("log", None)
        elif isinstance(log, str) and log and (log_type != "all" or log_sort != "time"):
            text = "\n".join(line for _, line, _ in entries)
            if text and log.endswith("\n"):
                text += "\n"
            report["log"] = text
        include_attachments = query_optional_bool(query, "include_attachments")
        if include_attachments is False and isinstance(report.get("attachments"), list):
            report["attachments"] = [
                attachment_metadata(item) if isinstance(item, dict) else item
                for item in report["attachments"]
            ]
        message_counts = self.app.store.message_counts(report_id)
        response = {
            "id": row["id"],
            "received_at": dt.datetime.fromtimestamp(row["received_at"], tz=dt.UTC).isoformat(),
            "kind": row["kind"],
            "build_tag": row["build_tag"],
            "program_id": row["program_id"],
            "game_title": self.app.game_title(row["program_id"]),
            "outcome": row["outcome"],
            "status": row["status"],
            "status_label": REPORT_STATUS_LABELS.get(row["status"], row["status"]),
            "assignee": row["assignee"],
            "message_count": message_counts["total"],
            "unread_messages": message_counts["unread_from_sender"],
            "log_metrics": log_metrics(counts, len(log_lines)),
            "report": report,
        }
        if log_type != "all" or log_sort != "time":
            response["log_view"] = {
                "type": log_type,
                "sort": log_sort,
                "matched_lines": len(entries),
            }
        self.send_json(200, response)

    def handle_api_update(self, report_id):
        try:
            value = self.read_json_body()
        except ValidationError as error:
            self.send_error_json(400, "invalid_request", str(error))
            return
        unknown = set(value) - {"status", "assignee"}
        if unknown:
            self.send_error_json(
                400, "invalid_request", "Unknown fields: " + ", ".join(sorted(unknown))
            )
            return
        if not value:
            self.send_error_json(
                400, "invalid_request", "Provide status and/or assignee."
            )
            return
        try:
            status = normalize_status(value["status"]) if "status" in value else None
            assignee = (
                resolve_assignee(value["assignee"], self.identity)
                if "assignee" in value
                else None
            )
        except ValidationError as error:
            self.send_error_json(400, "invalid_request", str(error))
            return
        if not self.app.store.update_triage(report_id, status=status, assignee=assignee):
            self.send_error_json(404, "not_found", "Report not found.")
            return
        row = self.app.store.get(report_id)
        self.send_json(
            200,
            {
                "id": row["id"],
                "status": row["status"],
                "status_label": REPORT_STATUS_LABELS.get(row["status"], row["status"]),
                "assignee": row["assignee"],
            },
        )

    def handle_api_messages_list(self, report_id, query):
        row = self.app.store.get(report_id)
        if row is None:
            self.send_error_json(404, "not_found", "Report not found.")
            return
        mark_read = query_optional_bool(query, "mark_read") is True
        messages, marked, unread_sender, _ = self.app.store.list_messages(
            report_id, mark_read="maintainer" if mark_read else None
        )
        self.send_json(
            200,
            {
                "report_id": report_id,
                "status": row["status"],
                "status_label": REPORT_STATUS_LABELS.get(row["status"], row["status"]),
                "assignee": row["assignee"],
                "unread_messages": unread_sender,
                "marked_read": marked,
                "messages": [format_message(message) for message in messages],
            },
        )

    def handle_api_messages_post(self, report_id):
        try:
            value = self.read_json_body()
            require_keys(value, ("body",), "message")
            text = validate_message_body(value["body"])
        except ValidationError as error:
            self.send_error_json(400, "invalid_request", str(error))
            return
        message = self.app.store.add_message(
            report_id,
            "maintainer",
            self.identity.get("login", ""),
            text,
        )
        if message is None:
            self.send_error_json(404, "not_found", "Report not found.")
            return
        self.send_json(201, {"message": format_message(message)})

    def handle_report_status(self, report_id, form):
        try:
            status = normalize_status(form.get("status", ""))
        except ValidationError as error:
            self.send_text(400, str(error) + "\n")
            return
        if not self.app.store.update_triage(report_id, status=status):
            self.send_text(404, "Report not found.\n")
            return
        report_link = self.admin_url("/report/" + urllib.parse.quote(report_id))
        self.send_redirect(report_link, status=303)

    def handle_report_assignee(self, report_id, form):
        try:
            assignee = resolve_assignee(form.get("assignee", ""), self.identity)
        except ValidationError as error:
            self.send_text(400, str(error) + "\n")
            return
        if not self.app.store.update_triage(report_id, assignee=assignee):
            self.send_text(404, "Report not found.\n")
            return
        report_link = self.admin_url("/report/" + urllib.parse.quote(report_id))
        self.send_redirect(report_link, status=303)

    def handle_report_message(self, report_id, form):
        try:
            text = validate_message_body(form.get("body", ""))
        except ValidationError as error:
            self.send_text(400, str(error) + "\n")
            return
        message = self.app.store.add_message(
            report_id,
            "maintainer",
            self.identity.get("login", ""),
            text,
        )
        if message is None:
            self.send_text(404, "Report not found.\n")
            return
        report_link = self.admin_url("/report/" + urllib.parse.quote(report_id))
        self.send_redirect(report_link, status=303)

    def handle_api_log(self, report_id, query):
        row = self.app.store.get(report_id)
        if row is None:
            self.send_error_json(404, "not_found", "Report not found.")
            return
        log = row["body"].get("log")
        log = log if isinstance(log, str) else ""
        counts, _, log_lines = analyze_log(log)
        log_type, log_sort = normalize_log_options(query)
        entries = select_log_lines(log_lines, log_type, log_sort)
        try:
            offset = max(0, int(query.get("offset", ["0"])[0]))
        except ValueError:
            offset = 0
        limit = None
        raw_limit = query.get("limit", [""])[0].strip()
        if raw_limit:
            try:
                limit = max(1, min(int(raw_limit), 5000))
            except ValueError:
                limit = None
        page = entries[offset:] if limit is None else entries[offset : offset + limit]
        self.send_json(
            200,
            {
                "id": row["id"],
                "game_title": self.app.game_title(row["program_id"]),
                "log_type": log_type,
                "log_sort": log_sort,
                "total_lines": len(log_lines),
                "matched_lines": len(entries),
                "returned_lines": len(page),
                "offset": offset,
                "limit": limit,
                "counts": log_metrics(counts, len(log_lines)),
                "lines": [
                    {
                        "number": number,
                        "severity": level or None,
                        "nvn": "nvn" in line.casefold(),
                        "text": line,
                    }
                    for number, line, level in page
                ],
            },
        )

    def handle_api_attachment(self, report_id, index):
        row = self.app.store.get(report_id)
        if row is None:
            self.send_error_json(404, "not_found", "Report not found.")
            return
        attachments = row["body"].get("attachments")
        if not isinstance(attachments, list) or index < 0 or index >= len(attachments):
            self.send_error_json(404, "not_found", "Attachment not found.")
            return
        attachment = attachments[index]
        if not isinstance(attachment, dict):
            self.send_error_json(404, "not_found", "Attachment not found.")
            return
        mime = attachment.get("mime")
        data = attachment.get("data_base64")
        if mime not in ("image/png", "image/jpeg") or not isinstance(data, str):
            self.send_error_json(404, "not_found", "Attachment not found.")
            return
        try:
            raw = base64.b64decode(data, validate=True)
        except Exception:
            self.send_error_json(404, "not_found", "Attachment not found.")
            return
        name = re.sub(r"[^A-Za-z0-9._-]", "_", str(attachment.get("name", "image")))
        self.send_bytes(
            200,
            raw,
            mime,
            extra_headers=(("Content-Disposition", f'inline; filename="{name}"'),),
        )

    def do_GET(self):
        parsed = urllib.parse.urlsplit(self.path)
        path = parsed.path
        query = urllib.parse.parse_qs(parsed.query)
        if path == "/auth/github/login":
            self.handle_github_login()
            return
        if path == "/auth/github/callback":
            self.handle_github_callback(query)
            return
        if path == "/auth/logout":
            self.handle_github_logout()
            return
        json_api = path.startswith("/api/")
        if not self.require_auth(json_api):
            return
        if path in ("/", ""):
            self.handle_index(query)
            return
        if path in ("/status", "/status/"):
            self.handle_status_page()
            return
        if path in ("/agent", "/agent/"):
            self.handle_agent_page()
            return
        if path.startswith("/report/"):
            self.handle_detail(path[len("/report/"):], query)
            return
        if path.startswith("/delete/"):
            report_id = path[len("/delete/"):]
            if not REPORT_ID_RE.fullmatch(report_id):
                self.send_text(404, "Report not found.\n")
                return
            self.handle_delete_confirm(report_id)
            return
        if path == "/api/me":
            self.handle_api_me()
            return
        if path == "/api/capabilities":
            self.handle_api_capabilities()
            return
        if path == "/api/reports":
            self.handle_api_list(query)
            return
        if path.startswith("/api/reports/"):
            rest = path[len("/api/reports/"):]
            parts = rest.split("/")
            if not parts[0] or not REPORT_ID_RE.fullmatch(parts[0]):
                self.send_error_json(404, "not_found", "Report not found.")
                return
            if len(parts) == 1:
                self.handle_api_detail(parts[0], query)
                return
            if len(parts) == 2 and parts[1] == "log":
                self.handle_api_log(parts[0], query)
                return
            if len(parts) == 2 and parts[1] == "messages":
                self.handle_api_messages_list(parts[0], query)
                return
            if len(parts) == 3 and parts[1] == "attachments" and parts[2].isdigit():
                self.handle_api_attachment(parts[0], int(parts[2]))
                return
        if json_api:
            self.send_error_json(404, "not_found", "Not found.")
        else:
            self.send_text(404, "Not found.\n")

    def do_POST(self):
        path = urllib.parse.urlsplit(self.path).path
        json_api = path.startswith("/api/")
        if not self.require_auth(json_api):
            return
        if path.startswith("/delete/"):
            if not self.require_mutation_origin(json_api=False, browser_form=True):
                return
            report_id = path[len("/delete/"):]
            if not REPORT_ID_RE.fullmatch(report_id):
                self.send_text(404, "Report not found.\n")
                return
            if not self.app.store.delete_by_id(report_id):
                self.send_text(404, "Report not found.\n")
                return
            self.send_response(303)
            security_headers(self, "text/plain; charset=utf-8")
            self.send_header("Location", self.admin_url("/"))
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        if path.startswith("/report/"):
            parts = path[len("/report/"):].split("/")
            if len(parts) != 2 or not REPORT_ID_RE.fullmatch(parts[0]):
                self.send_text(404, "Report not found.\n")
                return
            report_id, action = parts
            if action not in ("status", "assignee", "messages"):
                self.send_text(404, "Not found.\n")
                return
            if not self.require_mutation_origin(json_api=False, browser_form=True):
                return
            try:
                form = self.read_form_body()
            except ValidationError as error:
                self.send_text(400, str(error) + "\n")
                return
            if action == "status":
                self.handle_report_status(report_id, form)
            elif action == "assignee":
                self.handle_report_assignee(report_id, form)
            else:
                self.handle_report_message(report_id, form)
            return
        if path.startswith("/api/reports/"):
            parts = path[len("/api/reports/"):].split("/")
            if len(parts) != 2 or not REPORT_ID_RE.fullmatch(parts[0]) or parts[1] != "messages":
                self.send_error_json(404, "not_found", "Not found.")
                return
            if not self.require_mutation_origin(json_api=True):
                return
            self.handle_api_messages_post(parts[0])
            return
        if json_api:
            self.send_error_json(404, "not_found", "Not found.")
        else:
            self.send_text(404, "Not found.\n")

    def do_DELETE(self):
        path = urllib.parse.urlsplit(self.path).path
        json_api = path.startswith("/api/")
        if not self.require_auth(json_api):
            return
        if path.startswith("/api/reports/"):
            if not self.require_mutation_origin(json_api=True):
                return
            report_id = path[len("/api/reports/"):]
            if not REPORT_ID_RE.fullmatch(report_id):
                self.send_error_json(404, "not_found", "Report not found.")
                return
            if not self.app.store.delete_by_id(report_id):
                self.send_error_json(404, "not_found", "Report not found.")
                return
            self.send_response(204)
            security_headers(self, "application/json; charset=utf-8")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        if json_api:
            self.send_error_json(404, "not_found", "Not found.")
        else:
            self.send_text(404, "Not found.\n")

    def do_PUT(self):
        path = urllib.parse.urlsplit(self.path).path
        if path.startswith("/api/"):
            self.send_error_json(405, "method_not_allowed", "Method not allowed.")
        else:
            self.send_text(405, "Method not allowed.\n")

    def do_PATCH(self):
        path = urllib.parse.urlsplit(self.path).path
        json_api = path.startswith("/api/")
        if not self.require_auth(json_api):
            return
        if path.startswith("/api/reports/"):
            parts = path[len("/api/reports/"):].split("/")
            if len(parts) != 1 or not REPORT_ID_RE.fullmatch(parts[0]):
                self.send_error_json(404, "not_found", "Report not found.")
                return
            if not self.require_mutation_origin(json_api=True):
                return
            self.handle_api_update(parts[0])
            return
        if json_api:
            self.send_error_json(404, "not_found", "Not found.")
        else:
            self.send_text(405, "Method not allowed.\n")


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
    if config.github_enabled:
        logging.info("admin GitHub login enabled for organizations: %s", ", ".join(config.github_orgs))
    elif not config.admin_token and not config.local_login:
        logging.info("admin disabled until CRASH_REPORTS_ADMIN_TOKEN or GitHub login is configured")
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
