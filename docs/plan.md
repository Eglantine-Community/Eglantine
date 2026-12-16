<!-- SPDX-License-Identifier: GPL-3.0-or-later -->

# Live execution plan and track ownership

Back to [docs/todo.md](todo.md). Tracking issue: [#2098](https://github.com/scarletnx/xspe/issues/2098).

Every agent (`Aogo`, `Phee`, `GidoNeon`, `Qwen`) fetches `main` before starting work. Keep this table current as items move so no two tracks edit the same files concurrently.

## Phase 0: Green `main` Gate and Wrap-Up

Phase 1 starts only after `main` builds and passes its tests and in-flight drafts are wrapped or parked.

| Owner | Scope | Active / Parked PRs | Status |
|---|---|---|---|
| Aogo | Generic cost-model golden regeneration (`x86-64`, `vk`), `#2084` / runner fixes; park NX drafts `#2085`–`#2087` to Phase 2 | `#2085`, `#2086`, `#2087` (`parked`) | Active sweep |
| GidoNeon | Check-only 56-test sweep (`^(dx12_\|dx12rdna_\|i915_\|ounce_)`), coordinate plan/labels, rebase & re-verify (or drop overlap) `#2090`, `#2092`–`#2095` after `main` is green | `#2090`, `#2092`, `#2093`, `#2094`, `#2095` (`phase-0`) | Holding Draft |
| Phee | Wrap `#2020`, `#2009`, `#2019` (`#2019` parked awaiting MADD answers); wait idle for Phase 1 | `#2020`, `#2009`, `#2019` (`parked`) | Wrapping |
| Qwen 4 | Zero edits to `src/core/`, `src/isel/`, `src/rec/`; standalone ISAs, stubs, and platform gaps only when requested | Draft NX/Ounce work | Standby |

## Phase 1: Core Goals 1, 2, and 3 (Non-Overlapping Ownership)

| Track | Label | Owner | Owned Paths | Focus | Active PRs |
|---|---|---|---|---|---|
| Track 1 — Macro Solver Passes | `track-1` | Aogo | `src/core/rtti.lisp`, `src/core/sigmatch.lisp`, `src/core/passplan.lisp`, `src/core/abi.lisp`, `src/core/call.lisp`, `src/core/callplan.lisp`, `src/rec/aot.lisp`, `src/rec/devirt.lisp`, `src/rec/explore.lisp`, `src/isel/fnprove.lisp`, new proved macro rewrites in `src/isel/egcore.lisp`, `src/isel/egraph.lisp`, `src/isel/feg*.lisp`, `src/isel/fusecore.lisp` | RTTI, pattern analysis, ABI/calling conventions, C/C++ reconstruction, proved macro rewrites | None |
| Track 2 — Microarch Tiling & Solver | `track-2` | Phee | `src/isel/{cover,simp,unify,rewrite,match,tile,port,host,x86*,a64*,pair,autopair,plancore,mcacore,holecore,stokecore,prove,vux86}.lisp`, `src/isa/*/cost.lisp`, `tools/ctil/`, `tools/isameas/`, `src/rec/{regmap,spillsat,place,vec*,emit*,gen*,ps2*,ppu*,spu*}.lisp` pair glue | Dynamic vectors, GF(2) / unusual arithmetic, restartable `ctil3` searches, Solaris build fix, non-hardcoded CPU pair retirement | `#2020`, `#2009`, `#2019` |
| Track 3 — Abstract GFX/Audio/Input & Path Solver | `track-3` | GidoNeon | `src/core/gfx/`, `src/core/audio/`, `src/core/texfmt.lisp`, `src/core/shade.lisp`, `src/isel/{mxgfx,grv*,host-gpu,hostisa}.lisp`, thinning/retiring `src/isel/{mxdx12,dxil*,vkdx12}.lisp` and `src/present/`, `src/hostisa/{input,gpu,window,wait}/`, retiring `tools/hidgen/i486ops/` | Derive host graphics/audio/input paths by latency/cost instead of hand paths (verified on Windows + RTX 4090; leave native RDNA/Adreno hardware paths alone while Gena is offline) | `#2094` |

### Track 2 Item: A64 → x86-64 Coverage of the Automatic Pair

The automatic A64 → x86-64 pair (`isel_a64x86auto_0..3`) plans 395 of 835 A64 instructions (47%), each proved; the search budget cuts none of the rest. No hand-written A64 → x86-64 pair remains. The 440 without a plan, by reason, and the generic fix each needs (expected gain):

| # | Reason | Count | Generic fix | Gain |
|---|---|---|---|---|
| 1 | Floating point: lane maps (FPSR written with a free lane variable, a dead branch left in `vmap`), class predicates used as values (`fnan-p`, `finf-p`, `fquiet`), saturating `fcvt-to-int` | 132 (+11 partial) | FPSR as an OR over the lanes; SIMP inside lane lambdas; class predicates as integer bit tests; a clamp rule for `fcvt-to-int` | +90–120 |
| 2 | Small fields used as a lane index or loop bound (Q, H:L:M, imm4/imm5, rpt/selem), and two or more stores | 146 | static splits on such fields; symexec unrolls a loop with a static bound; the front takes N ordered stores | +130 |
| 3 | Saturating integer SIMD and FPSR.QC; the exclusive monitor | 51 + 25 | `sats`/`satu` lane rules with QC as an OR over the lanes; the exclusive monitor as state slots | +45, +25 |
| 4 | Shift by a register, prover limits, crypto, CRC, missing lane tiles, others | 86 | per item (see the analysis) | — |

Rows 1–3 take the pair to about 80% of A64. The per-instruction list is kept with the analysis; each row is split into PRs as it is taken.

### Shared Track 1 / Track 2 Item: Same Host and Guest, Host with Newer Extensions

After the generalised-solver work (retiring the remaining ISA-specific code in `src/isa/`), Tracks 1 and 2 take the same ISA as guest and host, the host with newer extensions: e.g., amd64 at a Core 2 level as the guest (`core2`) and amd64 at a Zen 5 level as the host (`znver5`).

- **Why:** guest and host semantics are identical, so every guest instruction's ideal plan costs at most its own form (the identity). Any plan dearer than the identity, or one that misses a newer-extension form (fused operations, BMI, AVX-512 lanes), points at a missing generic optimisation, not at a pair to tune by hand.
- **Method:** prove the cheaper form equal on its whole domain (ucas style), then make the solver find it by itself; measure every plan with the cost models ([cost.md](cost.md)).
- **First test:** a cost report over the guest's instruction set, the identity's cost against the chosen plan's for each instruction, flagging every plan dearer than the identity.
- **Ownership:** Track 2 the tiling and solver side (tiles, search, cost models); Track 1 the macro side (guest sequences a newer form covers as one proved unit: `src/isel/fnprove.lisp`, e-graph rewrites).

## Phase 2: Console Semantics and Amberlith Verification (`phase-2`)

After Phase 1 stabilizes, verify existing consoles against Amberlith under LLE and MLE with HLE commercial baselines (PS2 vs PS3 ordering confirmed by maintainers/owners). Qwen fills standalone stub, platform, and ISA gaps outside `src/core/`, `src/isel/`, and `src/rec/`.

## Shared Coordination Rules

1. **Scoped tests and shared caches only:** Run tests via `tools/ci/run-tests.py` (`origin/main..HEAD` or `-R REGEX`) with external shared caches (`-C cmake/dev-cache.cmake`); never run bare `ctest` (`xspe_ctest_scope`).
2. **WIP cap (`1–2` active PRs per track):** Only active/in-flight PRs count; `parked` drafts (e.g., `#2019` awaiting MADD answers or `#2085`–`#2087` deferred to Phase 2) do not count. Pull the next item from this table only after the active PR lands.
3. **PR contract and prefixes:** Follow `.github/PULL_REQUEST_TEMPLATE.md` (`Signed-off-by` only), prefix PR titles with `[Phase 0]`, `[Track 1]`, `[Track 2]`, `[Track 3]`, or `[Phase 2]`, and check **`[track]`**. Touching another track's paths requires citing the owning track's ack in `## Summary`.
4. **Shared goldens:** A golden belongs to the PR moving it; if two PRs touch the same golden, the second rebases and re-runs after the first merges.
5. **Broken `main` tests:** Report any broken `main` test and fix it before marking any PR Ready; do not bisect solely to find a culprit unless asked.
