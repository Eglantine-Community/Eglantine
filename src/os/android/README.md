<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/os/android: Android OS and bionic HLE layer

ISA-parametric Android OS, Linux `asm-generic/unistd.h` syscall HLE, AOSP bionic TLS/libc/liblog
HLE, ELF64 `ET_EXEC`/`ET_DYN` dynamic loader, and display surface scan-out layer, following the
[src/os/README.md](../README.md) contract.

## Scope

- **Package:** `:os.android` (`(:use :cl :core :lib)` — no guest CPU ISA or host GPU/CPU backend
  dependency).
- **Memory & bionic TLS (`mem.lisp`):** 39-bit wide guest virtual address space
  (`host-wmem-reserve`), AOSP bionic TLS slot layout (`TLS_SLOT_SELF`, `TLS_SLOT_THREAD_ID`,
  `TLS_SLOT_ERRNO`, `TLS_SLOT_BIONIC_TLS`, `TLS_SLOT_DTV`, `TLS_SLOT_STACK_GUARD`), `sys_brk`
  heap, bionic `malloc`/`calloc`/`free` heap, and anonymous `mmap`/`munmap` arena.
- **Display surface (`present.lisp`):** Linear `RGBA8888` and `RGB565` surface scan-out, frame
  hashing (`android-frame-hash`), and `android-show` presenter hook.
- **Linux syscall & bionic HLE core (`svc.lisp`):**
  - `android-linux-syscall` dispatches Linux `asm-generic/unistd.h` syscalls (`openat`, `close`,
    `read`, `write`, `writev`, `exit`, `exit_group`, `set_tid_address`, `futex`, `nanosleep`,
    `clock_gettime`, `sched_yield`, `uname`, `getpid`/`getppid`/`getuid`..`getegid`/`gettid`,
    `brk`, `munmap`, `mmap`, `mprotect`, `getrandom`).
  - `android-bionic-call` dispatches bionic HLE hooks (`__android_log_print`, `__android_log_write`,
    `malloc`, `calloc`, `free`, `memcpy`, `memmove`, `memset`, `strlen`, `puts`, `exit`, `_exit`,
    `abort`, `__errno`, `__cxa_atexit`, `android_present_frame`), with FNV-1a symbol binding
    (`bionic-lookup-name`) and thunk slot addressing (`bionic-thunk-addr`).
- **ELF64 / `ET_DYN` dynamic loader (`loader.lisp`):** Maps `PT_LOAD` segments, zeroes BSS, parses
  `PT_DYNAMIC` (`DT_STRTAB`, `DT_SYMTAB`, `DT_RELA`, `DT_JMPREL`, `DT_INIT`), applies relocations,
  and binds undefined external symbols to bionic HLE thunk addresses.
- **Java classes (`java/`):** ScarletNX's Android framework ([SCARLETNX-ANDROID]: its `android.*`,
  `org.*` and `snx.*`, 1044 Java files) translated by `tools/dexpar/jsrc.java`, one file a
  top-level library (`snx.lisp`, `org-apache.lisp`, ...), `android.*` one file a second package
  (`android-app.lisp`, `android-view.lisp`, ...). Each class, field and
  method is a `defjava-class`, `defjava-field` and `defjava` form with its DEX descriptor and its
  types (`:jint`, `:jstring`, `:jobject`, `:jarray`, ...); a method's body runs it in the Dalvik
  instructions its compiled form has ([DEX039]: `dex-iget`, `dex-invoke-virtual`,
  `dex-new-instance`, `dex-check-cast`, `dex-invoke-custom` for a lambda made a synthetic method),
  over DEX values (a reference's 0 is null, a boolean is 0 or 1, a float is its bits). The
  methods the framework only calls (the JDK's) and its native ones are `defjava-todo` stubs, for
  the hooks. An initial import: no build loads these files yet; the test `android_java_read`
  reads them.

## Supported guest ISAs and composition interface

Boards under `src/sys/android/<board>/` (such as
[src/sys/android/arm64](../../sys/android/arm64/README.md)) compose declaratively via
`machine.cmake`:

```cmake
set(XSPE_MACHINE_OS android)
```

Each board provides its guest CPU/ISA wiring by overriding these `notinline` hooks and ELF
parameters exported by `:os.android`:

| Hook / Parameter | Default in `src/os/android` | Board responsibility |
|---|---|---|
| `android-clock-usec`, `android-sleep-cycles` | `0`, no-op | Virtual elapsed microseconds and sleep cycle advance from the board's CPU clock |
| `android-write-uname-machine` | `"generic"` | Write guest architecture string into `struct utsname.machine` |
| `bionic-install-thunks` | no-op | Emit guest ISA trap+return thunk words at `(bionic-thunk-addr id)` |
| `android-show` | no-op | Presenter hook (`define-picture-show` in board `show.lisp`) |
| `*android-elf-machine*`, `*android-reloc-*` | AArch64 (`EM_AARCH64`, `R_AARCH64_*`) | Guest `e_machine` and relocation type IDs for `load-elf64` |

## References

Cited in [docs/refs.md](../../../docs/refs.md#android-arm64-hle-srcosandroid-srcsysandroidarm64)
(`[BIONIC-TLS]`, `[LINUX-A64-ABI]`, `[AAELF64]`, `[AAPCS64]`).
