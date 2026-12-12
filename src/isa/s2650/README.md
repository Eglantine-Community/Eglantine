<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/isa/s2650: Signetics 2650

The Signetics 2650 8-bit microprocessor (`package :isa.s2650`), used in the Emerson Arcadia 2001, Interton VC 4000, Elektor TV Games Computer, and Zaccaria arcade boards.

## Layout

| File | Role |
|---|---|
| `files.cmake` | Area file list (`XSPE_S2650`) |
| `package.lisp` | `:isa.s2650` package and exports |
| `state.lisp` | `s2650` struct (`R0`, banked `R1`–`R3`, `PSU`, `PSL`, 15-bit paged `PC`, 8-level `RAS`, `HALT`/IRQ), `defisa`, `defregs`, `defcontrol`, `defmem` |
| `bus.lisp` | 15-bit memory, CTRL/DATA/extended I/O, and Sense/Flag pin callbacks |
| `exec.lisp` | Complete 2650 opcode decoder/executor: register, immediate, relative, absolute, auto-inc/dec indexed and indirect addressing, `LOD`/`STR`/`ADD`/`SUB`/`AND`/`IOR`/`EOR`/`COM`/`RRL`/`RRR`/`DAR`/`TMI`, `BCT`/`BCF`/`BRN`/`BIR`/`BDR`/`BST`/`BSF`/`BSN`/`ZBRR`/`ZBSR`/`BXA`/`BSXA`/`RETC`/`RETE`, `PPSU`/`PPSL`/`CPSU`/`CPSL`/`TPSU`/`TPSL`/`LPSU`/`LPSL`/`SPSU`/`SPSL`, `REDD`/`REDC`/`REDE`/`WRTD`/`WRTC`/`WRTE`, and vectored IRQ |
| `asm.lisp` | Compile-time `s2650-assemble` helper |

## Tests

In `tests/isa/s2650/tests.cmake`:

- `s2650_sem`: evaluated unit tests covering banked `R1`–`R3` (`RS` flag), relative/absolute/indexed/indirect addressing, `WC` carry arithmetic and `DAR`, `COM` signed vs unsigned comparison, 8/9-bit `RRL`/`RRR`, `TMI`, `BDRR`/`BIRR` loops, `BSTR`/`BSTA`/`RETC`/`RETE` 8-level stack, `BXA`, `ZBRR`, I/O ports, and vectored IRQ.
- `lower_s2650`: C99-lowered execution test verifying the same Signetics 2650 semantics compiled through `ctil`.
