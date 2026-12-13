#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# xmb.sh XMB: the cross-bar GUI driven by keys and presses with SDL's offscreen driver, on the tree of the tests
# (tests/tree), with kits that are shell scripts and games that are empty files. Each case prints what the screen
# shows (xmb --dump). make check-xmb compares the output with tests/xmb.txt. The user's display is not used.
set -e
XMB=$1
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/xmb-test.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM
cp -R "$here/tree" "$work/tree"
tree=$work/tree

# a kit: a script that says its arguments; its build folder has the switches of a build (gen/build.lisp)
kit() {
	d=$tree/build-kit/$1.$3
	mkdir -p "$d/gen"
	printf '#!/bin/sh\necho "kit: $*"\n' > "$d/kit.$1.$2.$3"
	chmod +x "$d/kit.$1.$2.$3"
	printf '(build :features (:%s))\n' "$3" > "$d/gen/build.lisp"
}
kit ps1 r3000 hle
kit xpsh266 pentium2 lle

mkdir -p "$work/g1" "$work/g2/sub"
: > "$work/g1/Alpha.cue"
: > "$work/g1/Beta.iso"
: > "$work/g2/sub/Gamma.gba"
: > "$work/g2/Delta.z64"

# run NAME [ARG...]: one case, its own configuration file (tests/xmb.txt names the case)
run() {
	name=$1
	shift
	echo "== $name"
	SDL_VIDEODRIVER=offscreen "$XMB" --src "$tree" --conf "$work/$name.cfg" --dump "$work/$name.txt" \
		--wait 0 "$@" 2>&1 | sed "s|$work|WORK|g"
	sed "s|$work|WORK|g" "$work/$name.txt"
}

printf 'games=%s\n' "$work/g1" > "$work/start.cfg"
run start
printf 'games=%s\n' "$work/g1" > "$work/consoles.cfg"
run consoles --key right --more
printf 'games=%s\n' "$work/g1" > "$work/console.cfg"
run console --more --key right --key down --key down --key down --key down --key enter
