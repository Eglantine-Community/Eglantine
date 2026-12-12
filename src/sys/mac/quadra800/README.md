<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/mac/quadra800: Macintosh Quadra 800

Active bring-up of the **68k Macintosh Quadra 800** (`-DXSPE_MACHINE=mac/quadra800`, short alias
`-DXSPE_MACHINE=quadra800`): Motorola 68040 at 33 MHz (`src/isa/m68k`, model `m68040` with
`XSPE_M68K_BUS`, on-chip MMU and FPU), 8 MiB DRAM, optional 512 KiB/1 MiB ROM (`$40800000`,
overlaid at `$00000000` via VIA1 PA4), DAFB video controller (`$F9000000` 1 MiB VRAM and
`$F9800000` control/RAMDAC CLUT registers, 640x480 at 1/8/16/32bpp), dual 6522 VIAs (VIA1 at
`$50F00000` IPL 1, VIA2 at `$50F02000` IPL 2), SCC/SCSI stubs, and a ROM / flat 68040 binary
loader. See [src/sys/mac/README.md](../README.md) for the Macintosh hardware family overview.

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `m68k` (`m68040`), `XSPE_M68K_BUS`, `vk`/`sw` presenter, and binary entry |
| `files.cmake` | Load order for the machine's description |
| `package.lisp` | `:sys.mac` package and exports |
| `sched.lisp` | 33 MHz 60 Hz timing (1048 cycles/line, 525 lines/frame) and guest memory layout |
| `dafb.lisp` | DAFB video (`$F9800000`), 256-entry sequential RAMDAC CLUT, 640x480 1/8/16/32bpp renderer |
| `via.lisp` | Dual 6522 VIA1 (`$50F00000`, IPL 1, PA4 ROM overlay) and VIA2 (`$50F02000`, IPL 2, slot IRQ) |
| `mem.lisp` | 32-bit Quadra 800 memory map, cycle clock, and `m68k-bus` hooks |
| `loader.lisp` | 512 KiB/1 MiB ROM and flat 68040 binary loader |
| `present.lisp`, `show.lisp` | 640x480 picture hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Power-on reset, frame loop (`lib:run-until-frame-end`), and CLI options |

## What is described

- **32-bit Quadra 800 memory map and ROM overlay:** 8 MiB DRAM (`$00000000`), 1 MiB ROM (`$40800000`,
  overlaid at `$00000000` on power-on while VIA1 PA4 is high), VIA1 (`$50F00000`), VIA2 (`$50F02000`),
  Z8530 SCC (`$50F04000`) and NCR 53C96 SCSI (`$50F10000`) stubs, DAFB VRAM (`$F9000000`), and
  DAFB control/RAMDAC (`$F9800000`).
- **DAFB video and RAMDAC:** 640x480 scan-out in 1bpp monochrome, 8bpp indexed CLUT (programmed via
  sequential R/G/B writes to `CLUT_ADDR`/`CLUT_DATA`), 16bpp big-endian RGB555, and 32bpp
  big-endian `00RRGGBB`, plus VBlank interrupt output routed to VIA2 CA1.
- **Dual 6522 VIAs:** 512-byte register stride, 783.36 kHz Timer 1 (one-shot and free-running) and
  Timer 2, IFR/IER masking, VIA1 60 Hz VBlank CA1 at IPL 1, and VIA2 slot/DAFB IRQ at IPL 2.

## Options

The options of every machine are in
[docs/run.md](../../../../docs/run.md#options-of-every-machine). This page has
the machine's own.

<!-- modes -->
Modes: `hle` (the default; `-DXSPE_MODE`). Programs run directly from a loaded flat 68040 binary
or from an optional local Macintosh ROM image via `--rom`.

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
| `--entry ADDR` | 0: `$010000` or ROM reset | override start address in decimal |
| `--rom FILE` | none | optional 512 KiB or 1 MiB Macintosh ROM image |

## Gaps

- **68k profile (Quadra 800):** ADB controller, ASC/EASC sound chip, full NCR 53C96 SCSI
  command/DMA engine, Z8530 SCC serial protocol, SONIC Ethernet, RTC/PRAM, and NuBus expansion
  cards are not described yet.
- **Later Macintosh profiles:** PowerPC (`src/isa/ppc`, Open Firmware), Intel x86-64 (`src/isa/x86`,
  EFI, Mach-O/Darwin), and Apple Silicon M1–M5 (`src/isa/a64`, `src/isa/agx`, `src/isa/mtl`,
  `src/isa/air`, Mach-O/Darwin/AppKit HLE shared with `src/sys/ios`, and AIC/DART/DCP/AGX LLE) are
  not wired yet.

## Inputs

- Local Macintosh ROM images, disk images, and flat 68040 binaries (local only).
  No ROM, OS image, firmware, or disk image goes into git ([docs/tests.md](../../../../docs/tests.md)).

## Tests

In a `mac/quadra800` (or `quadra800`) build (`tests/sys/mac/quadra800/tests.cmake`):

- `mac_dev`: ROM overlay toggle via VIA1 PA4, VIA1/VIA2 Timer 1 free-run and IPL 1/IPL 2
  interrupts, DAFB 1/8/16/32bpp and sequential RAMDAC CLUT rendering, and MC68040 `VBR` + Format 0
  interrupt frame handling.
- `mac_low` / `lower_mac_low`: boots a real MC68040 binary that configures DAFB 8bpp RAMDAC CLUT
  and VRAM regions, relocates the vector table via `MOVEC VBR`, installs VIA1 (IPL 1) and VIA2 DAFB
  VBlank (IPL 2) handlers, idles in `STOP #$2000`, and checks deterministic pixels, sentinel/counters,
  and frame hash over 2 frames.
- `mac_kit`: runs a generated 68040 binary through the `kit.quadra800.m68040.hle` binary and checks
  `--peek` and `--frame-hash 1`.
