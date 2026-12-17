#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""nes_pcm_bits: the build's device host's frames are the reference host's, bit for bit (docs/audio.md, "Hosts").

pcmbits.py KIT OUT HOST DEV: OUT/tone.nes made here (its program sets the APU's pulse 1 to about 440 Hz at volume 1
of 15, quiet, and stops), then two runs of 30 frames (half a second): the reference host writing --audio-out, and
--audio HOST (the build's XSPE_AUDIO_HOST: oss, alsa, pulse, pipewire) on DEV (--audio-dev) with --audio-out, which then
holds each period read back from the ring as the device took it. The two files must be the same, and not silence;
the device run must say what the device granted and drop nothing. DEV "-" is the host's default; DEV empty, or a
device that does not open: skipped (77)."""

import os
import shutil
import subprocess
import sys

# fmt: off
PROGRAM = bytes([
    0x78,              # $8000 SEI
    0xD8,              # CLD
    0xA9, 0x01,        # LDA #$01
    0x8D, 0x15, 0x40,  # STA $4015   pulse 1 on
    0xA9, 0xB1,        # LDA #$B1    duty 50%, length counter halted, constant volume 1
    0x8D, 0x00, 0x40,  # STA $4000
    0xA9, 0xFD,        # LDA #$FD    timer 253: 1789773 / (16 x 254), about 440 Hz
    0x8D, 0x02, 0x40,  # STA $4002
    0xA9, 0x00,        # LDA #$00
    0x8D, 0x03, 0x40,  # STA $4003
    0x4C, 0x17, 0x80,  # $8017 JMP $8017
])
# fmt: on


def image():
    prg = bytearray(16384)
    prg[: len(PROGRAM)] = PROGRAM
    for at, to in ((0x3FFA, 0x8017), (0x3FFC, 0x8000), (0x3FFE, 0x8017)):  # NMI, reset, IRQ
        prg[at], prg[at + 1] = to & 0xFF, to >> 8
    return b"NES\x1a" + bytes([1, 1, 0, 0]) + bytes(8) + bytes(prg) + bytes(8192)


def run(kit, rom, settings):
    p = subprocess.run([kit, "--no-gpu", "--headless", "--deterministic", "--frames", "30"] + settings + [rom],
                       capture_output=True, text=True, timeout=120)
    return p.returncode, p.stdout + p.stderr


def main():
    kit, out, host = sys.argv[1], sys.argv[2], sys.argv[3]
    dev = sys.argv[4] if len(sys.argv) > 4 else ""
    if not dev:
        print(f"no device for {host} (XSPE_TEST_OSS_DEV, XSPE_TEST_ALSA_DEV): skipped")
        return 77
    shutil.rmtree(out, ignore_errors=True)
    os.makedirs(out)
    rom, ref, tap = (os.path.join(out, n) for n in ("tone.nes", "ref.raw", host + ".raw"))
    with open(rom, "wb") as f:
        f.write(image())
    rc, log = run(kit, rom, ["--audio-out", ref])
    if rc != 0:
        print(log)
        print(f"FAIL: the reference run exited {rc}")
        return 1
    settings = ["--audio", host, "--audio-out", tap]
    if dev != "-":
        settings += ["--audio-dev", dev]
    rc, log = run(kit, rom, settings)
    print(log.strip())
    if "the audio is not played" in log:
        print(f"{dev} did not open: skipped")
        return 77
    fails = 0
    if rc != 0:
        print(f"FAIL: the device run exited {rc}")
        fails += 1
    if "granted" not in log:
        print("FAIL: the device run did not say what the device granted")
        fails += 1
    if "ring was full" in log:
        print("FAIL: the device run dropped frames: the device must pace the machine")
        fails += 1
    a, b = open(ref, "rb").read(), open(tap, "rb").read()
    print(f"reference {len(a)} bytes, {host} {len(b)} bytes, in place: {'where it is (' not in log}")
    if not any(a):
        print("FAIL: the reference is silence: the program made no sound")
        fails += 1
    if a != b:
        n = min(len(a), len(b))
        first = next((i for i in range(n) if a[i] != b[i]), n)
        print(f"FAIL: the frames differ from byte {first} (frame {first // 4})")
        fails += 1
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
