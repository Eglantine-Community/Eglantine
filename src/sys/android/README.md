<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/android: Android hardware family

`src/sys/android/` groups Android target boards across architectures and form factors under the
2-level `src/sys/<family>/<board>/` layout
([docs/machines.md](../../../docs/machines.md#directory-layout-and-os-layers)). All Android boards
compose declaratively with the ISA-parametric OS/HLE layer in
[src/os/android](../../os/android/README.md) (`set(XSPE_MACHINE_OS android)`).

## Boards

| Board | `XSPE_MACHINE` | Guest CPU | Status |
|---|---|---|---|
| [arm64](arm64/README.md) | `android/arm64` (short alias `arm64`) | AArch64 EL0 (`src/isa/a64`, model `el0`) | Active: HLE target with 39-bit space, bionic `TPIDR_EL0` TLS, ELF64/`ET_DYN` loader, Linux SVC & bionic hooks |

## Planned sibling boards

Future Android hardware targets live beside `arm64/` here and share `src/os/android/`:

- **Phone SoC boards (LLE):** Snapdragon 865 / Adreno 650, Exynos 990 / Mali-G77, and newer SoCs
  with EL1–EL3, MMU, GIC, and hardware GPU models.
- **Other Android ABIs & form factors:** `arm32` (`armeabi-v7a`), `x86_64` / Chromebooks, `mips`,
  and `riscv64`.
