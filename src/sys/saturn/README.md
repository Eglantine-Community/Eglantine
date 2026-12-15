<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/saturn: Saturn

The Saturn machine built on `src/isa/sh` (model `sh2`, big-endian, routed through `XSPE_SH_BUS`).

## What is described

- **CPUs (`sched.lisp`, `loop.lisp`, `bus.lisp`):** Dual Hitachi SH-2 (SH7604) at 28.63636 MHz
  (Master + Slave SH-2; Slave started/stopped by SMPC `SSHON`/`SSHOFF`, Master/Slave FRT
  input capture doorbells at `01000000h` / `01800000h`), plus SH7604 on-chip 32/64-bit divider
  (`DIVU` at `FFFFFF00h`), free-running timer (`FRT` at `FFFFFE10h`), and 4 KiB cache-as-RAM
  scratchpad (`C0000000h`).
- **Memory map (`bus.lisp`):** 512 KiB Boot ROM (`00000000h`), 64 KiB Backup RAM (`00180000h`),
  1 MiB Low Work RAM (`00200000h`), 1 MiB High Work RAM (`06000000h`), 512 KiB SCSP Sound RAM
  (`05A00000h`), 512 KiB VDP1 VRAM + 256 KiB VDP1 Framebuffer (`05C00000h` / `05C80000h`),
  512 KiB VDP2 VRAM + 4 KiB CRAM (`05E00000h` / `05F00000h`), and cache-through mirrors via
  SH-2 address masking.
- **SCU & SMPC (`scu.lisp`):** 3-channel synchronous direct-mode SCU DMA (`05FE0000h`), SCU
  interrupt controller (`IMS`/`IST` routing VBlank-in `40h`, VBlank-out `41h`, HBlank-in `42h`,
  SMPC `47h`, DMA `4Bh`, and VDP1 `4Dh` to Master SH-2), hardware revision register (`VER=4`),
  and SMPC commands (`MSHON`, `SSHON`, `SSHOFF`, `INTBACK` controller/region/RTC).
- **VDP1 & VDP2 (`vdp.lisp`, `present.lisp`, `show.lisp`):** VDP1 command table processor
  (local coordinates, clipping, solid polygons, normal RGB555/paletted sprites, `EDSR` status
  and VDP1 draw-end IRQ) composited over VDP2 back-screen colour and NBG0 bitmap layer (256-col
  CRAM and 15-bit BGR555) with FNV-1a frame hashing.
- **Loader (`loader.lisp`):** Raw big-endian SH-2 binaries (default `06004000h`) and big-endian
  32-bit SuperH `ELF32` (`EM_SH`).

## What is not described yet

- M68EC000 sound CPU + SCSP FM/PCM audio synthesis
- SCU DSP coprocessor and indirect DMA mode
- VDP1 distorted/Gouraud quads and VDP2 RBG0/scroll tilemaps
- CD block SH-1 / disc image mounting

## Building and testing

```sh
cmake -B build-saturn -G Ninja -DXSPE_MACHINE=saturn -DXSPE_ENABLE_TESTING=ON
cmake --build build-saturn --target kit.saturn.sh2.hle
ctest --test-dir build-saturn -R '^(saturn_.*|lower_saturn_.*)$' --output-on-failure
```

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
| `--load ADDR` | 0: 06004000h | load/entry address in decimal for raw binaries |
