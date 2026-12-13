<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# CAVE 1st-Generation Arcade Board (`src/sys/cave`)

CAVE 1st-Generation 68000 arcade hardware (`package :sys.cave`): a 16 MHz Motorola 68000 paired with the shared Yamaha YM2413 OPLL 9-channel FM synthesizer (`src/dev/audio/ym2413`), OKI MSM6295 4-channel ADPCM voice chip (`src/dev/audio/msm6295`), 320×240 3-layer scrolling tilemaps, 256 hardware 16×16 sprites, and 16384-entry RGB555 palette RAM.

## Hardware Map

| Component | Description |
|---|---|
| Main CPU | Motorola 68000 at 16 MHz (`src/isa/m68k`, model `m68000`), Level-1 VBlank autovector IRQ at line 240 |
| Sound Chips | Shared Yamaha YM2413 OPLL FM (`src/dev/audio/ym2413`, `500001h`/`500003h`) + OKI MSM6295 ADPCM (`src/dev/audio/msm6295`, `500005h`), mixed at 48 kHz |
| 68000 Memory | `000000h–0FFFFFh` 1 MiB Program ROM, `100000h–10FFFFh` 64 KiB Work RAM, `200000h–207FFFh` 32 KiB RGB555 Palette RAM, `300000h–30BFFFh` 3-layer Tilemap RAM, `380000h–38001Fh` Scroll/Control regs, `400000h–400FFFh` Sprite RAM, `500001h–500005h` YM2413/MSM6295, `600000h–60000Fh` JAMMA inputs |
| Video | 320×240: 3 scrolling 64×64 8×8 4-bpp tilemap layers + 256 16×16 4-bpp sprites + 16384-colour RGB555 palette |
| Loader | Flat big-endian 68000 P-ROM or `"CAVE"` multi-ROM bundle (`68K ROM` + `Tile GFX` + `Sprite GFX` + `ADPCM ROM`) |

## Options

The shared options are in [docs/run.md](../../../docs/run.md#options-of-every-machine).

<!-- modes -->
Modes: `hle` (the first is the default; `-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |

## Build and Tests

```sh
cmake -B build -DXSPE_MACHINE=cave -DXSPE_ENABLE_TESTING=ON
ninja -C build
ctest --test-dir build -R "^(cave_|lower_cave_)"
```
