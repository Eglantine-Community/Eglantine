# btil: the bootstrap of ctil

<!-- SPDX-License-Identifier: GPL-3.0-or-later -->

`src/` is ctil's C99: the reader, the evaluator, the lowering of the static subset to C99, the workers, the
pool, the run cache and the profiler ([docs/ctil.md](../../docs/ctil.md)). It moved here from
`tools/ctil/src` without a change.

ctil becomes a program in Lisp, in the static subset, part by part, as its engines are now. btil is the
compiler that builds the first ctil in Lisp, and it stays the bootstrap after that:

- `tools/ctil/CMakeLists.txt` builds btil with ctil's Lisp files (`tools/ctil/lisp/`), its engines and its
  resolutes. The CMake target `ctil` is btil's binary until ctil in Lisp passes the tests.
- A part of ctil moves to Lisp when the C that btil lowers from it gives the same output as btil's C on
  every test.
- ctil in Lisp is in `tools/ctil/src/`, package `CTIL`, which btil lowers into ctil as the engine
  `ctilcore`. The maintainer chose the order: the evaluator moves to Lisp first, and the lowering is
  then written inside it, top-down, to xcc's tree with its printer.
  - `heap.lisp` is the heap: every object in arrays, by a 32-bit handle with btil's layout (the kind and
    the index; an integer immediate with the top bit set). It has the packages and their symbols, and
    each name once in a pool, so that two names compare as integers.
  - `read.lisp` (with the numbers in `rdnum.lisp`) reads as btil's `reader.c` does, into the heap, and
    interns each symbol as it reads. `#.` waits for the evaluator.
  - `ival.lisp` has the integers that do not fit an immediate: 1024-bit two's complement on registers
    of 16 limbs, with btil's overflow refusal. The test `ctil_ival` checks each operation against the
    integers of the Lisp that runs it.
  - `print.lisp` prints an object as btil's `prin1` does (and as `princ` does), with the shortest float
    that reads back.
  - `eval.lisp` is the evaluator: a machine with an explicit stack of frames in a store, as the
    maintainer chose. It never calls itself, so that a collector can find every handle. It has btil's
    special operators, lambda lists, macros (each expansion kept by its form), the backquote, special
    bindings, and exits that run the cleanups of `unwind-protect`.
  - `evprim.lisp` has the first primitives (numbers, lists, symbols, output), with btil's names, counts
    of arguments and messages, and the entries `ev-reset` and `ev-load`.
  - `evseq.lisp` has the primitives of strings, characters, vectors, bytes and packages.
  - `evfmt.lisp` has `FORMAT` and `ERROR`, as btil's `fmt_run`.
  - The evaluator loads the prelude and `clsyms.lisp` before a file, as `ctil --eval` does.
  - Packages (`DEFPACKAGE`, `EXPORT`, `IMPORT`, `USE-PACKAGE`), and the refusal of a name that a
    second file defines again (btil's `define_once`).
  - Not yet: the other primitives (structs, hash tables, streams, floats), `~F` of a number, the
    check of a declared type, a second declaimed type of a variable, `#.` and the collector.
  - The tests `ctil_read` and `ctil_eval` compare the engine's C with `ctil --read` and `ctil --eval`:
    `ctil_read` on each file of `tests/ctil/rd/` and `tests/reader/`, `ctil_eval` on each file of
    `tests/ctil/ev/`. The tests `_ecl` do it with ECL running the Lisp.
- The second stage (ctil in Lisp, lowered by itself) must give the same C as the first: a fixed point.
