<!-- SPDX-License-Identifier: GPL-3.0-or-later -->

# Open work: GPUs, shaders and presentation

Back to [docs/todo.md](../todo.md).

## grv on i915

Every exact float kind passes on the UHD 630 (fsqrt and frsq, expanded since, on the EU guest only: i915_grvfdev not
yet run on a device); BC1-7 and E5B9G9R9 decoders match. Open:

1. **Register spilling, then ASTC.** The three ASTC decoders run out of registers. Proposed design: spill
   everywhere (store after the definition, reload at each use), victims with the furthest last use, retry on each
   refusal; θ/γ values that share registers excluded. **Target: open question for the user.** The user chose
   linear scratch first, hardware scratch once measured; the linear frame lacks a per-thread index on 2-D
   dispatch and needs new data-port messages, while Mesa's hardware scratch (MEDIA_VFE_STATE per-thread scratch,
   scratch block messages) is simpler to emit. Proposal: ask whether to go straight to hardware scratch.
2. **grv to SPIR-V and the reference test.** Started: src/isel/grvspv.lisp lowers the integer and bool kinds,
   γ/θ as structured control flow, storage buffers, atomics, the barrier and the exact float kinds (its plans
   the build's on the host table :spv-grv, a float form's NaN results the kit's quiet NaN); isel_grvspv_gpu runs
   its graphs on lavapipe against grvrun.lisp, bit for bit. Open: images, the graphics stage's kinds (inputs,
   outputs, kill, constant banks, samples, derivatives), 64-bit kinds, codec-call frames, the kit's wiring
   (cmake/kit.cmake's plans, a caller), texdec.lisp moved into tests/ as the reference and the metrics test
   (exact diffs, max abs diff, PSNR, SSIM or ΔE) on lavapipe and i915. A device whose
   shaderDenormPreserveFloat32 is false (lavapipe) flushes f32 subnormals whatever the module declares: refuse
   the float kinds there, or plan them to the flushed meaning as the Adreno does (a question for the user).
3. **Transcendentals in exact builds** are refused, since core's fex2/flg2/fsin/fcos come from the host libm and
   are not correctly rounded. Proposal: make core's versions correctly rounded (src/core/fwide.lisp is close),
   then derive exact sequences.
4. **NaN canonicalization** costs 2 instructions per float op in exact builds; `XSPE_FLOAT_MODEL=unsafe` now
   drops it in `src/isel/grvi915.lisp` (any NaN payload), keeping `0x7FC00000` / `0x7E00` in exact builds.
   Verified on the EU guest (`-2` instructions per float op across `i915_grvf` / `isel_grvi915_unsafe`);
   not yet measured on the device.
5. **The plan for transcoding** (ASTC ↔ BC as a solver problem) is in docs/transcode.md, not started.

## Windows and present

[docs/window.md](../window.md). From the multiplexer, DOS VBE and win_raw work.

1. **The direct present (no copy under MAILBOX and IMMEDIATE) is no faster on either driver.** Lavapipe on Xvfb:
   21-46 ms frame end to present return, against 6-23 ms copied. ANV through a headless surface (no DRI3 on
   Xvfb): MAILBOX direct 0.5-1.0 ms average and 36 skipped frames in 600 (the acquire with timeout 0 finds no
   free image), FIFO copied 0.2-0.8 ms with none skipped; the headless surface offers no IMMEDIATE, so that run
   fell back to FIFO. A real display with a compositor and scanout is not measured. Done as option (c): copy
   against direct is a priced choice of the present command ISA (`:paths` in src/hostisa/gpu/vk.lisp,
   docs/hostisa.md), each device by its own measures: lavapipe's are the first, so a lavapipe build copies;
   present.c follows `HOSTISA_VULKAN_PATH`. A device with no measured paths (RADV, Turnip, ANV) keeps today's
   path, said once. Left: a direct present's price is one average, not a fit of each call. Proposal: measure
   each device's present paths with KIT_FRAME_STATS=2 (Turnip on the Poco M3 first), as its cost model's groups
   and `:vk-device`.
2. **DOS VBE.** (a) The 4F07h flip at vertical retrace against tearing (needs a second page): when a game shows
   tearing. (b) Done: `dosvbe.h`, `dosscr.c`, `screen.h`, and `dosload.S` (`X_VBE`) read the mode's
   `ModeInfoBlock` RGB mask sizes and field positions (`RedMaskSize`..`BlueFieldPosition` at +31..+36, or VBE 3.0
   `LinRedMaskSize`..`LinBlueFieldPosition` at +52..+57 when non-zero for linear framebuffers; standard
   `1:5:5:5`/`5:6:5`/`8:8:8` fallback only on `0/0/0` masks) for 15/16/24/32-bpp instead of hardcoding shifts
   (`tests/dos/vbe_fields.c`).
3. **Banked VBE 1.2** (for example the GD5430). Proposal: leave it out; a run on such a card says once that the
   picture is not shown.
4. **`KIT_VK_GPU`.** The user asked for it; the agent kept the documented `KIT_VK_DEVICE` (docs/run.md)
   instead. Ask the user: (a) add `KIT_VK_GPU` as an alias of `KIT_VK_DEVICE`, (b) rename to `KIT_VK_GPU`,
   (c) keep `KIT_VK_DEVICE` only.

## Dynamic builds

Build models (`docs/build-models.md`). Branch `dynbuild`, worktree `~/lisp-ps3-dyn`.

1. **A native-sampling twin of `present_texbc`** (the rest of the spec and profile native-format pick, whose
   goldens hold on lavapipe and RADV). `present_texbc` stays on the decode (`KIT_VK_OFF` of BC1..3): its random
   DXT blocks sampled by the device's own decoder differ from the exact decode (`src/core/codec/bc.lisp`) by up
   to 1 per channel on lavapipe (255 of 384 texels) and up to 2 on RADV (242 of 384). A native twin needs a
   per-channel tolerance on its `format NN:` lines (`tests/present/gpu.cmake` takes one only on `(x,y)` pixel
   lines, and only 1). Ask the Track 3 owner first; `present_texgpu` already samples BC1..3 natively on
   endpoint-only blocks.
2. **Metal has no dynamic form.** Baselines and dynamic builds take the spec tables (apple7).
3. **The mobile and Apple generic GPU cost models have one member each** (`vkmobile` = Mali-G715, `applegpu` =
   M5). Measure an Adreno and an older Apple GPU through ucas, then run the targets `cost_mean_<family>-regen`.

## Open GitHub issues

- [#64](https://github.com/scarletnx/xspe/issues/64) — tests: five PS4 GPU goldens differ on main (ps4_flow, ps4_tex, ps4_rect, ps4_state, ps4_cs)
- [#92](https://github.com/scarletnx/xspe/issues/92) — present: coloured garbage along the window's top and side edges
- [#176](https://github.com/scarletnx/xspe/issues/176) — gpu/mtl: native Metal backend for macOS and iOS (`docs/isa.md`, `src/files.cmake`, `src/isa/air/`)
- [#183](https://github.com/scarletnx/xspe/issues/183) — present/raster, present/sx: backend-neutral integer shader expressions for Metal compute rasterisation (`src/present/sx.lisp`, `src/present/raster.lisp`, `src/present/hosts.lisp`)
- [#184](https://github.com/scarletnx/xspe/issues/184) — isel: guest shader and GPU command lowering onto Metal (RSX, USSE, GCN, SPU) (`src/isa/mtl/`, `src/isa/air/`, `src/isel/`)
- [#185](https://github.com/scarletnx/xspe/issues/185) — test, ci: multi-level Metal validation harness and Vulkan-vs-Metal differential suite (`tests/isa/mtl/`, `tests/isa/air/`, `tests/present/`)
- [#230](https://github.com/scarletnx/xspe/issues/230) — GPU model: data from more UMA and dGPU devices
- [#244](https://github.com/scarletnx/xspe/issues/244) — cost: port RX 9060 XT (RDNA4/radv) UCAS compute-cost data to xspe (`tools/costgen/`, `src/isa/mtl/cost/apple-m5.lisp`)
- [#331](https://github.com/scarletnx/xspe/issues/331) — tools/vkcost: collect Vulkan command prices on cloud datacenter GPUs (T4, L4, A100, H100) (`tools/vkcost`)
- [#511](https://github.com/scarletnx/xspe/issues/511) — tests: xspe's GPU goldens on an NVIDIA GPU, which differ and why
- [#526](https://github.com/scarletnx/xspe/issues/526) — cmake, isa/wgpu: webgpu.h generator (tools/wgpugen) and build-time capability profiles (cmake/wgpulimits.cmake) (`tools/mtlgen/`, `cmake/mtllimits.cmake`, `CMakeLists.txt`)
- [#528](https://github.com/scarletnx/xspe/issues/528) — isa/wgpu: describe WebGPU API commands, formats, cost model and reference trace (`src/core/gfx/gfx.lisp`, `src/isa/vk/`, `src/isa/mtl/`)
- [#529](https://github.com/scarletnx/xspe/issues/529) — isa/wgsl: describe WGSL as a bidirectional GPU shader ISA (`src/core/shade.lisp`, `src/isa/spirv/`, `src/isa/air/`)
- [#531](https://github.com/scarletnx/xspe/issues/531) — present, cmake: widen XSPE_GPU to wgpu and wire backend-neutral presenter core (`src/present/`, `src/files.cmake`, `cmake/kit.cmake`)
- [#532](https://github.com/scarletnx/xspe/issues/532) — present/raster, present/sx: lower backend-neutral integer shader expressions to WGSL compute (`src/present/sx.lisp`, `src/present/raster.lisp`, `src/present/detile.lisp`)
- [#533](https://github.com/scarletnx/xspe/issues/533) — isel: guest shader and GPU command lowering onto WebGPU and WGSL (RSX, USSE, GCN, SPU, Maxwell, PICA, GX) (`src/isel/`, `src/core/gfx/gfx.lisp`, `src/core/shade.lisp`)
- [#574](https://github.com/scarletnx/xspe/issues/574) — gpu: a Snapdragon (Adreno) host without Vulkan: its ISA in src/isa, a resolute on the kernel's devices (a Turnip replacement) (`src/isa`, `src/isa/`, `src/isa/adreno`)
- [#727](https://github.com/scarletnx/xspe/issues/727) — rsx: the reports' and notifies' initial values (RPCS3 sets timestamp and pad to -1, xspe zeroes them)
- [#848](https://github.com/scarletnx/xspe/issues/848) — vk: a SPIR-V instruction the driver table turns off has no other covering (`tools/ctil/resolute/vulkan/bans.h`)
- [#876](https://github.com/scarletnx/xspe/issues/876) — rdna: a KIT_AMDGPU_DEVICE that does not open, or is not amdgpu's, falls back to the search unsaid (`src/isa/rdna/kmd.lisp`, `tools/ctil/resolute/amdgpu/amdgpu.c`, `tests/isa/rdna/kmd.lisp`)
- [#1022](https://github.com/scarletnx/xspe/issues/1022) — adreno: the raw present writer on KGSL, UBWC scanout buffers (`src/isa/adreno/ubwc.lisp`, `tests/isa/adreno/ahbprobe.c`)
- [#1036](https://github.com/scarletnx/xspe/issues/1036) — tests/isa/i915: i915_pack_* fail on Linux, Mesa's u_endian.h needs HAVE_ENDIAN_H (`tests/isa/i915`, `tests/isa/i915/packjudge.cmake`)
- [#1066](https://github.com/scarletnx/xspe/issues/1066) — present: UMA GPUs (integrated, Adreno, Mali, Apple) take guest memory through copies (`src/core/gfx/input.lisp`, `tools/ctil/resolute/vulkan/present.c`, `docs/refs.md`)
