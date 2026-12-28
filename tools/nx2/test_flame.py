#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

import contextlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
import flame

ROOT = flame.ROOT
MODULES = [
    {"name": "emulated-gpu", "title": "Emulated GPU", "home": "src/video_core",
     "paths": ["src/video_core"]},
    {"name": "cpu", "title": "CPU", "home": "src/dynarmic", "paths": ["src/dynarmic"]},
    {"name": "shaders", "title": "Shaders", "home": "src/shader_recompiler",
     "paths": ["src/shader_recompiler"]},
]


def make_sample(comm, tid, frames, weight=1, time=None):
    frame_list = []
    for item in frames:
        if isinstance(item, flame.Frame):
            frame_list.append(item)
        elif len(item) >= 3:
            frame_list.append(flame.Frame(item[0], item[1], item[2]))
        else:
            frame_list.append(flame.Frame(item[0], item[1]))
    return flame.Sample(comm, tid, weight, tuple(frame_list), time)


def ticks_for(seconds):
    return int(round(seconds * flame.clock_ticks()))


def thread_entry(tid, comm, utime, stime, **extra):
    entry = {
        "tid": tid, "comm": comm,
        "utime_before": 0, "stime_before": 0,
        "utime_after": ticks_for(utime), "stime_after": ticks_for(stime),
        "cpu_before": 0.0, "cpu_after": utime + stime,
        "cpu_seconds": utime + stime,
        "busy_pct": None, "born": False, "ended": False,
    }
    entry.update(extra)
    return entry


def make_meta(process_cpu=10.0, wall=5.0, frames=None, threads=None, **extra):
    debug = {
        "available": frames is not None,
        "presents_before": None,
        "presents_after": None,
        "presents": frames,
        "graphics_path_before": "emulated",
        "graphics_path_after": "emulated",
        "note": "debug server answered" if frames is not None else "debug server unavailable",
    }
    if threads is None:
        threads = [{
            "tid": 1, "comm": "gpu", "cpu_seconds": process_cpu,
            "busy_pct": 100.0 * process_cpu / wall if wall else None,
        }]
    meta = {
        "version": 1,
        "wall_seconds": wall,
        "rate": 199,
        "binary": "/build/bin/eglantine",
        "build_id": "b1",
        "has_line_tables": True,
        "any_build": False,
        "repo_root": str(ROOT),
        "git_commit": "c1",
        "perf_cpu_seconds": 0.02,
        "lost_samples": 0,
        "size_limit_hit": False,
        "interrupted": False,
        "process": {"cpu_seconds": process_cpu},
        "threads": threads,
        "debug_server": debug,
        "warnings": [],
    }
    meta.update(extra)
    return meta


def build_recording(module_counts, process_cpu=10.0, frames=100, wall=5.0, **extra):
    meta = make_meta(process_cpu=process_cpu, wall=wall, frames=frames, **extra)
    samples = []
    for name, count in module_counts.items():
        for index in range(count):
            samples.append(make_sample("gpu", 1, [("work", name)]))
    return flame.build_summary(meta, samples, root=ROOT, modules=MODULES)


class PerfScriptParseTest(unittest.TestCase):
    def test_parse_symbols_with_spaces_templates_lambdas_and_lost_mmap(self):
        text = (
            "worker 1  123  10.500000:          7 \n"
            "\t    401122 namespace::Outer<int, std::vector<long, std::allocator<long> > >::run() "
            "const+0x12 (/opt/build-profile/bin/eglantine+0x1122)\n"
            "\t    401000 lambda at /home/x/main.cpp:42 {lambda(int)#1}::operator()(int)+0x4 "
            "(/opt/build-profile/bin/eglantine+0x1000)\n"
            "\n"
            "main-loop  124  10.600000: PERF_RECORD_LOST lost 12\n"
            "main-loop  125  10.700000: PERF_RECORD_MMAP2 123/123: "
            "[0x7f00(0x1000) @ 0 00:00 0 0]: rwxp //anon\n"
            "main-loop  126  10.800000:          3 \n"
            "\t    7f0010 [unknown] (/tmp/perf-123.map+0x10)\n"
            "\n"
        )
        parsed = flame.parse_perf_script(text)
        self.assertEqual(len(parsed.samples), 2)
        first = parsed.samples[0]
        self.assertEqual(first.comm, "worker 1")
        self.assertEqual(first.tid, 123)
        self.assertEqual(first.period, 7)
        self.assertAlmostEqual(first.time, 10.5)
        self.assertEqual(len(first.frames), 2)
        outer = first.frames[0]
        self.assertIn("std::vector<long, std::allocator<long> >", outer.sym)
        self.assertIn("::run() const", outer.sym)
        self.assertFalse(outer.sym.endswith("+0x12"))
        self.assertEqual(outer.symoff, 0x12)
        self.assertEqual(outer.dso, "/opt/build-profile/bin/eglantine")
        self.assertEqual(outer.dsoff, 0x1122)
        lam = first.frames[1]
        self.assertIn("{lambda(int)#1}::operator()(int)", lam.sym)
        self.assertEqual(lam.dsoff, 0x1000)
        second = parsed.samples[1]
        self.assertEqual(second.comm, "main-loop")
        self.assertEqual(second.period, 3)
        self.assertEqual(second.frames[0].sym, "[unknown]")
        self.assertEqual(second.frames[0].dso, "/tmp/perf-123.map")
        self.assertEqual(second.frames[0].dsoff, 0x10)
        self.assertEqual(parsed.lost, 12)
        self.assertEqual(len(parsed.guest_ranges), 1)
        start, end, name = parsed.guest_ranges[0]
        self.assertEqual((start, end, name), (0x7f00, 0x8f00, "//anon"))

    def test_count_lost_samples_sums_records(self):
        completed = subprocess.CompletedProcess(
            ["perf"], 0,
            "a 1 2.0: PERF_RECORD_LOST lost 67\nb 2 2.1: 4 \nc 3 2.2: PERF_RECORD_LOST lost 40\n",
            "")
        self.assertEqual(flame.count_lost_samples("perf.data", runner=lambda cmd: completed), 107)


class AttributionTest(unittest.TestCase):
    def test_charged_skips_system_driver_third_party_unknown_and_root(self):
        modules = {"emulated-gpu", "cpu", "shaders"}
        self.assertEqual(
            flame.charged_module([
                flame.Frame("memcpy", "system"),
                flame.Frame("texture_copy", "emulated-gpu"),
                flame.Frame("helper", "root"),
            ], modules),
            "emulated-gpu")
        self.assertEqual(
            flame.charged_module([
                flame.Frame("malloc", "system"),
                flame.Frame("driver", "gpu driver"),
                flame.Frame("external", "third-party"),
                flame.Frame("mystery", "unknown"),
                flame.Frame("cpu_hot", "cpu"),
            ], modules),
            "cpu")
        self.assertEqual(
            flame.charged_module([
                flame.Frame("helper", "root"),
                flame.Frame("memcpy", "system"),
                flame.Frame("shader_hot", "shaders"),
            ], modules),
            "shaders")
        self.assertEqual(
            flame.charged_module([flame.Frame("memcpy", "system")], modules),
            "system")
        self.assertEqual(
            flame.charged_module([flame.Frame("helper", "root")], modules),
            "root")
        self.assertEqual(
            flame.charged_module([flame.Frame("guest", "guest code"), flame.Frame("host", "cpu")],
                                 modules),
            "guest code")
        self.assertEqual(flame.charged_module([], modules), "unknown")

    def test_summary_charged_and_self_both_sum_to_100_and_sort_by_charged(self):
        samples = [
            make_sample("gpu", 1, [("memcpy", "system"), ("texture_copy", "emulated-gpu"),
                                   ("root_helper", "root")]),
            make_sample("gpu", 1, [("helper", "root"), ("memcpy", "system"),
                                   ("shader_hot", "shaders")]),
            make_sample("gpu", 1, [("guest_fn", "guest code"), ("host", "emulated-gpu")]),
            make_sample("gpu", 1, [("malloc", "system"), ("wait", "gpu driver")]),
            make_sample("gpu", 1, []),
        ]
        summary = flame.build_summary(make_meta(), samples, root=ROOT, modules=MODULES)
        by_name = {item["name"]: item for item in summary["modules"]}
        self.assertAlmostEqual(summary["modules"][0]["charged_pct"], 20.0)
        self.assertAlmostEqual(by_name["emulated-gpu"]["charged_pct"], 20.0)
        self.assertAlmostEqual(by_name["emulated-gpu"]["self_pct"], 0.0)
        self.assertAlmostEqual(by_name["system"]["charged_pct"], 20.0)
        self.assertAlmostEqual(by_name["system"]["self_pct"], 40.0)
        self.assertAlmostEqual(by_name["shaders"]["charged_pct"], 20.0)
        self.assertAlmostEqual(by_name["guest code"]["charged_pct"], 20.0)
        self.assertAlmostEqual(by_name["guest code"]["self_pct"], 20.0)
        self.assertAlmostEqual(by_name["unknown"]["charged_pct"], 20.0)
        self.assertAlmostEqual(by_name["unknown"]["self_pct"], 20.0)
        self.assertAlmostEqual(by_name["root"]["charged_pct"], 0.0)
        self.assertAlmostEqual(by_name["root"]["self_pct"], 20.0)
        self.assertAlmostEqual(sum(item["charged_pct"] for item in summary["modules"]), 100.0)
        self.assertAlmostEqual(sum(item["self_pct"] for item in summary["modules"]), 100.0)
        names = [item["name"] for item in summary["modules"]]
        project_names = [name for name in names if not summary["modules"][names.index(name)]["special"]]
        special_names = [name for name in names if summary["modules"][names.index(name)]["special"]]
        self.assertEqual(project_names, ["emulated-gpu", "shaders"])
        self.assertEqual(special_names, ["guest code", "system", "root", "unknown"])
        project_charged = [item["charged_pct"] for item in summary["modules"]
                           if not item["special"]]
        self.assertEqual(project_charged, sorted(project_charged, reverse=True))
        self.assertEqual(names.index("system") < names.index("root") < names.index("unknown"),
                         True)

    def test_source_file_classification_uses_modules_and_specials(self):
        real = flame.load_modules_config(ROOT)
        self.assertEqual(flame.classify_source(ROOT, real, "src/video_core/foo.cpp"), "emulated-gpu")
        self.assertEqual(flame.classify_source(ROOT, real, "src/dynarmic/x.cpp"), "cpu")
        self.assertEqual(flame.classify_source(ROOT, real, str(ROOT / "src/shader_recompiler/y.cpp")),
                         "shaders")
        self.assertEqual(flame.classify_source(ROOT, real, "src/common/helper.cpp"), "root")
        self.assertEqual(flame.classify_source(ROOT, real, "externals/foo/bar.cpp"), "third-party")
        self.assertEqual(flame.classify_source(ROOT, real, "/usr/include/c++/v1/vector"),
                         "system")
        self.assertEqual(flame.classify_source(
            ROOT, real, "/usr/bin/../lib64/gcc/x86_64-pc-linux-gnu/16/include/c++/16/stop_token"),
            "system")
        self.assertEqual(flame.classify_source(ROOT, real, "??"), "unknown")
        self.assertEqual(flame.classify_source(ROOT, real, ""), "unknown")
        self.assertEqual(flame.classify_main_symbol("_init", "", ROOT, real), "system")
        self.assertEqual(flame.classify_main_symbol("_fini", "", ROOT, real), "system")
        self.assertEqual(flame.classify_main_symbol("helper", "", ROOT, real), "unknown")

    def test_guest_code_and_dso_detection(self):
        self.assertEqual(flame.dso_bucket("/tmp/perf-1234.map"), "guest code")
        self.assertEqual(flame.dso_bucket("/memfd:jitcode (deleted)"), "guest code")
        self.assertEqual(flame.dso_bucket("//anon"), "guest code")
        self.assertEqual(flame.dso_bucket("[JIT]"), "guest code")
        self.assertEqual(
            flame.dso_bucket("[unknown]", 0x7f0010, [(0x7f0000, 0x7f1000, "//anon")]),
            "guest code")
        self.assertEqual(
            flame.dso_bucket("[unknown]", 0x1000, [(0x7f0000, 0x7f1000, "//anon")]),
            "unknown")
        self.assertEqual(flame.dso_bucket("/usr/lib/libnvidia-glcore.so.550.54"), "gpu driver")
        self.assertEqual(flame.dso_bucket("/usr/lib/libvulkan_radeon.so"), "gpu driver")
        self.assertEqual(flame.dso_bucket("/usr/lib/libGLX.so.0"), "gpu driver")
        self.assertEqual(flame.dso_bucket("/usr/lib/libc.so.6"), "system")
        self.assertEqual(flame.dso_bucket("/usr/lib/libQt6Core.so.6"), "system")
        self.assertEqual(flame.dso_bucket("/usr/lib/libdav1d.so.7.0.0"), "video decode")
        self.assertEqual(flame.dso_bucket("/usr/lib/libavcodec.so.63"), "video decode")
        self.assertEqual(flame.dso_bucket("/usr/lib/libswscale.so.10"), "video decode")
        self.assertEqual(flame.dso_bucket("/tmp/perf-vdso.so-HDPrDf"), "system")
        self.assertEqual(flame.dso_bucket("[vdso]"), "system")
        self.assertEqual(flame.dso_bucket("[unknown]"), "unknown")

    def test_video_decode_fallback_only_when_no_real_module(self):
        modules = {"emulated-gpu", "cpu"}
        self.assertEqual(
            flame.charged_module([
                flame.Frame("decode", "video decode"),
                flame.Frame("pthread_cond_wait", "system"),
            ], modules),
            "video decode")
        self.assertEqual(
            flame.charged_module([
                flame.Frame("decode", "video decode"),
                flame.Frame("caller", "emulated-gpu"),
            ], modules),
            "emulated-gpu")


class ProcStatTest(unittest.TestCase):
    def test_stat_parsing_with_spaces_and_parentheses_in_comm(self):
        comm = "weird (name) ) with space"
        rest = ["S"] + ["0"] * 10 + ["120", "80"] + ["0"] * 6
        text = f"4321 ({comm}) " + " ".join(rest)
        parsed_comm, utime, stime = flame.parse_proc_stat(text)
        self.assertEqual(parsed_comm, comm)
        self.assertEqual(utime, 120)
        self.assertEqual(stime, 80)
        self.assertAlmostEqual(
            flame.stat_cpu_seconds(utime, stime), 200.0 / flame.clock_ticks())

    def test_merge_threads_before_after_born_and_ended(self):
        before = {"threads": {
            10: {"comm": "w 1", "utime": 100, "stime": 0, "cpu_seconds": 1.0},
            11: {"comm": "gone", "utime": 5, "stime": 5, "cpu_seconds": 0.1},
        }}
        after = {"threads": {
            10: {"comm": "w 1", "utime": 200, "stime": 0, "cpu_seconds": 2.0},
            12: {"comm": "born", "utime": 10, "stime": 10, "cpu_seconds": 0.2},
        }}
        merged = {entry["tid"]: entry for entry in flame.merge_thread_stats(before, after, 2.0)}
        self.assertAlmostEqual(merged[10]["cpu_seconds"], 1.0)
        self.assertAlmostEqual(merged[10]["busy_pct"], 50.0)
        self.assertEqual(merged[10]["utime_before"], 100)
        self.assertEqual(merged[10]["utime_after"], 200)
        self.assertIsNone(merged[11]["cpu_seconds"])
        self.assertIsNone(merged[11]["busy_pct"])
        self.assertTrue(merged[11]["ended"])
        self.assertAlmostEqual(merged[12]["cpu_seconds"], 0.2)
        self.assertAlmostEqual(merged[12]["busy_pct"], 10.0)
        self.assertTrue(merged[12]["born"])

    def test_thread_name_truncation_and_grouping(self):
        self.assertEqual(len(flame.thread_comm({"comm": "x" * 40})), 15)
        self.assertEqual(flame.thread_base_name("worker 1"), "worker")
        self.assertEqual(flame.thread_base_name("worker 12"), "worker")
        self.assertEqual(flame.thread_base_name("worker-2"), "worker")
        self.assertEqual(flame.thread_base_name("worker_3"), "worker")
        self.assertEqual(flame.thread_base_name("worker"), "worker")
        self.assertEqual(flame.thread_base_name("guest worker 7"), "guest worker")
        self.assertEqual(flame.thread_base_name("123"), "123")
        display, base = flame.thread_group_for("long-name-" + "a" * 20)
        self.assertLessEqual(len(display), 15)
        self.assertTrue(base)

    def test_summary_groups_numeric_threads_and_marks_limiting_threads(self):
        threads = [
            {"tid": 1, "comm": "worker 1", "cpu_seconds": 0.3, "busy_pct": 30.0},
            {"tid": 2, "comm": "worker 2", "cpu_seconds": 0.3, "busy_pct": 30.0},
            {"tid": 3, "comm": "jit-worker", "cpu_seconds": 0.9, "busy_pct": 90.0},
        ]
        samples = [
            make_sample("worker 1", 1, [("gpu_work", "emulated-gpu")]),
            make_sample("worker 2", 2, [("gpu_work", "emulated-gpu")]),
            make_sample("jit-worker", 3, [("cpu_work", "cpu")]),
        ]
        summary = flame.build_summary(
            make_meta(process_cpu=1.5, wall=1.0, frames=None, threads=threads),
            samples, root=ROOT, modules=MODULES)
        groups = {item["name"]: item for item in summary["threads"]}
        self.assertEqual([item["name"] for item in summary["threads"]],
                         ["jit-worker", "worker"])
        self.assertEqual(groups["worker"]["count"], 2)
        self.assertAlmostEqual(groups["worker"]["busy_pct"], 60.0)
        self.assertFalse(groups["worker"]["limiting"])
        self.assertTrue(groups["jit-worker"]["limiting"])
        self.assertEqual(groups["jit-worker"]["top"][0]["name"], "cpu")
        self.assertEqual(groups["worker"]["top"][0]["name"], "emulated-gpu")

    def test_no_frames_and_no_samples(self):
        meta = make_meta(process_cpu=2.0, wall=4.0, frames=None)
        summary = flame.build_summary(
            meta, [make_sample("gpu", 1, [("work", "cpu")])], root=ROOT, modules=MODULES)
        self.assertEqual(summary["metric"], "CPU ms per second")
        self.assertIsNone(summary["cpu"]["ms_per_frame"])
        self.assertAlmostEqual(summary["cpu"]["cpu_ms_per_s"], 500.0)
        self.assertEqual(summary["modules"][0]["charged_ms"], 500.0)
        text = flame.report_text(summary)
        self.assertIn("presents: unavailable", text)
        empty_meta = make_meta(process_cpu=0.0, wall=0.0, frames=None, threads=[])
        empty = flame.build_summary(empty_meta, [], root=ROOT, modules=MODULES)
        self.assertEqual(empty["modules"], [])
        self.assertEqual(empty["samples"]["total"], 0)
        empty_text = flame.report_text(empty)
        self.assertIn("no samples recorded", empty_text)
        empty_html = flame.render_html(empty, [])
        self.assertIn("No samples recorded.", empty_html)
        zero_frames = make_meta(process_cpu=1.0, wall=1.0, frames=0)
        zero_summary = flame.build_summary(
            zero_frames, [make_sample("gpu", 1, [("work", "cpu")])], root=ROOT, modules=MODULES)
        self.assertEqual(zero_summary["metric"], "CPU ms per second")
        self.assertFalse(flame.valid_frames(zero_summary))


class CompareTest(unittest.TestCase):
    def test_compare_uses_ms_per_frame_and_flags_within_noise(self):
        a = build_recording({"emulated-gpu": 50, "cpu": 50}, process_cpu=10.0, frames=100)
        b = build_recording({"emulated-gpu": 52, "cpu": 48}, process_cpu=10.0, frames=100)
        result = flame.compare_summaries(a, b)
        self.assertEqual(result["unit"], "ms per frame")
        self.assertTrue(result["both_have_frames"])
        self.assertEqual(result["warnings"], [])
        rows = {item["name"]: item for item in result["modules"]}
        gpu = rows["emulated-gpu"]
        self.assertAlmostEqual(gpu["a_charged"], 50.0)
        self.assertAlmostEqual(gpu["b_charged"], 52.0)
        self.assertAlmostEqual(gpu["charged_diff"], 2.0)
        self.assertTrue(gpu["charged_within_noise"])
        self.assertGreater(gpu["charged_noise"], 2.0)
        text = flame.compare_text(result)
        self.assertIn("ms per frame", text)
        self.assertIn("noise", text)

    def test_compare_flags_change_outside_noise(self):
        a = build_recording({"emulated-gpu": 50, "cpu": 50}, process_cpu=10.0, frames=100)
        b = build_recording({"emulated-gpu": 95, "cpu": 5}, process_cpu=10.0, frames=100)
        result = flame.compare_summaries(a, b)
        rows = {item["name"]: item for item in result["modules"]}
        gpu = rows["emulated-gpu"]
        self.assertAlmostEqual(gpu["charged_diff"], 45.0)
        self.assertFalse(gpu["charged_within_noise"])
        self.assertLess(gpu["charged_noise"], abs(gpu["charged_diff"]))
        self.assertEqual({item["name"] for item in result["modules"][:2]},
                         {"emulated-gpu", "cpu"})

    def test_compare_falls_back_to_cpu_ms_per_second_without_frame_counts(self):
        a = build_recording({"emulated-gpu": 50, "cpu": 50}, process_cpu=10.0, frames=100, wall=5.0)
        b = build_recording({"emulated-gpu": 50, "cpu": 50}, process_cpu=10.0, frames=None, wall=5.0)
        result = flame.compare_summaries(a, b)
        self.assertEqual(result["unit"], "CPU ms per second")
        self.assertTrue(any("frame counts are not available" in item for item in result["warnings"]))
        row = {item["name"]: item for item in result["modules"]}["emulated-gpu"]
        self.assertAlmostEqual(row["a_charged"], 1000.0)
        self.assertAlmostEqual(row["b_charged"], 1000.0)
        self.assertAlmostEqual(row["charged_diff"], 0.0)
        self.assertTrue(row["charged_within_noise"])

    def test_compare_warns_when_build_or_mode_conditions_differ(self):
        a = build_recording({"cpu": 10}, process_cpu=1.0, frames=10, build_id="a",
                            git_commit="one", rate=199, binary="/a/eglantine")
        b = build_recording({"cpu": 10}, process_cpu=1.0, frames=10, build_id="b",
                            git_commit="two", rate=99, binary="/b/eglantine")
        b["meta"]["debug_server"]["graphics_path_after"] = "vtx_hle"
        b["meta"]["debug_server"]["graphics_path_before"] = "vtx_hle"
        result = flame.compare_summaries(a, b)
        joined = "\n".join(result["warnings"])
        self.assertIn("binary differs", joined)
        self.assertIn("build id differs", joined)
        self.assertIn("git commit differs", joined)
        self.assertIn("sample rate differs", joined)
        self.assertIn("graphics mode differs", joined)

    def test_compare_threads_normalisation_and_noise(self):
        threads_a = [{"tid": 1, "comm": "worker", "cpu_seconds": 4.0, "busy_pct": 80.0}]
        threads_b = [{"tid": 1, "comm": "worker", "cpu_seconds": 6.0, "busy_pct": 90.0}]
        a = flame.build_summary(
            make_meta(process_cpu=8.0, wall=5.0, frames=100, threads=threads_a),
            [make_sample("worker", 1, [("work", "cpu")], weight=100)],
            root=ROOT, modules=MODULES)
        b = flame.build_summary(
            make_meta(process_cpu=12.0, wall=6.666666666666667, frames=100, threads=threads_b),
            [make_sample("worker", 1, [("work", "cpu")], weight=100)],
            root=ROOT, modules=MODULES)
        result = flame.compare_summaries(a, b)
        row = {item["name"]: item for item in result["threads"]}["worker"]
        self.assertAlmostEqual(row["a_value"], 40.0)
        self.assertAlmostEqual(row["b_value"], 60.0)
        self.assertAlmostEqual(row["diff"], 20.0)
        self.assertAlmostEqual(row["a_busy_pct"], 80.0)
        self.assertAlmostEqual(row["b_busy_pct"], 90.0)
        self.assertAlmostEqual(row["busy_diff"], 10.0)
        self.assertFalse(row["a_limiting"])
        self.assertTrue(row["b_limiting"])

    def test_compare_no_sample_recordings_do_not_fail(self):
        empty = flame.build_summary(
            make_meta(process_cpu=0.0, wall=0.0, frames=None, threads=[]),
            [], root=ROOT, modules=MODULES)
        result = flame.compare_summaries(empty, empty)
        self.assertEqual(result["modules"], [])
        self.assertEqual(result["threads"], [])
        text = flame.compare_text(result)
        self.assertIn("no module samples", text)
        self.assertIn("no thread samples", text)


class EscapeAndHtmlTest(unittest.TestCase):
    def test_escape_html_and_json_for_script(self):
        escaped = flame.escape_html('<img src="x">&</img>')
        self.assertEqual(escaped, "&lt;img src=&quot;x&quot;&gt;&amp;&lt;/img&gt;")
        payload = "<script>alert(\"x\")</script> & </script>\u2028\u2029"
        encoded = flame.json_for_script({"name": payload})
        self.assertNotIn("<", encoded)
        self.assertNotIn(">", encoded)
        self.assertNotIn("&", encoded)
        self.assertNotIn("\u2028", encoded)
        self.assertNotIn("\u2029", encoded)
        self.assertEqual(json.loads(encoded)["name"], payload)

    def test_html_escapes_module_and_symbol_names_and_contains_single_script_tag(self):
        modules = [{"name": '<bad>&"module"', "title": "Bad", "home": "src/bad",
                    "paths": ["src/bad"]}]
        symbol = "</script><script>alert('x')</script>"
        meta = make_meta()
        samples = [make_sample("gpu", 1, [(symbol, '<bad>&"module"')])]
        summary = flame.build_summary(meta, samples, root=ROOT, modules=modules)
        html = flame.render_html(summary, samples)
        self.assertNotIn("</script><script>", html)
        self.assertNotIn(symbol, html)
        self.assertIn("\\u003c/script\\u003e", html)
        self.assertIn("&lt;bad&gt;&amp;&quot;module&quot;", html)
        self.assertEqual(html.count("</script>"), 1)
        self.assertNotIn("https://", html)
        self.assertNotIn("<script src", html)
        self.assertNotIn("<link", html)

    def test_html_merges_small_frames_and_keeps_size_small(self):
        meta = make_meta(threads=[{"tid": 1, "comm": "worker", "cpu_seconds": 2.0,
                                   "busy_pct": 40.0}])
        samples = [make_sample("worker", 1, [("big", "cpu")], weight=1000)]
        for index in range(2000):
            samples.append(make_sample("worker", 1, [(f"tiny_{index}", "cpu")], weight=1))
        summary = flame.build_summary(meta, samples, root=ROOT, modules=MODULES)
        roots, total = flame.build_tree(meta, samples)
        root = roots["worker"]
        pruned, count = flame.prune_roots(roots, total, 0.001, 100000)
        children = {item.name: item for item in pruned["worker"].children.values()}
        self.assertIn("big", children)
        self.assertIn("(other)", children)
        self.assertAlmostEqual(children["(other)"].weight, 2000.0 * 2.0 / 3000.0)
        self.assertAlmostEqual(sum(item.weight for item in children.values()),
                               pruned["worker"].weight)
        self.assertAlmostEqual(pruned["worker"].weight, 2.0)
        self.assertAlmostEqual(total, 10.0)
        self.assertLess(count, 12)
        html = flame.render_html(summary, samples)
        self.assertIn("(other)", html)
        self.assertLess(len(html), 500000)

    def test_write_report_files_and_build_help(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            meta = make_meta()
            samples = [make_sample("gpu", 1, [("work", "cpu")])]
            summary = flame.build_summary(meta, samples, root=ROOT, modules=MODULES)
            flame.write_report_files(directory, summary, samples)
            saved = json.loads((directory / "summary.json").read_text())
            self.assertEqual(saved["modules"][0]["name"], "cpu")
            self.assertTrue((directory / "flame.html").is_file())
            self.assertIn("Flame report", (directory / "flame.html").read_text())
        stdout = io.StringIO()
        with contextlib.redirect_stdout(stdout):
            self.assertEqual(flame.main(["build-help"]), 0)
        help_text = stdout.getvalue()
        self.assertIn("build-profile", help_text)
        self.assertIn("-fno-omit-frame-pointer", help_text)
        self.assertIn("-gline-tables-only", help_text)
        self.assertIn("-DYUZU_TESTS=OFF", help_text)
        self.assertIn("yuzu eden-cli", help_text)
        self.assertIn("CMAKE_IGNORE_PREFIX_PATH", help_text)
        self.assertIn("pcre2", help_text)
        self.assertEqual(flame.conda_prefixes("/opt/miniconda3/bin:/usr/bin:/opt/miniconda3/condabin"),
                         ["/opt/miniconda3"])
        with_conda = flame.build_instructions("/opt/miniconda3/bin:/usr/bin")
        self.assertIn('-DCMAKE_IGNORE_PREFIX_PATH="/opt/miniconda3"', with_conda)
        self.assertNotIn('-DCMAKE_IGNORE_PREFIX_PATH="', flame.build_instructions("/usr/bin"))

    def test_truncated_perf_data_message(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "perf.data"
            path.write_bytes(b"PERFILE2 truncated")
            runner = lambda cmd: subprocess.CompletedProcess(
                cmd, 1, "", "Warning: file truncated or incomplete")
            with self.assertRaises(flame.FlameError) as caught:
                flame.read_perf_script(path, runner=runner)
            message = str(caught.exception)
            self.assertIn("truncated", message.lower())
            self.assertIn(str(path), message)
            empty = Path(tmp) / "empty.data"
            empty.write_bytes(b"")
            with self.assertRaises(flame.FlameError) as caught:
                flame.read_perf_script(empty)
            self.assertIn("empty or truncated", str(caught.exception))
            self.assertIn("truncated", flame.perf_script_error(path, "truncated").lower())
            self.assertIn("truncated",
                          flame.perf_script_error(path, "incompatible file format").lower())


class ReturnAddressTest(unittest.TestCase):
    def test_return_addresses_use_vaddr_minus_one_and_separate_cache_keys(self):
        self.assertEqual(flame.symbol_query_address(0x1000, False), 0x1000)
        self.assertEqual(flame.symbol_query_address(0x1000, True), 0x0fff)
        binary = sys.executable
        elf = flame.parse_elf(binary)
        segment = next(item for item in elf.segments if item[2] > 0x100)
        offset = segment[0] + 0x100
        exact = elf.offset_to_vaddr(offset)
        self.assertIsNotNone(exact)
        seen = []
        def fake_symbolizer(binary_path, addresses):
            seen.extend(addresses)
            result = {}
            for address in addresses:
                if address == exact:
                    result[address] = [("leaf_fn", "src/video_core/a.cpp")]
                elif address == exact - 1:
                    result[address] = [("caller_fn", "src/dynarmic/b.cpp")]
                else:
                    result[address] = [("other", "src/common/other.cpp")]
            return result
        meta = {"binary": binary, "repo_root": str(ROOT)}
        frame = flame.PerfFrame(0, "raw", 0, binary, offset)
        parsed = flame.ParsedScript([
            flame.RawSample("t", 1, 1.0, 1, (frame,)),
            flame.RawSample("t", 1, 2.0, 1, (frame, frame)),
        ], 0, [])
        attributed, _ = flame.attribute_script(meta, parsed, root=ROOT, symbolizer=fake_symbolizer)
        self.assertEqual(set(seen), {exact, exact - 1})
        self.assertEqual(attributed[0].frames[0].function, "leaf_fn")
        self.assertEqual(attributed[0].frames[0].module, "emulated-gpu")
        self.assertEqual([f.function for f in attributed[1].frames], ["leaf_fn", "caller_fn"])
        self.assertEqual([f.module for f in attributed[1].frames], ["emulated-gpu", "cpu"])
        self.assertEqual(attributed[1].frames[1].file, "src/dynarmic/b.cpp")

    def test_wait_list_files_exist_and_contain_function_names(self):
        required = {"PhysicalCore::Idle", "CpuManager::MultiCoreRunIdleThread",
                    "KSpinLock::Lock", "SpinPause", "CpuRelax",
                    "WaitForFlag", "Event::SpinFor", "Pause", "GpuSplit::Backoff",
                    "SpinLock::Lock", "LockContended"}
        names = {name for _path, name in flame.WAIT_FUNCTIONS}
        self.assertTrue(required <= names, required - names)
        for relative, name in flame.WAIT_FUNCTIONS:
            path = ROOT / relative
            self.assertTrue(path.is_file(), relative)
            self.assertIn(name, path.read_text(encoding="utf-8", errors="replace"), relative)
        idle_file = str(ROOT / "src/core/hle/kernel/physical_core.cpp")
        split_file = str(ROOT / "src/video_core/gpu_split.cpp")
        self.assertTrue(flame.frame_is_wait_function(
            flame.Frame("Kernel::PhysicalCore::Idle(Kernel::KernelCore&)", "kernel-services",
                        idle_file), ROOT))
        self.assertFalse(flame.frame_is_wait_function(
            flame.Frame("Kernel::PhysicalCore::Idle(Kernel::KernelCore&)", "kernel-services",
                        str(ROOT / "src/common/thread.cpp")), ROOT))
        self.assertTrue(flame.frame_is_wait_function(
            flame.Frame("Backoff", "emulated-gpu", split_file), ROOT))
        self.assertFalse(flame.frame_is_wait_function(
            flame.Frame("VideoCommon::GpuSplit::WaitFor(unsigned long, VideoCommon::DrainSite)",
                        "emulated-gpu", split_file), ROOT))


class WaitingAndTimeModelTest(unittest.TestCase):
    def test_waiting_attribution_would_be_module_and_limit_marker(self):
        idle_file = str(ROOT / "src/core/hle/kernel/physical_core.cpp")
        common_file = str(ROOT / "src/common/progress_counter.h")
        split_file = str(ROOT / "src/video_core/gpu_split.cpp")
        threads = [
            thread_entry(1, "wait-thread", 0.8, 0.2),
            thread_entry(2, "busy-thread", 0.9, 0.0),
        ]
        meta = make_meta(process_cpu=1.9, wall=1.0, frames=None, threads=threads)
        samples = [
            make_sample("wait-thread", 1, [
                flame.Frame("CpuRelax", "root", common_file),
                flame.Frame("PhysicalCore::Idle", "kernel-services", idle_file),
            ]),
            make_sample("wait-thread", 1, [
                flame.Frame("CompileAhead", "kernel-services", idle_file),
                flame.Frame("PhysicalCore::Idle", "kernel-services", idle_file),
            ]),
            make_sample("wait-thread", 1, [
                flame.Frame("Backoff", "emulated-gpu", split_file),
            ]),
            make_sample("busy-thread", 2, [("gpu_work", "emulated-gpu")]),
        ]
        all_modules = flame.load_modules_config(ROOT)
        summary = flame.build_summary(meta, samples, root=ROOT, modules=all_modules)
        by_name = {item["name"]: item for item in summary["modules"]}
        self.assertAlmostEqual(by_name["waiting (spin)"]["charged_seconds"], 0.8 * 2 / 3, places=6)
        self.assertAlmostEqual(by_name["waiting (spin)"]["self_seconds"], 0.0)
        self.assertAlmostEqual(by_name["kernel-services"]["charged_seconds"], 0.8 / 3, places=6)
        self.assertAlmostEqual(by_name["kernel"]["charged_seconds"], 0.2, places=6)
        self.assertAlmostEqual(by_name["kernel"]["self_seconds"], 0.2, places=6)
        self.assertAlmostEqual(sum(item["charged_seconds"] for item in summary["modules"]), 1.9)
        self.assertAlmostEqual(sum(item["self_seconds"] for item in summary["modules"]), 1.9)
        waiting_by = {item["name"]: item for item in summary["waiting"]["by_module"]}
        self.assertAlmostEqual(waiting_by["kernel-services"]["seconds"], 0.8 / 3, places=6)
        self.assertAlmostEqual(waiting_by["emulated-gpu"]["seconds"], 0.8 / 3, places=6)
        threads_by = {item["name"]: item for item in summary["threads"]}
        wait_thread = threads_by["wait-thread"]
        self.assertAlmostEqual(wait_thread["busy_pct"], 100.0)
        self.assertAlmostEqual(wait_thread["waiting_pct"], 100.0 * (0.8 * 2 / 3), places=6)
        self.assertFalse(wait_thread["limiting"])
        self.assertTrue(threads_by["busy-thread"]["limiting"])
        text = flame.report_text(summary)
        self.assertIn("waiting (spin):", text)
        self.assertIn("would have been charged to:", text)

    def test_per_thread_utime_split_stime_kernel_ghost_remainder_and_unknown(self):
        threads = [
            thread_entry(1, "t1", 2.0, 0.5),
            thread_entry(2, "t2", 0.7, 0.3),
        ]
        meta = make_meta(
            process_cpu=4.5, wall=3.0, frames=300, threads=threads,
            timing={"snapshot_seconds": 3.0, "status_seconds": 3.0})
        samples = [
            make_sample("t1", 1, [("video", "emulated-gpu")], weight=1, time=1.0),
            make_sample("t1", 1, [("cpu", "cpu")], weight=3, time=2.0),
            make_sample("dav1d-worker", 3, [("decode", "video decode")], weight=2, time=2.5),
        ]
        summary = flame.build_summary(meta, samples, root=ROOT, modules=MODULES)
        self.assertAlmostEqual(summary["cpu"]["total_seconds"], 4.5)
        self.assertAlmostEqual(summary["cpu"]["known_thread_seconds"], 3.5)
        self.assertAlmostEqual(summary["cpu"]["remainder_seconds"], 1.0)
        self.assertAlmostEqual(sum(m["charged_seconds"] for m in summary["modules"]), 4.5)
        self.assertAlmostEqual(sum(m["self_seconds"] for m in summary["modules"]), 4.5)
        self.assertAlmostEqual(sum(m["charged_pct"] for m in summary["modules"]), 100.0)
        by_name = {item["name"]: item for item in summary["modules"]}
        self.assertAlmostEqual(by_name["emulated-gpu"]["charged_seconds"], 0.5)
        self.assertAlmostEqual(by_name["cpu"]["charged_seconds"], 1.5)
        self.assertAlmostEqual(by_name["video decode"]["charged_seconds"], 1.0)
        self.assertAlmostEqual(by_name["unknown"]["charged_seconds"], 0.7)
        self.assertAlmostEqual(by_name["unknown"]["self_seconds"], 0.7)
        self.assertAlmostEqual(by_name["kernel"]["charged_seconds"], 0.8)
        self.assertAlmostEqual(by_name["kernel"]["self_seconds"], 0.8)
        threads_by = {item["name"]: item for item in summary["threads"]}
        self.assertAlmostEqual(threads_by["t1"]["cpu_seconds"], 2.5)
        self.assertAlmostEqual(threads_by["t1"]["busy_pct"], 100.0 * 2.5 / 3.0)
        self.assertAlmostEqual(threads_by["t1"]["user_seconds"], 2.0)
        self.assertAlmostEqual(threads_by["t1"]["kernel_seconds"], 0.5)
        self.assertAlmostEqual(threads_by["t2"]["cpu_seconds"], 1.0)
        self.assertAlmostEqual(threads_by["dav1d-worker"]["cpu_seconds"], 1.0)
        top = {item["name"]: item for item in threads_by["t1"]["top"]}
        self.assertAlmostEqual(top["cpu"]["charged_pct"], 60.0)
        self.assertAlmostEqual(top["cpu"]["charged_ms"], 15.0 * 1.5 / 4.5)
        self.assertNotIn("(remainder)", threads_by)

    def test_no_sample_thread_utime_goes_to_unknown_and_remainder_line(self):
        threads = [thread_entry(1, "t1", 1.0, 0.0)]
        meta = make_meta(process_cpu=3.0, wall=2.0, frames=None, threads=threads)
        samples = [make_sample("t1", 1, [("work", "cpu")], weight=5)]
        summary = flame.build_summary(meta, samples, root=ROOT, modules=MODULES)
        self.assertAlmostEqual(sum(m["charged_seconds"] for m in summary["modules"]), 3.0)
        threads_by = {item["name"]: item for item in summary["threads"]}
        self.assertIn("(remainder)", threads_by)
        self.assertAlmostEqual(threads_by["(remainder)"]["cpu_seconds"], 2.0)
        self.assertAlmostEqual(threads_by["(remainder)"]["busy_pct"], 100.0)
        self.assertEqual(threads_by["(remainder)"]["top"][0]["name"], "unknown")
        self.assertAlmostEqual(threads_by["(remainder)"]["top"][0]["charged_pct"], 100.0)

    def test_timing_intervals_and_old_recording_fallback(self):
        threads = [thread_entry(1, "gpu", 2.0, 0.0)]
        meta = make_meta(
            process_cpu=2.0, wall=99.0, frames=100, threads=threads,
            timing={"snapshot_seconds": 2.0, "status_seconds": 4.0})
        samples = [make_sample("gpu", 1, [("work", "cpu")], weight=1)]
        summary = flame.build_summary(meta, samples, root=ROOT, modules=MODULES)
        self.assertAlmostEqual(summary["cpu"]["snapshot_seconds"], 2.0)
        self.assertAlmostEqual(summary["cpu"]["status_seconds"], 4.0)
        self.assertAlmostEqual(summary["cpu"]["cpu_rate"], 1.0)
        self.assertAlmostEqual(summary["cpu"]["frame_rate"], 25.0)
        self.assertAlmostEqual(summary["cpu"]["ms_per_frame"], 40.0)
        self.assertAlmostEqual(summary["modules"][0]["charged_ms"], 40.0)
        self.assertAlmostEqual(summary["threads"][0]["busy_pct"], 100.0)
        old_meta = make_meta(process_cpu=2.0, wall=5.0, frames=100, threads=threads)
        old_meta.pop("timing", None)
        old_threads = [{"tid": 1, "comm": "gpu", "cpu_seconds": 2.0}]
        old_meta["threads"] = old_threads
        old_summary = flame.build_summary(old_meta, samples, root=ROOT, modules=MODULES)
        self.assertAlmostEqual(old_summary["cpu"]["snapshot_seconds"], 5.0)
        self.assertAlmostEqual(old_summary["cpu"]["status_seconds"], 5.0)
        self.assertAlmostEqual(old_summary["cpu"]["ms_per_frame"], 20.0)
        self.assertAlmostEqual(old_summary["threads"][0]["busy_pct"], 40.0)

    def test_debug_status_asks_zero_fps_window(self):
        captured = []
        def runner(command):
            captured.append(command)
            return subprocess.CompletedProcess(
                command, 0, json.dumps({"presents": 12, "graphics_path": "emulated"}), "")
        result = flame.query_debug_status(runner=runner)
        self.assertTrue(result["available"])
        self.assertEqual(result["presents"], 12)
        self.assertIn('"fps_window_ms":0', captured[0][-1])
        self.assertIsNotNone(result["monotonic"])

    def test_block_noise_is_used_in_compare(self):
        def block_summary(per_block):
            threads = [thread_entry(1, "gpu", 10.0, 0.0)]
            meta = make_meta(
                process_cpu=10.0, wall=10.0, frames=1000, threads=threads,
                timing={"snapshot_seconds": 10.0, "status_seconds": 10.0})
            samples = []
            for block in range(10):
                shares = per_block[block]
                counts = {}
                allocated = 0
                names = list(shares)
                for name in names[:-1]:
                    count = int(round(shares[name] * 100))
                    counts[name] = count
                    allocated += count
                counts[names[-1]] = max(0, 100 - allocated)
                for offset in range(100):
                    time = block + (offset + 0.5) / 100.0
                    for name in names:
                        if offset < counts[name]:
                            samples.append(make_sample(
                                "gpu", 1, [("work", name)], weight=1, time=time))
            return flame.build_summary(meta, samples, root=ROOT, modules=MODULES)
        a_change = block_summary([{"emulated-gpu": 0.4, "cpu": 0.6}] * 10)
        b_change = block_summary([{"emulated-gpu": 0.2, "cpu": 0.8}] * 10)
        result = flame.compare_summaries(a_change, b_change)
        row = {item["name"]: item for item in result["modules"]}["emulated-gpu"]
        self.assertFalse(row["charged_within_noise"])
        self.assertGreater(abs(row["charged_diff"]), row["charged_noise"])
        self.assertLess(row["charged_noise"], 1.0)
        varying = [0.30, 0.50] * 5
        a_noisy = block_summary([
            {"emulated-gpu": share, "cpu": 1.0 - share} for share in varying])
        b_noisy = block_summary([{"emulated-gpu": 0.40, "cpu": 0.60}] * 10)
        noisy_result = flame.compare_summaries(a_noisy, b_noisy)
        noisy_row = {item["name"]: item for item in noisy_result["modules"]}["emulated-gpu"]
        self.assertTrue(noisy_row["charged_within_noise"])
        self.assertGreater(noisy_row["charged_noise"], 1.0)
        self.assertIn("weak evidence", flame.compare_text(result))
        self.assertIn("scenes must match", flame.compare_text(result))
        self.assertIn("within noise", flame.compare_text(result))

    def test_thread_row_without_samples_is_not_a_change(self):
        with_rest = make_meta(process_cpu=1.1, wall=1.0, frames=None,
                              threads=[thread_entry(1, "gpu", 1.0, 0.0)])
        without_rest = make_meta(process_cpu=1.0, wall=1.0, frames=None,
                                 threads=[thread_entry(1, "gpu", 1.0, 0.0)])
        samples = [make_sample("gpu", 1, [("work", "emulated-gpu")])]
        result = flame.compare_summaries(
            flame.build_summary(with_rest, samples, root=ROOT, modules=MODULES),
            flame.build_summary(without_rest, samples, root=ROOT, modules=MODULES))
        rows = {item["name"]: item for item in result["threads"]}
        self.assertIsNone(rows["(remainder)"]["within_noise"])


class ReportingLayoutTest(unittest.TestCase):
    def test_report_filters_top_rows_and_all_shows_them(self):
        threads = [
            thread_entry(1, "big-thread", 99.99, 0.0),
            thread_entry(2, "lil-thread", 0.01, 0.0),
        ]
        meta = make_meta(process_cpu=100.0, wall=100.0, frames=None, threads=threads)
        samples = [
            make_sample("big-thread", 1, [("big", "emulated-gpu")], weight=9999),
            make_sample("lil-thread", 2, [("tiny", "shaders")], weight=1),
        ]
        summary = flame.build_summary(meta, samples, root=ROOT, modules=MODULES)
        names = [item["name"] for item in summary["modules"]]
        self.assertEqual(names[:2], ["emulated-gpu", "shaders"])
        text = flame.report_text(summary)
        self.assertIn("project modules:", text)
        self.assertIn("special buckets:", text)
        self.assertIn("more, --all shows them", text)
        self.assertIn("big-thread", text)
        self.assertNotIn("lil-thread", text)
        self.assertNotIn("shaders", text)
        all_text = flame.report_text(summary, show_all=True)
        self.assertIn("lil-thread", all_text)
        self.assertIn("shaders", all_text)
        self.assertNotIn("more, --all shows them", all_text)
        html = flame.render_html(summary, samples)
        self.assertLess(html.index("Project modules"), html.index("Special buckets"))
        self.assertIn("wrap.clientWidth", html)
        self.assertIn("w*weightOf(ch[i])/fullWeight", html)
        self.assertIn("Math.max(weightOf(node),childTotal)", html)
        self.assertIn("width:100%", html)
        self.assertNotEqual(flame.module_color("waiting (spin)"), flame.module_color("kernel"))
        self.assertNotEqual(flame.module_color("video decode"), flame.module_color("guest code"))
        self.assertEqual(flame.module_color("emulated-gpu"), flame.module_color("emulated-gpu"))


if __name__ == "__main__":
    unittest.main()
