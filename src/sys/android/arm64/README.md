<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/android/arm64: Android arm64 (AArch64 EL0 HLE)

The Android arm64 target (`-DXSPE_MACHINE=android/arm64`, short alias `-DXSPE_MACHINE=arm64`)
built on `src/isa/a64` (model `el0`, AArch64 at EL0) composed declaratively with the
ISA-parametric OS/HLE layer in [src/os/android](../../../os/android/README.md)
(`XSPE_MACHINE_OS=android`). See [src/sys/android/README.md](../README.md) for the Android family
overview.

## What is described

- **Board CPU & clocks (`sched.lisp`, `loop.lisp`):** AArch64 EL0 (`el0` model, LP64, AAPCS64
  calling convention), 2.84 GHz core clock, 19.2 MHz generic timer (`CNTPCT_EL0` via
  `a64-counter`), 60 Hz VSync event, and `lib:run-until-frame-end` frame stepping.
- **AArch64 ABI adapters (`abi.lisp`):** Maps Linux AArch64 `SVC #0` (`X8` syscall number,
  `X0`–`X3` arguments, `X0` result) and AAPCS64 bionic HLE thunks (`SVC #<id>; RET`) onto
  `:os.android`'s `android-linux-syscall` and `android-bionic-call`, configures `EM_AARCH64` /
  `R_AARCH64_*` ELF64 relocation parameters, and writes `"aarch64"` in `uname`.
- **Shared OS/HLE layer ([src/os/android](../../../os/android/README.md)):** 39-bit wide virtual
  address space, AOSP bionic `TPIDR_EL0` TLS slot layout, `brk`/`mmap`/`malloc` allocators,
  ELF64 `ET_EXEC`/`ET_DYN` dynamic loader, Linux `asm-generic/unistd.h` syscalls, bionic libc/liblog
  HLE hooks, and linear `RGBA8888`/`RGB565` display surface scan-out.

## Options

The options of every machine are in
[docs/run.md](../../../../docs/run.md#options-of-every-machine). This page has
the machine's own.

<!-- modes -->
Modes: `hle` (the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the display surface every N frames |
| `--vfs-root DIR` | none | host directory backing the guest filesystem |
| `--apk FILE` | none | mount an APK/ZIP archive for guest VFS assets and DT_NEEDED libraries |

## What is not described yet

- APK / ZIP extraction and multi-library dynamic dependency loading (`DT_NEEDED`)
- Guest Vulkan 1.3 and OpenGL ES 3.2 API forwarding to the host presenter
- ART / DEX runtime and JNI bridge for `NativeActivity`
- SoC LLE mode (EL1–EL3, MMU, GIC, Snapdragon 865 / Adreno 650 / Exynos boot chain)

## Building and testing

```sh
cmake -B build-android -G Ninja -DXSPE_MACHINE=android/arm64 -DXSPE_ENABLE_TESTING=ON
cmake --build build-android --target kit
ctest --test-dir build-android -R '^(android_|lower_android_|os_android_)' --output-on-failure
```

## References

Cited in [docs/refs.md](../../../../docs/refs.md#android-arm64-hle-srcosandroid-srcsysandroidarm64)
(`[BIONIC-TLS]`, `[LINUX-A64-ABI]`, `[AAELF64]`, `[AAPCS64]`).
