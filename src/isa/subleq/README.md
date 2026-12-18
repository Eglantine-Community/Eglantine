# src/isa/subleq — SUBLEQ, the one-instruction computer

One description of SUBLEQ ([ESO-SUBLEQ], [MK2011]) and its relative SUBNEG.
Each variant is a model (`model/<name>.lisp`, `XSPE_SUBLEQ_MODELS`) and an ISA
of its own on the one state `SUBLEQ`, as the PDP-11's models are. The pair
name is `sq` (`XSPE_PAIR_NAME_subleq`).

## The instruction

`A B C`, three cells: `Mem[B] = Mem[B] - Mem[A]`; if the result is `<= 0`, go
to `C`, else to the next instruction. A cell is a two's complement integer of
the model's width, and an address is a cell's index. C is read before
`Mem[B]` is written ([MZSQ]). A jump to a negative address halts the program:
the next step stops with `+exc-halt+` and the pc kept. An operand outside the
memory (and not the I/O address) is an address error, raised before anything
is written.

## Models

| Model    | Cells  | Memory        | I/O    | Branch   | Source |
|----------|--------|---------------|--------|----------|--------|
| `sq32`   | 32-bit | 2^24 cells    | `:mk`  | `<= 0`   | [MK2011], [SQRUN]'s `int` |
| `sq8`    | 8-bit  | 128 cells     | `:mk`  | `<= 0`   | [MK2011] |
| `sq16`   | 16-bit | 32768 cells   | `:mk`  | `<= 0`   | [MK2011] |
| `sq64`   | 64-bit | 2^24 cells    | `:mk`  | `<= 0`   | [MK2011]; the host role's cells |
| `eso32`  | 32-bit | 2^24 cells    | `:eso` | `<= 0`   | [ESO-SUBLEQ], [ESO-SUBLEQPY] |
| `sn32`   | 32-bit | 2^24 cells    | `:mk`  | `< 0`    | SUBNEG, [OISC-WP] |

- `:mk` ([MK2011] section 2): `A = -1` reads a byte of the input into
  `Mem[B]` (-1 at the end of the input: *our choice*), `B = -1` writes the low
  byte of `Mem[A]`, and neither branches. `A = B = -1` copies a byte from the
  input to the output ([SQRUN]).
- `:eso` ([ESO-SUBLEQPY]): `B = -1` writes `Mem[A]` and branches to `C` (the
  result counts as 0). There is no input.

The memory sizes of `sq32`, `sq64`, `eso32` and `sn32` are *our choice*:
[SQRUN]'s memory grows without a bound. Cells of unbounded size are not a
model. "A B" (C the next instruction) and "A" (B = A) are the assembler's
notation, not models. RSSB, SUBLEQ2 and SUBNEG4 have another state or another
shape: not described.

## The word for the decoder

The decoder's word is A and B, two cells, A in the low bits (`"b:W a:W"`). C is
the third cell, which the body reads. It is not in the word: three 64-bit cells
are 192 bits, and ctil's integers at run time stop at 128.

## Files

- `model.lisp`, `model/*.lisp`: the models and their properties.
- `state.lisp`: the state, the memory (cell N at byte `+sq-base+ + N * W/8`
  of the flat memory), the exceptions, the I/O calls (`subleq-in`,
  `subleq-out`, which call `subleq-input` and `subleq-output`, defined again
  by a machine).
- `sem.lisp`: the instruction, for each model.
- `exec.lisp`: per model `M-fetch`, `M-execute`, `M-decode`, `M-step`,
  `M-run`.
- `idiom.lisp`: the idioms (clear, add, move, jump, the product loop, the
  count loop), each done in one go where it applies: `M-idiom`,
  `M-run-idioms`, the same results and instruction counts as `M-run`.
- `asm.lisp`: an assembler of forms, an assembler of Mazonka's text ([SQASM]
  syntax), the reader of [SQRUN]'s number files, and a disassembler.

## No recompiler

src/rec is not used: its guests fetch an instruction word of at most 64
bits at the pc and translate blocks that stay valid until their memory is
written. A SUBLEQ instruction is three cells (192 bits on sq64), and every
instruction writes a cell that may be code: a program changes its own
operands all the time (an indirect access is made that way, [MK2011] 4.2).
The idioms (idiom.lisp) take the place of a translation where it pays: the
loops, done in one go.

## As a host

src/isel/aot.lisp and src/isel/sq.lisp lower the C bitcode (tools/xcc's
output) to cells for sq64; src/sys/subleq runs them (tests/isel/sq,
tests/sys/subleq/tests.cmake).

## Tests (tests/isa/subleq)

- `subleq_sem`: the step of every model on sample states, the values worked
  out by hand from the definitions.
- `subleq_asm`: the decoder's words, random round trips, the fetch; the
  assemblers against [MZSQ]'s and [ESO-SUBLEQ]'s cells; the disassembler
  read back.
- `subleq_prog`, `lower_subleq`: [ESO-SUBLEQ]'s "Hello, world!" and programs of
  ours on every model, evaluated and lowered to C.
- `subleq_idiom`: the step rule from the definsn, by SAT (isel's symexec and
  prover), for every A and B; each idiom derived from it over linear forms
  mod 2^W, proved where it is claimed and refuted where it is not (the loops
  and the jump under SUBNEG); runs with and without the idioms.

## Sources

The keys are in docs/refs.md, "SUBLEQ": [ESO-SUBLEQ], [ESO-SUBLEQPY],
[MK2011], [MZSQ], [SQRUN], [SQASM], [OISC-WP].
