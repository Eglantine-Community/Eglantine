#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Makes tests/options/<machine>.lh, the goldens of `make check`'s options step: the
# documented, non-advanced cache entries real CMake lists (`cmake -LH`) for the tree
# configured as the GUI configures it, values removed (they are the host's: found
# programs, vulkaninfo, the memory XSPE_CTIL_WORKERS is computed from), and
# CMAKE_INSTALL_PREFIX left out (CMake's own, from project(); the GUI installs nothing).
# Run from tools/gui with cmake (4.3.4 made the committed ones) on the PATH:
#   sh tests/options/golden.sh [machine...]      (default: nx ps3 n64)
# It only configures (cmake -G Ninja, no build): a few seconds each.
set -e
src=$(cd ../.. && pwd)
tmp=${TMPDIR:-/tmp}/gui-golden.$$
for m in ${*:-nx ps3 n64}; do
	cmake -S "$src" -B "$tmp/$m" -G Ninja -DXSPE_MACHINE=$m -DXSPE_MEDIA_HOST=none \
		-DXSPE_ENABLE_TESTING=OFF > /dev/null
	cmake -LH -N "$tmp/$m" | sh tests/options/strip.sh > tests/options/$m.lh
done
rm -rf "$tmp"
