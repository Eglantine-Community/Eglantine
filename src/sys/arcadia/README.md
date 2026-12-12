<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Emerson Arcadia 2001 (`src/sys/arcadia`)

Emerson Arcadia 2001 home console (`package :sys.arcadia`): a Signetics 2650 CPU at 895 kHz (`src/isa/s2650`) paired with the Signetics 2637 Universal Video Interface (UVI) 128×208 8-colour tile/UDG/sprite renderer and 3-channel tone/noise audio generator.

## Hardware Map

| Component | Description |
|---|---|
| CPU | Signetics 2650 at 894.9 kHz (`src/isa/s2650`), VBlank wired to PSU Sense pin and VRLE interrupt vector `0003h` |
| Video | Signetics 2637 UVI (`uvi.lisp`, 128×208, 8 colours): 16×13 / 16×26 tilemaps (`1800h–18CFh`, `1A00h–1ACFh`), built-in 8×8 character set + 8 user-definable 8×8 glyphs (`1980h–19BFh`), 4 hardware 8×8 sprites (`18F0h–18F7h`) with collision detection |
| Audio | Signetics 2637 UVI 3-channel audio (`audio.lisp`): dual programmable tone dividers (`18FAh`/`18FCh`) + 15-bit LFSR noise (`18FBh`), 48 kHz stereo mixer |
| Memory | `0000h–0FFFh` 4 KiB Cart ROM Bank 0, `1800h–1AFFh` UVI Screen/UDG/Scratchpad RAM & registers, `2000h–2FFFh` 4 KiB Cart ROM Bank 1 |
| Loader | Flat 4 KiB / 8 KiB cartridge ROM image |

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
cmake -B build -DXSPE_MACHINE=arcadia -DXSPE_ENABLE_TESTING=ON
ninja -C build
ctest --test-dir build -R "^(arcadia_|lower_arcadia_)"
```
