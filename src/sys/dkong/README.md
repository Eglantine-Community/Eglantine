<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# TKG4 Dual-CPU Arcade Board (`src/sys/dkong`)

Classic 1981 dual-CPU portrait arcade hardware (`package :sys.dkong`): a 3.072 MHz Zilog Z80 main processor paired with an Intel 8035 MCS-48 sound microcontroller, Intel 8255A PPI, 224×256 tilemap + 128-sprite video generator with RGB colour PROM, and an 8-bit R-2R sound DAC.

## Hardware Map

| Component | Description |
|---|---|
| Main CPU | Zilog Z80 at 3.072 MHz (`src/isa/z80`), VBlank NMI at scanline 240 (`7D84h` enable) |
| Sound MCU | Intel 8035 (`src/isa/mcs48`, 64 B internal RAM, 6 MHz XTAL = 400 kHz machine clock), `/INT` & `BUS` latch from Z80, `P1` 8-bit DAC output |
| PPI | Intel 8255A (`src/dev/io/i8255`) mapped at `7800h–7803h` |
| Z80 Memory | `0000h–3FFFh` 16 KiB Program ROM, `6000h–6FFFh` 4 KiB Work RAM, `7000h–73FFh` 1 KiB Sprite OAM (128 × 4 B), `7400h–77FFh` 1 KiB Tile VRAM (32 × 32) |
| Z80 I/O | `7C00h` P1/Sound latch, `7C80h` P2/Sound bank, `7D00h–7D07h` Coin/Start & discrete sound + 8035 `/INT`/`T0`, `7D80h–7D87h` DIPs, Flip, NMI enable, Palette bank |
| Video | 224×256 portrait (visible 28×32 of 32×32 8×8 2-bpp tiles + 128 16×16 2-bpp sprites) through 256-entry RGB colour PROM |
| Loader | Flat Z80 ROM (up to 16 KiB) or `"DKG4"` bundle (`Z80 ROM` + `8035 ROM` + `Tile CHR` + `Sprite CHR` + `Palette PROM`) |

## Build and Tests

```sh
cmake -B build -DXSPE_MACHINE=dkong -DXSPE_ENABLE_TESTING=ON
ninja -C build
ctest --test-dir build -R "^(dkong_|lower_dkong_)"
```

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
