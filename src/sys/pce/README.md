<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/pce: PC Engine / TurboGrafx-16

The PC Engine / TurboGrafx-16 machine built on `src/isa/m6502` (model `huc6280`, cycle-by-cycle
21-bit bus via `XSPE_M6502_BUS`).

## What is described

- **CPU (`src/isa/m6502/model/huc6280.lisp`, `src/isa/m6502/huc6280.lisp`):** Hudson HuC6280
  (CMOS 65C02 with Rockwell bit operations plus 21-bit MPR0–7 MMU banking, `$2000` zero page,
  `$2100` stack page, `ST0`/`ST1`/`ST2` direct VDC immediate stores, `TAM`/`TMA`, `SXY`/`SAX`/`SAY`,
  `CLA`/`CLX`/`CLY`, `CSL`/`CSH`, `BSR`, `SET`, `TST`, and 7-byte block transfers
  `TII`/`TDD`/`TIN`/`TIA`/`TAI` with interrupts held off).
- **Memory map & hardware page (`bus.lisp`):** Up to 1 MiB HuCard ROM (banks `00h..7Fh`,
  supporting power-of-2 and 384 KiB split layouts), 8 KiB Work RAM (banks `F8h..FBh`), 8 KiB
  Backup RAM (`F7h`), and hardware I/O page (`FFh`: VDC, VCE, PSG registers, 7-bit prescaled
  Timer with Timer IRQ `FFFAh`, Joypad mux, and IRQ disable/status controller).
- **Video (`vdc.lisp`, `present.lisp`, `show.lisp`):** HuC6270 VDC (64 KiB VRAM, 8x8 4bpp
  planar background tilemap with `BXR`/`BYR` scrolling, 64 SATB 4bpp sprites with H/V flip and
  size selection, synchronous VRAM-to-VRAM and VRAM-to-SATB DMA, `RCR` scanline compare and
  VBlank IRQs on `FFF8h`) and HuC6260 VCE (512 x 9-bit GRB333 palette), rendering 256x240 NTSC
  frames with FNV-1a hashing.
- **Loader (`loader.lisp`, `main.lisp`):** `.pce` HuCard ROM loader (with automatic 512-byte
  copier header stripping).

## What is not described yet

- HuC6280 PSG 6-channel wavetable audio synthesis output
- `SET` T-flag memory-operand override for `ORA`/`AND`/`EOR`/`ADC`
- CD-ROM² / Super System Card / Arcade Card extensions and 512px/352px high-resolution VDC modes

## Building and testing

```sh
cmake -B build-pce -G Ninja -DXSPE_MACHINE=pce -DXSPE_ENABLE_TESTING=ON
cmake --build build-pce --target kit.pce.huc6280.hle
ctest --test-dir build-pce -R '^(pce_.*|lower_pce_.*)$' --output-on-failure
```

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
