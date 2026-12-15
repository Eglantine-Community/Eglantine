<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Magnavox Odyssey 2 / Philips Videopac G7000 (`src/sys/odyssey2`)

Magnavox Odyssey 2 / Philips Videopac G7000 home console (`package :sys.odyssey2`): an Intel 8048 MCS-48 microcontroller paired with the Intel 8244/8245 Video & Sound Display Controller (VDC), 128 B external RAM, membrane keyboard matrix, and 2/4/8 KiB banked cartridge ROMs.

## Hardware Map

| Component | Description |
|---|---|
| CPU | Intel 8048 (`src/isa/mcs48`, 64 B internal RAM, 5.37 MHz XTAL = 358 kHz machine clock) |
| Video & Sound | Intel 8244/8245 VDC (`MOVX` when `P1.3 = 0`): 160×200 framebuffer, 9×8 programmable grid, 12 foreground characters + 4 quad groups (built-in 64-glyph 8×7 ROM), 4 8×8 sprites (`00h–0Fh` / `80h–9Fh`), 24-bit shift-register sound (`A7h–AAh`) at 983/3933 Hz |
| External RAM | 128 B static RAM (`MOVX` `00h–7Fh` when `P1.4 = 0`) |
| Ports | `P1[1:0]` ROM bank, `P1.2` keyboard scan, `P1.3` `/VDC_CS`, `P1.4` `/RAM_CS`; `P2` keyboard row/col; `T1` VBlank sync; `/INT` (`003h`) VBlank IRQ |
| Loader | 2/4/8 KiB flat cartridge ROM (mapped at `0400h` with built-in reset/IRQ trampoline) or `"O2RM"` BIOS+cart image |

## Build and Tests

```sh
cmake -B build -DXSPE_MACHINE=odyssey2 -DXSPE_ENABLE_TESTING=ON
ninja -C build
ctest --test-dir build -R "^(odyssey2_|lower_odyssey2_)"
```

<!-- modes -->
Modes: `hle` (`-DXSPE_MODE`).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--frame-hash N` | 0: never | print a hash of the screen every N frames |
