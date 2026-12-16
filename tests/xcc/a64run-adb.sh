#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# a64run-adb.sh SERIAL EXE [ARG...]: EXE, an AArch64 executable of xcc's (cbcaot_a64 --exec), run on the Android
# device SERIAL over adb, for tests/xcc/exec.cmake (XSPE_XCC_A64_RUN): pushed to /data/local/tmp/xcc-a64-tests and
# run there, nothing installed. Its stdout, stderr and status come back (adb's shell protocol); HOME is passed on
# when it is set (tests/xcc/start.c reads it).
serial=$1
exe=$2
shift 2
dir=/data/local/tmp/xcc-a64-tests
name=$(basename "$exe")
# adb push says its progress on stderr: only a failure is the test's
if ! out=$(adb -s "$serial" shell mkdir -p "$dir" 2>&1) || ! out=$(adb -s "$serial" push "$exe" "$dir/$name" 2>&1); then
	echo "a64run-adb.sh: $exe does not reach $serial:$dir: $out" >&2
	exit 125
fi
q=
for a in "$@"; do
	q="$q '$(printf '%s' "$a" | sed "s/'/'\\\\''/g")'"
done
env=
if [ -n "$HOME" ]; then
	env="HOME='$HOME' "
fi
exec adb -s "$serial" shell "cd $dir && chmod 755 '$name' && ${env}./'$name'$q"
