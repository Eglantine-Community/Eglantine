<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Toaplan 1 Arcade Board (`src/sys/toaplan1`)

Toaplan 1 dual-CPU arcade hardware (`package :sys.toaplan1`): a 10 MHz Motorola 68000 paired with a Zilog Z80 sound CPU, shared Yamaha YM2151 OPM 8-channel 4-operator FM synthesizer (`src/dev/audio/ym2151`), 320×240 4-layer scrolling tilemaps, 128 hardware 16×16 sprites, and 1024-entry RGB555 palette RAM.

## Hardware Map

| Component | Description |
|---|---|
| Main CPU | Motorola 68000 at 10 MHz (`src/isa/m68k`, model `m68000`), Level-4 VBlank autovector IRQ at line 240 |
| Sound CPU | Zilog Z80 (`src/isa/z80`), 2 KiB shared RAM (`8000h–87FFh`), YM2151 OPM at `C000h–C001h` with Timer IRQ |
| Sound Chip | Shared Yamaha YM2151 OPM (`src/dev/audio/ym2151`), 48 kHz stereo mixer |
| 68000 Memory | `000000h–07FFFFh` 512 KiB Program ROM, `080000h–08FFFFh` 64 KiB Work RAM, `0C0000h–0C07FFh` 2 KiB RGB555 Palette RAM, `100000h–10FFFFh` 4-layer Tilemap RAM, `140000h–1407FFh` 2 KiB Sprite RAM, `180000h–18001Fh` Scroll/Control regs, `1C0000h–1C07FFh` Shared Sound RAM, `1E0000h–1E000Fh` JAMMA inputs |
| Video | 320×240: 4 scrolling 64×64 8×8 4-bpp tilemap layers + 128 16×16 4-bpp sprites + 1024-colour RGB555 palette |
| Loader | Flat big-endian 68000 P-ROM or `"TP1!"` multi-ROM bundle (`68K ROM` + `Z80 ROM` + `Tile GFX` + `Sprite GFX`) |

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
cmake -B build -DXSPE_MACHINE=toaplan1 -DXSPE_ENABLE_TESTING=ON
ninja -C build
ctest --test-dir build -R "^(toaplan1_|lower_toaplan1_)"
```
