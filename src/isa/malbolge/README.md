# src/isa/malbolge — Malbolge and Malbolge Unshackled

One description of Malbolge ([MBSPEC], [MBREF], [ESO-MB]) and of its universal dialect Malbolge
Unshackled ([ESO-MU], [UNSHK]). Each is a model (`model/<name>.lisp`, `XSPE_MALBOLGE_MODELS`) and an
ISA of its own on the one state `MALBOLGE`, as SUBLEQ's models are. Where the rules differ, a body
uses `model-case`: the model is a constant of the build.

## The machine

Three registers, A (the accumulator), C (the code pointer, the pc) and D (the data pointer), all 0 at
the start. One memory of words for code and data. The operation at C is `(value at C + C) mod 94`,
where only a value of 33 to 126 is an operation:

| Code | Letter | Operation |
|------|--------|-----------|
| 4    | `i`    | C = [D] |
| 5    | `<`    | out A |
| 23   | `/`    | A = in |
| 39   | `*`    | A = [D] = rotate_right([D]) |
| 40   | `j`    | D = [D] |
| 62   | `p`    | A = [D] = crazy(A, [D]) |
| 68   | `o`    | nothing |
| 81   | `v`    | stop |

Every other code is a no-operation. After each operation but `v`, the value at C (C as the operation
left it) becomes its entry in the encryption table, and C and D go up by 1. The decode table, the
encryption table and the crazy op are data in `table.lisp`, with their citations. The direction of
`<` and `/` is the reference interpreter's: [MBSPEC]'s prose has the two reversed ([ESO-MB] says so).

## Models

| Model     | Word      | Memory                         | Rotation width        | I/O |
|-----------|-----------|--------------------------------|-----------------------|-----|
| `classic` | 10 trits  | 59049 words, C and D mod 3^10  | 10                    | bytes; A mod 256 out, 59048 at EOF |
| `unshack` | 3-adic, to 40 trits | sparse, to 2^36 cells | 10, then twice D's width after a `j` | Unicode; `...22` EOF, `...21` newline |

`classic` is a bounded-storage machine ([ESO-MB]). `unshack` is the universal form ([ESO-MU],
"Computational class"). Its values have no fixed width: a value is a 3-adic integer whose first trit
repeats to the left, and the memory has a cell for each such value. xspe describes it exactly for each
run whose values fit in 40 trits and whose addresses fit in 2^36 cells (`trit.lisp`, `state.lisp`).
A run that needs more stops with `+exc-limit+` and the address. That is a refusal with a name: the
static subset has no integer of unbounded width.

## Choices (where the sources leave the result open)

- classic, a value at C outside 33 to 126: `+exc-halt+`, as [MBSPEC] says ("the program is
  immediately ended"). [MBREF] loops for ever there.
- unshack, a value at C outside 33 to 126: `+exc-illegal+`. [UNSHK] hangs. *Our choice.*
- Both, the value at C after an operation outside 33 to 126 (after `i` to such a cell):
  `+exc-crypt+`. [MBREF] reads outside its table (undefined in C), [UNSHK] crashes. *Our choice.*
- Both, a source of fewer than two cells: refused (`+load-short+`). [MBREF] reads before its memory,
  [UNSHK] refuses it.
- unshack, the rotation width: 10 at the start, and after a `j` that makes D wider than half the width,
  twice D's width. The least growth that [ESO-MU] allows. [UNSHK] chooses a random policy. *Our
  choice.*
- unshack, the output of a reserved value (a value whose first trit is 1 or 2, other than `...22` and
  `...21`), or of a character after the end of the output: `+exc-io+`, as [UNSHK] stops with an error.
- unshack, the layout of the cells: address h/2 to cell `2h` or `-2h - 1` (`mb-zigzag`). Ours: [UNSHK]
  keeps a trie.

## Files

- `model.lisp`, `model/*.lisp`: the models and their properties.
- `table.lisp`: the three tables of [MBSPEC] as data, and the codes of the operations.
- `trit.lisp`: the ternary words: crazy op, rotation, width, increment, class mod 282, cell layout.
- `state.lisp`: the state, the exceptions, the cells in the wide space, the I/O calls (`malbolge-in`,
  `malbolge-out`, `malbolge-end`, which call `malbolge-input`, `malbolge-output` and
  `malbolge-output-end`, defined again by a machine).
- `sem.lisp`: the eight operations, for each model.
- `exec.lisp`: per model the loader (`M-load-begin`, `M-load-char`, `M-load-end`), `M-fetch`,
  `M-execute`, `M-decode`, `M-step`, `M-run`.
- `asm.lisp`: normalized Malbolge (the letters) to the source characters, at transpile time.

A machine reserves the wide space before it loads: `(host-wmem-reserve 39)`.

## No recompiler, no host role

Every operation writes the cell at C (the encryption), so each instruction changes its own code: a
translated block is not valid after it runs once. There is no machine yet (`src/sys`).

## Tests (tests/isa/malbolge)

- `malbolge_sem`: the tables against [ESO-MB] (the codes, the encryption of `!` and `"`, the
  characters allowed at addresses 0 and 1, the normalized cat), the crazy op against the 81 di-trits of
  [MBSPEC], the rotation, the class, the width and the increment ([ESO-MU]'s examples), the loader and
  its fill (the period of 6 that [ESO-MU] claims, checked on all of classic's memory), steps of each
  operation and each choice above, and programs: [ESO-HW]'s "Hello, world.", [ESO-MB]'s cat, and ours.
  The values that the sources do not give come from two oracles written apart for the test (not
  committed): one from the text of [MBSPEC] and [MBREF], one after [UNSHK].
- `malbolge_prog`, `lower_malbolge`: our program `jpp<v` (it writes `M`) on both models and the
  "Hello, world." on classic, evaluated and lowered to C.

## Sources

The keys are in docs/refs.md, "Malbolge": [MBSPEC], [MBREF], [ESO-MB], [ESO-MU], [UNSHK], [ESO-HW],
[HSBASE], [UCD16].
