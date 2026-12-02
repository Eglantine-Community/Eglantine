#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Check the fixed frame deadline against exact intervals or emulator cadence windows."""

import argparse
import csv
import math
import re
import sys
from pathlib import Path
from statistics import median, quantiles


LIMIT_MS = 50.0
CADENCE = re.compile(
    r'^\[\s*(\d+\.\d+)\].*PresentCadence: n=(\d+) real=(\d+) gen=(\d+) '
    r'dt_p50=(\d+\.\d+) dt_p10=(\d+\.\d+) dt_p90=(\d+\.\d+) dt_max=(\d+\.\d+)'
)


def raw(path, expected):
    with path.open(newline='', encoding='utf-8-sig') as stream:
        reader = csv.DictReader(stream)
        if 'interval_us' in (reader.fieldnames or ()):
            values = [float(row['interval_us']) / 1000 for row in reader]
        elif 'host_present_interval_ms' in (reader.fieldnames or ()):
            values = [float(row['host_present_interval_ms']) for row in reader]
        else:
            raise ValueError(f'unrecognized interval column in {path}')
    if len(values) < 2 or (expected is not None and len(values) != expected):
        raise ValueError(f'unexpected sample count in {path}: {len(values)}')
    if any(not math.isfinite(value) or value <= 0 for value in values):
        raise ValueError(f'invalid interval in {path}')
    misses = sum(value > LIMIT_MS for value in values)
    p99 = quantiles(values, n=100, method='inclusive')[98]
    print(f'{path.name}: {len(values)} intervals, median {median(values):.3f} ms, '
          f'P99 {p99:.3f} ms, max {max(values):.3f} ms, {misses} >{LIMIT_MS:g} ms')
    return misses == 0


def cadence(path, start):
    windows = []
    for line in path.read_text(encoding='utf-8', errors='replace').splitlines():
        match = CADENCE.match(line)
        if match is None:
            continue
        timestamp = float(match[1])
        count = int(match[2])
        if int(match[3]) + int(match[4]) != count:
            raise ValueError(f'inconsistent cadence count at {timestamp:.6f}s')
        measured = re.search(r'\bintervals=(\d+) dt_over_50=(\d+)\b', line)
        n = int(measured[1]) if measured else count - int(not windows)
        misses = int(measured[2]) if measured else None
        if misses is not None and not 0 <= misses <= n <= count:
            raise ValueError(f'inconsistent interval count at {timestamp:.6f}s')
        windows.append((timestamp, n, *(float(match[i]) for i in range(5, 9)), misses))
    windows = [window for window in windows if window[0] >= start]
    if not windows or any(window[1] < 1 for window in windows):
        raise ValueError(f'no usable cadence windows in {path}')
    lower_bound = 0
    for _, n, p50, p10, p90, maximum, misses in windows:
        if misses is not None:
            lower_bound += misses
            continue
        # The logger emits order statistics and rounds each value to 0.01 ms.
        lower_bound += max(int(maximum > LIMIT_MS),
                           n - n * 9 // 10 if p90 > LIMIT_MS else 0,
                           n - n // 2 if p50 > LIMIT_MS else 0,
                           n - n // 10 if p10 > LIMIT_MS else 0)
    failed = sum((window[-1] > 0 if window[-1] is not None else window[-2] > LIMIT_MS)
                 for window in windows)
    borderline = sum(window[-1] is None and window[-2] == LIMIT_MS for window in windows)
    worst = max(windows, key=lambda window: window[-2])
    quantity = '' if all(window[-1] is not None for window in windows) else 'at least '
    print(f'{path.name}: windows ending at or after {start:g}s, {len(windows)} windows, '
          f'{sum(window[1] for window in windows)} intervals, '
          f'{failed} failing windows, {quantity}{lower_bound} >{LIMIT_MS:g} ms, '
          f'worst {worst[-2]:.2f} ms near {worst[0]:.2f}s')
    if borderline:
        print(f'{borderline} windows rounded to exactly {LIMIT_MS:g} ms; raw intervals needed')
    return failed == 0 and borderline == 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=('raw', 'cadence'))
    parser.add_argument('files', nargs='+', type=Path)
    parser.add_argument('--expect-frames', type=int)
    parser.add_argument('--start', type=float, default=0)
    args = parser.parse_args()
    checks = [raw(path, args.expect_frames) if args.mode == 'raw' else cadence(path, args.start)
              for path in args.files]
    sys.exit(0 if all(checks) else 1)


if __name__ == '__main__':
    main()
