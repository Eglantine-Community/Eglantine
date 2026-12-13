<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/sg1000: SG-1000 / SC-3000 8-Bit System

Zilog Z80 (`src/isa/z80`) at 3.579545 MHz, Texas Instruments TMS9918A VDP (`src/dev/video/tms9918`,
ports `BEh`/`BFh`, VBlank IRQ), Texas Instruments SN76489 PSG (`src/dev/audio/sn76489`, ports
`40h`–`7Fh`), Intel 8255A PPI (`src/dev/io/i8255`, ports `DCh`–`DFh`, dual active-low joysticks),
1 KiB Work RAM (`C000h`–`C3FFh`, mirrored across `C000h`–`FFFFh`), and up to 48 KiB cartridge
ROM loader.

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `z80`, shared `dev/video/tms9918`, `dev/audio/sn76489`, `dev/io/i8255`, `vk`/`sw` presenter |
| `files.cmake` | Load order for the machine description |
| `package.lisp` | `:sys.sg1000` package and exports |
| `sched.lisp` | NTSC 3.579545 MHz timing (228 T-states/line, 262 lines/frame) and guest memory layout |
| `audio.lisp` | SN76489 PSG resampled to 48 kHz stereo f32 blocks |
| `mem.lisp` | Cartridge ROM, 1 KiB mirrored Work RAM, and Z80 I/O decode |
| `cart.lisp` | 8–48 KiB cartridge ROM loader |
| `present.lisp`, `show.lisp` | 256x192 picture hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Power-on reset, NTSC scanline/VBlank loop, and CLI entry |

## Options

The shared options are in [docs/run.md](../../../docs/run.md#options-of-every-machine).

<!-- modes -->
Modes: `hle` (the first is the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |

## Gaps

- SC-3000 keyboard matrix scanning, 8 KiB expansion RAM cartridges and Dahjee/Taiwan RAM mappers are not described yet.

## Tests

In an `sg1000` build (`tests/sys/sg1000/tests.cmake`):

- `sg1000_dev`: 1 KiB mirrored RAM, TMS9918A VRAM/VBlank IRQ, SN76489 tone output, and i8255 joystick readback on port `DCh`.
- `sg1000_low` / `lower_sg1000_low`: boots a synthetic Z80 cartridge rendering TMS9918A tiles and sprites, handling VBlank IM 1 IRQs, playing SN76489 audio, and verifying deterministic 256x192 pixels, frame hash, and audio output.
- `sg1000_kit`: runs a generated `.sg` cartridge in the `sg1000` binary and checks `--frame-hash 1` and `--peek`.
