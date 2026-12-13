<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/msx1: MSX1 Home Computer

Zilog Z80 (`src/isa/z80`) at 3.579545 MHz, Texas Instruments TMS9918A VDP (`src/dev/video/tms9918`,
ports `98h`/`99h`, VBlank IRQ), General Instrument AY-3-8910 PSG (`src/dev/audio/ay8910`, ports
`A0h`–`A2h`, 3-channel audio + joystick ports), Intel 8255A PPI (`src/dev/io/i8255`, ports
`A8h`–`ABh`, 4x16 KiB primary slot banking, keyboard matrix, key-click), 64 KiB Main RAM,
optional 32 KiB BIOS ROM, and `AB`-header cartridge loader.

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `z80`, shared `dev/video/tms9918`, `dev/audio/ay8910`, `dev/io/i8255`, `vk`/`sw` presenter |
| `files.cmake` | Load order for the machine description |
| `package.lisp` | `:sys.msx1` package and exports |
| `sched.lisp` | NTSC 3.579545 MHz timing (228 T-states/line, 262 lines/frame) and guest memory layout |
| `audio.lisp` | AY-3-8910 + PPI key-click mixed to 48 kHz stereo f32 blocks |
| `mem.lisp` | Primary slot banking (Slot 0 BIOS, Slot 1 Cart, Slot 3 RAM) and Z80 I/O decode |
| `cart.lisp` | 8–64 KiB cartridge loader (`AB` header auto-detection) and optional `--bios` loader |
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
| `--bios FILE` | none | optional 32 KiB MSX1 BIOS ROM |

## Gaps

- Secondary sub-slots, mega-ROM mappers (Konami SCC, ASCII8/16), cassette interface, and floppy disk controller are not described yet.

## Tests

In an `msx1` build (`tests/sys/msx1/tests.cmake`):

- `msx1_dev`: primary slot switching via i8255 Port A, TMS9918A VRAM/register/mode rendering & VBlank IRQ, AY-3-8910 tone synthesis & joystick Port A readback.
- `msx1_low` / `lower_msx1_low`: boots a synthetic Z80 `AB`-header cartridge that draws Graphics I tiles and sprites via TMS9918A, handles VBlank IM 1 IRQs, plays AY-3-8910 tone audio, and verifies deterministic 256x192 pixels, frame hash, and non-zero audio output.
- `msx1_kit`: runs a generated `.rom` cartridge in the `msx1` binary and checks `--frame-hash 1` and `--peek`.
