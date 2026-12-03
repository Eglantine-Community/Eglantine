#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Compare native warm replay and the traced Mario Kart World frame budget."""

import argparse
import csv
import math
import os
import statistics
import subprocess
import sys
from pathlib import Path


FRAME_BUDGET_MS = 1000 / 60
STUTTER_MS = 50.0
NATIVE_PHASES = {'heavy': (186, 679, 21_695_040), 'light': (59, 31, 5_997_856)}
TRACE_PHASES = ('fast', 'fast_late', 'slow')
TRACE_LABELS = {'fast': 'menu', 'fast_late': 'menu_late', 'slow': 'driving'}


def metrics(intervals):
    if len(intervals) < 2 or any(not math.isfinite(x) or x <= 0 for x in intervals):
        raise ValueError('expected positive finite frame intervals')
    return (1000 / statistics.mean(intervals), statistics.median(intervals),
            statistics.quantiles(intervals, n=100, method='inclusive')[94], max(intervals),
            sum(value > STUTTER_MS for value in intervals))


def read_trace(path):
    groups = {phase: [] for phase in TRACE_PHASES}
    with path.open(newline='', encoding='utf-8-sig') as stream:
        for row in csv.DictReader(stream):
            if row['phase'] not in groups or row['edge_unknown'].lower() not in ('0', 'false'):
                continue
            interval = float(row['interval_ms'])
            outstanding = float(row['matched_render_outstanding_ms'])
            rest = float(row['no_matched_render_ms'])
            if min(interval, outstanding, rest) < 0 or abs(interval - outstanding - rest) > 0.005:
                raise ValueError(f'inconsistent frame durations at {row["log_end_s"]}')
            groups[row['phase']].append((interval, outstanding, rest))
    # Driving and the menu provide independent checks of event selection and clock alignment.
    fast_fps = metrics([f[0] for f in groups['fast']])[0]
    slow_fps = metrics([f[0] for f in groups['slow']])[0]
    if not (58 <= fast_fps <= 62 and 23 <= slow_fps <= 29):
        raise ValueError(f'capture calibration failed: fast {fast_fps:.2f}, slow {slow_fps:.2f}')
    return groups


def trace(args):
    groups = read_trace(args.frames)
    args.output.mkdir(parents=True, exist_ok=False)
    accepted = True
    with (args.output / 'trace-summary.csv').open('w', newline='') as stream:
        writer = csv.writer(stream)
        writer.writerow(['phase', 'scenario', 'frames', 'fps', 'median_ms', 'p95_ms',
                         'worst_ms', 'gaps_over_50_ms', 'over_60_hz_budget'])
        for phase, frames in groups.items():
            for scenario, intervals in (
                ('recorded', [f[0] for f in frames]),
                ('instant_matched_render', [max(0.001, f[2]) for f in frames]),
                ('requested', [max(0.001, present * args.outstanding_scale + rest * args.other_scale)
                               for _, present, rest in frames]),
            ):
                result = metrics(intervals)
                over = sum(value > FRAME_BUDGET_MS for value in intervals)
                writer.writerow([TRACE_LABELS[phase], scenario, len(frames),
                                 *[round(x, 3) for x in result], over])
                print(f'{TRACE_LABELS[phase]} {scenario}: {result[0]:.2f} FPS, '
                      f'P95 {result[2]:.3f} ms, {result[4]} >50 ms')
                if scenario == 'requested' and phase == 'slow':
                    accepted &= result[0] >= 59.5 and result[4] == 0
    return accepted or not args.require_60


def run_native(binary, phase, log):
    env = dict(os.environ, MKW_TEST_THROUGHPUT_PROFILE=phase, EDEN_NX2_NVN_HLE='1')
    with log.open('wb') as stream:
        subprocess.run([str(binary), '[nvn-mkw-throughput]', '--rng-seed', '1'], cwd=log.parent,
                       env=env, stdout=stream, stderr=subprocess.STDOUT, check=True, timeout=90)
    lines = log.read_text(encoding='utf-8', errors='replace').splitlines()
    work = [line.split(',')[1:] for line in lines if line.startswith('mkw_throughput_work,')]
    frames = [line.split(',')[1:] for line in lines if line.startswith('mkw_throughput_frame,')]
    if (len(work) != 1 or work[0][0] != phase or tuple(map(int, work[0][1:4])) != NATIVE_PHASES[phase]
            or [int(index) for index, _ in frames] != list(range(120))):
        raise ValueError(f'unexpected workload or frame count in {log}')
    return work[0][-1], int(work[0][4]), [int(ns) / 1_000_000 for _, ns in frames]


def native(args):
    args.output.mkdir(parents=True, exist_ok=False)
    binaries = {'baseline': args.baseline.resolve(strict=True),
                'candidate': args.candidate.resolve(strict=True)}
    reference = {}
    medians = {(phase, build): [] for phase in NATIVE_PHASES for build in binaries}
    passed = True
    with (args.output / 'native-frames.csv').open('w', newline='') as raw, \
         (args.output / 'native-summary.csv').open('w', newline='') as summary:
        frames = csv.writer(raw)
        results = csv.writer(summary)
        frames.writerow(['replicate', 'phase', 'build', 'frame', 'replay_ms'])
        results.writerow(['replicate', 'phase', 'build', 'fps_capacity', 'median_ms', 'p95_ms',
                          'worst_ms', 'gaps_over_50_ms', 'over_60_hz_budget', 'pass_breaks', 'pixels'])
        for repetition in range(args.replicates):
            for phase in NATIVE_PHASES:
                order = tuple(binaries) if repetition % 2 == 0 else tuple(reversed(binaries))
                for build in order:
                    label = f'{repetition + 1:02}-{phase}-{build}'
                    pixels, breaks, intervals = run_native(binaries[build], phase, args.output / f'{label}.log')
                    if reference.setdefault(phase, pixels) != pixels:
                        raise ValueError(f'pixel parity failed for {label}')
                    totals = metrics(intervals)
                    medians[phase, build].append(totals[1])
                    over = sum(value > FRAME_BUDGET_MS for value in intervals)
                    frames.writerows((repetition + 1, phase, build, i, value)
                                    for i, value in enumerate(intervals))
                    results.writerow([repetition + 1, phase, build, *[round(x, 3) for x in totals],
                                      over, breaks, pixels])
                    print(f'{label}: median {totals[1]:.3f} ms, P95 {totals[2]:.3f} ms, '
                          f'{over} of {len(intervals)} above the 60 Hz budget', flush=True)
                    if build == 'candidate' and phase == 'heavy':
                        passed &= totals[0] >= 59.5 and totals[4] == 0
    if args.trace_frames:
        groups = read_trace(args.trace_frames)
        with (args.output / 'calibrated-summary.csv').open('w', newline='') as stream:
            writer = csv.writer(stream)
            writer.writerow(['phase', 'build', 'frames', 'native_median_ms', 'fps', 'median_ms',
                             'p95_ms', 'worst_ms', 'gaps_over_50_ms'])
            for phase, group in groups.items():
                workload = 'heavy' if phase == 'slow' else 'light'
                original = statistics.median(medians[workload, 'baseline'])
                # Replace only the measured synthetic replay change. The remaining live time
                # stays in each interval because the fixture cannot reproduce that work.
                remainder = [interval - original for interval, _, _ in group]
                if min(remainder) < 0:
                    raise ValueError(f'fixture time exceeds a recorded interval in {phase}')
                for build in binaries:
                    overhead = statistics.median(medians[workload, build])
                    result = metrics([rest + overhead for rest in remainder])
                    writer.writerow([TRACE_LABELS[phase], build, len(group), round(overhead, 3),
                                     *[round(x, 3) for x in result]])
                    print(f'{TRACE_LABELS[phase]} calibrated {build}: {result[0]:.2f} FPS, '
                          f'P95 {result[2]:.3f} ms, {result[4]} >50 ms')
                    if build == 'candidate' and phase == 'slow':
                        passed &= result[0] >= 59.5 and result[4] == 0
    return passed or not args.require_60


def ratio(value):
    result = float(value)
    if not 0 <= result <= 1:
        raise argparse.ArgumentTypeError('expected a ratio from 0 to 1')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='mode', required=True)
    model = commands.add_parser('trace', help='replay measured host intervals and explore their budget')
    model.add_argument('frames', type=Path)
    model.add_argument('output', type=Path)
    model.add_argument('--outstanding-scale', type=ratio, default=1.0)
    model.add_argument('--other-scale', type=ratio, default=1.0)
    native_parser = commands.add_parser('native', help='run real headless Vulkan work A/B')
    native_parser.add_argument('baseline', type=Path)
    native_parser.add_argument('candidate', type=Path)
    native_parser.add_argument('output', type=Path)
    native_parser.add_argument('--replicates', type=int, default=3)
    native_parser.add_argument('--trace-frames', type=Path,
                               help='keep observed time outside the native A/B delta in the model')
    for command in (model, native_parser):
        command.add_argument('--require-60', action='store_true',
                             help='fail if driving falls below 59.5 FPS or has a gap above 50 ms')
    args = parser.parse_args()
    if args.mode == 'native' and args.replicates < 1:
        parser.error('--replicates must be positive')
    sys.exit(0 if (trace(args) if args.mode == 'trace' else native(args)) else 1)


if __name__ == '__main__':
    main()
