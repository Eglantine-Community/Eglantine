# src/isa/gcn: AMD GCN (gfx7)

Package `ISA.GCN`. The shader ISA of the PS4's GPU (Liverpool: Graphics
Core Next, Sea Islands / gfx7), a guest of the PS4 (`XSPE_GUESTS x86 gcn`).
Its formats and opcodes are not written by hand: `tools/gcngen` (C99, run
only with `-DXSPE_REGEN=ON`) reads chapter 13, "Microcode Formats", of AMD's
*Sea Islands Series Instruction Set Architecture* Reference Guide,
Revision 1.3, December 2013 [AMDCI] (pinned in `cpmfile.json` as
`amd-gcn-ci-isa`, SHA-512) and writes `gen/`, which is committed.

| File | What |
|---|---|
| `defgcn.lisp` | `defgcnformat`, `defgcnop`, their registry, `gcn-field` |
| `gen/enc.lisp` | 18 formats (SOP2 SOPK SOP1 SOPC SOPP SMRD VOP2 VOP1 VOPC VOP3a VOP3b VINTRP DS MUBUF MTBUF MIMG EXP FLAT): fields and ENCODING; 790 opcodes with the guide's description (generated) |
| `gen/unread.lisp` | `*gcn-unread*`: what is not read, with why (generated) |
| `sem.lisp` | `defgcnsem` / `defgcnsem-hand`, lane and wave/memory/DS/image/interp primitives, and hand-written semantics completing all 879 opcodes (100%) |
| `gen/sem.lisp` | 279 opcodes' semantics read from the guide's descriptions by `tools/gcngen/sem.c` (generated) |
| `decode.lisp` | `gcn-decode`, `gcn-insn-size`, `gcn-say-op`: formats by their ENCODING, the widest first |

Regenerate: `cmake -S . -B build -DXSPE_REGEN=ON && cmake --build build
--target gcn-regen`; the test `gcn_regen` (REGEN mode) requires identical
files. gcngen checks every format: fields that overlap, bits no field has
(printed as reserved in `enc.lisp`), an ENCODING without its value.

## Errata

Mended in `tools/gcngen/gcngen.c` (`k_errata`, `k_missing`), each found by
the checks above.

| # | Format | The table says | Meant | Found by |
|---|---|---|---|---|
| G-1 | SMRD | OP [26:21] | [26:22] (5 bits) | overlaps SDST [21:15] |
| G-2 | VOP3a, VOP3b | SRC0 [39:32] | [40:32] (its enum(9)) | overlaps SRC1 |
| G-3 | MUBUF | OP [15:8] | [24:18] | overlaps OFFSET and the flags |
| G-4 | VOP3a, VOP3b | SRC1 [48:40], SRC2 [57:49], OMOD [59:58], NEG [63:60] | [49:41], [58:50], [60:59], [63:61] | overlaps (one bit low) |
| G-5 | DS | no DATA1 row | DATA1 [55:48] | bits 48-55 no field's |
| G-6 | VOP2, MTBUF | no ENCODING row / no 'Must be' | bit 31 = 0; [31:26] = 111010 | no ENCODING |

The VOPC compares (and VOP3's copies, 0..255) are read from the families'
table (`V_CMP_{OP16}_F32 0x00 ...`) and the OP16/OP8 tables: 196 opcodes
each (`add_family`). Semantics errata (`tools/gcngen/sem.c`, `k_sem_errata`):

| # | Opcode | The guide says | Read as |
|---|---|---|---|
| G-7 | s_mov_b64 | `D/u = S0.u` | `D.u = S0.u` |
| G-8 | s_ashr_i32/i64 | `signtext(S0.i)` | an arithmetic shift of S0.i |
| G-9 | v_ldexp_f32 | `D.d = pow(S0.f, S1.i)` | ldexp, as chapter 12 says |
| G-10 | v_madmk_f32 | (as the VOP2 table) | `S0.f * K + S1.f` |
| G-11 | v_sin/cos_f32 | `sin(S0.f)` | `sin(S0.f * 2pi)` (chapter 12: input in revolutions) |
| G-12 | v_floor/ceil/trunc_f32 | an implementation in statements | floor, ceil, trunc |
| G-13 | s_cmpk_* | a parenthesis left open | closed |
| G-14 | v_bfe_i32, s_bfe_i32 | the field not sign-extended | hand-written in `sem.lisp` (LLVM, shadPS4) |
| (U) | v_cmp_u_* | `!isNaN(S0) \|\| !isNaN(S1)` | `isNaN(S0) \|\| isNaN(S1)` |

All 879 unique opcodes in `gen/enc.lisp` have declarative semantics (279
generated in `gen/sem.lisp` and 600 hand-written in `sem.lisp`, including
64-bit integer and binary64 ALU/VOPC, packed conversions, SAD/QSAD/MQSAD,
wave/branch/fork control, SMRD, DS including `src2`/GWS, FLAT, MUBUF, MTBUF,
MIMG, and VINTRP). `gcn-alu-sem-p` separates single-lane ALU semantics for
the static SALU walker in `src/isel/guest-gcn.lisp`. `gcn-say-op` prints the
opcode's name (1182 strings: ctil's lowering of the PS4 machine takes them
since the arena fix 2bd14e9; before it printed a format and an opcode index).

## Not done yet, and the seams

* gfx10 (RDNA, the PS5 and the Xbox Series): `gcngen --family gfx10` is
  `tools/gcngen/gfx10.c`, which reads the RDNA 1 and RDNA 2 guides' opcode tables into
  `src/isa/rdna/gen/rdna1.lisp` and `rdna2.lisp` (`defrdnaenc`, src/isa/rdna/README.md).
* The Liverpool command processor (PM4) is its own ISA (to come:
  `src/isa/pm4`), writing the abstract graphics state (docs/gfx.md).
