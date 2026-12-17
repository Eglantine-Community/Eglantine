#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""asiokit.py - the audio state's mixer, lowered, on the win32 resolute's ASIO host under wine (docs/audio.md, "ASIO").

tests/audio/asiokit.lisp is emitted twice by ctil: with the unix resolute (run here, its ring written to
--audio-out's file, s16le) and with the win32 resolute, built by winegcc with CTIL_AUDIO_ASIO and asio.c and run under
wine on the stub driver (tests/audio/asiostub.c, registered by audio_asio_register) in Int24LSB. Each period the
stub played must be the unix ring's next periods' (each sample's 16 bits at the top of the 24), in order, and all
the mixer committed played but 1 in 20 at most (wine is not real-time: an underrun loses a period).

asiokit.py CTIL CC RT OUT WINEGCC WINE WINEPREFIX LISP...
"""
import os
import subprocess
import sys


def run(cmd, env=None):
    p = subprocess.run(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if p.returncode != 0:
        sys.exit("failed (%d): %s\n%s%s" % (p.returncode, " ".join(cmd), p.stdout, p.stderr))
    return p.stdout + p.stderr


def main():
    ctil, cc, rt, out, winegcc, wine, prefix = sys.argv[1:8]
    lisp = sys.argv[8:]
    os.makedirs(out, exist_ok=True)
    pre = ["-DCTIL_PREFIX=kit", '-DCTIL_ENV_PREFIX="KIT_"']
    inc = ["-I" + rt + "/common", "-I" + rt + "/unix"]
    uc, wc = out + "/asiokit_unix.c", out + "/asiokit_win32.c"
    run([ctil, "--emit", uc, "--prefix", "kit"] + lisp)
    # the win32 kit's build keeps the ring in the host and is on the ASIO host (the switches audio-store and
    # audio-asio, as XSPE_AUDIO_HOST=asio's): the build model, asiomod.lisp, after the core's files, as the eval tests
    # load one; its entry then takes --asio-driver and --audio-period (src/core/setting.lisp)
    store = os.path.join(os.path.dirname(os.path.abspath(__file__)), "asiomod.lisp")
    core = [f for f in lisp if "/src/core/" in f]
    rest = [f for f in lisp if f not in core]
    run([ctil, "--emit", wc, "-R", "win32", "--prefix", "kit"] + core + [store] + rest)
    run(cc.split(";") + ["-std=c99", "-ffp-contract=off", "-O2"] + pre + inc +
        [uc, rt + "/unix/unix.c", rt + "/unix/media.c", rt + "/unix/oss.c", "-lm", "-pthread", "-o", out + "/asiokit_unix"])
    # wine's <float.h> (its msvcrt's) has no FLT_EVAL_METHOD: the compiler's own is given
    run([winegcc, "-b", "x86_64-windows", "-std=c99", "-ffp-contract=off", "-O2", "-DFLT_EVAL_METHOD=__FLT_EVAL_METHOD__",
         "-DCTIL_AUDIO_ASIO"] + pre + inc + ["-I" + rt + "/win32", wc, rt + "/win32/win32.c", rt + "/unix/media.c",
         rt + "/win32/asio.c", "-o", out + "/asiokit.exe", "-lole32", "-ladvapi32", "-luser32", "-lws2_32",
         "-liphlpapi"])
    uraw, wraw = out + "/asiokit_unix.raw", out + "/asiokit_asio.raw"
    for f in (uraw, wraw):
        if os.path.exists(f):
            os.remove(f)
    print("unix: " + run([out + "/asiokit_unix", "--audio-out", uraw]).strip())
    env = dict(os.environ, WINEPREFIX=prefix, WINEDEBUG="-all", WINEDLLOVERRIDES="mscoree,mshtml=", DISPLAY="",
               ASIOSTUB_OUT="Z:" + wraw)
    said = run([wine, out + "/asiokit.exe", "--asio-driver", "xspe stub Int24LSB", "--audio-period", "512"], env)
    print("\n".join("asio: " + l for l in said.splitlines() if l.startswith(("kit:", "frames"))))
    committed = int(said.split("frames committed: ")[1].split(",")[0])
    u = open(uraw, "rb").read()
    w = open(wraw, "rb").read()
    # the stub's periods (512 frames) matched to the ring's in order: an underrun under wine (not real-time) loses one
    per = 512
    ring = [b"".join(b"\0" + u[4 * i:4 * i + 2] + b"\0" + u[4 * i + 2:4 * i + 4] for i in range(k * per, (k + 1) * per))
            for k in range(committed // per)]
    played = [w[i:i + 6 * per] for i in range(0, len(w) - 6 * per + 1, 6 * per)]
    silent = sum(1 for p in played if not any(p))
    nxt, same, other = 0, 0, 0
    for p in played:
        if not any(p):
            continue
        k = next((k for k in range(nxt, min(nxt + 8, len(ring))) if ring[k] == p), None)
        if k is None:
            other += 1
        else:
            same, nxt = same + 1, k + 1
    print("the stub played %d periods of %d frames: %d the unix ring's, in order, of %d committed; %d silent, %d "
          "other (an underrun's, or played again after the end)" % (len(played), per, same, len(ring), silent, other))
    sys.exit(0 if same * 20 >= len(ring) * 19 and same > 0 else 1)

main()
