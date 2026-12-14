<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# x86meas

An x86-64 cost model measured on the building CPU. ucas's tables (`tools/costgen`) have the cores that someone
transcribed. A newer core (Zen 5 when this was written) has no rows there. x86meas measures the latency and the
reciprocal throughput of each cost class (`src/isa/x86/cost/xclass.lisp`) on this CPU. It then writes a model
with those figures, on the rows of a base model.

It lists no instruction by hand. The forms of each class come from the description (`x86-form-class`), and
their bytes come from the emitter (`x86-emit`). `x86meas.lisp` gives the rules: which forms it measures, the
latency chain, the throughput block and what stays the base model's.

## Use

```sh
cmake -B build -DXSPE_X86MEAS_NAME=znver5 -DXSPE_X86MEAS_BASE=znver4 \
      "-DXSPE_X86MEAS_DOC=AMD Zen 5: ..." -DXSPE_X86MEAS_CPU=15
ninja -C build x86meas        # writes src/isa/x86/cost/znver5.lisp
```

The target is in `CMakeLists.txt`, so a tree without tests (`XSPE_ENABLE_TESTING` off) has it too. It loads
the build's x86-64 files and the base model's. Then add the core's `-march` name to `cmake/costauto.cmake` and `tests/core/costauto.cmake`, and the model to
`docs/cost.md`. The test `cost_regen` leaves out a model that x86meas wrote.

## Steps

`x86meas.cmake` runs them, for the target and for the test `x86meas` (`tests/isa/x86/tests.cmake`):

1. `ctil --set x86meas=gen` writes `bench.c`: for each form, a latency chain and a throughput block of its
   bytes, as assembly functions.
2. The C compiler builds `bench.c` with `harness.c`.
3. `harness [--cpu N]` runs each form in a child process, on one thread, and prints
   `(class width "form" latency throughput)` in core cycles. A form that the core refuses is named, and the
   others go on. Three runs take less than one second.
4. `ctil --set x86meas=model` writes the model: the median of each class and width, in place of the base
   model's figures.

## Limits

- The uops, the ports and the core's widths (dispatch, ROB) stay the base model's. A timing does not give them.
- Classes that need memory, a branch target or a wait (`*xm-unmeasured*`) stay the base model's.
- A form that reads and writes the flags gets no throughput: the flags would chain it.
- A form whose destination has another type than all its sources (`vmovd r32, xmm`) gets no latency.
- The description's access of an operand is checked against the body. VCOMISD's first operand is `:w`, and the
  body writes only the flags. ROL r/m8, 1's operand is `:w`, and the body reads it (the SDM: `r, w`). These
  are gaps in the description.
