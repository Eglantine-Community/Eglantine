<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/segas16: Sega System 16B Arcade Board

Dual-CPU 16-bit arcade board pairing a 10 MHz Motorola 68000 and 4 MHz Z80 sound processor with a Yamaha YM2151 OPM FM synthesizer and dual-plane scrolling tilemap / hardware sprite video ASIC (`XSPE_MACHINE=segas16`, package `:sys.segas16`).

## Architecture

| Subsystem | Implementation |
|---|---|
| Main CPU | Motorola 68000 at 10 MHz (`src/isa/m68k`, model `m68000`, `XSPE_M68K_BUS`), Level 4 autovector VBlank IRQ |
| Sound CPU | Zilog Z80 at 4 MHz (`src/isa/z80`), 2 KiB sound RAM (`F800h–FFFFh`), woken via NMI on 68000 sound latch write (`C40001h`) |
| Audio | Shared Yamaha YM2151 OPM 8-ch 4-op stereo FM (`src/dev/audio/ym2151`, Z80 `4000h/4001h`), 48 kHz stereo `f32` |
| Video | 320×224 raster (`video.lisp`): 64 KiB Tile RAM (`400000h–40FFFFh`, dual BG & FG 64×32 scrolling tilemaps with H/V scroll regs at `40FF80h–40FF9Fh`), 4 KiB Sprite RAM (`440000h–440FFFh`), 4 KiB 15-bit `sBGR555` Palette RAM (`840000h–840FFFh`) |
| Memory & I/O | Up to 4 MiB 68k Program ROM (`000000h–3FFFFFh`), 64 KiB 68k Work RAM (`FF0000h–FFFFFFh`), active-low JAMMA inputs & sound latch (`C40000h–C400FFh`) |
| Loader | `S16B` bundle (68k ROM + Z80 sound ROM + tile ROM + sprite ROM) or raw 68000 Program ROM |

## Tests

In `tests/sys/segas16/tests.cmake`:
- `segas16_dev`: System 16B 15-bit palette decoding, dual BG/FG scroll planes, sprite rendering, 68k-to-Z80 sound latch & YM2151 wiring
- `segas16_low` / `lower_segas16_low`: dual-CPU 68000 + Z80 bundle drawing BG/FG tiles + sprites, handling Level 4 VBlank IRQs and triggering YM2151 FM notes via Z80 NMI
- `segas16_mkrom` / `segas16_kit`: executable kit check verifying deterministic 320×224 frame hash and 68000 Work RAM peek

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
