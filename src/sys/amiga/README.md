<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/amiga: Amiga 500 (OCS)

The Amiga 500 (OCS) machine built on `src/isa/m68k` (model `m68000`, routed through `XSPE_M68K_BUS`).

## What is described

- **CPU & timing (`sched.lisp`, `loop.lisp`):** Motorola 68000 at 7.09379 MHz (PAL, 312 scanlines
  per 50 Hz frame).
- **Memory map (`bus.lisp`):** 1 MiB Chip RAM (`000000h..0FFFFFh`, with Kickstart ROM overlay on
  `000000h..03FFFFh` when CIA-A `OVL` is set and a ROM is loaded), 512 KiB Slow/Trapdoor RAM
  (`C00000h..C7FFFFh`), 256/512 KiB Kickstart ROM (`F80000h..FFFFFFh`), CIA-B (`BFD000h`),
  CIA-A (`BFE001h`), and OCS custom chip registers (`DFF000h..DFF1FEh`).
- **OCS custom chips (`custom.lisp`, `present.lisp`, `show.lisp`):**
  - **Paula:** `DMACON`, `INTENA`/`INTREQ` (SET/CLR semantics, Level 1–6 interrupt priority
    routing including `VERTB`, `BLIT`, `COPER`, `PORTS`, and `EXTER`).
  - **Agnus Copper:** `COP1LC`/`COP2LC`, `COPJMP1/2`, per-scanline `MOVE`, `WAIT`, and `SKIP`
    execution for raster colour splits and register automation.
  - **Agnus Blitter:** 4-channel (`A`/`B`/`C`/`D`) synchronous minterm blitter (`BLTCON0/1`,
    `BLTAFWM`/`BLTALWM`, barrel shifts, ascending/descending modes, signed modulos, `BLTSIZE`
    trigger, and `BLIT` IRQ).
  - **Denise:** 32 x 12-bit RGB444 palette (`COLOR00..31`), up to 6 planar bitplanes
    (`BPL1PT..6PT`, `BPLCON0`, `BPL1MOD`/`BPL2MOD`), rendered per scanline into a 320x256 PAL
    framebuffer with FNV-1a hashing.
- **Dual 8520 CIAs (`cia.lisp`):** CIA-A and CIA-B timers A/B, TOD counters (VSync / HSync),
  `OVL` overlay latch, and ICR interrupt generation to Paula `PORTS`/`EXTER`.
- **Loader (`loader.lisp`, `main.lisp`):** AmigaDOS Hunk executables (`HUNK_HEADER`, `HUNK_CODE`,
  `HUNK_DATA`, `HUNK_BSS`, `HUNK_RELOC32`, `HUNK_SYMBOL`, `HUNK_DEBUG`, `HUNK_END`), raw 68000
  binaries, and optional Kickstart ROM (`--kickstart`).

## What is not described yet

- Hardware sprites (`SPR0..7`), dual-playfield / HAM / HiRes display modes, and Blitter line mode
- Paula 4-channel DMA audio and floppy disk controller (`DSKPT`/`DSKLEN`, ADF images)
- Exact cycle-level Agnus DMA slot contention

## Building and testing

```sh
cmake -B build-amiga -G Ninja -DXSPE_MACHINE=amiga -DXSPE_ENABLE_TESTING=ON
cmake --build build-amiga --target kit.amiga.m68000.hle
ctest --test-dir build-amiga -R '^(amiga_.*|lower_amiga_.*)$' --output-on-failure
```

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
| `--kickstart FILE` | none | optional 256 KiB or 512 KiB Kickstart ROM |
