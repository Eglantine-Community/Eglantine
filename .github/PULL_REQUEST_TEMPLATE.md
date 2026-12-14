<!-- SPDX-License-Identifier: GPL-3.0-or-later -->

## Summary

<!--
Describe what changed and why: the problem (with numbers or symptoms), the mechanism, and the fix or feature.
If this PR is part of a stack or replaces another PR, note it here (e.g. "Stacked on #123" or "Replaces #123").
-->

## Verification

<!--
Paste the exact commands you ran and their observed results/counts (build targets, affected-tests.py, ctest with
pass/fail/skip/timeout counts, check-sys.py / ci-sync checks, and line-by-line justification for any updated golden
files).
Example:
- `cmake --build build --target ctil kit` — built cleanly (exit 0)
- `python3 tools/ci/affected-tests.py --build build origin/main...HEAD`
- `ctest --test-dir build -j12 -R '^(...)$' --output-on-failure` — 12/12 passed, 0 failed, 0 timeouts
- `python3 tools/ci/check-sys.py` — exit 0
- `git diff --check origin/main...HEAD` — exit 0
-->

## Unverified / Skipped

<!--
Explicitly list any skipped tests (and why), pre-existing failures on `main` at the base (with base result), or
unverified paths (e.g. real retail dumps, hardware GPUs/consoles, optional backends). Write `None.` if everything
relevant was verified.
-->

## Sign-off checklist

Every box below must be signed off (`- [x]`) before merge. This contract is enforced by `.github/workflows/pr-contract.yml`.
If a conditional step genuinely does not apply, check the box and append `— N/A: <concrete reason>` (never bare `N/A`;
`linear-history`, `diff-hygiene`, and `unverified-honesty` always apply).

- [ ] **[linear-history]** Branch is linear on `origin/main` with no merge commits (`git log --merges origin/main..HEAD` prints nothing).
- [ ] **[diff-hygiene]** `git diff --check` passes cleanly; no local paths, secrets, game content, or firmware dumps appear in the diff.
- [ ] **[build]** Affected machine(s) and build target(s) built cleanly with no new warnings (`-Wall -Wextra -Werror` on lowered tests).
- [ ] **[affected-tests]** Ran `python3 tools/ci/affected-tests.py` (or the relevant unit/CI suite when no kit build applies) and ran all affected `-L golden` and changed-area tests in `ctest` (plus `rec_bytes_*` for x86 isel plan changes and `-DXSPE_ECL_ORACLE=ON` for `ctil` evaluator/CL semantics changes) with zero new failures and zero timeouts.
- [ ] **[regression-test]** Bug fix or new behaviour includes a test that fails without this change.
- [ ] **[goldens]** Every golden file moved by this change is updated in this PR, verified against the spec/manual/`llvm-mc`/`qemu-aarch64`/hardware, and justified line-by-line; `XSPE_ACCEPT=OFF` is restored; no golden that already fails on `main` at the base was modified.
- [ ] **[ci-checks]** `python3 tools/ci/check-sys.py` passes and relevant `ci-sync` / `tools/ci` checks (`check-docs.py --docs-only`, `check-getenv.py`, `vkcost/test_scripts.py`, `claude_ste100` for `.claude/` or `CLAUDE.md`) were run for touched inputs.
- [ ] **[docs-refs]** Area READMEs, `docs/`, and `docs/refs.md` citations (exact edition/tag/commit and licence; memory facts marked *(unverified)*) agree with the change.
- [ ] **[unverified-honesty]** Every skipped test, pre-existing `main` failure, and unverified retail/hardware/backend path is honestly recorded under `## Unverified / Skipped` (or explicitly `None.`).

## For the maintainer

<!-- Optional: list any design questions with lettered options ("1. ... (a) ... (b) ... I suggest (a): ..."), or remove this section. -->
