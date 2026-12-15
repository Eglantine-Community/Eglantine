<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/pacman: Namco Z80 Arcade Board

Classic 1980 Namco Z80 224×288 portrait arcade hardware (`XSPE_MACHINE=pacman`, package `:sys.pacman`).

## Architecture

| Subsystem | Implementation |
|---|---|
| CPU | Zilog Z80 at 3.072 MHz (`src/isa/z80`), 192 T-states/line, 264 lines/frame (~60.6 Hz), IM 2 VBlank IRQ vector latched via `OUT (00h), A` |
| Video | 224×288 portrait raster (`video.lisp`): 28×36 8×8 2-bpp tilemap with hardware top/bottom/column VRAM addressing (`4000h–43FFh` tiles, `4400h–47FFh` palettes), 8 hardware 16×16 2-bpp sprites (`4FF0h–4FFFh` tile/flip/palette + `5060h–506Fh` X/Y coordinates), 32-entry `BBGGGRRR` colour PROM and 64×4 palette lookup PROM |
| Audio | Shared Namco 3-voice 4-bit wavetable sound generator (`src/dev/audio/namcowsg`, mapped at `5040h–505Fh`, enabled by `5001h`), 96 kHz resampled to 48 kHz stereo `f32` |
| Memory & I/O | 16 KiB Program ROM (`0000h–3FFFh`), 1 KiB Video RAM (`4000h–43FFh`), 1 KiB Color RAM (`4400h–47FFh`), 1 KiB Work/Sprite RAM (`4C00h–4FFFh`), active-low joystick/coin/start/DIP ports (`5000h`, `5040h`, `5080h`), IRQ enable (`5000h`), flip screen (`5003h`), watchdog (`50C0h`) |
| Loader | `PACM` bundle (Program ROM + 4 KiB tile ROM + 4 KiB sprite ROM + optional colour/palette/wave PROMs) or raw 16 KiB Z80 Program ROM with built-in default patterns & PROMs |

## Tests

In `tests/sys/pacman/tests.cmake`:
- `pacman_dev`: hardware VRAM mapping, 2-bpp tile & 16×16 sprite rendering, colour PROM decoding, WSG register routing, IM 2 vector latch
- `pacman_low` / `lower_pacman_low`: Z80 program writing tiles, sprites, Namco WSG melody, and servicing IM 2 VBlank IRQs
- `pacman_mkrom` / `pacman_kit`: end-to-end executable kit run checking deterministic 224×288 frame hash and Work RAM peek

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
