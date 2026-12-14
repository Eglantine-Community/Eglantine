#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# A cbcaot for tests/xcc/cclink.cmake: it takes the arguments of L1,
# "cbcaot --march=NAME --features=LIST --mtune=CORE --exec OUT IMAGE"
# (tools/xcc/README.md, "The link"), copies the image to OUT and writes the
# CPU's three arguments to OUT.cpu, a line each, so that the test reads what
# xcc's link gave cbcaot.
# CBCSTUB_FAIL=N: it ends with N and writes nothing.
cpu=""
while [ "$#" -gt 0 ]; do
	case "$1" in
	--march=* | --features=* | --mtune=*)
		cpu="$cpu$1
"
		shift
		;;
	*)
		break
		;;
	esac
done
if [ "$#" -ne 3 ] || [ "$1" != "--exec" ]; then
	echo "cbcstub: not cbcaot [--march=..] [--features=..] [--mtune=..] --exec OUT IMAGE: $*" >&2
	exit 2
fi
if [ -n "$CBCSTUB_FAIL" ]; then
	exit "$CBCSTUB_FAIL"
fi
cp "$3" "$2"
printf '%s' "$cpu" > "$2.cpu"
