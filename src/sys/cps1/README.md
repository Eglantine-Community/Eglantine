<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/cps1: CPS-1 16-Bit Arcade Board

Motorola 68000 (`src/isa/m68k`, model `m68000`, `XSPE_M68K_BUS`) at 10.00 MHz, Zilog Z80
sound CPU (`src/isa/z80`) at 4.00 MHz, Yamaha YM2151 OPM 8-channel 4-operator stereo FM
(`src/dev/audio/ym2151`, Z80 `F000h`/`F001h` + Z80 IRQ), OKI MSM6295 4-channel 4-bit ADPCM
(`src/dev/audio/msm6295`, Z80 `F002h`), CPS-A/B 384x224 custom PPU (Scroll 1 8x8, Scroll 2 16x16,
Scroll 3 32x32, 16x16 OBJ sprites with flip/block chaining, 12-bit+brightness palette, and
16x16 hardware multiplier), 192 KiB GFX RAM, 64 KiB 68000 Work RAM, JAMMA inputs, and
`CPS1` bundle / raw 68000 P-ROM loader.

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `m68k` (`m68000`), `z80`, shared `dev/audio/ym2151`, `dev/audio/msm6295`, `vk`/`sw` presenter |
| `files.cmake` | Load order for the machine description |
| `package.lisp` | `:sys.cps1` package and exports |
| `sched.lisp` | 20 MHz master clock, dual-CPU state, event scheduler, and flat memory layout |
| `audio.lisp` | YM2151 stereo FM + OKI MSM6295 ADPCM mixed to 48 kHz stereo f32 blocks |
| `z80bus.lisp` | Z80 banked Sound ROM, 2 KiB RAM, YM2151/MSM6295 MMIO, and 68k sound latches |
| `ppu.lisp` | CPS-A/B 384x224 Scroll 1/2/3 & OBJ compositor, 12-bit+brightness palette, VBlank IRQ |
| `mem.lisp` | 68000 24-bit memory map, CPS-A/B registers, multiplier, JAMMA inputs, and bus hooks |
| `loader.lisp` | Tagged `CPS1` bundle (68k/Z80/GFX/ADPCM) and raw 68000 P-ROM loader |
| `present.lisp`, `show.lisp` | 384x224 picture hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Power-on reset, dual-CPU frame loop, and CLI entry |

## Options

The shared options are in [docs/run.md](../../../docs/run.md#options-of-every-machine).

<!-- modes -->
Modes: `hle` (the first is the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |

## Gaps

- Per-board CPS-B register address remappings, QSound DSP variants (CPS-1.5), rowscroll distortion, and starfield layers are not described yet.

## Tests

In a `cps1` build (`tests/sys/cps1/tests.cmake`):

- `cps1_dev`: CPS-A/B registers & 16x16 hardware multiplier, 192 KiB GFX RAM & palette decoding, Scroll1/OBJ rendering, and 68k-to-Z80 sound latch / YM2151 / MSM6295 wiring.
- `cps1_low` / `lower_cps1_low`: runs a synthetic dual-CPU 68000 + Z80 bundle that draws Scroll1 tiles and an OBJ sprite via CPS-A/B, handles 68000 Level 2 VBlank IRQs, sends a sound command to the Z80 which drives YM2151 FM and OKI MSM6295 ADPCM, and verifies deterministic 384x224 pixels, frame hash, and audio output.
- `cps1_kit`: runs a generated `.cps1` bundle in the `cps1` binary and checks `--frame-hash 1` and `--peek`.
