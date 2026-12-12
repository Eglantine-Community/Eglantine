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
  - `ival.lisp` has the integers that do not fit an immediate: 512-bit two's complement on registers
    of 16 limbs, with btil's overflow refusal. The test `ctil_ival` checks each operation against the
    integers of the Lisp that runs it.
  - `print.lisp` prints an object as btil's `prin1` does, with the shortest float that reads back.
  - The evaluator comes next: a machine with an explicit stack in the heap, so that the collector
    finds every handle, as the maintainer chose.
  - The test `ctil_read` compares the reader and the printer, as the engine's C, with `ctil --read` on
    each file of `tests/ctil/rd/` and `tests/reader/`; `ctil_read_ecl` does it with ECL running the Lisp.
- The second stage (ctil in Lisp, lowered by itself) must give the same C as the first: a fixed point.
