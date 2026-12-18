#!/bin/sh
# run.sh BUILD [DISPLAY] - the command-ISA prototype end to end (docs/hostisa.md, "The prototype"): the solver's
# tables from tests/hostisa/x11.lisp (ctil --eval), frameloop.c built with each, then every mode on an Xvfb of
# its own (default :93, started when none answers there; never the desktop's). Scratch in ~/.cache/cmdisa.
# SPDX-License-Identifier: GPL-3.0-or-later
set -e
build=${1:?run.sh BUILD [DISPLAY]}
disp=${2:-:93}
case "$disp" in :0|:0.*) echo "run.sh: not the desktop's display" >&2; exit 2 ;; esac
src=$(cd "$(dirname "$0")/../.." && pwd)
out=$HOME/.cache/cmdisa/run
mkdir -p "$out"
core=$(sed -n '/^set(XSPE_LISP/,/kmd.lisp)/p' "$src/src/files.cmake" | grep -o 'core/[a-z/]*\.lisp' | sed "s|^|$src/src/|")
"$build/tools/ctil/ctil" --eval $core "$src/src/isel/package.lisp" "$src/src/core/grv.lisp" "$src/src/isel/hostisa.lisp" \
	"$src/src/hostisa/platform/unix.lisp" "$src/src/hostisa/gpu/sw.lisp" "$src/src/hostisa/window/x11_xcb.lisp" \
	"$src/tests/hostisa/x11.lisp" > "$out/solver.out"
# the C tables: the Nth block between "--- C" lines
for n in 1 2; do
	awk -v n=$n '/^--- C$/ { k++; next } k == 2 * n - 1' "$out/solver.out" > "$out/table$n.h"
	cc -O2 -Wall -I/usr/local/include -DHOSTISA_TABLE="\"$out/table$n.h\"" -o "$out/frameloop$n" \
		"$src/tests/hostisa/frameloop.c" -L/usr/local/lib -lxcb -lxcb-shm -lxcb-present -lpthread
done
if ! DISPLAY=$disp xdpyinfo >/dev/null 2>&1; then
	Xvfb "$disp" -screen 0 640x480x24 -nolisten tcp >"$out/xvfb.log" 2>&1 &
	sleep 2
fi
export DISPLAY=$disp
f=${FRAMES:-600}
echo "== the guest's frame 6 ms (table 1: x11-6ms)"
"$out/frameloop1" block -f $f -g 6000
"$out/frameloop1" thread -f $f -g 6000
"$out/frameloop1" sched -f $f -g 6000
echo "== the guest's frame 11 ms (table 2: x11-11ms)"
"$out/frameloop2" block -f $f -g 11000
"$out/frameloop2" thread -f $f -g 11000
"$out/frameloop2" sched -f $f -g 11000
echo "== scenes of 6 and 11 ms, 120 frames each, 0.5 ms of jitter: the tables as built, and with the frame's time fed back"
"$out/frameloop1" block -f $f -g 6000 -G 11000 -P 120 -j 500
"$out/frameloop1" thread -f $f -g 6000 -G 11000 -P 120 -j 500
"$out/frameloop1" sched -f $f -g 6000 -G 11000 -P 120 -j 500
"$out/frameloop2" sched -f $f -g 6000 -G 11000 -P 120 -j 500
"$out/frameloop1" sched -f $f -g 6000 -G 11000 -P 120 -j 500 -F 1
