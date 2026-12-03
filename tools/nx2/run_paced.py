#!/usr/bin/env python3

# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

"""Run the 50 ms gate on timed headless Vulkan replay and require baseline pixels."""

import argparse
import csv
import hashlib
import os
import subprocess
import sys
from pathlib import Path

from check_pacing import raw


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('binary', type=Path)
    parser.add_argument('baseline_pixels', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--replicates', type=int, default=3)
    parser.add_argument('--texture-streaming', action='store_true',
                        help='also stream and verify ASTC scenery textures in every frame')
    args = parser.parse_args()
    if args.replicates < 1:
        parser.error('--replicates must be positive')
    expected = args.baseline_pixels.read_bytes()
    if len(expected) != 64 * 1024:
        raise ValueError('expected 64 baseline framebuffers')
    exe = args.binary.resolve(strict=True)
    root = args.output.resolve()
    root.mkdir(parents=True, exist_ok=False)
    base_env = dict(os.environ)
    base_env.pop('EDEN_NX2_NVN_GPL_OPTIMIZE', None)
    base_env.pop('VK_INSTANCE_LAYERS', None)
    rows = []
    passed = True
    for replicate in range(1, args.replicates + 1):
        for gpl, prepare in ((True, False), (False, False), (True, True), (False, True)):
            name = f'{replicate:02}-{"gpl" if gpl else "whole"}-prepare-{int(prepare)}'
            intervals = root / f'{name}.csv'
            pixels = root / f'{name}.rgba'
            env = dict(base_env, HLA64_TEST_GPL=str(int(gpl)),
                       EDEN_NX2_NVN_PREPARE_GRAPHICS_BATCHES=str(int(prepare)),
                       HLA64_TEST_PACE_OUTPUT=str(intervals), HLA64_TEST_IMAGE_OUTPUT=str(pixels),
                       HLA64_TEST_TEXTURE_STREAM=str(int(args.texture_streaming)))
            if args.texture_streaming:
                env['EDEN_NX2_FRAME_STATS'] = '1'
            with (root / f'{name}.log').open('wb') as log:
                subprocess.run([str(exe), '[nvn-64-render]', '--rng-seed', '1'], cwd=root,
                               env=env, stdout=log, stderr=subprocess.STDOUT, check=True, timeout=70)
            data = pixels.read_bytes()
            if data != expected:
                raise ValueError(f'pixel parity failed in {name}')
            arm_passed = raw(intervals, 64)
            passed &= arm_passed
            with intervals.open(newline='') as stream:
                frames = list(csv.DictReader(stream))
            values = [int(row['interval_us']) for row in frames]
            stream_counts = [int(row.get('textures', 0)) for row in frames]
            expected_counts = ([8] * 7 + [64]) * 8 if args.texture_streaming else [0] * 64
            if stream_counts != expected_counts:
                raise ValueError(f'unexpected streamed texture counts in {name}')
            rows.append((replicate, int(gpl), int(prepare), len(values), max(values),
                         sum(value > 50_000 for value in values), sum(stream_counts),
                         hashlib.sha256(data).hexdigest()))
    with (root / 'summary.csv').open('w', newline='') as out:
        writer = csv.writer(out)
        writer.writerow(['replicate', 'gpl', 'prepare', 'frames', 'worst_us', 'over_50_ms',
                         'streamed_textures', 'pixel_sha256'])
        writer.writerows(rows)
    print(f'{sum(row[3] for row in rows)} timed frames, {sum(row[5] for row in rows)} >50 ms, '
          f'worst {max(row[4] for row in rows) / 1000:.3f} ms, all pixels matched')
    sys.exit(0 if passed else 1)


if __name__ == '__main__':
    main()
