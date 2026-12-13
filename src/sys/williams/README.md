<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/williams: Williams 1st-Generation MC6809 Arcade Board

Motorola MC6809 (`src/isa/m6809`) at 1.00 MHz, dual Motorola MC6821 PIAs
(`src/dev/io/m6821`, `C804h`–`C807h` and `C80Ch`–`C80Fh`), 304x256 4-bpp
column-major bitmap framebuffer (`0000h`–`97FFh`, 48 KiB RAM total), 16-entry
`BBGGGRRR` palette RAM (`C000h`–`C00Fh`), SC2 hardware DMA blitter
(`CA00h`–`CA07h`), scanline counter (`CB00h`), watchdog (`CBFFh`), 1 KiB CMOS
RAM (`CC00h`–`CFFFh`), PIA0 Port B sound trigger DAC, and banked ROM loader.

## Layout

| File | Role |
|---|---|
| `machine.cmake` | Selects `m6809`, `dev/io/m6821`, `vk`/`sw` presenter |
| `files.cmake` | Load order for the machine description |
| `package.lisp` | `:sys.williams` package and exports |
| `sched.lisp` | 1.00 MHz timing (64 cycles/line, 262 lines/frame) and flat memory layout |
| `audio.lisp` | PIA0 Port B 6-bit sound command tone/DAC output (48 kHz stereo f32) |
| `video.lisp` | 16-entry `BBGGGRRR` palette, 304x256 4-bpp column-major scanout, and SC2 DMA blitter |
| `mem.lisp` | 64 KiB memory map, ROM banking (`C900h`), dual MC6821 PIAs, watchdog, and `m6809` bus hooks |
| `loader.lisp` | 12 KiB program ROM (`D000h`–`FFFFh`) / 48 KiB banked ROM bundle loader |
| `present.lisp`, `show.lisp` | 304x256 picture hashing and presenter hook |
| `loop.lisp`, `main.lisp` | Power-on reset, scanline/PIA IRQ loop, and CLI entry |

## Options

The shared options are in [docs/run.md](../../../docs/run.md#options-of-every-machine).

<!-- modes -->
Modes: `hle` (the first is the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |

## Gaps

- Separate 6808 sound CPU board with CVSD speech decoder and SC1 blitter XOR-4 width/height quirk are not described yet.

## Tests

In a `williams` build (`tests/sys/williams/tests.cmake`):

- `williams_dev`: `BBGGGRRR` palette expansion, SC2 DMA blitter (solid fill, transparent foreground copy, shifted copy), dual MC6821 PIA edge IRQs, and watchdog kick counter.
- `williams_low` / `lower_williams_low`: runs a synthetic MC6809 ROM programming palette RAM, triggering a solid DMA blit and sprite DMA blit, writing a PIA0 Port B sound command, kicking the watchdog, handling VBlank PIA0 CB1 IRQs, and verifying pixels, frame hash, and audio output.
- `williams_kit`: runs a generated ROM in the `williams` binary and checks `--frame-hash 1` and `--peek`.
