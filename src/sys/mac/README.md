<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/mac: Macintosh hardware family

`src/sys/mac/` groups Macintosh hardware boards across CPU generations under the 2-level
`src/sys/<family>/<board>/` layout ([docs/machines.md](../../../docs/machines.md#directory-layout-and-os-layers)).

## Boards

| Board | `XSPE_MACHINE` | Guest CPU | Status |
|---|---|---|---|
| [quadra800](quadra800/README.md) | `mac/quadra800` (short alias `quadra800`) | MC68040 (`src/isa/m68k`, model `m68040`) | Active: 8 MiB DRAM, ROM overlay, DAFB 1/8/16/32bpp video & RAMDAC CLUT, dual 6522 VIA1/VIA2 |

## Planned sibling boards

Future Macintosh hardware generations live beside `quadra800/` here and compose with OS layers under
[src/os/](../../os/README.md) (such as [src/os/darwin/](../../os/darwin/README.md)):

- **PowerPC Macintosh (`powermac`):** `src/isa/ppc` with Open Firmware.
- **Intel x86-64 Macintosh (`x86`):** `src/isa/x86` with EFI and Mach-O/Darwin.
- **Apple Silicon Macintosh (`silicon`):** `src/isa/a64`, `src/isa/agx`, `src/isa/mtl`/`src/isa/air`,
  AIC/DART/DCP/AGX hardware, and shared Darwin OS/HLE.
