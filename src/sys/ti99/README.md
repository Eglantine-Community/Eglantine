<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Texas Instruments TI-99/4A (`src/sys/ti99`)

Texas Instruments TI-99/4A 16-bit home computer (`package :sys.ti99`): a 3.0 MHz TMS9900 CPU paired with the shared TMS9918A VDP (`src/dev/video/tms9918`), TMS9919/SN76489 PSG (`src/dev/audio/sn76489`), TMS5220 LPC-10 Speech Synthesizer (`src/dev/audio/tms5220`), 256 B 16-bit scratchpad RAM, 32 KiB expansion RAM, and TMS9901 CRU keyboard/interrupt I/O.

## Hardware Map

| Component | Description |
|---|---|
| CPU | TI TMS9900 at 3.0 MHz (`src/isa/tms9900`), workspace in scratchpad RAM (`8300h–83FFh`), Level-1 VDP VBlank IRQ via TMS9901 CRU bit 2 |
| Video | Shared TI TMS9918A VDP (`src/dev/video/tms9918`, 256×192, 16 KiB VRAM): `8800h`/`8802h` Data/Status read, `8C00h`/`8C02h` Data/Control write |
| Audio | Shared SN76489 PSG (`src/dev/audio/sn76489`, write `8400h`) + shared TMS5220 LPC-10 Speech Synthesizer (`src/dev/audio/tms5220`, status `9000h`, write `9400h`), mixed at 48 kHz |
| Memory | `0000h–1FFFh` 8 KiB Console ROM, `2000h–3FFFh` 8 KiB Low Expansion RAM, `4000h–5FFFh` 8 KiB DSR ROM, `6000h–7FFFh` 8 KiB banked Cartridge ROM, `8000h–83FFh` 256 B Scratchpad RAM (mirrored), `A000h–FFFFh` 24 KiB High Expansion RAM |
| CRU I/O | TMS9901 PSI: bit 2 VDP IRQ enable/status, bits 3–10 keyboard rows, bits 18–20 column select |
| Loader | Flat Console ROM or `"TI99"` Console + Cartridge ROM bundle |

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
cmake -B build -DXSPE_MACHINE=ti99 -DXSPE_ENABLE_TESTING=ON
ninja -C build
ctest --test-dir build -R "^(ti99_|lower_ti99_)"
```
