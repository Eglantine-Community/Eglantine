#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# hostfacts.sh - the attached Android device's CPU facts as CMake arguments (docs/android.md).
#
#   tools/android/hostfacts.sh [--build DIR]
#
# Builds cmake/hostcpu.c for the device's ABI with the NDK, runs it there, and prints:
#
#   -DXSPE_A64_FEATURES=...       the features AT_HWCAP/AT_HWCAP2 report (hostcpu.c's names)
#   -DXSPE_CPU_SYSFS=adb        the CPU clusters read from the device at configure time (cmake/cputopo.cmake)
#   -DXSPE_HOSTISA_DEVICE=...   the device's measured platform rows, when src/hostisa has a file for it
#
# Pass them to cmake:
#
#   cmake -S . -B build-android ... $(tools/android/hostfacts.sh)
#
# XSPE_ANDROID_NDK (or ANDROID_NDK) is the NDK's folder; ADB is the adb program (default adb).
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
ndk=${XSPE_ANDROID_NDK:-${ANDROID_NDK:-}}
adb=${ADB:-adb}
if [ -z "$ndk" ]; then
    echo "hostfacts: set XSPE_ANDROID_NDK to the NDK's folder" >&2
    exit 2
fi
if ! command -v "$adb" >/dev/null 2>&1; then
    echo "hostfacts: no $adb on PATH" >&2
    exit 2
fi
if ! "$adb" get-state >/dev/null 2>&1; then
    echo "hostfacts: no device attached ($adb devices)" >&2
    exit 2
fi
bin=$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin
api=$("$adb" shell getprop ro.build.version.sdk | tr -d '\r')
# the NDK's highest wrapper for the device's API or below (a device newer than the NDK)
while [ "$api" -ge 21 ] && [ ! -x "$bin/aarch64-linux-android$api-clang" ]; do
    api=$((api - 1))
done
if [ "$api" -lt 21 ] || [ ! -x "$bin/aarch64-linux-android$api-clang" ]; then
    echo "hostfacts: $ndk has no aarch64-linux-android clang wrapper" >&2
    exit 2
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$bin/aarch64-linux-android$api-clang" -O1 -o "$tmp/hostcpu" "$here/cmake/hostcpu.c"
"$adb" push "$tmp/hostcpu" /data/local/tmp/xspe-hostcpu >/dev/null 2>&1
out=$("$adb" shell /data/local/tmp/xspe-hostcpu)
"$adb" shell rm -f /data/local/tmp/xspe-hostcpu
features=$(printf '%s\n' "$out" | sed -n 's/^feature //p' | paste -sd ';' -)
if [ -z "$features" ]; then
    echo "hostfacts: the probe printed no features:" >&2
    printf '%s\n' "$out" >&2
    exit 1
fi
printf -- "-DXSPE_A64_FEATURES=%s\n" "$features"
printf -- "-DXSPE_CPU_SYSFS=adb\n"
soc=$("$adb" shell getprop ro.soc.model | tr -d '\r')
case "$soc" in
    "Tensor G4") device=tensor-g4 ;;
    *) device="" ;;
esac
if [ -n "$device" ] && [ -f "$here/src/hostisa/platform/android-$device.lisp" ]; then
    printf -- "-DXSPE_HOSTISA_DEVICE=%s\n" "$device"
fi
