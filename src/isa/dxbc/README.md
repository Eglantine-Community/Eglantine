# src/isa/dxbc: DirectX Bytecode (SM 5.0 / 5.1) shader ISA

Package `ISA.DXBC`. Models Microsoft's DirectX Bytecode (`[DXBCSPEC]`,
Shader Model 5.0 and 5.1 `SHDR`/`SHEX` tokenized program format) and DXBC
containers (`RDEF`, `ISGN`, `OSGN`, `SHEX`, `STAT`), following
`src/isa/spirv/` and `src/isa/dxil/`.

## Files

| File | Role |
|---|---|
| `package.lisp` | `ISA.DXBC` package and exports |
| `gen/ops.lisp` | SM 5.0/5.1 opcode, register, swizzle, modifier encodings and instruction registry (`[DXBCSPEC]`) |
| `sem.lisp` | `defdxbc`, value model, float environment (`*dxbc-fenv*`), `dxbc-sem-lambda`, `dxbc-eval` |
| `int.lisp` | Integer arithmetic, bitwise, shifts, `ubfe`/`ibfe`/`bfi`, `bfrev`/`countbits`/`firstbit_*`, comparisons (`#xFFFFFFFF`/`0`), `movc` |
| `flt.lisp` | IEEE 754 float arithmetic, `mad`, `dot2`/`3`/`4`, math (`sqrt`/`rsq`/`rcp`/`exp`/`log`/`sincos`), roundings, comparisons, conversions |
| `mem.lisp` | Structured/raw buffer loads/stores (`ld_structured`, `store_structured`, `ld_raw`, `store_raw`), atomics, `sync` |
| `ctrl.lisp` | Structured control flow (`if`/`else`/`endif`, `loop`/`endloop`, `break`/`breakc`, `continue`/`continuec`, `ret`/`retc`) and shader declarations (`dcl_*`) |
| `cost.lisp` | `dxbc-op-class`, `dxbc-op-cost`, `dxbc-op-cost-units` on `*cost-gpu*` |
| `emit.lisp` | Static-Lisp SM 5.0/5.1 `SHDR`/`SHEX` token-stream decoder and DXBC container emitter |

## Translators and SAT proofs

- `src/isel/dxbc.lisp`: DXBC host layer (`:dxbc-scalar`, `:dxbc-int`, `dxbc-float-host`, `dxbc-emit-plan`)
- `src/isel/spvdxbc.lisp`: SPIR-V -> DXBC matcher, SAT proofs (`prove-same`), and DXBC container translator
- `src/isel/grvop.lisp`: DXBC as a guest of grv: each operation covered by grv's kinds, proved by SAT; `src/isel/grvspv.lisp` lowers the graph to SPIR-V

## Tests (`tests/isa/dxbc`, `tests/isel`)

- `dxbc_sem`: opcode tables, register/swizzle encodings, semantics, scalar/vector evaluation, cost model
- `dxbc_ctrl`: structured control flow (`if`/`else`/`endif`, `loop`/`endloop`, `break*`, `continue*`, `ret*`) and all `dcl_*` declaration semantics and costs
- `dxbc_emit` / `dxbc_emit_val`: static-Lisp token-stream decode + DXBC container emission, validated with `d3dcompiler_47.dll` (`D3DDisassemble`) and `fxc.exe`
- `isel_spvdxbc` / `isel_spvdxbc_val`: SPIR-V -> DXBC tile matching, SAT proofs, validated DXBC translation
- `isel_dxbcspv` / `isel_dxbcspv_val`: DXBC -> grv plans, each proved by SAT, and the graph's SPIR-V module, validated
