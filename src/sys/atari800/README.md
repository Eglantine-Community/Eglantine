<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/atari800: Atari 800 Home Computer

MOS 6502 (`src/isa/m6502`, model `mos6502`, cycle-by-cycle `XSPE_M6502_BUS`) at
1.79 MHz, Atari POKEY (`src/dev/audio/pokey`, `D200h`–`D2FFh`: 4-channel poly-counter
audio, `RANDOM` LFSR, timer IRQs and keyboard), Motorola MC6821 PIA
(`src/dev/io/m6821`, `D300h`–`D3FFh`: joystick ports), ANTIC Display List DMA
(`D400h`–`D4FFh`, Modes 2/D/E/F, LMS, JVB, VBI NMI) + GTIA 128-colour NTSC
palette (`D000h`–`D0FFh`, 320x192 scanout), 48 KiB RAM, and `.XEX` / cartridge
ROM loader.

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `m6502` (`mos6502`), `dev/audio/pokey`, `dev/io/m6821`, `vk`/`sw` presenter |
| `files.cmake` | Load order for the machine description |
| `package.lisp` | `:sys.atari800` package and exports |
| `sched.lisp` | NTSC 1.79 MHz timing (114 cycles/line, 262 lines/frame) and flat memory layout |
| `audio.lisp` | POKEY 4-channel audio resampled to 48 kHz stereo f32 blocks |
| `antic.lisp` | ANTIC Display List interpreter (Modes 2/D/E/F) and GTIA 128-colour 320x192 renderer |
| `mem.lisp` | 64 KiB memory map, GTIA/POKEY/PIA/ANTIC decode, and 6502 bus hooks |
| `loader.lisp` | Atari DOS `.XEX` segmented binary, 8/16 KiB cartridge ROM, and optional `--os` loader |
| `present.lisp`, `show.lisp` | 320x192 picture hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Power-on reset, cycle-accurate POKEY/ANTIC/VBI loop, and CLI entry |

## Options

The shared options are in [docs/run.md](../../../docs/run.md#options-of-every-machine).

<!-- modes -->
Modes: `hle` (the first is the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
| `--os FILE` | none | optional 10 KiB Atari 800 OS ROM (D800h-FFFFh) |

## Gaps

- Player/Missile graphics overlay (PMBASE), per-scanline Display List Interrupts (DLI), and SIO serial floppy bus are not described yet.

## Tests

In an `atari800` build (`tests/sys/atari800/tests.cmake`):

- `atari800_dev`: GTIA 128-colour palette, ANTIC Display List Modes E & F rendering, POKEY `RANDOM` & Timer 1 IRQ, and MC6821 PIA I/O.
- `atari800_low` / `lower_atari800_low`: runs a synthetic 6502 `.XEX` building an ANTIC Mode E display list + GTIA colours, generating POKEY tone audio, handling ANTIC VBI NMIs and POKEY Timer 1 IRQs, and verifying pixels, frame hash, and audio output.
- `atari800_kit`: runs a generated `.XEX` in the `atari800` binary and checks `--frame-hash 1` and `--peek`.
