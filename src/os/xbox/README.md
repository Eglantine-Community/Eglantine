<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/os/xbox: the Xbox family's runtime and console DLLs

The OS layer (`:os.xbox`) of the machines that run a title of the Xbox One or the Xbox Series X|S: a native
x86-64 PE32+ executable that imports the console's own DLLs (`xgameruntime.dll`, `xmem.dll`, `d3d12_xs.dll`, ...).
It follows the [src/os/README.md](../README.md) contract. It is separate from [src/os/win32](../win32/README.md):
the Win32 layer answers the Windows DLLs, this one answers the console's.

Guest ISA: `x86` (x86-64, interpreted by the shared area [src/sys/x64](../../sys/x64/README.md), which this layer
loads with the machine's `XSPE_X64_PARAMS`). Machines: [xsx](../../sys/xsx/README.md) and
[xone](../../sys/xone/README.md).

## Composition

A machine sets, in its `machine.cmake`:

```cmake
set(XSPE_MACHINE_OS xbox)
set(XSPE_X64_PARAMS ${CMAKE_CURRENT_LIST_DIR}/params.lisp)     # the Windows x64 ABI, the thunks' range
set(XSPE_XBOX_PROFILE ${CMAKE_CURRENT_LIST_DIR}/profile.lisp)  # device type, memory limits, names
set(XSPE_MACHINE_AREAS os/xbox/hle)
set(XSPE_MACHINE_HLE_AREAS os/xbox/hle)
```

What differs between the machines is a constant of its profile, never a run-time test.

## Files

| File | What |
|---|---|
| `package.lisp` | `OS.XBOX` |
| `layout.lisp` | the memory map in the core's flat 4 GiB (images, stacks, TEBs, the HLE's objects, the XMem heap, store and range) |
| `boot.lisp` | the main thread (TEB, GS, TLS slots), TLS callbacks, DllMain, the entry; the thunks (exit, HLE, unknown) |
| `thread.lisp` | the guest threads on the thread machinery (src/core/sched): each thread's x86-64 state (copied into `*CPU*` while it runs), the hooks (setup, call, step, wake, timeout, pick), CreateThread's bodies, the exit, the sleep and yield |
| `handle.lisp` | the handle table (a handle is 4 * (index + 1)): kind and object, CloseHandle |
| `sync.lisp` | the waits on handles (events, semaphores, mutexes, threads: the first waiter to block is woken when its objects are ready), the TLS slots (64 indexes, a value per thread) |
| `gen/exports.lisp` | every console DLL export with its prototype, imported by hand from Blackwall 04b83c3 by `tools/xgdkgen` ([BLACKWALL2]); it lists what each shim exports, with a few extra names of Blackwall's own |
| `hle/` | the console DLLs' functions (`hle/hle.lisp`: `defxhle`, `defxhle-todo`, `defxdll`, `define-xbox-dispatch`) |

The PE32+ loader is the shared area's (`src/sys/x64/pe.lisp`). The machine's profile is
`src/sys/<machine>/profile.lisp`.

The HLE files, the coverage and what is not done yet are in [src/sys/xsx/README.md](../../sys/xsx/README.md).
