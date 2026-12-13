#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# make check: hermetic local-bare-repo test of libgit2 source sync (clone, up-to-date, fast-forward pull,
# untracked build-kit tolerance, dirty tracked-file safety, diverged branch refusal, and offline/missing URL).
# Uses no network.
# sh tests/sync.sh ./kitcli (from tools/gui)
set -eu

bin=${1:?usage: sync.sh ./kitcli}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/xspe-sync-test.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# Check whether this binary was built with libgit2.
sup=$("$bin" --sync status --src "$tmp/missing" | awk -F '\t' '$1 == "supported" { print $2 }')
if [ "$sup" != "1" ]; then
	echo "sync.sh: $bin built without libgit2; verifying offline fallback"
	mkdir -p "$tmp/existing/src/sys"
	: >"$tmp/existing/CMakeLists.txt"
	"$bin" --sync ensure --src "$tmp/existing" | grep -q '^@sync-done	1	'
	if "$bin" --sync ensure --src "$tmp/absent" >/dev/null 2>&1; then
		echo "sync.sh: expected failure when tree absent without libgit2" >&2
		exit 1
	fi
	exit 0
fi

# 1. Create a local bare repository with initial commit on main.
bare=$tmp/origin.git
seed=$tmp/seed
src=$tmp/src

git init -q --bare -b main "$bare"
git clone -q "$bare" "$seed" 2>/dev/null
git -C "$seed" config user.name "Test"
git -C "$seed" config user.email "test@example.invalid"
git -C "$seed" config commit.gpgsign false
mkdir -p "$seed/src/sys/demo"
printf '# demo\n' >"$seed/CMakeLists.txt"
printf 'set(XSPE_MACHINE_MODES hle)\n' >"$seed/src/sys/demo/machine.cmake"
git -C "$seed" add CMakeLists.txt src/sys/demo/machine.cmake
git -C "$seed" commit -q -m "initial"
git -C "$seed" push -q origin main
rev1=$(git -C "$seed" rev-parse --short=12 HEAD)

# 2. ensure on missing src/ clones origin/main cleanly.
out=$("$bin" --sync ensure --src "$src" --url "file://$bare" --branch main)
printf '%s\n' "$out" | grep -q "^@sync-done	0	$rev1	"
test -f "$src/CMakeLists.txt"
test -f "$src/src/sys/demo/machine.cmake"

# 3. ensure again with no new commits reports up-to-date (code 1).
out=$("$bin" --sync ensure --src "$src" --branch main)
printf '%s\n' "$out" | grep -q "^@sync-done	1	$rev1	"

# 4. Untracked files (such as build-kit/) must NOT block fast-forward updates.
mkdir -p "$src/build-kit/demo.hle"
printf 'built\n' >"$src/build-kit/demo.hle/kit.demo"

# 5. Push a second commit to origin/main and verify fast-forward update.
printf 'v2\n' >"$seed/version.txt"
git -C "$seed" add version.txt
git -C "$seed" commit -q -m "second"
git -C "$seed" push -q origin main
rev2=$(git -C "$seed" rev-parse --short=12 HEAD)

out=$("$bin" --sync update --src "$src" --branch main)
printf '%s\n' "$out" | grep -q "^@sync-done	0	$rev2	"
test -f "$src/version.txt"
test "$(cat "$src/version.txt")" = "v2"
test -f "$src/build-kit/demo.hle/kit.demo"

# 6. Dirty tracked file must be refused with SYNC_DIRTY (-2) without overwriting user changes.
printf 'local edit\n' >>"$src/version.txt"
if out=$("$bin" --sync update --src "$src" --branch main 2>&1); then
	echo "sync.sh: expected dirty working tree to fail update" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-2	"
grep -q "local edit" "$src/version.txt"

# Restore clean state and create a local diverged commit to verify SYNC_DIVERGED (-3).
git -C "$src" checkout -q -- version.txt
git -C "$src" config user.name "Test"
git -C "$src" config user.email "test@example.invalid"
git -C "$src" config commit.gpgsign false
printf 'local branch\n' >"$src/local.txt"
git -C "$src" add local.txt
git -C "$src" commit -q -m "diverged"
printf 'v3\n' >"$seed/version.txt"
git -C "$seed" add version.txt
git -C "$seed" commit -q -m "third"
git -C "$seed" push -q origin main

if out=$("$bin" --sync update --src "$src" --branch main 2>&1); then
	echo "sync.sh: expected diverged branch to fail update" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-3	"

# 7. Unreachable/offline URL fails cleanly with SYNC_ERR (-1).
if out=$("$bin" --sync clone --src "$tmp/badclone" --url "file://$tmp/does-not-exist.git" 2>&1); then
	echo "sync.sh: expected missing URL clone to fail" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-1	"

# 8. Existing non-git xspe tree is preserved safely by ensure (SYNC_UP_TO_DATE = 1).
mkdir -p "$tmp/nongit/src/sys"
: >"$tmp/nongit/CMakeLists.txt"
out=$("$bin" --sync ensure --src "$tmp/nongit")
printf '%s\n' "$out" | grep -q "^@sync-done	1	"
