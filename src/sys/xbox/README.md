<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/xbox: Microsoft Xbox

The original Xbox as an mle machine (`docs/design.md`, "HLE, MLE and LLE"): the hardware's
memory and CPU, and the system's kernel (xboxkrnl.exe) answered by its exports. A build:
`-DXSPE_MACHINE=xbox -DXSPE_MODE=mle`. The binary boots a disc image (an XISO), loads its
`default.xbe` and runs it. Facts are cited in `docs/refs.md`, "Microsoft Xbox"; the ones not
checked against a source are marked *(unverified)* where they are used.

## State

- Boots: the XISO (`src/lib/xdvdfs.lisp`), `default.xbe` loaded (its sections, TLS, the kernel
  thunk table with the retail or the debug keys, its libraries' versions logged).
- The kernel: 122 exports have a body or contents. Of the 112 that Mafia imports, 110 have;
  the other 2 (`IofCompleteRequest`, `RtlUnwind`) are refused by name when called: the run stops there and says so. An ordinal with no body is
  refused in the same way.
- The CPU: `src/isa/i386`, model `i686` with MMX, FXSR and SSE, interpreted, on the machine's
  bus (`bus.lisp`, the `i386-bus` switch). Forms that it does not describe yet stop the guest,
  named (`cpu.lisp`). An access that reaches no RAM and no device is counted; the first is said
  with its address and the instruction's (each one at `--log 2`).
- NV2A: on the bus (`bus.lisp`, the contract of `src/isa/nv2a/README.md`): the BAR at
  FD000000h, its RAM hooks over RAM by physical address, the guest's clock, the pusher after a
  write of DMA_PUT, PFIFO or PGRAPH and at each vblank, PCRTC's vblank, and the GPU's line on
  interrupt level 3 ([NXDK] pbkit.c), whose connected routine the kernel runs (`obj.lisp`). The
  presenter is not connected yet: clears, draws and flips are counted in the summary only.
- Mafia: 36725774 instructions and 6517 kernel calls; it selects its cache partition (Partition5,
  the table in the config area), formats it (the controls of the volume, its sectors dropped),
  makes Z:, starts its second thread, makes its D3D device (640x480, the PAL encoder's 50 Hz
  modes), sets the display mode, and runs 927 push buffer words: 567 methods, 6 clears, 3 flips,
  no draw (the refused Kelvin methods counted). DirectSound writes the APU (not described,
  counted) and polls the ACI at FEC00000h; the USB at FED00000h is reached too: both reach
  nothing ([XBOXDEVWIKI] "Memory"). It stops in the CPU at `FCOS` (0027056E), an x87
  transcendental that `src/isa/i386` refuses by name. It asks for the non-volatile setting FFh
  (XC_MAX_OS, [NXDK] `xboxkrnl.h`), which is not described. Its XAPI reads the kernel's image
  header at 80010000h (the `INIT` section): that view is RAM again (no paging), physical
  10000h holds the XBE, so the read past it reaches nothing and the program goes on without
  the section.

## Files

| File | What |
|---|---|
| `params.lisp` | the memory map: 64 MiB of RAM, its 80000000h view, the NV2A, APU and ACI, the kernel's part, the traps |
| `mem.lisp` | RAM's pages and allocations (no paging), the 80000000h mirror |
| `bus.lisp` | the bus: RAM, the NV2A (`*GPU*`) and its hooks, the pusher's runs, the GPU's interrupt level, the APU stub, the accesses of nothing |
| `cpu.lisp` | the guest threads' CPU states, the run loop, the traps, the stops by name, the kernel's hooks |
| `ports.lisp` | the I/O ports (IN, OUT): the ACPI block's GPIO registers at 80C0h; the others (SMBus, PCI configuration, ...) refused by name |
| `xbe.lisp` | the XBE loader and the boot |
| `main.lisp` | the binary's entry: options, the run, the summary |
| `kernel/` | the kernel's exports (a service area, below) |

## The kernel (`kernel/`)

- `gen/exports.lisp`: every export by ordinal, its calling convention and argument bytes, made
  by `tools/isagen/xkgen.lisp` from nxdk's `xboxkrnl.exe.def` (`cmake/xbox.cmake`; `-DXSPE_REGEN=ON
  -DXSPE_NXDK_DIR=...` makes it again, test `xbox_krnl_regen`).
- `abi.lisp`: `defkernel`, the arguments by convention (stdcall, fastcall, cdecl), the return,
  the NTSTATUS values, the refusal by name.
- `data.lisp`: the kernel's part of RAM (data exports, KPCRs, ETHREADs, object bodies).
- `thread.lisp`: threads, the scheduler (priorities, a quantum), waits, the clock, timers, DPCs.
- `obj.lisp`: handles, waits and events, critical sections, threads' calls, IRQL, DPCs and
  timers' calls, interrupts: a routine connected by its bus level runs on the DPC thread when
  the machine raises that level (`hle-interrupt`), before the queued DPCs.
- `mm.lisp`: contiguous, system and virtual memory, the pool.
- `io.lisp`: object names, the drive letters, D: on the disc, the hard disk's partitions 1 to 5 as
  host directories `xbox/hdd/partitionN` below `--fs-root` (a partition opened itself is a
  volume: `NtDeviceIoControlFile` gives the disk's geometry and the partition's place,
  `NtFsControlFile` dismounts it; its sectors are not described: reads give zeros, writes are
  dropped, said one time); Partition0, the disk itself, as the host
  file `xbox/hdd/partition0`: its config area (80000h bytes [XBOXDEVWIKI-HDD]), where the XAPI keeps
  its cache partitions' table (sector 4). An access past the config area is refused by name.
- `misc.lisp`: the video encoder, the settings (a European console), the HAL, Rtl, Xc SHA-1 and
  HMAC, the XBE's sections, DbgPrint.
- `last.lisp`: the dispatch and the machine's hooks.

Each kernel call is logged by name at `--log 3`; the summary counts the calls by name at
`--log 1`.

## Options

The options of every machine are in
[docs/run.md](../../../docs/run.md#options-of-every-machine). This page has
the machine's own.

<!-- modes -->
Modes: `mle` (`-DXSPE_MODE`): the CPU runs the program, and xspe answers the kernel's exports.

<!-- options -->
| Option | Default | |
|---|---|---|
| `--state-hash` | off | at the end: a hash of the running thread's registers and of the program's image |

## Tests

- `xbox_kernel` (`tests/sys/xbox`): `mkxbe.c` writes an XISO whose XBE calls 29 exports
  (memory, files on D: and on the hard disk, a directory, a thread, an event, a critical
  section, a timer with a DPC, a sleep, the pool, a section loaded, a sector of the config area
  written and read, the NV2A's id and a push buffer of one word, the GPU's interrupt routine at a
  vblank and its DPC, a partition's controls as a volume) and ends with `HalReturnToFirmware`. No console's or game's file.
- `lib_xdvdfs` (`tests/lib`): the XDVDFS reader on an image that the test makes.
- `gamerun_mafia`: a target, not a test. It boots `XSPE_TEST_XBOX_ISO` (a local XISO) for 600
  frames and shows the end of its log.

## What remains, in order

1. In `src/isa/i386` (not this area): the forms that Mafia meets: now FCOS, an x87
   transcendental (refused by name: it needs a 128-bit float, x87f.lisp).
2. The NV2A's events (clears, draws, flips) to the presenter (`src/present`).
3. The kernel calls that Mafia still refuses, in the order it calls them; APCs; shared interrupt levels.
4. The APU (now its VP queue reads empty only), the ACI (AC97) at FEC00000h, the USB pads
   (the OHCI at FED00000h, or XInput through XAPI's hooks), the SMBus and the PCI ports, the
   EEPROM settings as a file.
5. HLE (the XDK libraries' hooks): not started.
6. LLE (the MCPX ROM, the BIOS, paging, PCI) only after this.

## Inputs

- Game images stay local; tests take them through `xspe_test_input` (`tests/input.cmake`).
- No game, ROM, BIOS, firmware or key goes into git. The kernel's key exports are zero.
