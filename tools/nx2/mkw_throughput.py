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
WRITEBACK_PHASES = {'heavy': (186, 679, 35_200, 21_401_600),
                    'standing': (187, 776, 25_600, 21_913_600)}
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


def run_native(binary, phase, log, writeback=None):
    env = dict(os.environ, MKW_TEST_THROUGHPUT_PROFILE=phase, EDEN_NX2_NVN_HLE='1',
               EDEN_NX2_NVN_CACHE_DIR=str(log.with_name(f'{log.stem}-cache').resolve()))
    env.pop('MKW_TEST_REAL_WRITEBACK', None)
    if writeback is not None:
        env.update(MKW_TEST_REAL_WRITEBACK='1', EDEN_NX2_NVN_BATCH_WRITEBACK=str(int(writeback)))
    with log.open('wb') as stream:
        subprocess.run([str(binary), '[nvn-mkw-throughput]', '--rng-seed', '1'], cwd=log.parent,
                       env=env, stdout=stream, stderr=subprocess.STDOUT, check=True, timeout=90)
    lines = log.read_text(encoding='utf-8', errors='replace').splitlines()
    work = [line.split(',')[1:] for line in lines if line.startswith('mkw_throughput_work,')]
    frames = [line.split(',')[1:] for line in lines if line.startswith('mkw_throughput_frame,')]
    expected = NATIVE_PHASES[phase] if writeback is None else (*WRITEBACK_PHASES[phase][:2], 4)
    if (len(work) != 1 or work[0][0] != phase or tuple(map(int, work[0][1:4])) != expected
            or [int(index) for index, _ in frames] != list(range(120))):
        raise ValueError(f'unexpected workload or frame count in {log}')
    if writeback is not None:
        markers = [line for line in lines if line.startswith('mkw_throughput_writeback,')]
        _, _, ranges, copied_bytes = WRITEBACK_PHASES[phase]
        expected_marker = (ranges, ranges if writeback else 0, 640 if writeback else 0,
                           copied_bytes)
        if len(markers) != 1 or tuple(map(int, markers[0].split(',')[1:])) != expected_marker:
            raise ValueError(f'write-back path not actually exercised in {log}')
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


def writeback(args):
    """Compare write-back modes or builds by alternating order on a fixed warm workload."""
    binary = args.binary.resolve(strict=True)
    if args.candidate:
        arms = [('baseline', binary, args.batch),
                ('candidate', args.candidate.resolve(strict=True), args.batch)]
    else:
        arms = [('batch0', binary, False), ('batch1', binary, True)]
    args.output.mkdir(parents=True, exist_ok=False)
    reference = None
    medians = {label: [] for label, _, _ in arms}
    candidate_gaps = 0
    with (args.output / 'writeback-frames.csv').open('w', newline='') as raw, \
         (args.output / 'writeback-summary.csv').open('w', newline='') as summary:
        frames = csv.writer(raw)
        results = csv.writer(summary)
        frames.writerow(('pair', 'batch', 'frame', 'completion_ms', 'build', 'phase'))
        results.writerow(('pair', 'batch', 'fps_capacity', 'p50_ms', 'p95_ms', 'p99_ms',
                          'max_ms', 'gaps_over_50_ms', 'over_60_hz_budget', 'build', 'phase'))
        for pair in range(args.replicates):
            order = arms if pair % 2 == 0 else reversed(arms)
            for build, executable, batch in order:
                label = f'{pair + 1:02}-{build}'
                pixels, passes, intervals = run_native(executable, args.phase,
                                                       args.output / f'{label}.log', batch)
                if reference is None:
                    reference = pixels, passes
                if (pixels, passes) != reference:
                    raise ValueError(f'output or render pass count changed for {label}')
                fps, p50, p95, worst, gaps = metrics(intervals)
                medians[build].append(p50)
                p99 = statistics.quantiles(intervals, n=100, method='inclusive')[98]
                over = sum(value > FRAME_BUDGET_MS for value in intervals)
                frames.writerows((pair + 1, int(batch), i, value, build, args.phase)
                                 for i, value in enumerate(intervals))
                results.writerow((pair + 1, int(batch), fps, p50, p95, p99, worst, gaps, over,
                                  build, args.phase))
                print(f'{label}: {p50:.3f} ms median / {p95:.3f} ms P95, '
                      f'{fps:.2f} replay frames/s, {gaps} gaps >50 ms', flush=True)
                if build == 'candidate':
                    candidate_gaps += gaps
    if args.trace_frames:
        standing_projection(args, medians)
    return not args.require_no_gaps or candidate_gaps == 0


def standing_projection(args, medians):
    with args.trace_frames.open(newline='', encoding='utf-8-sig') as stream:
        recorded = [float(row['interval_ms']) for row in csv.DictReader(stream)
                    if row['phase'] == 'standing' and row['edge_unknown'].lower() in ('0', 'false')]
    original = statistics.median(medians['baseline'])
    candidate = statistics.median(medians['candidate'])
    if len(recorded) < 2:
        raise ValueError('expected at least two complete standing intervals')
    if min(recorded) < original:
        raise ValueError('fixture time exceeds a recorded standing interval')
    # Assume only the measured replay change transfers. Keep all other observed time.
    delta = candidate - original
    with (args.output / 'standing-projection.csv').open('w', newline='') as summary:
        results = csv.writer(summary)
        results.writerow(('scenario', 'frames', 'replay_delta_ms', 'fps', 'p50_ms', 'p95_ms',
                          'max_ms', 'gaps_over_50_ms'))
        for scenario, offset in (('recorded', 0), ('projected', delta)):
            result = metrics([interval + offset for interval in recorded])
            results.writerow((scenario, len(recorded), offset, *result))
            print(f'standing {scenario}: {result[0]:.2f} FPS, P95 {result[2]:.3f} ms, '
                  f'{result[4]} gaps >50 ms')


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
    writeback_parser = commands.add_parser('writeback', help='A/B warm draws and real GPU write-back')
    writeback_parser.add_argument('binary', type=Path)
    writeback_parser.add_argument('output', type=Path)
    writeback_parser.add_argument('--replicates', type=int, default=5)
    writeback_parser.add_argument('--phase', choices=WRITEBACK_PHASES, default='heavy')
    writeback_parser.add_argument('--candidate', type=Path, help='compare two builds')
    writeback_parser.add_argument('--batch', action='store_true',
                                  help='enable batching on both builds when comparing builds')
    writeback_parser.add_argument('--trace-frames', type=Path,
                                  help='project the standing A/B replay change onto recorded intervals')
    writeback_parser.add_argument('--require-no-gaps', action='store_true',
                                  help='fail if any candidate replay interval exceeds 50 ms')
    for command in (model, native_parser):
        command.add_argument('--require-60', action='store_true',
                             help='fail if driving falls below 59.5 FPS or has a gap above 50 ms')
    args = parser.parse_args()
    if args.mode in ('native', 'writeback') and args.replicates < 1:
        parser.error('--replicates must be positive')
    if args.mode == 'writeback':
        if (args.batch or args.require_no_gaps or args.trace_frames) and not args.candidate:
            parser.error('--batch, --require-no-gaps, and --trace-frames require --candidate')
        if args.trace_frames and args.phase != 'standing':
            parser.error('--trace-frames requires --phase standing')
    handler = {'trace': trace, 'native': native, 'writeback': writeback}[args.mode]
    sys.exit(0 if handler(args) else 1)


if __name__ == '__main__':
    main()
