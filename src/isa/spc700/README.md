<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/isa/spc700: Sony SPC700

The Sony SPC700 8-bit audio CPU / S-SMP core (`package :isa.spc700`), covering the complete 256-opcode instruction set.

## Layout

| File | Role |
|---|---|
| `files.cmake` | Area file list (`XSPE_SPC700`) |
| `package.lisp` | `:isa.spc700` package and exports |
| `state.lisp` | `spc700` struct (`A`, `X`, `Y`, `SP`, `PSW` `NVPBHIZC`, `PC`, `stopped`, `cycles`), `defisa`, `defregs`, `defcontrol`, `defmem` |
| `bus.lisp` | 16-bit little-endian `spc700-bus` (`spc700-bus-read8` / `spc700-bus-write8`, redefined by machines) |
| `alu.lisp` | Stack, direct-page `P` helpers, 8-bit ALU (`OR`/`AND`/`EOR`/`CMP`/`ADC`/`SBC`), shifts/rotates, `DAA`/`DAS`, `XCN`, 16-bit `YA` (`ADDW`/`SUBW`/`CMPW`/`INCW`/`DECW`), hardware `MUL YA` and 9-step silicon `DIV YA,X` |
| `exec.lisp` | Full 256-opcode (`00h`–`FFh`) interpreter including `SET1`/`CLR1`/`BBS`/`BBC`/`TSET1`/`TCLR1`/13-bit `OR1`/`AND1`/`EOR1`/`MOV1`/`NOT1`, `TCALL`/`PCALL`/`CBNE`/`DBNZ`, `spc700-reset`, `spc700-step`, `spc700-run` |
| `asm.lisp` | Compile-time `spc700-assemble` helper |

## Tests

In `tests/isa/spc700/tests.cmake`:

- `spc700_sem`: evaluated unit tests covering 8/16-bit ALU & flags, `P` direct-page toggle, `MUL YA`, `DIV YA,X` (normal & overflow), `DAA`/`DAS`/`XCN`, `SET1`/`CLR1`/`BBS`/`BBC`/`TSET1`/`TCLR1`, 13-bit carry bit ops (`MOV1`/`OR1`/`AND1`/`EOR1`/`NOT1`), `MOV (X)+`, `CBNE`/`DBNZ`, `TCALL`/`PCALL`/`CALL`/`RET`/`BRK`/`RETI`.
- `lower_spc700`: C99-lowered execution test verifying the same instruction semantics compiled through `ctil`.
