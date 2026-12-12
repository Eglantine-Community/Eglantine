# src/isa/bf — brainfuck

One description of brainfuck ([BF2], [ESO-BF]): a tape of cells, a data pointer and eight commands.
Each variant is a model (`model/<name>.lisp`, `XSPE_BF_MODELS`) and an ISA of its own on the one state
`BF`, as SUBLEQ's models are.

## The commands

| Byte | Command |
|------|---------|
| `>`  | the pointer up by 1 |
| `<`  | the pointer down by 1 |
| `+`  | the cell under the pointer up by 1, modulo 2^cell |
| `-`  | the cell under the pointer down by 1, modulo 2^cell |
| `.`  | the low 8 bits of the cell out |
| `,`  | a byte in, into the cell; at the end of the input, the model's rule |
| `[`  | when the cell is 0, to the command after the matching `]` |
| `]`  | when the cell is not 0, to the command after the matching `[` |

Every other byte is a comment ([ESO-BF]). The pc is a byte's index in the program, and the program ends
at its last byte (`+exc-halt+`). The matching bracket is a table that the loader makes from the
program by the nesting of its brackets (`exec.lisp`). A program whose brackets do not nest is refused
(`+load-unbalanced+`).

## Models

| Model   | Cell    | Cells | End of input | Source |
|---------|---------|-------|--------------|--------|
| `mul93` | 8 bits  | 30000 | cell kept    | Müller's compiler, [ESO-BF] |
| `bf8z`  | 8 bits  | 30000 | 0            | [ESO-BF], "Many implementations return 0" |
| `bf8m`  | 8 bits  | 30000 | -1 (255)     | [ESO-BF]; Müller's interpreter used C's EOF |
| `bf32`  | 32 bits | 30000 | 0            | [ESO-BF], "8bit or 32bit cells with 30000 cells"; the EOF rule is *our choice* |
| `bfi93` | 8 bits  | 101   | -1 (255)     | Müller's interpreter, [BF2]'s bfi.c: the pointer from 0 to 100; the program ends at a byte 0 or of 128 and up |

All five are in the default list, `mul93` first (the maintainer chose that, answer (d)). Each model has
the property `:load-end` too: `:all`, or `:nul-or-high` for `bfi93` (`model.lisp`).

[ESO-BF] says that Müller's interpreter allowed 100 cells. Its source checks `p>100`, so cell 100 is
usable too: `bfi93` has 101 cells, as the source does. The interpreter's `#` (a debug print with a
second argument) is a comment here, and its run-time "UNBALANCED BRACKETS" is the loader's refusal.

## Choices (where the sources leave the result open)

- A move of the pointer left of cell 0 or right of the last cell: `+exc-address+` with the cell
  index. [ESO-BF]: "Negative memory addresses should NOT be assumed to exist". The maintainer chose
  this (answer (a)); `bfi93`'s source stops there too ("RANGE ERROR").
- `.` of a cell wider than 8 bits: its low 8 bits. *Our choice.*
- `]`: to the command after the matching `[`, not to the `[` itself. The two give the same state; ours
  is one step less.
- A program of unbalanced brackets: refused by the loader. *Our choice.*
- The program: at most 1 MiB (`+bf-code-max+`). *Our choice.*

## Memory

In core's flat memory: the program at `+bf-code+`, the bracket table at `+bf-match+` (a u32 for each
bracket), the loader's stack at `+bf-stack+`, the tape at `+bf-tape+` (cell N at N * cell/8,
little-endian).

## Files

- `model.lisp`, `model/*.lisp`: the models and their properties.
- `state.lisp`: the state, the memory map, the exceptions, the I/O calls (`bf-in`, `bf-out`, which
  call `bf-input` and `bf-output`, defined again by a machine).
- `sem.lisp`: the eight commands, for each model.
- `exec.lisp`: per model the loader (`M-load-begin`, `M-load-byte`, `M-load-end`), `M-execute`,
  `M-decode`, `M-step`, `M-run`, `M-cell`.

## Tests (tests/isa/bf)

- `bf_sem`: on each model, each command on sample states (the wrap at the width, the pointer at both
  ends, a comment, a loop skipped and a loop run, the end of the input, a program cut by a byte 0 or
  200), [ESO-BF]'s Hello World, its
  program that prints the cell width ("8 bit cells", "32 bit cells") and its cat for the model's end of
  input; the bracket table against a scan by the definition of a match; five unbalanced programs.
- `bf_prog`, `lower_bf`: the Hello World and our program for the end of input, on each model,
  evaluated and lowered to C.

## Sources

The keys are in docs/refs.md, "brainfuck": [BF2], [ESO-BF].
