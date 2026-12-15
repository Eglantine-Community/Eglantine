<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/jaguar: Atari Jaguar (MC68000, Tom & Jerry)

**Active bring-up (MC68000 host, Tom Object Processor/Blitter, Jerry timers/joypad).**
Builds with `-DXSPE_MACHINE=jaguar` (`kit.jaguar.m68000.hle`).
Runs MC68000 programs (cartridge ROMs, DRI/ABS executables, and raw 68000 binaries) on the
24-bit Jaguar memory map with Tom's Object Processor, Blitter, and VI/PIT interrupts, plus
Jerry's timers and joypad registers. Tom GPU and Jerry DSP JRISC execution (`G_CTRL`/`D_CTRL`
GO=1) is cleanly refused by name until the JRISC ISA is added.

## Implemented

- **CPU & Memory Map (`sched.lisp`, `bus.lisp`, `loop.lisp`):**
  - MC68000 (`src/isa/m68k`, model `m68000`, `XSPE_M68K_BUS`) at 13.295 MHz (`+cpu-hz+ = 13295000`,
    262 NTSC scanlines/frame at 60 Hz) (`[JAG-SRM]`).
  - 2 MiB DRAM (`$000000`–`$1FFFFF`), 6 MiB Cartridge ROM (`$800000`–`$DFFFFF`), 128 KiB Boot ROM
    (`$E00000`–`$E1FFFF`, optionally mirrored at `$000000` when `MEMCON1.ROMHI=0`).
  - Tom/Jerry interrupt vector `$40` (user vector 64 at `$000100`, IPL level 2).
- **Tom (`tom.lisp`, `$F00000`–`$F0FFFF`):**
  - `MEMCON1`/`MEMCON2`, `VMODE` (CRY16, RGB16 R5-B5-G6, VARMOD), `BG`, `BORD1`/`BORD2`, `HC`/`VC`,
    `VI` vertical interrupt, `INT1`/`INT2` interrupt enable/clear/resume, `PIT0`/`PIT1` timer,
    256-entry CLUT (`$F00400`–`$F005FF`).
  - **Object Processor (`OLP` at `$F00020`, word-swapped):** walks Bitmap (Type 0/1: 8bpp CLUT,
    16bpp RGB16/CRY16, 24bpp), GPU (Type 2), Branch (Type 3), and Stop (Type 4) objects per
    scanline into a 320x240 framebuffer, performing hardware `DATA`/`HEIGHT` phrase updates (`[JAG-SRM]`).
  - **Blitter (`$F02200`–`$F0229F`):** `A1`/`A2` base, flags, pixel, step, `B_COUNT`, `B_PATD`, and
    synchronous `B_CMD` fill (`PATDSEL`) and copy (`SRCEN`) in 8/16/32bpp.
  - **GPU Control & Local SRAM (`$F02100`–`$F0211F`, `$F03000`–`$F03FFF`):** 4 KiB R/W SRAM; writing
    `G_CTRL` bit 0 (`GPUGO`) cleanly refuses JRISC GPU execution by name.
- **Jerry (`jerry.lisp`, `$F10000`–`$F1FFFF`):**
  - `JPIT1`/`JPIT2` programmable timer cascading through `J_INT` into Tom `INT1` bit 4,
    `JOYSTICK`/`JOYBUTS` (active-low joypad matrix + NTSC flag), 8 KiB DSP local SRAM
    (`$F1B000`–`$F1CFFF`), and clean JRISC DSP refusal on `D_CTRL` bit 0 (`DSPGO`).
- **Loader & Presenter (`loader.lisp`, `present.lisp`, `show.lisp`, `main.lisp`):**
  - Cartridge ROM (`.j64`/`.rom`, header entry at `+$404`), Atari/DRI `.ABS`, flat 68000 binary,
    and optional `--boot-rom` loader; 320x240 display scan-out and `--frame-hash`.

## Still to describe

- Tom & Jerry JRISC 32-bit RISC ISA (new `src/isa/jrisc` area: 64 registers in 2 banks, delayed
  branches, `MOVEI` word order, pipeline hazards)
- Scaled bitmap object interpolation, Blitter Gouraud/Z-buffer/phrase-mode ops, and Jerry I2S/DAC audio

## Inputs

- Local Boot ROM (`--boot-rom`) and cartridge/ABS images (local only; never committed).
- Tests generate synthetic MC68000 programs at test time (`tests/sys/jaguar/`).

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the 320x240 display every N frames |
| `--boot-rom FILE` | none | optional 128 KiB Jaguar Boot ROM ($E00000) |
