#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Compare two NVN replay builds under overlapping CPU, texture, and pipeline work."""

import argparse
import csv
import os
import re
import statistics
import subprocess
from pathlib import Path

from mkw_throughput import metrics


def parse(path):
    lines = path.read_text(encoding='utf-8', errors='replace').splitlines()
    observed = [line.split(',')[1:] for line in lines if line.startswith('mkw_mixed_frame,')]
    checksums = [line.split(',')[1:] for line in lines if line.startswith('mkw_mixed_work,')]
    rows = [tuple(map(int, record)) for record in observed]
    if len(checksums) != 1 or len(checksums[0]) != 4 or not all(
        re.fullmatch(r'[0-9a-f]{16}', checksum) for checksum in checksums[0][:3]
    ):
        raise ValueError(f'missing deterministic output checks in {path}')
    if [row[0] for row in rows] != list(range(8, 64)):
        raise ValueError(f'missing or unordered measured frames in {path}')
    for i, interval, cpu, wait, texture_count, miss in rows:
        if (min(interval, cpu) <= 0 or wait < 0 or miss != (i % 8 == 3)
                or texture_count != (12 if i % 8 == 7 else 2)):
            raise ValueError(f'inconsistent frame workload at frame {i} in {path}')
    return checksums[0], rows


def run(args):
    args.output.mkdir(parents=True, exist_ok=False)
    binaries = {'baseline': args.baseline.resolve(strict=True),
                'candidate': args.candidate.resolve(strict=True)}
    env = dict(os.environ, MKW_TEST_MIXED='1', HLA64_TEST_GPL=str(int(args.gpl)))
    for key in ('HLA64_TEST_PACE_OUTPUT', 'HLA64_TEST_IMAGE_OUTPUT'):
        env.pop(key, None)
    parity = None
    with (args.output / 'frames.csv').open('w', newline='') as raw, \
         (args.output / 'summary.csv').open('w', newline='') as summary, \
         (args.output / 'workload-slices.csv').open('w', newline='') as slices:
        frames = csv.writer(raw)
        runs = csv.writer(summary)
        slices_out = csv.writer(slices)
        slices_out.writerow(['replicate', 'build', 'scheduled_work', 'frames', 'median_ms',
                             'p95_ms', 'worst_ms', 'gaps_over_50_ms'])
        frames.writerow(['replicate', 'build', 'frame', 'completion_ns', 'guest_cpu_ns',
                         'queue_wait_ns', 'textures', 'new_graphics_key'])
        runs.writerow(['replicate', 'build', 'completions_per_second', 'median_ms', 'p95_ms',
                       'worst_ms', 'gaps_over_50_ms', 'gaps_over_60hz',
                       'pixel_digest', 'sample_digest', 'cpu_digest', 'cpu_cursor'])
        for repetition in range(args.replicates):
            order = ('baseline', 'candidate') if repetition % 2 == 0 else ('candidate', 'baseline')
            for build in order:
                label = f'{repetition + 1:02}-{build}'
                path = args.output / f'{label}.log'
                with path.open('wb') as log:
                    subprocess.run(
                        [str(binaries[build]), '[nvn-64-render]', '--rng-seed', '1'],
                        env=env, stdout=log, stderr=subprocess.STDOUT, timeout=args.timeout,
                        check=True
                    )
                digests, rows = parse(path)
                if parity is None:
                    parity = digests
                elif parity != digests:
                    raise RuntimeError(f'output parity failed in {label}')
                frames.writerows((repetition + 1, build, *sample) for sample in rows)
                intervals = [row[1] / 1_000_000 for row in rows]
                fps, median, p95, worst, misses = metrics(intervals)
                runs.writerow([repetition + 1, build, fps, median, p95, worst, misses,
                               sum(value > 1000 / 60 for value in intervals), *digests])
                # These slices identify that frame's scheduled work; with overlap they are
                # not causal attribution of elapsed time to a particular stage.
                for profile, subset in (
                    ('regular', [row[1] for row in rows if row[4] == 2 and not row[5]]),
                    ('new_key', [row[1] for row in rows if row[5]]),
                    ('texture_burst', [row[1] for row in rows if row[4] == 12]),
                ):
                    _, p50, p95_slice, max_slice, missed = metrics([ns / 1e6 for ns in subset])
                    slices_out.writerow([repetition + 1, build, profile, len(subset),
                                         p50, p95_slice, max_slice, missed])
                print(f'{label}: {fps:.2f} replay completions/s, {p95:.3f} ms P95, '
                      f'{misses} >50 ms, guest CPU {statistics.median(row[2] for row in rows) / 1e6:.3f} ms',
                      flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('baseline', type=Path)
    parser.add_argument('candidate', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--replicates', type=int, default=3)
    parser.add_argument('--timeout', type=int, default=180)
    parser.add_argument('--gpl', action='store_true', help='use pipeline libraries in both arms')
    args = parser.parse_args()
    if args.replicates < 1 or args.timeout < 1:
        parser.error('replicates and timeout must be positive')
    run(args)


if __name__ == '__main__':
    main()
