<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/coleco: ColecoVision

Zilog Z80 (`src/isa/z80`) at 3.579545 MHz, Texas Instruments TMS9918A VDP (`src/dev/video/tms9918`,
ports `A0h`–`BFh`, VBlank wired to Z80 NMI), Texas Instruments SN76489 PSG (`src/dev/audio/sn76489`,
ports `E0h`–`FFh`), 1 KiB Work RAM mirrored across `6000h`–`7FFFh`, dual-mode joystick/keypad
controllers (`80h`/`C0h` mode select, `E0h`–`FFh` read), optional 8 KiB BIOS ROM, and 32 KiB
cartridge loader (`55h AAh` / `AAh 55h` header).

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `z80`, shared `dev/video/tms9918`, `dev/audio/sn76489`, `vk`/`sw` presenter |
| `files.cmake` | Load order for the machine description |
| `package.lisp` | `:sys.coleco` package and exports |
| `sched.lisp` | NTSC 3.579545 MHz timing (228 T-states/line, 262 lines/frame) and guest memory layout |
| `audio.lisp` | SN76489 PSG resampled to 48 kHz stereo f32 blocks |
| `mem.lisp` | 1 KiB mirrored RAM, controller mux, TMS9918A NMI wiring, and Z80 bus hooks |
| `cart.lisp` | Cartridge ROM loader (`55h AAh` header) and optional `--bios` loader |
| `present.lisp`, `show.lisp` | 256x192 picture hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Power-on reset, stub BIOS NMI/RST trampoline, NTSC scanline loop, and CLI entry |

## Options

The shared options are in [docs/run.md](../../../docs/run.md#options-of-every-machine).

<!-- modes -->
Modes: `hle` (the first is the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
| `--bios FILE` | none | optional 8 KiB ColecoVision BIOS ROM |

## Gaps

- Super Game Module (32 KiB RAM + AY-3-8910), Roller Controller / Super Action spinners, and bankswitched MegaCarts (>32 KiB) are not described yet.

## Tests

In a `coleco` build (`tests/sys/coleco/tests.cmake`):

- `coleco_dev`: 1 KiB RAM mirroring across `6000h`–`7FFFh`, controller joystick/keypad mode switching, TMS9918A Graphics II + VBlank NMI delivery, and SN76489 tone synthesis.
- `coleco_low` / `lower_coleco_low`: boots a synthetic `55h AAh` Z80 cartridge that renders Graphics II patterns and a sprite, handles VBlank NMI at `8021h` to animate the sprite across frames, plays an SN76489 tone, and verifies deterministic 256x192 pixels, frame hash, and non-zero audio.
- `coleco_kit`: runs a generated `.col` cartridge in the `coleco` binary and checks `--frame-hash 1` and `--peek`.
