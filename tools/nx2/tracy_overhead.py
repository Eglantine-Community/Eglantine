#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Compare paired NX2 benchmark runs with profiling disabled and enabled."""

import argparse
import json
from pathlib import Path
import statistics


METRICS = ("presents_per_second", "median_frametime_ms", "median_game_fps", "peak_rss_mib")


def load(directory):
    suite = json.loads((directory / "suite.json").read_text(encoding="utf-8"))
    trials = json.loads((directory / "trials.json").read_text(encoding="utf-8"))
    successful = {}
    for trial in trials:
        if trial["status"] == "ok":
            successful[(trial["case"], trial["variant"], trial["repeat"])] = trial["result"]
    return suite, successful


def compare(baseline, profiled):
    base_suite, base_trials = load(baseline)
    prof_suite, prof_trials = load(profiled)
    for field in ("cases", "variants", "repeats", "frame_limit", "resolution", "cache"):
        if base_suite[field] != prof_suite[field]:
            raise ValueError(f"suite mismatch: {field}")
    if base_trials.keys() != prof_trials.keys() or not base_trials:
        raise ValueError("successful trial keys differ or are empty")
    rows = []
    for key in sorted(base_trials):
        row = {"case": key[0], "variant": key[1], "repeat": key[2]}
        for metric in METRICS:
            before, after = base_trials[key].get(metric), prof_trials[key].get(metric)
            if before is None or after is None or before <= 0:
                raise ValueError(f"missing or invalid {metric} for {key}")
            row[metric] = {"baseline": before, "profiled": after,
                           "change_percent": (after / before - 1) * 100}
        rows.append(row)
    return {"baseline": str(baseline), "profiled": str(profiled), "trials": rows,
            "median_change_percent": {metric: statistics.median(
                row[metric]["change_percent"] for row in rows) for metric in METRICS}}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("profiled", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    result = compare(args.baseline.resolve(), args.profiled.resolve())
    text = json.dumps(result, indent=2) + "\n"
    if args.output:
        args.output.write_text(text, encoding="utf-8")
    else:
        print(text, end="")


if __name__ == "__main__":
    main()
