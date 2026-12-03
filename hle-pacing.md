# HLE pacing in Mario Kart World

The target is zero host-present intervals above 50 ms on a repeatable drive. The focused headless replay passed that threshold. The latest captured gameplay used the preceding build, and the result for the updated build still needs a drive.

## Changes

- Reuse Vulkan graphics pipeline library parts across shader sets when their compiled modules, layouts, render-pass compatibility, and part state match. The disk warmup builds the parts and leaves executable linking to the first request that needs it. [NVN renderer design](src/video_core/renderer_vulkan/nvn/DESIGN.md)
- Allow the opt-in bounded graphics lookahead to prepare exact requests on both the whole-pipeline and pipeline-library paths. Mario Kart World also prepares eligible compute pipelines when programs with no texture or image slots register. The dispatch uses the exact request and can take over queued speculative work. [Performance settings](docs/user/Performance.mdx)
- Keep fast-linked pipelines during play by default for Mario Kart World on NVIDIA. This avoids competing with mandatory builds for driver time. `EDEN_NX2_NVN_GPL_OPTIMIZE=1` restores optional background whole-pipeline builds for an A/B comparison. Cached recipes can still build whole pipelines at startup. [Performance settings](docs/user/Performance.mdx)
- Count host-present gaps above 50 ms in `PresentCadence` and add opt-in guest present-depth and replay GPU wait columns to `EDEN_NX2_FRAME_STATS`. These wait counters can overlap across threads. [Frame statistics](docs/user/Performance.mdx#safe-benchmarking)
- Recovered the local v19 recipe cache after the prior build changed its translation key. The offline migration checked full overlapping shader payloads and device, driver, and translation profile compatibility. It retained 1,236 graphics and 131 compute recipes under the new build key. The recovered recipes and gameplay captures stayed local.

## Verification

| Test | Result |
| --- | --- |
| Windows Release build and focused NVN, shader, and timing suite | 205 tests passed. The docs site also rebuilt. |
| Paced headless Vulkan replay | 768 frames across 12 runs, zero gaps above 50 ms, and a 42.921 ms maximum. Every framebuffer matched the reference. Each run used 64 distinct graphics pipeline keys and a fixed 30 ms synthetic guest-work budget. |
| Headless mandatory draw bursts | Repeated cold and warm routes with shared or distinct shader programs. The candidate recorded 2,592 draw intervals across the whole-pipeline, library, and lookahead arms. Its longest measured draw interval was 1.214 ms. |
| Injected NVIDIA driver contention | The control required draw took 66.0 ms with an injected delay on optional compilation. The Mario Kart World arm took 0.113 ms. This isolates the waits caused by a competing optional build. |
| Native Vulkan preload from saved recipes | The production loader accepted the cache and rebuilt all 1,367 graphics and compute pipelines from a temporary copy. The full cache flush took 40.741 seconds. |
| Saved gameplay and trace model | The latest gameplay log loaded zero recipes, created 771 pipelines at runtime, and showed at least 168 gaps over 50 ms in 982 logged intervals. In a separate drive with exact host intervals, removing all logged mandatory graphics and compute build time in the model still leaves 28 gaps over 50 ms, with a 98.385 ms maximum. |

The trace model aligns host-present intervals with the compile log, reproduces the original intervals, then subtracts the modeled time spent on logged mandatory builds while preserving the rest of the measured interval. It estimates the remaining stutter even with successful pipeline reuse.

To repeat the headless gate, generate reference pixels by running `[nvn-64-render]` in a known-good `tests` executable with `HLA64_TEST_IMAGE_OUTPUT` set to a file path. Then run the matrix with the candidate executable and an unused output directory. [Paced runner](tools/nx2/run_paced.py)

```text
python tools/nx2/run_paced.py <tests-executable> <baseline-pixels> <output-directory>
python tools/nx2/check_pacing.py cadence <eden_log.txt>
python tools/nx2/check_pacing.py raw <host-frame-intervals.csv>
```

## Next drive

1. Capture the full host-present interval series and a guest timing CSV. Set `EDEN_NX2_FRAME_STATS` to an absolute, writable CSV path before launching the build. Record one pass from startup and a second pass on the same route after the load finishes. Keep the save point, graphics settings, and driver fixed.
2. Check graphics and compute recipe loads and required builds in the run log. The restored recipes cover every graphics key that logged a mandatory build above 50 ms on the previous drive. Measure whether those pipelines are ready before first use. If a slow required build still blocks a frame, correlate the key with loader completion and first draw before changing queue priority or adding further lookahead.
3. For gaps that remain without a required build, align the host intervals with `guest_present_depth`, `replay_gpu_wait`, and the existing acquire, handover, and replay counters. Use GPU queue timestamps for gaps dominated by replay waits. This can locate the part of the frame budget that still needs work.
4. Repeat the 50 ms gate on the same gameplay route. Evaluate a later change against both the repeated drive and headless pixel parity.

## Archive and follow-up pass

The native Ampere pacing package matches source tree `ce5ecfd068c1f4f90933f17163e2cc19235f9ef7`, imported as `95672bc`. The integration changed 42 paths from its upstream merge base. It added bounded exact graphics lookahead, optional reuse of whole-pipeline translations and shader modules, recipe and static Vulkan cache tooling, corrected GPU flight retirement and noncoherent staging ownership, smaller recorder allocations, exact LDR ASTC interpolation, and the optional Windows waitable host timer.

The next captured drive confirmed that the recovered cache loaded 1,367 pipelines. It still had 160 gaps over 50 ms in 3,144 intervals. The first required compute dispatch waited 1,051 ms behind recipe preload. A later 490.74 ms gap overlapped 438 ms of mandatory graphics creation. The drive appended another 230 exact recipes, producing 1,597 for the next preload.

- Mario Kart World now interleaves saved compute and graphics builds. Three alternating warm-driver native Vulkan pairs moved median first compute readiness from 805.790 to 137.753 ms and final compute readiness from 844.249 to 220.500 ms. First graphics readiness stayed near 139 ms. All 1,597 recipes rebuilt in both arms.
- GPL links no longer wait for unrelated busy helper work. With a 200 ms blocker on the helper, a matched headless control took 200.329 ms and the candidate took 0.156 ms. Both created four real parts and one executable.
- Texture pool retirement seeks to the pool's entries in the storage cache. In the CPU benchmark with 4,096 unrelated entries, P99 fell from 22.0 to 0.35 µs for a four-storage retirement. The headless regression verifies independent pools retain their images.
- Selected 8192-wide ASTC uploads reuse BC3 scratch across stripes. A paired 8192×8189 test matched 64 MiB of BC3 output byte for byte, reduced scratch from 319.9 to 80.0 MiB, and reduced median GPU upload time from 2.430 to 1.913 ms. The production replay test sampled all four stripes and the last row. Refined BC shader creation now follows the active quality setting.

Use `--texture-streaming` with the paced runner to combine the cold graphics keys with eight new sampled ASTC textures per normal frame and 64 on every eighth frame. The test checks texture samples as well as framebuffer parity. It includes the first frame and records pipeline waits, texture upload CPU work, submission time, and completion wait. The 50 ms gate applies to each full measured interval.

The final mixed run had zero gaps over 50 ms across 1,536 frames and 23,040 texture uploads. Its longest frame was 47.765 ms. The pipeline-only replay also passed with zero over 50 ms in 768 frames and a 36.690 ms maximum. Every framebuffer matched the reference. The focused suite passed 210 cases, and the final headless loader rebuilt all 1,597 installed recipes. An earlier mixed run had one 59.608 ms first frame on the whole-pipeline path, which is evidence of run-to-run cold-start variation.

The saved trace still has stalls after subtracting logged pipeline builds. In the next drive, measure the new recipe load and repeat a known route. For remaining graphics gaps, capture separate GPL part and executable driver-call spans and correlate them with frame boundaries. For other gaps, align the guest and GPU wait counters with host presents and track write-back wait periods separately from upload volume.

The user reported smoother play with frame rates around 30 FPS. The next drive averaged **26.04 real FPS** over its 133-second lower-throughput section, with 111 of 130 cadence windows in the 20–30 FPS range. A later 53-second ETW capture averaged **49.03 FPS** and had 18 of 2,609 intervals above 50 ms, with a 512.80 ms maximum. The drive still varied in speed and had visible gaps. Sustained 60 FPS remains the target.
