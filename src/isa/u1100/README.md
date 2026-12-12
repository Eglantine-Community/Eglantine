# UNIVAC 1100 (`ISA.U1100`)

The UNIVAC 1100 series: 36-bit words, one's complement, a subtractive adder. Two models, each its own ISA
on one state: the 1107 ([U1107]) and the 1108 ([U1108-R1]). [U1108-R1] calls the 1108 the "program
compatible successor" of the 1107.

| File | What |
|------|------|
| `model.lisp`, `model/` | the models: `u1108` (18-bit addresses, `:u1108`), `u1107` (16-bit addresses, `:u1107`) |
| `state.lisp` | the 128 control registers, P, the PSR's designators, main storage, the exceptions |
| `ops.lisp` | the one's complement adder, the address (index, increment, indirect chain), the j field, the products, the divides, the shifts |
| `sem.lisp` | the table of codes, each with its body and the models that have it |
| `exec.lisp` | per model: the executor, the decoder, the step (with EX), the run |
| `enc.lisp` | the host role: per model the run-time encoders, the times, the refused tiles |

## The table: written by hand

The table comes from [U1108-R1] Appendix E and [U1107] Appendix A. The OCR of both tables is too poor
for a generator: it reads "3:2" for 32 and "01" for DI. There is no other source of the table in a form
that a program can read. `tests/isa/u1100/sem.lisp` checks the bodies against the manuals' worked
examples (74 checks).

## Refused

Each refused part stops with its exception, P at the instruction.

| Name | What | Why |
|------|------|-----|
| `:float` | 076, the floating point | [U1107] and [U1108-R1] print different residues for one pair of inputs (FLSB and FAN). The examples are not checked. |
| `:io` | 075, the channels | No channel or device is described. |
| `:guard` | PAIJ, SCN, LPS, LSL, III, ALRM, EDC, DDC, SIL, LCR, LLA, TS | No guard mode, SLR or second CPU is described. |
| `:refused` | the searches (062 to 067, 071-00 to 07), BT (022) | The sources read do not give R1 and Xm after a find or a transfer. |
| `:refused` | the 1107's WAIT (072-00), LMLR (072-11), SFSH (073-06), IXJP (070), 042, 043 | Their full rules are not in the pages read. SFSH has the same code as the 1108's LSC, with another meaning. |
| bank relocation | the 1108's BI, BD, BS bases and the SLR | Addresses are absolute, as with D7 = 1. |

## Choices

- The PSR slot holds D0 to D8 at bits 0 to 8 and QW at bit 17: our layout. [U1108-R1] Fig. 9-1 has D8
  to D0 at bits 35 to 27. LPS and the interrupts, which read the PSR as a word, are refused.
- Main storage word w is the 8 bytes at 8w of core's memory.
- The minor codes (071 to 077) read the whole word: j is a part of their code.
- DSF puts its quotient in A+1 *(unverified)*. DF's remainder is the dividend modulo 2|U| *(unverified:
  the worked example has an even DI quotient)*.
- JK, HKJ: no jump key is set (no console is described). HJ stops with P at U *(unverified)*.
- AAIJ is a jump: no interrupt is described.

## As a host

- `enc.lisp` gives the run-time encoders (`U1108-ENC/LA` and so on) from the same encodings. They refuse
  a field that is too wide. `tests/isa/u1100/prog.lisp` writes our program with them: the code is the
  same as the assembled words, and each model gives the same F(30).
- The times of [U1108-R1] Appendix E and [U1107] Appendix A are in `enc.lisp` (`u1100-insn-time`).
- Refused: the tiles, with the reason `:operand-path`. Each operand goes through the index increment, the
  indirect chain and the j field, and its register address through the PSR's D6. Symexec sees one call,
  not a value.

## The 2200

The Unisys 2200 series is a skeleton: `model/u2200.lisp`. The maintainer will get a reference for it
later. The model is not in `XSPE_U1100_MODELS` by default, and a build that names it stops with the
reason. Its comment lists what the description needs: Basic Mode, Extended Mode as a mode of the model,
the models of the series, and the parts to refuse until described. A secondary source ([WP-2200]) says
that Basic Mode keeps the instructions of the 1108 *(unverified)*.
