<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Galaxian-Class Z80 Arcade Hardware (`src/sys/galaxian`)

Classic 1979 Z80 starfield/tilemap arcade hardware (`package :sys.galaxian`): a 3.072 MHz Zilog Z80, hardware 17-bit LFSR scrolling colour starfield, per-column vertically scrolled 32×32 2-bpp tilemap, 8 hardware 16×16 sprites, 8 bullets/missiles, 32-entry `BBGGGRRR` colour PROM, and shared `dev/audio/ay8910` PSG sound extension.

## Hardware Map

| Component | Description |
|---|---|
| CPU | Zilog Z80 at 3.072 MHz (`src/isa/z80`), VBlank NMI at scanline 240 (`7001h` enable) |
| Memory | `0000h–3FFFh` 16 KiB Program ROM, `4000h–47FFh` 2 KiB Work RAM, `5000h–53FFh` 1 KiB Tile VRAM, `5800h–583Fh` 32-column Scroll/Attr RAM, `5840h–585Fh` 8 × 4 B Sprites, `5860h–587Fh` 8 Bullets |
| I/O & Audio | `6000h` P1/Coin, `6800h` P2/Start & discrete triggers, `7000h` DIPs, `7001h` NMI enable, `7004h` Starfield enable, `7800h` Watchdog/Pitch, `8000h–8003h` AY-3-8910 PSG (`src/dev/audio/ay8910`) |
| Video | 224×256 portrait: LFSR colour starfield + 28×32 visible column-scrolled 8×8 2-bpp tiles + 8 16×16 sprites + 8 bullets through 32-entry `BBGGGRRR` palette PROM |
| Loader | Flat Z80 ROM (up to 16 KiB) or `"GALX"` bundle (`Z80 ROM` + `Tile CHR` + `Sprite CHR` + `Palette PROM`) |

## Build and Tests

```sh
cmake -B build -DXSPE_MACHINE=galaxian -DXSPE_ENABLE_TESTING=ON
ninja -C build
ctest --test-dir build -R "^(galaxian_|lower_galaxian_)"
```

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
