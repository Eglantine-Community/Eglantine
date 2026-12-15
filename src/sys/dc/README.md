<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/dc: Dreamcast

Hitachi SH-4 at 200 MHz (`src/isa/sh`, model `sh4`, `XSPE_SH_BUS` with P0-P4 translation, UTLB,
OCRAM, and Store Queues), 16 MiB Main RAM, 8 MiB VRAM, 2 MiB AICA Sound RAM, Holly System Bus and
interrupt routing, PowerVR2 (CLX2) display registers and VRAM framebuffer scan-out, SH-4 P4
on-chip peripherals (TMU, INTC, SCIF), and a `1ST_READ.BIN` / SH-4 ELF32 loader.

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `sh` (`sh4`), `XSPE_SH_BUS`, `vk`/`sw` presenter, and binary entry |
| `files.cmake` | Load order for the machine's description |
| `package.lisp` | `:sys.dc` package and exports |
| `sched.lisp` | 200 MHz SH-4 clock, SPG 525-line timing, guest memory layout, and event scheduler |
| `holly.lisp` | Holly System Bus (`005F6800h`, `SB_SBREV`, `SB_ISTNRM`/`IML2/4/6`, PVR DMA) and SH-4 P4 TMU/INTC/SCIF |
| `pvr.lisp` | PowerVR2 (CLX2) registers (`005F8000h`, `PVR_ID`, `PVR_FB_R_CTRL`/`SOF1`/`SIZE`, SPG) and RGB555/RGB565/RGB888/XRGB8888 scan-out |
| `bus.lisp` | 29-bit physical + P4 memory map and `sh-bus` callbacks |
| `loader.lisp` | Little-endian SH-4 ELF32 and raw `1ST_READ.BIN` (`8C010000h`) loaders plus optional BIOS/Flash |
| `present.lisp`, `show.lisp` | Framebuffer hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Reset, SH-4 boot, run loop, and CLI options |

## What is described

- **SH-4 & memory map:** Full SH-4 core (`src/isa/sh`, model `sh4`, including FPU, UTLB, OCRAM, and
  32-byte Store Queue `PREF @Rn` bursts), 16 MiB Main RAM (`0C000000h`, mirrored to `0FFFFFFFh`),
  8 MiB VRAM (`04000000h` and `05000000h` linear views), 2 MiB AICA RAM (`00800000h`), 2 MiB Boot
  ROM (`00000000h`), 128 KiB Flash (`00200000h`), Tile Accelerator FIFO (`10000000h`), and P4
  TMU/INTC/SCIF peripherals.
- **Holly & PVR2:** Holly `SB_SBREV` (`#xB`), interrupt status/mask routing (`SB_IML2/4/6` -> SH-4
  `INTEVT` `#x3A0`/`#x360`/`#x320`), synchronous PVR DMA (`SB_PDST`), `PVR_ID` (`#x17FD11DB`),
  SPG VBlank-in / VBlank-out / HBlank-in events, and VRAM framebuffer scan-out in RGB555, RGB565,
  RGB888, and XRGB8888 formats.
- **Loaders:** Auto-detects little-endian SH-4 ELF32 executables (`PT_LOAD` into Main RAM) or loads
  raw `1ST_READ.BIN` payloads at `8C010000h`.

## Gaps

- PowerVR2 Tile Accelerator polygon binning and 3D rasterisation, AICA ARM7DI (`src/isa/a32`,
  model `arm7di`) audio synthesis, Maple controller polling, GD-ROM disc reading, and BIOS syscalls
  are not described yet.

## Tests

In a `dc` build (`tests/sys/dc/tests.cmake`):

- `dc_dev`: Main RAM and VRAM 32/64-bit mirrors, Holly `SB_SBREV` and interrupt mask routing to SH-4
  `INTEVT`, synchronous PVR DMA, SH-4 Store Queue burst (`PREF @Rn` to TA FIFO), P4 TMU/SCIF, and
  PVR2 RGB565/XRGB8888 scan-out.
- `dc_low` / `lower_dc_low`: loads and executes real SH-4 machine code (assembled with `sh-assemble`)
  as a `1ST_READ.BIN` at `8C010000h` that reads `PVR_ID` and `SB_SBREV`, configures a 64x48 RGB565
  framebuffer in VRAM (`A5000000h`), writes 4 colour bars via SH-4 instructions, handles Holly
  VBlank-in level-6 interrupts at `VBR + #x600`, outputs to SCIF, and verifies deterministic pixels
  and frame hash.
- `dc_kit`: runs a generated `1ST_READ.BIN` and ELF32 through the `dc` binary and checks `--peek`
  and `--frame-hash 1`.

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
| `--cpi N` | 1 | SH-4 cycles per instruction, 1 to 64 |
| `--bios FILE` | none | optional 2 MiB Boot ROM |
| `--flash FILE` | none | optional 128 KiB Flash ROM |
