---
name: xspe-test
description: "Choose and run the tests of xspe, read a golden mismatch, accept new golden output, and run the ECL oracle and the regen tests. It also lists the tests that need a game, a GPU, llvm-mc or qemu-aarch64, and that skip or disappear without them. Use it before you call a change done, and when a test fails."
---

# Test xspe

`ctest --test-dir build` runs about 260 tests. Most of them run ctil on Lisp files and compare the output with a
file in `tests/golden/` (`docs/tests.md`). `tests/` mirrors `src/`, and each area has a `tests.cmake`.

## Choose the tests

Open a draft PR right after the commit. Then run `tools/ci/affected-tests.py` to find each test that the branch
reaches (`docs/tests.md`, "The tests a change reaches"). It checks the Lisp files, golden files and build inputs that
each test reads.

```sh
python3 tools/ci/affected-tests.py --build build origin/main...HEAD   # build: configured from HEAD
```

From that affected list, run only the `-L golden` tests plus the tests of the changed files in one `ctest -j12` job.
Skip tree-wide `ci_*`, `cmake_*` and `claude_*` lint tests unless their inputs changed. An `isel` change that alters
x86 pair plans must also run `rec_bytes_ppu`, `rec_bytes_spu` and `rec_bytes_vu1`. Run `gh pr ready` when the gate
passes.

Run builds and tests in parallel through slot gates on machines with enough RAM and cores. The table below gives
focused test sets while you iterate.

| Change | Tests |
| --- | --- |
| `tools/ctil/` | `ctest -R '^(reader_|eval_|reject_|lower_)'`, then all |
| `src/core/` | all. Each area loads core |
| an ISA `src/isa/<isa>` | `-R '<isa>'`, then the pairs that load it (`isel_`, `rec_`) |
| `src/isel/`, `src/rec/` | `-R 'isel_|rec_'` |
| the PS3 HLE `src/sys/ps3/` | `-R 'hle_|loader_|lower_hle|lower_sched|lower_gcm|auto_'` |
| the presenter, `gfx`, `shade`, `texfmt`, `vk`, `spirv` | `-R 'present_|vk_|spirv_|rsx|texfmt'` |
| another machine | its own build folder (`-DXSPE_MACHINE=ps1`) and `-R 'ps1_|mips|psxgpu'` |

```sh
ctest --test-dir build -R 'isel_ppu|rec_diff' --output-on-failure
ctest --test-dir build -j12 -R '^(...)$' --output-on-failure
ctest --test-dir build -N | tail -1            # the number of tests in this build
```

Some tests are slow. `isel_prove` takes about 7 minutes. `rec_enc`, `all_areas`, `isel_synth`, `isel_ppu` and
`isel_egraph` take 3 to 6 minutes each. Use `run_in_background` for them.

## Read a failure

- A golden test that fails writes its output to `build/tests/golden/<file>.got` and prints the `diff -u` command.
  Run that command. Do not print the whole file.
- A test file checks itself where it can. An `error` in the Lisp shows as `[exit 1]` at the end of the output.
- A lowering test (`lower_<name>`) compiles the C with `-Wall -Wextra -Werror`. A C warning is a failure.
- Before you call a failure new, run the same test on `main` in the same build machine. Some tests fail on a host
  because of its GPU, its driver or the lack of a window. Name these failures in the PR, with the result on `main`.
- Use `main` at the base of the branch (`git merge-base origin/main HEAD`), in a build with the same configuration.
- A golden test that fails on `main` at the base is not yours. Do not accept new output for it. Name it as "fails
  on main" in the PR. Find the commit that changed its output, and tell its author.
- A test that times out ran nothing to the end. A timeout is a failure, not a skip. Name it in the PR with its
  time. Run it again alone, in the background, with a larger `--timeout`.

## Accept new golden output

A golden file holds what ctil printed when someone accepted it. It is not a proof.

1. Check the new values first. Use the manual, values that you computed by hand, an independent assembler
   (`llvm-mc`), `qemu-aarch64` or real hardware.
2. Accept each golden test whose output your change moved, in the same pull request. This includes the tests of
   other areas that `affected-tests.py` names. Do not accept a test that fails on `main` at the base:

   ```sh
   cmake -B build -DXSPE_ACCEPT=ON && ctest --test-dir build -L golden -R 'NAME'
   cmake -B build -DXSPE_ACCEPT=OFF
   git diff --stat tests/ && git diff tests/golden/NAME.out
   ```

3. Read each changed line. Explain each change in the commit body. A count that changes (words, plans, tests) needs
   its reason.
4. Always set `XSPE_ACCEPT=OFF` again. With it on, each golden test passes.

The golden files hold the output of the default selection (`XSPE_PPC_MODEL`, `XSPE_COST_CPU`, `XSPE_COST_GPU`). A
build with other models sets `-DXSPE_GOLDEN_DIR=<dir>` and accepts its own files there. Do not commit those files.

## The ECL oracle

ECL is the reference Common Lisp. Where ctil and ECL differ, ctil is wrong. Run the oracle after a change to the
evaluator of ctil, or to the Common Lisp that a description uses:

```sh
cmake -B build -DXSPE_ECL_ORACLE=ON && ctest --test-dir build -L oracle -j3
```

The oracle adds a `<name>_ecl` test for each evaluation and lowering test. Never put ECL in the path of a normal
test.

## Generated Lisp

The `gen/` files of the ISAs and the cost models are the committed output of `tools/<x>gen`, `tools/sailscaf` and
`tools/costgen`. With `-DXSPE_REGEN=ON`, CMake fetches the inputs (`cpmfile.json`) and adds the `_regen` tests
(`x86_regen`, `rv64_regen`, `mips_regen`, `gcn_regen`, `cost_regen`). Do not edit a `gen/` file by hand. Change the
generator, and run its regen target.

## Tests that need more than the build

| Test | It needs | Without it |
| --- | --- | --- |
| `gamerun_kit_disc`, `gamerun_rec_disc` (build targets, not tests) | `-DXSPE_TEST_DISC=<image>` | not registered |
| `gamerun_ps1_disc`, `gamerun_ps1_game` (build targets, not tests) | `-DXSPE_TEST_PS1_CUE=<cue>` in a PS1 build | not registered |
| `auto_*` | `-DXSPE_AUTOTESTS=<a ps3autotests checkout>` | skip. The known failures are in `tests/sys/ps3/auto/tests.cmake` |
| `a64_qemu` | `qemu-aarch64`, `llvm-mc`, `ld.lld`, `llvm-objcopy` | skip without qemu. Not added without the LLVM tools |
| `horizon_load`, `kit_nx_*` | `llvm-mc`, `ld.lld` (and `XSPE_MACHINE=nx` for `kit_nx_*`) | not added |
| `isel_rsxspv_gpu`, `present_gpu`, `present_*gpu` | a Vulkan device | skip |
| `isel_rsxspv_val`, `spirv_module_val` | `spirv-val` | compare only |
| `mips_gtediff`, `mips_cpudiff`, `psxgpu_rastdiff` | `XSPE_XPS1EMU_DIR` (an xps1emu source folder) | not added |

## The GPU the tests use

The GPU tests open the build's GPU and no other (docs/run.md, "The GPU a run opens"). The configure pins that
GPU's driver in `XSPE_VK_ICD`, an ICD manifest, and every test that ctest runs gets `VK_DRIVER_FILES` and
`VK_ICD_FILENAMES` that name it. The presenter then opens the GPU by the identity in `<build>/gen/vkgpu.h`, not by
its index. It says `present: Vulkan device N of M, NAME (the build's device)` on stderr. `present_gpu` fails when
NAME is not the build's GPU.

- Some hosts run a desktop on a GPU (on fbsd-srv, GPU 0 is the Intel iGPU of the XFCE desktop). On such a host,
  export `VK_DRIVER_FILES` and `VK_ICD_FILENAMES` to lavapipe (`/usr/local/share/vulkan/icd.d/lvp_icd.x86_64.json`),
  or pass `-DXSPE_VK_ICD=<that file>`. Then no probe sees the iGPU. Check that `cmake` says
  `Build GPU: Vulkan GPU 0 of .../lvp_icd.x86_64.json, llvmpipe`.
- Check `ctest -R present_gpu -V | grep 'present: Vulkan device'` names llvmpipe before you run more GPU tests.
- Do not set `KIT_*` environment variables (`tools/ci/check-getenv.py` bans new environment reads). `present_gpu` checks that the opened device matches `<build>/gen/vkgpu.h`.
- A build of spec, profile or dynamic limits has no GPU of its own. It takes the first discrete GPU, else device 0.
  Give it `-DXSPE_VK_ICD` so that its tests stay on lavapipe.

A skip is not a pass. Name in the PR each test that skipped and why. A test that CMake did not add does not
show at all. Count the tests with `ctest -N` when the number looks low.

## A test of your own

- Put the test in `tests/<area>/`, and add it in that `tests.cmake` with `xspe_eval_test(name files...)` or
  `xspe_lower_test(name files...)`. Load `${XSPE_CORE}` first, then only what the test needs.
- A fix needs a test that fails without the fix. Run it on the code before the fix to show that it fails.
- Write the program of the test from the description: assemble it, or make it at random with a fixed seed. Never
  take a program, a texture or a sector from a game. The golden file holds only what the kit computed.
- A lowering test ends with `#-ctil (main)`, so that ECL also runs its entry.
- Golden tests that print what depends on the Vulkan limits use the limits of the specification
  (`XSPE_VK_PINNED`). Test a feature that the specification does not require in a separate test, with the support
  forced on.
