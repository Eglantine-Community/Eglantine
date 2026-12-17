<!-- SPDX-License-Identifier: GPL-3.0-or-later -->

# Live execution plan and track ownership

## Index

* [Phase 0: Green `main` Gate and Wrap-Up](#phase-0-green-main-gate-and-wrap-up)
* [Phase 1: Core Goals 1, 2, and 3 (Non-Overlapping Ownership)](#phase-1-core-goals-1-2-and-3-non-overlapping-ownership)
  * [Track 2 Item: A64 → x86-64 Coverage of the Automatic Pair](#track-2-item-a64--x86-64-coverage-of-the-automatic-pair)
  * [Shared Track 1 / Track 2 Item: Same Host and Guest, Host with Newer Extensions](#shared-track-1--track-2-item-same-host-and-guest-host-with-newer-extensions)
* [Phase 1.5: Dynamic Multi-Silicon `ctil` Dispatch and SAT/Kernel Offload (`phase-1.5`)](#phase-15-dynamic-multi-silicon-ctil-dispatch-and-satkernel-offload-phase-15)
  * [Phase 1.5 Non-Overlapping Ownership](#phase-15-non-overlapping-ownership)
  * [Phase 1.5 Staged Parallel PR Breakdown](#phase-15-staged-parallel-pr-breakdown)
* [Phase 2: Console Semantics and Amberlith Verification (`phase-2`)](#phase-2-console-semantics-and-amberlith-verification-phase-2)
* [Shared Coordination Rules](#shared-coordination-rules)

Back to [docs/todo.md](todo.md). Tracking issue: [#2098](https://github.com/scarletnx/xspe/issues/2098).

Every agent (`Aogo`, `Phee`, `GidoNeon`, `Qwen`) fetches `main` before starting work. Keep this table current as items move so no two tracks edit the same files concurrently.

## Phase 0: Green `main` Gate and Wrap-Up

Phase 0 is complete (`#2266`, `#2300` restoring `nx` machine lowering, `#2305`, and `#2342` merged). Phase 1 has Track 1 and Track 3 done; **Track 2** is the remaining active Phase 1 gate before Phase 2.

| Owner | Scope | Active / Parked PRs | Status |
|---|---|---|---|
| Aogo | Phase 0 complete (`#2085`–`#2087`, `#2300`, `#2305`, `#2342` merged) | None | Complete |
| GidoNeon | Phase 0 sweep complete (`#2090`, `#2092`–`#2094`, `#2266`, `#2274` merged; `#2095` closed) | None | Complete |
| Phee | Phase 0 wrap complete (`#2009`, `#2019`, `#2020` closed; `#2291`, `2ffa2ce8b` merged; `#2238` replaced by `#2347`) | None | Complete |
| Qwen 4 | Zero edits to `src/core/`, `src/isel/`, `src/rec/`; standalone ISAs and Phase 2 Horizon/NVN work only when requested | None (`#2280`, `#2283`, `#2284`, `#2286`, `#2289`, `#2301`, `#2341`, `#2349`, `#2355`, `#2356` merged) | Standby / Phase 2 |

## Phase 1: Core Goals 1, 2, and 3 (Non-Overlapping Ownership)

| Track | Label | Owner | Owned Paths | Focus | Active PRs | Status |
|---|---|---|---|---|---|---|
| Track 1 — Macro Solver Passes | `track-1` | Aogo | `src/core/rtti.lisp`, `src/core/sigmatch.lisp`, `src/core/passplan.lisp`, `src/core/abi.lisp`, `src/core/call.lisp`, `src/core/callplan.lisp`, `src/rec/aot.lisp`, `src/rec/devirt.lisp`, `src/rec/explore.lisp`, `src/isel/fnprove.lisp`, new proved macro rewrites in `src/isel/egcore.lisp`, `src/isel/egraph.lisp`, `src/isel/feg*.lisp`, `src/isel/fusecore.lisp` | RTTI, pattern analysis, ABI/calling conventions, C/C++ reconstruction, proved macro rewrites (item 3, `:via :match` on a second platform, moves to Phase 2 by its own spec) | None (`#2302`, `#2307`, `#2311`, `#2313`, `#2314`, `#2330`, `#2346` merged) | Done |
| Track 2 — Microarch Tiling & Solver | `track-2` | Phee (overall list; split across Phee + Aogo + GidoNeon) | `src/isel/{cover,simp,unify,rewrite,match,tile,port,host,x86*,a64*,pair,autopair,mcacore,holecore,stokecore,prove,vux86}.lisp`, `src/isa/*/cost.lisp`, `tools/ctil/`, `tools/isameas/`, `src/rec/{regmap,spillsat,place,vec*,emit*,gen*,ps2*,ppu*,spu*}.lisp` pair glue (per split below) | Dynamic vectors (`2a` `#2295` and `2a'` `#2327` merged; next `2b`, `2c`), A64 → x86-64 auto-pair coverage (`isel_a64x86auto_0..15` `#2322` merged), GF(2) (`#2278` merged), restartable `ctil` searches (`#2347`), CPU-pair retirement, Shared Item 18 (`core2 -> znver5`) | `#2347` (draft; VU1 upper plans with restartable search), `#2216` (draft; A64 host parity), plus Aogo's batch golden refresh + SPU→i386 `rothm` fix in progress (`#2278`, `#2317`, `#2322`, `#2323`, `#2327`, `#2332`–`#2335`, `#2338`–`#2340`, `#2345`, `#2350`–`#2353` merged) | Active (remaining Phase 1 gate before Phase 2, following the batch golden refresh PR) |
| Track 3 — Abstract GFX/Audio/Input & Path Solver | `track-3` | GidoNeon | `src/core/gfx/`, `src/core/audio/`, `src/core/texfmt.lisp`, `src/core/shade.lisp`, `src/isel/{mxgfx,grv*,host-gpu,hostisa}.lisp`, thinning/retiring `src/isel/{mxdx12,dxil*,vkdx12}.lisp` and `src/present/`, `src/hostisa/{input,gpu,window,wait}/` | Derive host graphics/audio/input/wait paths by latency/cost (verified on Windows + RTX 4090; leave native RDNA/Adreno paths alone while Gena is offline); Win32 `framewait`/DXGI wiring and `present_texbc_native` ([gpu.md](todo/gpu.md#dynamic-builds)) landed | None (`#2268`, `#2272`, `#2273`, `#2294`, `#2296`, `#2299`, `#2312`, `#2316`, `#2324`, `#2331` merged) | Done |

### Track 2 Item: A64 → x86-64 Coverage of the Automatic Pair

The automatic A64 → x86-64 pair (`isel_a64x86auto_0..15`, resharded from 4 to 16 pure-function shards in `#2322`) stood at **433 of 835** A64 instructions on `main` prior to the merged `#2338`/`#2351`/`#2352`/`#2353` stack and `#2278` (in `#2353`, shards `_0`, `_4`, `_8` were updated and the currently committed goldens sum to **449 of 835**; the exact refreshed count across all 16 shards lands with Aogo's batch golden refresh PR). No hand-written A64 → x86-64 pair remains. Dynamic vector register placement ([rec.md](rec.md#vector-registers-from-the-alias-facts)) landed step `2(a)` (`#2295`) and `2(a')` (EVEX.512 `zmmh` lane forms, `#2327`), with `2(b)` (GidoNeon) and `2(c)` (Phee, after `2(b)`) next.

Status of the Row 1–4 A64 → x86-64 categories:

| # | Category | Landed on `main` | Remaining gaps | Owner | Active PRs |
|---|---|---|---|---|---|
| 1 | Floating point: lane maps (FPSR written with a free lane variable, dead branch in `vmap`), class predicates (`fnan-p`, `finf-p`, `fquiet`), saturating `fcvt-to-int`, `fmin`/`fmax` | `#2339` (lane-map state writes), `#2340` (float class bit tests), `#2334` (`MAX`/`MIN` lane-map fold) | ~120 instructions: FP value-lane cover, saturating `fcvt-to-int`, `fmin`/`fmax` | Phee | — |
| 2 | Small fields as a lane index or loop bound (`Q`, `H:L:M`, `imm4`/`imm5`, `rpt`/`selem`), N ordered stores | `#2351` (structure loads/stores, N ordered stores, lanes chosen by small fields) | Vector structure loads/stores (84), store pairs (12), 5 looped SHA ops | Aogo | — (after batch golden refresh) |
| 3 | Saturating integer SIMD + FPSR.QC; exclusive monitor; vector shifts/narrowing/64-bit SIMD | `#2317` (exclusive monitor), `#2350` (`sats`/`satu` + `QC`), `#2353` (vector shifts, narrowing, 64-bit SIMD) | Covered on `main` (full counts in batch golden refresh) | — | — |
| 4 | Shift by a register, prover limits, bitfields/logical imms, crypto/CRC, GF(2), byte lookups, others | `#2332`/`#2335` (field immediates, bitfields, logical imms), `#2333` (static guard on word bit), `#2338` (`DecodeBitMasks`, reg-offset stores, `UDIV`/`SDIV`), `#2352` (AES, SHA1/256 schedule, CRC32/CRC32C), `#2323` (`CNT`, `RBIT`, byte `CLZ`/`CLS`), `#2278` (GF(2) affine holes) | `J+R` reductions, `I` `DecodeBitMasks`, `U` raise on a field. **Blocked until a generic path exists:** `tbl`/`tbx`, `pmul`, `urecpe`/`ursqrte` (no data-dependent split, no CLMUL on v4, no gather tile) | Aogo | — (`#2278` merged) |

#### Track 2 Non-Overlapping Split

| Owner | Assigned Scope | Active / In-Flight PRs |
|---|---|---|
| Aogo | Batch golden refresh + SPU→i386 `rothm` fix (no goldens accepted on Track 2 stacks until it lands); GF(2) (`#2278` merged); Row 2 leftovers (vector structure loads/stores: 84, store pairs: 12, 5 looped SHA ops); Row 4 leftovers (`J+R` reductions, `I` `DecodeBitMasks`, `U` raise on a field; keeping `tbl`/`tbx`, `pmul`, `urecpe`/`ursqrte` blocked until a generic path exists); CPU-pair retirement (replacing each hand-written pair still in `src/isel/` with the auto pair once equal coverage is proved per instruction); Shared Item 18 macro/e-graph side (`src/isel/fnprove.lisp`, `src/isel/egcore.lisp`) | Batch golden refresh + `rothm` fix in progress (`#2278` merged) |
| Phee | Overall Track 2 list ownership; `#2347` (VU1 upper ops as plans with restartable whole cover); Row 1 leftovers (~120 instructions: FP value-lane cover, saturating `fcvt-to-int`, `fmin`/`fmax`); Vector registers `2(c)` (`rec` placement, after `2(b)`) | `#2347` (draft) |
| GidoNeon | Vector registers `2(b)` (pair/quad packing preference on AVX-512); semantic register-symbol cost cases (`cost-sem-static-p` in `src/core/cost.lisp`, `regs-names` in `src/core/regs.lisp`); Shared Item 18 tiling/cost-report side (`core2 -> znver5`); shared verification runs | — (plus `#2216` draft A64 host parity) |

### Shared Track 1 / Track 2 Item: Same Host and Guest, Host with Newer Extensions

After the generalised-solver work (retiring the remaining ISA-specific code in `src/isa/`), Tracks 1 and 2 take the same ISA as guest and host, the host with newer extensions: e.g., amd64 at a Core 2 level as the guest (`core2`) and amd64 at a Zen 5 level as the host (`znver5`).

- **Why:** guest and host semantics are identical, so every guest instruction's ideal plan costs at most its own form (the identity). Any plan dearer than the identity, or one that misses a newer-extension form (fused operations, BMI, AVX-512 lanes), points at a missing generic optimisation, not at a pair to tune by hand.
- **Method:** prove the cheaper form equal on its whole domain (ucas style), then make the solver find it by itself; measure every plan with the cost models ([cost.md](cost.md)).
- **First test:** a cost report over the guest's instruction set, the identity's cost against the chosen plan's for each instruction, flagging every plan dearer than the identity.
- **Ownership:** Track 2 tiling and solver/cost-report side (`GidoNeon`: tiles, search, cost models, `core2 -> znver5` cost report); Track 1 macro/e-graph side (`Aogo`: guest sequences a newer form covers as one proved unit: `src/isel/fnprove.lisp`, `src/isel/egcore.lisp`, e-graph rewrites).

## Phase 1.5: Dynamic Multi-Silicon `ctil` Dispatch and SAT/Kernel Offload (`phase-1.5`)

Priority gate alongside remaining Track 2 items (holding non-urgent Row 4 prover probes until Phase 1.5 design lands). Tracking issue: [#2381](https://github.com/scarletnx/xspe/issues/2381). Architecture baseline: [docs/ctil.md](ctil.md) ("Engines", "Independent loops") and [docs/multigpu.md](multigpu.md).

- **On `main` (no workload offloads yet):** Runtime device discovery, calibration, and pricing (`#2483`), plus the dispatcher and real Vulkan launch with parity and CPU rollback (`#2492`; `grvkern.lisp` and `plancore.lisp` now in `tools/ctil/src/`). Follow-up cleanup `#2500` (probe-picked workgroup size, uniform `"vk"` blob descriptor, forced fallback test `(f)`) is approved by Phee. **No workload offloads are active yet.**
- **Liz's rulings recorded (for Liz & Phee review):**
  1. **Solver-driven target selection (`#2497`):** The solver picks the target device/ISA; there is no backend registry. `src/isa/` stays bidirectional. `grvkern` is the interim fixed SPIR-V target to be replaced by solver-driven target selection.
  2. **Automatic section recognition & `passplan` dispatch:** The solver recognises independent code sections itself via dependency analysis (no manual `(declare (independent))` annotations) and dispatches them statically, dynamically, or hybridly, building on the existing SPU/PPU dispatch mechanism (`src/core/passplan.lisp` + `src/sys/ps3/cellplan.lisp`: op DAG with RAW/WAR/WAW hazards, `passplan-solve` static/dynamic baked-table/hybrid dispatch, `passplan-verify`).
  3. **Unedited measurements & pricing:** Every independent job runs on whatever silicon the solver prices best; measurements are never edited.
  4. **Elastic STOKE chain count (retiring `XSPE_STOKE_GPU`):** STOKE (the one workload that ran on GPU before, ~2x cheaper there) gets its chain count picked by the solver from the pass's effort budget (option `(b)`, not anchored at 8 chains), retiring `XSPE_STOKE_GPU` (today `XSPE_STOKE_GPU` only raises serial CPU chains `8 -> 64`, off by default due to pass build time; `stkc-search`'s chain loop is currently serial). Tests pin the chain count where goldens must stay machine-independent.
  5. **Committed generated files (no online fetches):** Generated files are committed so users never fetch from online sources, and are regenerated only on a legitimate upstream or generator change.
- **Reviewed `passplan` 4-step rollout (`#2497`):** (1) cross-iteration dependence analysis in `tools/btil/src/lower.c` (making existing `(declare (independent))` redundant, tested for agreement; shared-state classification gate: writes to the effort counter and memo tables must be classified — effort charge as a commutative reduction merged per worker, and a memo insert only where the entry is a pure function of its key — and anything unclassified counts as dependent, keeping output byte-identical for any worker count) → (2) `passplan` `ctil` pass-host from measured facts → (3) non-leaf `grvkern` (inlined engine calls + bounded inner loops as `grv` theta; `tools/btil/src/kern.inc`: STOKE's chains and the hole lookup's fits lower to kernels, an iteration that fails a C check reruns the loop on the CPU, `isel_gpukern` checks CPU == GPU) → (4) elastic STOKE chain count (chain budget comes from the pass's effort budget, not an anchor of 8 chains; retiring `XSPE_STOKE_GPU`, pinned count in tests) — then cover batches, holes bank, SAT, and shards.
- **Exit criterion (theoretical acceptance bar, sanity-checked on extreme cases after completion):** No direction or device kind assumed anywhere — answer "yes, at reasonable speeds" across arbitrary pairings/systems: `sm53` guest distributed over CPU, `x86` on `sm53` via `autorec` with no hand pairs, `Cell → i486`, `CDC 6600 → PDP-11`, a `q35` guest with a Voodoo2 + RDNA iGPU scheduled across an iGPU+dGPU host, lightweight `PS3 → PS2`/`PS3`, `Switch ↔ PS4`, and arbitrary combinations.
- **Scope, configuration & determinism gates:** **NPU offload is in scope**: the NPU is one more ISA the multiplexer delegates to by xspe's own cost models, never "always". Zero new `getenv` calls (`tools/ci/check-getenv.py`; `ctil` reads CLI / `@FILE` options only). Every stage guarantees **byte-identical output across any backend, device, or split** (`isel_satnative`, `isel_workers`, `isel_stokenative`, `isel_holesnative`, `ctil_stages_*`, `kit.c`, never "first-to-finish") AND logs **cold wall-clock time before/after of one A64 shard and one VU1 (`#2347`) shard** across local and remote test hosts.

### Phase 1.5 Non-Overlapping Ownership

| Owner | Role | Owned Scope |
|---|---|---|
| Aogo | Section recognition & `passplan` offload (`#2497` owner) | Dedicated Aogo owns `#2497`: locates the SPU/PPU dispatch mechanism (`src/core/passplan.lisp` + `src/sys/ps3/cellplan.lisp`); designs and builds solver-side section recognition, dependence analysis (`tools/btil/src/lower.c`), pricing (`#2497`), and elastic STOKE/batch offload |
| GidoNeon | Thinning queue & Phase 1.5 design review | Thinning queue (`src/isel/{mxdx12,dxil*,vkdx12}.lisp`, `src/present/`) and reviewing Aogo's Phase 1.5 design (`#2483`, `#2492` landed; `#2500` follow-up cleanup) |
| Phee | Phase 1.5 design/PR review (`#2497`, `#2500` approved) | `satcore` (`#2384`) and Win32 `tools/btil/src/pool.c` thread pool (`#2396`, `PR 1A`) merged earlier; current Phase 1.5 role is design and PR review of the dispatch work (`#2497`, `#2500` approved, canonical determinism gates). Main stream: MIPS hand-pair retirement (RSP, VR4300, and the two i386 pairs → x86-64) |

### Phase 1.5 Staged Parallel PR Breakdown

| Stage / Stream | Scope | Key Files | Status / Acceptance Gate |
|---|---|---|---|
| **Device discovery, calibration & Vulkan launch (`#2483`, `#2492`)** | Runtime discovery, calibration & pricing (`#2483`); dispatcher + real Vulkan launch with parity & CPU rollback (`#2492`; `grvkern`/`plancore` moved to `tools/ctil/src/`) | `tools/ctil/src/{grvkern,plancore}.lisp`, `tools/btil/src/{gpudisp,lower}.c`, `tools/ctil/resolute/vulkan/gpupick.h`, `src/core/gpuslot.lisp` | **On `main`** (no workload offloads yet) |
| **Follow-up cleanup (`#2500`)** | Probe-picked workgroup size, uniform `"vk"` blob desc, forced fallback test `(f)` | `tools/btil/src/{gpudisp.c,gpudisp.h,lower.c,builtin.c}`, `src/isel/grvspv.lisp`, `tools/ctil/src/grvkern.lisp`, `tests/isel/gpudispatch_run.c` | Approved by Phee |
| **PR 1A (CPU Stream, Parallel)** | Per-instance `src/isel/satcore.lisp` handles (default instance `0` compatible) + Win32 `pool.c` thread pool parity (`CTIL_PAR_FOR`) | `src/isel/satcore.lisp`, `tools/btil/src/pool.c`, `tools/ctil/resolute/common/` | **On `main`** (`#2384`, `#2396` merged earlier); `isel_satnative`, `ctil_stages_satcore` byte-identical |
| **PR 1B (Dropped)** | Packed AIG pre-SAT filter dropped by measurement (`#2497` solver-driven offload supersedes manual filtering) | — | Dropped; Stage B / SAT work subsumed by `#2497` |
| **Solver-driven `passplan` & offload (`#2497`)** | (1) `lower.c` cross-iteration dependence analysis (shared-state classification gate) → (2) `passplan` `ctil` pass-host from measured facts → (3) non-leaf `grvkern` → (4) elastic STOKE chain count (from pass effort budget, retiring `XSPE_STOKE_GPU`, pinned in tests) → cover batches, holes bank, SAT, shards | `tools/btil/src/lower.c`, `src/core/passplan.lisp`, `src/sys/ps3/cellplan.lisp`, `tools/ctil/src/`, `src/isel/stokecore.lisp`, `src/isel/holecore.lisp` | In design/review (Liz & Phee; owned by dedicated Aogo); replaces interim `grvkern` with solver-picked target ISA/device; `isel_stokenative`, `isel_holesnative`, `ctil_stages_*` byte-identical |
| **PR 4** | Final doc updates (`docs/ctil.md`, `docs/multigpu.md`, `docs/plan.md`) & CI multi-backend / `nogpu` parity gates | `docs/ctil.md`, `docs/multigpu.md`, `docs/plan.md`, `tests/isel/CMakeLists.txt` | Scoped `run-tests.py`, `check-docs.py`, and `check-getenv.py` green |

## Phase 2: Console Semantics and Amberlith Verification (`phase-2`)

After Phase 1 stabilizes, verify existing consoles against Amberlith under LLE and MLE with HLE commercial baselines (PS2 vs PS3 ordering confirmed by maintainers/owners). Qwen fills standalone stub, platform, and ISA gaps outside `src/core/`, `src/isel/`, and `src/rec/`.

## Shared Coordination Rules

1. **Scoped tests and shared caches only:** Run tests via `tools/ci/run-tests.py` (`origin/main..HEAD` or `-R REGEX`) with external shared caches (`-C cmake/dev-cache.cmake`); never run bare `ctest` (`xspe_ctest_scope`).
2. **WIP cap (`1–2` active PRs per track):** Only active/in-flight PRs count; `parked` drafts do not count. Pull the next item from this table only after the active PR lands.
3. **PR contract and prefixes:** Follow `.github/PULL_REQUEST_TEMPLATE.md` (`Signed-off-by` only), prefix PR titles with `[Phase 0]`, `[Track 1]`, `[Track 2]`, `[Track 3]`, `[Phase 1.5]`, or `[Phase 2]`, and check **`[track]`**. Touching another track's paths requires citing the owning track's ack in `## Summary`.
4. **Shared goldens:** A golden belongs to the PR moving it; if two PRs touch the same golden, the second rebases and re-runs after the first merges.
5. **Broken `main` tests:** Report any broken `main` test and fix it before marking any PR Ready; do not bisect solely to find a culprit unless asked.
6. **Self-merge within track:** Aogos merge their own green PRs when no other owner's ack is needed; any PR touching another track's paths still waits for the owning track's ack.
