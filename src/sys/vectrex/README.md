<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/vectrex: GCE Vectrex Vector Console

Motorola MC6809 (`src/isa/m6809`) at 1.50 MHz, MOS 6522 VIA (`src/dev/io/m6522`,
`D000h`–`D7FFh`), General Instrument AY-3-8912 PSG (`src/dev/audio/ay8910`, driven
via VIA Port A and Port B `BC1`/`BDIR` strobes), DAC/integrator vector beam
engine rasterizing lit segments to a 256x320 phosphor framebuffer, 1 KiB System
RAM (`C800h`–`CFFFh`), 32 KiB Cartridge ROM (`0000h`–`7FFFh`), and optional
8 KiB executive BIOS ROM (`E000h`–`FFFFh`).

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `m6809`, `dev/io/m6522`, `dev/audio/ay8910`, `vk`/`sw` presenter |
| `files.cmake` | Load order for the machine description |
| `package.lisp` | `:sys.vectrex` package and exports |
| `sched.lisp` | 1.50 MHz 50 Hz timing (30,000 cycles/frame) and flat memory layout |
| `audio.lisp` | AY-3-8912 PSG (1.50 MHz / 8 = 187.5 kHz) resampled to 48 kHz stereo f32 |
| `vector.lisp` | DAC/integrator X/Y beam physics, ZERO/RAMP/BLANK, and 256x320 Bresenham phosphor rasterizer |
| `mem.lisp` | 64 KiB memory map, VIA-to-DAC/AY bus glue, and `m6809` bus hooks |
| `loader.lisp` | 32 KiB cartridge ROM and optional `--bios` 8 KiB executive ROM loader |
| `present.lisp`, `show.lisp` | 256x320 picture hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Power-on reset, VIA/beam/AY scheduler, and CLI entry |

## Options

The shared options are in [docs/run.md](../../../docs/run.md#options-of-every-machine).

<!-- modes -->
Modes: `hle` (the first is the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
| `--bios FILE` | none | optional 8 KiB Vectrex executive BIOS ROM (E000h-FFFFh) |

## Gaps

- Analog joystick comparator sampling (PB5), 3D Imager spinning wheel, and Light Pen CA1 capture are not described yet.

## Tests

In a `vectrex` build (`tests/sys/vectrex/tests.cmake`):

- `vectrex_dev`: VIA-to-AY-3-8912 `BC1`/`BDIR` register writes, DAC X/Y/Z multiplexing, ZERO/RAMP/BLANK vector beam integration, and VIA Timer 1 IRQ routing.
- `vectrex_low` / `lower_vectrex_low`: runs a synthetic MC6809 cartridge drawing bright diagonal vector beams via VIA DAC/MUX/RAMP/BLANK, driving AY-3-8912 audio through VIA Port A + `BC1`/`BDIR`, handling VIA Timer 1 IRQs, and verifying lit phosphor pixels, frame hash, and audio output.
- `vectrex_kit`: runs a generated cartridge ROM in the `vectrex` binary and checks `--frame-hash 1` and `--peek`.
