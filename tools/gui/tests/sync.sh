#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# make check: hermetic local-bare-repo test of libgit2 source sync (clone, up-to-date, fast-forward pull,
# untracked build-kit tolerance, dirty tracked-file safety, diverged branch refusal, and offline/missing URL),
# then the shallow clone of one branch and its update and branch switch through git daemon on 127.0.0.1 (libgit2's
# local transport refuses a shallow fetch). Uses no network beyond the loopback.
# sh tests/sync.sh ./xmb (from tools/gui)
set -eu

bin=${1:?usage: sync.sh ./xmb}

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

# 2. ensure on missing src/ clones origin/main cleanly (a local URL: the whole history, --depth 0); the default
# depth (a shallow clone) is refused by libgit2's local transport, by name.
if out=$("$bin" --sync ensure --src "$tmp/shallowlocal" --url "file://$bare" --branch main 2>&1); then
	echo "sync.sh: expected a shallow clone of a local URL to be refused" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-1	.*shallow.*a local URL takes depth 0"
out=$("$bin" --sync ensure --src "$src" --url "file://$bare" --branch main --depth 0)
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
if out=$("$bin" --sync clone --src "$tmp/badclone" --url "file://$tmp/does-not-exist.git" --depth 0 2>&1); then
	echo "sync.sh: expected missing URL clone to fail" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-1	"

# 8. Existing non-git xspe tree is preserved safely by ensure (SYNC_UP_TO_DATE = 1).
mkdir -p "$tmp/nongit/src/sys"
: >"$tmp/nongit/CMakeLists.txt"
out=$("$bin" --sync ensure --src "$tmp/nongit")
printf '%s\n' "$out" | grep -q "^@sync-done	1	"

# 9. A branch name that is no branch's is refused by name, before any fetch.
if out=$("$bin" --sync update --src "$src" --branch 'bad..name' 2>&1); then
	echo "sync.sh: expected an invalid branch name to be refused" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-1		'bad..name' is not a branch's name"

# 10. A full clone follows its own branch only: another branch is refused with the way out.
git -C "$seed" checkout -q -b dev
printf 'dev\n' >"$seed/dev.txt"
git -C "$seed" add dev.txt
git -C "$seed" commit -q -m "dev"
git -C "$seed" push -q origin dev
git -C "$seed" checkout -q main
git -C "$src" reset -q --hard HEAD~1
if out=$("$bin" --sync update --src "$src" --branch dev 2>&1); then
	echo "sync.sh: expected a full clone on main to refuse the branch dev" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-3	.*full clone on main, not dev"

# 11. The remote's branches (--sync branches): each as @branch NAME.
out=$("$bin" --sync branches --src "$src")
printf '%s\n' "$out" | grep -q "^@branch	main$"
printf '%s\n' "$out" | grep -q "^@branch	dev$"
printf '%s\n' "$out" | grep -q "^@sync-done	0		2 branches in "

# The shallow cases need a smart transport: git daemon on 127.0.0.1, on a free port.
if ! git daemon --help >/dev/null 2>&1; then
	echo "sync.sh: git daemon is not installed: the shallow cases (12 to 16) are skipped"
	exit 0
fi
touch "$bare/git-daemon-export-ok"
port=''
for try in 1 2 3 4 5 6 7 8; do
	p=$((20000 + ($$ * 7 + try * 4099) % 40000))
	git daemon --base-path="$tmp" --listen=127.0.0.1 --port="$p" --reuseaddr --detach \
		--pid-file="$tmp/daemon.pid" "$tmp" 2>/dev/null || continue
	for wait in 1 2 3 4 5 6 7 8 9 10; do
		if git ls-remote "git://127.0.0.1:$p/origin.git" >/dev/null 2>&1; then
			port=$p
			break
		fi
		sleep 0.2
	done
	[ -n "$port" ] && break
	[ -f "$tmp/daemon.pid" ] && kill "$(cat "$tmp/daemon.pid")" 2>/dev/null || :
done
if [ -z "$port" ]; then
	echo "sync.sh: git daemon did not start on 127.0.0.1: the shallow cases cannot run" >&2
	exit 1
fi
trap 'kill "$(cat "$tmp/daemon.pid")" 2>/dev/null; rm -rf "$tmp"' EXIT
url="git://127.0.0.1:$port/origin.git"
sh_src=$tmp/shallow

# 12. ensure (the default depth) clones main's last commit, and main alone.
rev=$(git -C "$seed" rev-parse --short=12 main)
out=$("$bin" --sync ensure --src "$sh_src" --url "$url")
printf '%s\n' "$out" | grep -q "^@sync-done	0	$rev	Cloned main ($rev), its last commit"
test "$(git -C "$sh_src" rev-parse --is-shallow-repository)" = true
test "$(git -C "$sh_src" rev-list --count HEAD)" = 1
test "$(git -C "$sh_src" for-each-ref --format='%(refname)' refs/remotes | grep -v '/HEAD$')" = \
	refs/remotes/origin/main
test "$(git -C "$sh_src" tag | wc -l)" -eq 0

# 13. A new commit on main: the update takes it and stays shallow; untracked files stay.
mkdir -p "$sh_src/build-kit"
printf 'built\n' >"$sh_src/build-kit/kit"
printf 'v4\n' >"$seed/version.txt"
git -C "$seed" commit -q -am "fourth"
git -C "$seed" push -q origin main
rev=$(git -C "$seed" rev-parse --short=12 main)
out=$("$bin" --sync update --src "$sh_src")
printf '%s\n' "$out" | grep -q "^@sync-done	0	$rev	Updated "
test "$(cat "$sh_src/version.txt")" = v4
test "$(git -C "$sh_src" rev-parse --short=12 HEAD)" = "$rev"
test "$(git -C "$sh_src" rev-parse --is-shallow-repository)" = true
test -f "$sh_src/build-kit/kit"
out=$("$bin" --sync update --src "$sh_src")
printf '%s\n' "$out" | grep -q "^@sync-done	1	$rev	Already up to date"

# 14. A tracked file changed: refused (-2), the change kept.
printf 'mine\n' >>"$sh_src/version.txt"
if out=$("$bin" --sync update --src "$sh_src" 2>&1); then
	echo "sync.sh: expected a dirty shallow tree to refuse the update" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-2	"
grep -q mine "$sh_src/version.txt"
git -C "$sh_src" checkout -q -- version.txt

# 15. The branch option: dev's last commit checked out, HEAD on dev, still shallow; back to main after.
rev_dev=$(git -C "$seed" rev-parse --short=12 dev)
out=$("$bin" --sync update --src "$sh_src" --branch dev)
printf '%s\n' "$out" | grep -q "^@sync-done	0	$rev_dev	Switched from main ($rev) to dev ($rev_dev)"
test "$(git -C "$sh_src" symbolic-ref HEAD)" = refs/heads/dev
test "$(cat "$sh_src/dev.txt")" = dev
test "$(git -C "$sh_src" rev-parse --is-shallow-repository)" = true
test -f "$sh_src/build-kit/kit"
out=$("$bin" --sync ensure --src "$sh_src" --branch main)
printf '%s\n' "$out" | grep -q "^@sync-done	0	$rev	Switched from dev ($rev_dev) to main ($rev)"
test ! -e "$sh_src/dev.txt"
test "$(git -C "$sh_src" symbolic-ref HEAD)" = refs/heads/main

# 16. A commit of the clone's own: refused (-3) with no merge analysis, the commit kept.
git -C "$sh_src" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false \
	commit -q --allow-empty -m "own"
own=$(git -C "$sh_src" rev-parse HEAD)
if out=$("$bin" --sync update --src "$sh_src" 2>&1); then
	echo "sync.sh: expected a shallow clone with a commit of its own to refuse the update" >&2
	exit 1
fi
printf '%s\n' "$out" | grep -q "^@sync-done	-3	.*commits of its own on main"
test "$(git -C "$sh_src" rev-parse HEAD)" = "$own"
