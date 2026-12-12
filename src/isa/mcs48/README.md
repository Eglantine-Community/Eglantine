<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/isa/mcs48: Intel MCS-48 (8048 / 8049 / 8035 / 8039)

The Intel MCS-48 8-bit single-chip microcontroller family (`package :isa.mcs48`), covering the 8048/8035 (64 B internal RAM) and 8049/8039 (128 B internal RAM) variants.

## Layout

| File | Role |
|---|---|
| `files.cmake` | Area file list (`XSPE_MCS48`) |
| `package.lisp` | `:isa.mcs48` package and exports |
| `state.lisp` | `mcs48` struct (`A`, `PSW`, `F1`, `PC`, `DBF`, 256 B internal RAM with 8-level stack and two `R0`–`R7` banks, 8-bit timer/prescaler, `T0`/`T1`/`IRQ`, `BUS`/`P1`/`P2` latches), `defisa`, `defregs`, `defcontrol`, `defmem` |
| `bus.lisp` | Harvard bus callbacks (`mcs48-rom-read8`, `mcs48-xram-read8`, `mcs48-xram-write8`, `mcs48-io-read8`, `mcs48-io-write8`, redefined by machines) |
| `exec.lisp` | Complete MCS-48 opcode decode, register-bank & indirect `@R0`/`@R1` ops, `DA A`, `MOVP`/`MOVP3`/`JMPP`, `MOVX`, `INS`/`OUTL`/`ANL`/`ORL` port & `MOVD`/`ANLD`/`ORLD` expander ops, 8-bit timer/counter with prescaler and overflow/external IRQs (`003h`/`007h`), `RET`/`RETR`, `mcs48-reset`, `mcs48-step`, `mcs48-run` |
| `asm.lisp` | Compile-time `mcs48-assemble` helper |

## Tests

In `tests/isa/mcs48/tests.cmake`:

- `mcs48_sem`: evaluated unit tests covering ALU & `DA A`, register bank switching (`SEL RB0`/`RB1`), indirect `@R0`/`@R1` & `XCH`/`XCHD`, `MOVP`/`MOVP3`/`JMPP`, `MOVX`, `BUS`/`P1`/`P2`/`P4`–`P7` I/O, `T0`/`T1`/`F0`/`F1`/`JBn`/`DJNZ` branches, 8-level stack & `SEL MB0`/`MB1`, 8-bit timer overflow IRQ (`007h`), external `/INT` (`003h`) and `RETR`.
- `lower_mcs48`: C99-lowered execution test verifying the same instruction, timer and interrupt semantics compiled through `ctil`.
