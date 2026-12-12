# Google TPU v1 (`ISA.TPU`)

The first Tensor Processing Unit ([TPU-V1], 2015): a coprocessor on PCIe with a 256x256 matrix of 8-bit
MACs. Its instructions are CISC, about a dozen, sent by the host. [TPU-V1] section 2 gives what the five
key instructions do. This package describes them as semantics, on the model `tpu-v1`.

| File | What |
|------|------|
| `state.lisp` | the model (the sizes of [TPU-V1] as properties), the Weight FIFO, the memories, the faults |
| `sem.lisp` | Read_Host_Memory, Read_Weights, MatrixMultiply, Activate, Write_Host_Memory; sync, nop, halt |

The model `tpu-v1`: `:n` 256 (the matrix), `:acc-rows` 4096 (Accumulators of 256 32-bit elements),
`:ub-bytes` 24 MiB (the Unified Buffer), `:fifo` 4 (tiles in the Weight FIFO), `:wm-bytes` 8 GiB (the
Weight Memory).

## Refused

| Name | What | Why |
|------|------|-----|
| `:no-public-encoding` | the instruction words, so the guest's decoder, and the whole host role | [TPU-V1] gives only the size of MatrixMultiply (12 bytes) and the sizes of three of its fields. The bit layout, the opcodes and the flags are not published. Each instruction is a function of its operands. |
| `:convolve` | Convolve | Its shape (the "2 dimensions" of its length) is not given. |
| `:sixteen-bit` | the 8x16 and 16x16 modes of the Matrix Unit | The layout of a 16-bit value in the UB is not given. |
| `:nonlinear`, `:pooling` | Sigmoid, tanh and the other functions, pooling | Their precision and their tables are not given. |
| `:unnamed-rules` | set configuration, interrupt host, debug-tag, the alternate host reads and writes | [TPU-V1] only names them. |

## Our choices

[TPU-V1] gives no rule for these. `sem.lisp` marks each:

- MatrixMultiply removes the tile at the head of the Weight FIFO. A tile is 256 rows of 256 bytes: row i
  holds the weights from input i.
- The MatrixMultiply flags: bit 0 adds to the Accumulators, bit 1 signed inputs, bit 2 signed weights.
  A sum wraps to 32 bits.
- Activate: the function (0 the identity, 1 ReLU), an arithmetic shift right, and saturation to 8 bits
  (flags bit 0: signed). [TPU-V1] says that the values are quantized to 8 bits, but not how.
- The memories are regions of core's wide space of 2^36 bytes.
- The instructions run in order, each to its end, so a sync has nothing to wait for. [TPU-V1]'s pipeline
  and its "delay slot" are timing, which this description leaves out.

## As a host

Refused, `:no-public-encoding`: a host needs the encoder of its instruction words, and the tiles of
fixed-width instructions. Neither exists for the TPU. `tests/isa/tpu/prog.lisp` is our program of two
layers for the guest.
