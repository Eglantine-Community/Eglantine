#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Fetches the Uxntal test programs of [UXN11] (docs/refs.md; MIT licence) at
# commit a708dc55 to DIR (default ~/.cache/uxn) and checks their SHA-256. With
# SRC, a uxn11 checkout at that commit, they are copied from it instead. They
# are not in git: tests/isa/uxn/tests.cmake and tests/sys/varvara/tests.cmake
# run them when they are there (XSPE_UXN_CACHE).
#   fetch.sh [DIR [SRC]]
set -eu
dir=${1:-$HOME/.cache/uxn}
src=${2:-}
mkdir -p "$dir"
url=https://git.sr.ht/~rabbits/uxn11/blob/a708dc55300909bbb742dff292179c4de174fc01/etc/tests
while read -r name sum; do
	if [ ! -f "$dir/$name" ]; then
		if [ -n "$src" ]; then
			cp "$src/etc/tests/$name" "$dir/$name.part"
		else
			fetch -q -o "$dir/$name.part" "$url/$name" 2>/dev/null ||
				curl -sfL -o "$dir/$name.part" "$url/$name"
		fi
		mv "$dir/$name.part" "$dir/$name"
	fi
	got=$( (sha256 -q "$dir/$name" 2>/dev/null) || sha256sum "$dir/$name" | cut -d' ' -f1)
	if [ "$got" != "$sum" ]; then
		echo "fetch.sh: $name: SHA-256 $got, not $sum" >&2
		exit 1
	fi
	echo "$name ok"
done <<LIST
opctest.tal 1c504d0c19e7f44f0d3be12b28913b0c44bff5a7e5cd1068dd186ea41b622bef
console.tal d501081dfbeb64af9098b10c21b28085d6af5d2ba21a7581e51b940df8d07fe4
system.tal 8d7450b440f3fe8d9abadcf8eb726ca283409b3e830f993ab8e9d100108344c7
datetime.tal 86cbf438c52e85a84947a5aad7b913c00071053122386357b19f19b24157c106
file.tal 295264eabea378add5dc9b88dfcefb050b44698a05b1db61ed0ccd236fae3056
screen.tal ac43a05fe1a30ea232609a7bcc7966b2e23485ce4ac081bcf9b163475bef4144
screen.pixel.tal f893e315bcadbe89171e1f095a7872b4d70844cbe516a49ecff5b0ed0b9efd67
screen.auto.tal 0a120edb41d72c815cdcdbeb3082f1daddc48762653bf577d07fadb5724c2e1a
screen.bounds.tal b9a31f3bc1457d1caf5e2eb20ab2bfb616ccbefb4e214043a11710b50d6c4df3
perifs.tal 2fb0a30628b77be44c48677c746308c94123bcb93b0addca3ee23819c8c3c7bc
LIST
