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
