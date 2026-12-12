<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/isa/tms9900: Texas Instruments TMS9900

The Texas Instruments TMS9900 16-bit big-endian memory-to-memory workspace-register microprocessor (`package :isa.tms9900`).

## Layout

| File | Role |
|---|---|
| `files.cmake` | Area file list (`XSPE_TMS9900`) |
| `package.lisp` | `:isa.tms9900` package and exports |
| `state.lisp` | `tms9900` struct (`WP`, `PC`, `ST`, `IDLE`, priority IRQ state), `defisa`, `defregs`, `defcontrol`, `defmem` |
| `bus.lisp` | 8/16-bit big-endian memory and 4096-bit CRU serial I/O callbacks (`tms9900-read8`/`write8`/`read16`/`write16`, `tms9900-cru-read`/`write`) |
| `exec.lisp` | Complete Formats I–IX decoder/executor: all four general addressing modes (`Rn`, `*Rn`, `@sym`/`@idx(Rn)`, `*Rn+`), dual-operand byte/word ops, shifts (`SRA`/`SRL`/`SLA`/`SRC`), `MPY`/`DIV`, `BL`/`BLWP`/`RTWP`/`XOP`/`X`, conditional jumps, `SBO`/`SBZ`/`TB`/`LDCR`/`STCR` CRU I/O, priority context-switch IRQs, `tms9900-reset`, `tms9900-irq`, `tms9900-step`, `tms9900-run` |
| `asm.lisp` | Compile-time `tms9900-assemble` helper |

## Tests

In `tests/isa/tms9900/tests.cmake`:

- `tms9900_sem`: evaluated unit tests covering workspace-in-RAM registers (`WP + 2*r`), all addressing modes including auto-increment, byte & word ALU + parity/carry/overflow flags, `MPY`/`DIV` (including overflow), `SRA`/`SRL`/`SLA`/`SRC` (including R0 dynamic count), `BL`/`BLWP`/`RTWP`/`XOP`, CRU `SBO`/`SBZ`/`TB`/`LDCR`/`STCR`, and priority interrupts.
- `lower_tms9900`: C99-lowered execution test verifying the same TMS9900 instruction and context-switch semantics compiled through `ctil`.
