# src/isa/dxil: DXIL (DirectX Intermediate Language) shader ISA

Package `ISA.DXIL`. Models Microsoft's DirectX Intermediate Language (`[DXILSPEC]`,
Shader Model 6.0+) and its LLVM 3.7 IR / bitcode primitives (`[LLVM37BC]`),
following `src/isa/spirv/` and `src/isa/cuda/`.

## Files

| File | Role |
|---|---|
| `package.lisp` | `ISA.DXIL` package and exports |
| `gen/ops.lisp` | LLVM 3.7 bitcode constants and DXIL `dx.op.*` opcode tables (`[DXILSPEC]`, `[LLVM37BC]`) |
| `sem.lisp` | `defdxil`, value model, float environment (`*dxil-fenv*`), `dxil-sem-lambda`, `dxil-eval` |
| `int.lisp` | Integer arithmetic, bitwise, LLVM shifts, `ubfe`/`ibfe`/`bfi`, `bfrev`/`countbits`/`firstbit*`, `icmp.*`, `select`, casts |
| `flt.lisp` | IEEE 754 float arithmetic, `fmad`/`fma`, math (`sqrt`/`rsqrt`/`exp`/`log`/`sin`/`cos`), roundings, `fcmp.*` (including `false`/`true`), quad derivatives (`derivx`/`derivy`), conversions |
| `mem.lisp` | Buffer loads/stores (`bufferload`, `bufferstore`), constant buffers (`cbufferloadlegacy`), stage I/O (`loadinput`, `storeoutput`), resource handles (`createhandle`), textures (`sample*`, `textureload`, `texturegather*`, `getdimensions`), `discard`, system values (`threadid`, `groupid`, `threadidingroup`, `flatthreadid`), atomics (`atomic.*`), barriers (`barrier`) |
| `cost.lisp` | `dxil-op-class`, `dxil-op-cost`, `dxil-op-cost-units` on `*cost-gpu*` |
| `emit.lisp` | Static-Lisp LLVM 3.7 bitcode + DXBC container emitter (`dxil-module`, `dxil-emit-*`, `dxil-finish`), including wave operations, f16 conversions and out-of-line helper functions. Compute modules emit SM6.6 handle/resource metadata with a 32-lane `WaveSize` (metadata and PSV0) by default; `dxil-set-wave-size` 0 omits `WaveSize` for devices whose maximum wave is narrower (D3D12 WARP) |

## Translators and SAT proofs

- `src/isel/dxil.lisp`: DXIL host layer (`:dxil-scalar`, `:dxil-gpu`, `dxil-scalar-float-host`, `dxil-gpu-float-host`, `dxil-emit-plan`)
- `src/isel/grvop.lisp`: DXIL and SPIR-V as guests of grv: each operation covered by grv's kinds, proved by SAT; `src/isel/grvspv.lisp` lowers the graph to SPIR-V, `src/isel/grvdxil.lisp` to DXIL
- `src/isel/mxdx12comp.lisp`: SM86 compute custom emitters and entry/finish hooks (`S2R`/`S2UR`, shared memory through the `u1` UAV, barriers, `LDSM`/`MOVM`/`SHFL`/`HMMA`, texture and global-memory operations)

## Tests (`tests/isa/dxil`, `tests/isel`)

- `dxil_sem`: opcode tables, semantics, scalar/vector evaluation, cost model
- `dxil_emit` / `dxil_emit_val`: static-Lisp bitcode + DXBC container emission, validated with `dxil.dll` / `dxc.exe`
- `isel_spvdxil` / `isel_spvdxil_val`: SPIR-V -> grv plans, each proved by SAT, and the graph's DXBC/DXIL container (`src/isel/grvdxil.lisp`), validated
- `isel_dxilspv` / `isel_dxilspv_val`: DXIL -> grv plans, each proved by SAT, and the graph's SPIR-V module, validated
