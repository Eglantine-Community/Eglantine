# src/isa/cuda: CUDA / PTX compound ISA

Package `ISA.CUDA`. Models NVIDIA CUDA's Parallel Thread Execution ISA (`[PTXISA]`,
version 9.5) and CUDA's compound graphics/compute role in `xspe`, following
`src/isa/spirv/`.

## Compound ISA combinations

CUDA is a compound ISA: it provides both a shader/compute ISA (PTX) and compute-emulated
ROPs (`rop.lisp`) on core's abstract graphics state (`src/core/gfx/gfx.lisp`). Supported
`XSPE_GPU` combinations:

| `XSPE_GPU` | `XSPE_GPU_ISAS` | Shaders | ROPs | Present |
|---|---|---|---|---|
| `vk-cuda` | `spirv vk cuda` | SPIR-V + CUDA | Hardware (Vulkan) | Vulkan |
| `cuda` | `cuda` | CUDA | Emulated (CUDA) | CUDA |
| `vk-cuda-rop` | `vk cuda` | CUDA | Emulated (CUDA) | Vulkan |

## Files

| File | Role |
|---|---|
| `package.lisp` | `ISA.CUDA` package and exports |
| `grammar.lisp` | PTX instructions, state spaces, comparisons and rounding modifiers (`[PTXISA]`) |
| `sem.lisp` | `defcuda`, value model, float environment (`*cuda-fenv*`), `cuda-sem-lambda`, `cuda-eval` |
| `int.lisp` | Integer arithmetic, bitwise, PTX clamping shifts, bitfields, comparisons, predicates, `selp`, conversions |
| `flt.lisp` | IEEE 754 float arithmetic, `.approx` math/transcendentals, rounding, ordered/unordered comparisons, conversions |
| `mem.lisp` | State-space loads/stores (`.global`, `.shared`, `.local`, `.const`, `.param`), atomics, barriers |
| `rop.lisp` | Compound ISA combination registry (`*cuda-combinations*`) and Emulated ROPs semantics (depth, stencil, logic-op, colour mask) |
| `cost.lisp` | `cuda-op-class`, `cuda-op-cost`, `cuda-op-cost-units` on `*cost-gpu*` |
| `emit.lisp` | Static-Lisp PTX text module builder (`cuda-module`, `cuda-emit-*`, `cuda-finish`) |

## Translators and SAT proofs

- `src/isel/cuda.lisp`: CUDA host layer (`:cuda-int`, `:cuda-scalar`, `cuda-float-host`, `cuda-op-lambda`)
- `src/isel/grvcuda.lisp`: grv's minimal CUDA/PTX back end: each grv kind's plan on PTX's forms proved (`:cuda-grv`), straight-line compute graphs (binding 0, constant addresses) as PTX modules; control flow, dynamic addresses and constant buffers wait for a machine that draws with CUDA
- `src/isel/grvop.lisp`: CUDA/PTX, SPIR-V and SM89 as guests of grv: each operation covered by grv's kinds, proved by SAT; `src/isel/grvspv.lisp` lowers to SPIR-V and `src/isel/grvcuda.lisp` lowers to PTX

## Tests (`tests/isa/cuda`, `tests/isel`)

- `cuda_sem`: grammar, semantics, vector/scalar evaluation, compound combinations, emulated ROPs, cost, PTX emitter
- `isel_grvcuda`: grvcuda's straight-line PTX modules and what it refuses by name
- `isel_spvcuda`: SPIR-V -> grv plans (each proved by SAT) and the graph's PTX module (`grvcuda.lisp`)
- `isel_sm89cuda`: SM89 -> grv plans (each proved by SAT) and the graph's PTX module (`grvcuda.lisp`)
- `isel_cudaspv`: CUDA -> grv plans, each proved by SAT, and the graph's SPIR-V module
