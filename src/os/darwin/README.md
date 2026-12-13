<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/os/darwin: Darwin/XNU OS and libSystem HLE layer

ISA-parametric Darwin/XNU OS layer (39-bit wide virtual address space, `libpthread` TSD/TLS page layout,
BSD syscall & Mach trap core, `libSystem` HLE dispatch, Mach-O 64-bit & `LC_DYLD_CHAINED_FIXUPS` loader,
and display framebuffer scan-out), following the [src/os/README.md](../README.md) contract.

## Scope

- **Package:** `:os.darwin` (`(:use :cl :core :lib)` — no guest CPU ISA or host GPU/CPU backend dependency).
- **Memory & run state (`mem.lisp`):** 39-bit wide little-endian guest virtual address space
  (`host-wmem-reserve`), shared OS run state (`*frames*`, `*ios-stop*`, `*frame-done*`, `*exit-code*`),
  and overridable virtual clock hooks (`darwin-clock-usec`, `darwin-abstime`, `darwin-timebase-numer`,
  `darwin-timebase-denom`).
- **Display scan-out (`present.lisp`):** 320x240 `XRGB8888` framebuffer scan-out at `+fb-base+`,
  frame hashing (`ios-frame-hash`), and `ios-show` presenter hook.
- **Darwin/XNU BSD/Mach & `libSystem` core (`darwin.lisp`):**
  - `darwin-tls-page-init` populates the Darwin `libpthread` TSD page slots (`pthread_self`, `errno`,
    `mig_reply_port`, `mach_thread_self`, stack top, stack guard).
  - Heap (`ios-heap-alloc`), anonymous `mmap`/`munmap` arena (`ios-mmap-alloc`, `ios-munmap`), and
    console capture buffer (`console-push-byte`, `ios-flush-console`, `darwin-write-guest`).
  - ISA-parametric BSD syscall core (`darwin-bsd-call`), Mach trap core (`darwin-mach-call`), and
    `libSystem` HLE core (`darwin-libsystem-call`), plus symbol-name lookup (`lookup-libsystem-sym`)
    and `ios-stub-addr`.
- **Mach-O 64-bit loader (`loader.lisp`):** Parses `MH_MAGIC_64` executables (`LC_SEGMENT_64`, `LC_MAIN`,
  `LC_UNIXTHREAD`, `LC_SYMTAB`, `LC_DYLD_CHAINED_FIXUPS` rebase & bind chains) parametrised over guest
  `cputype` and thread-state flavour (`*darwin-cpu-type*`, `*darwin-thread-state-flavor*`), cleanly
  refusing Fat/Universal, 32-bit, big-endian, mismatched-ISA, and FairPlay-encrypted binaries.

## Supported guest ISAs and composition interface

Boards under `src/sys/` (such as [src/sys/ios](../../sys/ios/README.md) and future Darwin boards under
[src/sys/mac](../../sys/mac/README.md)) compose declaratively via `machine.cmake`:

```cmake
set(XSPE_MACHINE_OS darwin)
```

Each board provides its guest CPU/ISA wiring by overriding these `notinline` hooks and Mach-O loader
parameters exported by `:os.darwin`:

| Hook / Parameter | Default in `src/os/darwin` | Board responsibility |
|---|---|---|
| `darwin-clock-usec`, `darwin-abstime` | `0`, `0` | Virtual elapsed microseconds and monotonic counter ticks from the board's clock |
| `darwin-timebase-numer`, `darwin-timebase-denom` | `125`, `3` | `mach_timebase_info` numerator/denominator for the board's counter frequency |
| `ios-install-stubs` | no-op | Emit guest ISA trap+return stub words at `(ios-stub-addr id)` and `+exit-thunk+` |
| `ios-show` | no-op | Presenter hook (`define-picture-show` in board `show.lisp`) |
| `*darwin-cpu-type*`, `*darwin-thread-state-*` | `CPU_TYPE_ARM64`, `ARM_THREAD_STATE64` | Guest Mach-O `cputype` and `LC_UNIXTHREAD` layout |

## References

Cited in [docs/refs.md](../../../docs/refs.md) (`[MACHO-SPEC]`, `[XNU-ARM64]`, `[XNU-SYSCALLS]`).
