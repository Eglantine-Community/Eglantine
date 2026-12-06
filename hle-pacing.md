# HLE pacing in Mario Kart World

The [subsequent pipeline and queue pacing investigation](tools/nx2/pacing-results/README.md) includes a measured course comparison, the final build's validation status, and experiments to pursue.

The target is zero host-present intervals above 50 ms on a repeatable drive. The focused headless replay passed that threshold. The latest captured gameplay used the preceding build, and the result for the updated build still needs a drive.

## Changes

- Reuse Vulkan graphics pipeline library parts across shader sets when their compiled modules, layouts, render-pass compatibility, and part state match. The disk warmup builds the parts and leaves executable linking to the first request that needs it. [NVN renderer design](src/video_core/renderer_vulkan/nvn/DESIGN.md)
- Mario Kart World uses bounded graphics lookahead to prepare exact requests on both the whole-pipeline and pipeline-library paths. It also prepares eligible compute pipelines when programs with no texture or image slots register. The dispatch uses the exact request and can take over queued speculative work. [Performance settings](docs/user/Performance.mdx)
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

The user reported smoother play with frame rates around 30 FPS. The next drive averaged **26.04 real FPS** over its 133-second lower-throughput section, with 111 of 130 cadence windows in the 20–30 FPS range. A later 53-second ETW capture included time in the menu and a return to driving. Its 49.03 FPS average combines both. Sustained 60 FPS during driving remains the target.

## Driving throughput

The later ETW sample captured a distinct driving segment at 25.89 FPS. Median frame time was 37.72 ms, with 10.06 ms of matched render packets outstanding and 27.16 ms without a matched render packet. The time without a matched packet can contain guest work, replay recording, synchronization and other costs. Subtracting every interval with matched render work in a budget scenario still leaves the driving segment at 36.41 FPS. In the earlier quiet driving segment, timed replay handling of submissions averaged 23.79 ms per present. Menu values serve as a control for the capture and a lighter workload for the headless fixture.

The warm headless workload runs five submissions per frame, with 679 indirect draws and 186 pass groups for driving and 31 indirect draws and 59 groups for the menu. It verifies the actual indirect draw count, transferred data, and pixel output. The shaders are synthetic, and buffer copies represent the observed shadow transfer volume. The trace-calibrated estimate preserves the live time outside the native A/B difference. Attributing that remaining time requires per-stage measurements. [Throughput benchmark](tools/nx2/mkw_throughput.py)

- In the vertex staging A/B, 85 vertex-free passes skipped 765 inherited imported vertex ranges per frame. Median headless time fell from 0.862 to 0.766 ms. The pass readbacks matched in both arms.
- For 275 write-back ranges covering 20.2 MiB, processing line-guard bitmaps by runs reduced median preparation time from 51.9 to 25.1 microseconds. Tests verified matching write-back bytes and guard behavior. Sorted uniform snapshot bindings also reuse overlapping GPU write-history lookups while preserving captured bytes.
- Mario Kart World can submit a ready batch when previous GPU work has completed and more replay commands are queued. A blocked-replay fixture verified earlier retirement with the correct copied bytes. The earlier steady-state fixture had mixed timings. Set `EDEN_NX2_NVN_MKW_FLUSH_IDLE_BATCH=0` to compare against the normal submission path.

All 252 focused cases passed. Five native A/B pairs had matching pixels and about 1.19 ms median for the simplified driving workload in both builds. The calibrated driving estimate stayed at 25.89 FPS. The candidate recorded two cold first-frame gaps above 50 ms in the mixed replay, with 25–30 ms of pipeline time in those frames. The published checkpoint reproduced the same two cold misses in the paired control. Later paired candidate runs had zero misses over 512 frames. The cold start variation prevents a universal 50 ms guarantee.

For the next capture, start ETW at the beginning of a repeatable driving section and enable `EDEN_NX2_FRAME_STATS` with a writable CSV file. Capture the same section with `EDEN_NX2_NVN_GPU_PROFILE=frame` to separate GPU spans and idle time. Compare the replay recording and GPU wait columns with the first packet and present timestamps. A driving-only recording gives a direct check against the 16.67 ms frame budget.

### Mixed headless throughput test

`tools/nx2/mkw_mixed_replay.py` runs identical baseline and candidate fixtures in alternating
order. Apply the same test-only fixture changes to both builds. The test overlaps a deterministic
CPU workload with production NVN replay, streams new ASTC textures every frame, and schedules
new graphics keys on different frames from the larger texture bursts. It limits outstanding work
to two frames and verifies output and work counts. The reported completion intervals describe
the synthetic replay, not gameplay FPS or display timing.

The replay changes index recorded external sync waits and avoid scanning pending retirements
until one can finish. Guest waits on a known completion sequence stay asleep for earlier
completions, and later timer inserts no longer wake the timer thread unnecessarily. Warm pipeline
memo hits keep the existing lookup; colliding state variants use a bounded secondary table.
Shadow range lookup filters by pool for large sparse sets without changing overlap or write-back
order. Packed linear texture upload avoids duplicate writes, and CPU texture transcodes wait only
for their own rows. These changes do not adjust the frame-depth limit or skip required draws.

### Larger throughput experiments

The warm headless fixture also has an arm with 275 real mirror write-back ranges (20.41 MiB) per
frame in place of the transfer-volume stand-in. This arm retains the indirect draws and pass groups
and checks every byte of the write-back pool plus framebuffer output. Run the two write-back paths
on the same test executable in alternating order:

```text
python tools/nx2/mkw_throughput.py writeback <tests-executable> <output-directory> --replicates 8
```

The isolated `[nvn-write-back-burst]` case verifies sparse, dense and guarded merges in Vulkan.
`[nvn-ubo-burst]` compares capture costs with identical ranges and bytes across repeated and
distinct bindings. `[nvn-leaf-sharing]` checks submit bytes, nested fallback and handle overwrite
with sharing enabled and disabled. None of these are game FPS or display timing.

## Standing-still follow-up

The 30-second Windows ETW recording counted 683 complete present intervals at
22.77 FPS. Median was 43.54 ms, P95 was 51.25 ms, and 51 intervals exceeded 50 ms.
The last pipeline compile preceded the capture. Warm replay submission handling
averaged 28.97 ms of elapsed time per present. A typical interval contained 30.89 ms
without a matched render packet outstanding. These counters can overlap and do
not directly identify CPU execution or GPU idle time.

- Trusted split vertex and index mirror ranges use the bitmap lookup while all
  raw-write epochs are zero. The indexed fixture checks 777 draws across five
  submissions, CPU tracker writes, and the existing raw-store tests cover the
  fallback. Across six paired runs the fixture mean fell from 1.484 to 1.419 ms.
- Page-tracker owners now have direct ID lookup during mirror arming and dirty
  collection. A native CPU test with 512 owners and 441 arm calls per frame took
  53–95 µs before the change and 7–9 µs afterward. The capture establishes copy-in
  volume but does not establish the number of relevant live tracked owners.
- Image descriptors keep their image-use index so they can read the final merged
  layout after image preparation. A 776-draw CPU test saved 8–37 µs with distinct
  sampled images. Repeated images were effectively flat. Native Vulkan checks
  exercised shared layouts, overlapping reads, and view replacement.
- Decoder release fences use the existing syncpoint notification with a 100 ms
  deadline. In 1,280 native samples, median wake latency fell from 761 to 9 µs.
  The capture does not establish how often this release wait bound a game frame.

Snapshot copy batching, repeated index resolution, and full mirror-prefetch
scan pruning had small or inconsistent frame-level returns in the paired trials.
The broader changes stayed out of the build.

`mkw_throughput.py writeback --phase standing` uses five submissions, 776 indirect
draws, 187 render groups, and 200 real write-back ranges covering 20.9 MiB per
frame. `--candidate` compares builds on the same workload, and `--trace-frames`
applies that measured delta to the original standing intervals. The fixture uses
simple shaders and does not reproduce guest execution, the game’s mesh workload,
or all of its queue dependencies. Pixel and complete write-back pool parity are
required. The build and tests ran without launching the emulator.

The matched standing Vulkan fixture recorded zero gaps over 50 ms in 840
frames per build. The median of the per-run medians fell by 0.019 ms. The mixed
CPU, pipeline, and texture fixture recorded zero in 224 frames per build. The
final paced cold-pipeline and texture matrix had zero in 768 frames, with a
37.210 ms maximum and matching pixels. The stock paced matrix had one 52.820 ms
first frame with 18.573 ms of pipeline work. Those cold results can vary with
driver state. Applying the standing replay delta to the recorded intervals
projects 22.78 FPS, so the synthetic results do not establish a substantial
gameplay speedup.

The matched stock and final broad suites reported the same 15 failing
assertions in the same seven tests. The final suite passed 847 tests and
skipped three. Separate native Vulkan checks passed the updated descriptor,
mirror, and view paths.

A private replay profile put the fixture at 1.51 ms of submission handling per
frame. Draw handling accounted for 0.70 ms and compute for 0.49 ms. These scopes
include nested work. The fixture recorded no event waits or synchronous replay
GPU waits. In the real capture, 682 of 683 longest no-packet gaps were bounded
by packets from the same Windows thread across two kernel contexts. This
identifies where to correlate the next capture with replay, presentation, and
driver scheduling. It does not identify the roles of the two contexts.

For that capture, collect `EDEN_NX2_FRAME_STATS` as a CSV and align it with NVN
timeline and GPU-segment markers from `EDEN_NX2_NVN_TIMELINE=1` and
`EDEN_NX2_NVN_GPU_PROFILE=frame`. Read the process's Windows thread descriptions
and capture thread scheduling in ETW to distinguish recording, waits, and
ready-thread delays. Use a separate diagnostic take because timeline logging
and added GPU timestamps change the workload. [Eglantine performance docs](https://docs.eglantine-emu.org/user/Performance) · [ScarletNX driver bugs](https://scarletnx.github.io/manual/driver-bugs/)

An initial headless trial appended a small test record to the installed local
recipe file. The original bytes were recovered and verified against the
pre-test SHA-256. The final build uses the same cache epoch, and subsequent
benchmark runs use isolated test cache paths.

### One-minute drive on the Windows build

The drive recorded 1,765 present intervals at 29.44 FPS, with a 32.46 ms
median, a 40.29 ms P95, and 20 gaps above 50 ms. The longest gap was
474.80 ms. The ETW and application cadence agreed in all 58 complete windows.
The longest two gaps overlapped 442 ms and 378 ms of logged pipeline creation.
Most of that time was in graphics pipeline creation inside the Vulkan driver.

Frames without an overlapping logged compile still had a 32.44 ms median.
The median frame contained 23.76 ms without a matched render packet outstanding
and 8.64 ms with one outstanding. Those intervals do not identify CPU execution
or GPU busy time. Replay handled about five guest submissions per present,
with 23.30 ms of accumulated submit-command elapsed time, 20 event waits, and
12 waits that parked a stream. The new warm test work should reproduce these
dependencies and verify that independent work can overlap without changing
guest-visible ordering. Exact first-use pipeline readiness is a separate test
for the large hitches.

Of the 1,755 compile-free intervals, 1,748 had the same two kernel contexts and
submitting thread around their longest gap. That gap had a 16.70 ms median, and
the common suffix contained 11–13 packets on the main context in roughly
0.22 ms. The prior present worker's packets had finished before the gap. Packet
completions from the new suffix usually extended past the current present, so
earlier acceptance can only help frame pacing if an affected completion also
advances the next frame.

The headless RTX 5080 workload exercised five submissions, 20 satisfied waits,
12 parked waits, 25 signals, 178 pass
groups, 247 indirect draws including two counted draws, and 85 mesh draws per
frame. It checked callback order, cross-queue guest bytes and full pixel output.
The event-boundary flush advanced GPU completion of a recorded prefix in a
controlled dependency test. Eight alternating pairs at each of two headless
queue depths showed no full-frame retirement gain, even when the prefix path
was exercised. The trial was kept out of the production build.

The installed recipe file now contains exact entries for all 11 graphics keys
from the two largest compile clusters. A native Vulkan test with the captured
create delays injected found that 67 ms of lookahead still left 375 ms and
306 ms on the required draw path. Around 420 ms of lead was necessary for the
largest cluster to fit in 50 ms in that model. Actual next-run recipe readiness
requires a repeat drive. Removing all logged compile overlap from the saved
drive projects 30.36 FPS and leaves 11 gaps above 50 ms.

The next capture can pair the Windows replay and presentation thread IDs with
active list, descriptor, mirror, and swapchain timings. The NVN timeline records
when the CPU has a finished command-buffer batch and when Vulkan accepts it.
The next comparison needs both times, a per-present CSV, and CPU scheduling
events to determine whether the warm gap is recording, blocking, or scheduling.

### Follow-up drive at 21.90 FPS

The next 60-second capture contained 1,313 present intervals, with a 44.11 ms
median, a 55.74 ms P95, and 160 gaps above 50 ms. The ETW and application cadence
matched in 56 of 56 complete windows. With log coverage and no recorded pipeline
build, 1,281 intervals still had a 44.11 ms median and 151 gaps above 50 ms.
The log ended before the final 21 intervals. The drive logged the same renderer
and core settings as the earlier 29.44 FPS drive. The two workloads differed,
so the comparison cannot isolate a change caused by the build.

Replay submit handling rose from 23.30 to 29.45 ms per present in the heartbeat
windows. Indirect draws rose from about 247 to 519 per present, while mesh draws
held near 85. Matched render packets were outstanding for 12.96 ms in a median
frame, with 30.36 ms outside those intervals. In 1,298 of the 1,302 frames with
no logged compile overlap, the longest gap ended at the same two-context
transition on one submitting thread. The median longest gap was 21.38 ms.
Guest sync waits accumulated 9.25 ms per present, with no timeouts and no
speed-limiter delay in the logged windows. Replay time and guest waits can
overlap. The capture did not enable frame stats or the NVN timeline, so it
does not separate command recording, scheduling, and blocking inside the gap.

Timed GPU work for BC stand-in uploads averaged 1.26 ms per present over 1,260
presents in complete contiguous timing blocks. The earlier drive averaged
0.29 ms over 1,140 measured presents. The latest trace's 121.71 ms frame with
no logged compile had 85.34 ms of matched render packets outstanding. A cluster
of large texture uploads completed inside that frame's interval. Packet lifetime
includes queueing and overlap, so this identifies a streaming burst to profile
without assigning its entire frame cost to texture processing.

The loader read all 1,883 saved pipeline recipes in 2.39 seconds. None of the
11 graphics keys from the previous drive's two largest compile clusters appeared
as new compiles in this capture. The latest drive's 551.84 ms and 261.70 ms hitches
overlapped 509.45 ms and 216.40 ms of logged pipeline creation. All ten graphics
recipes from those two clusters were appended to the installed cache. The
previous cache matched the byte prefix of the expanded file. Removing every
logged compile overlap from the new capture projects 22.40 FPS and leaves 154
gaps above 50 ms, so pipeline readiness primarily addresses the longest hitches.

## CPU replay updates

Three default-on changes build on `816e555b`. They use the same shader-cache key
as the base build.

| Change | Verification on Windows with an RTX 5080 |
| --- | --- |
| Inline writes (`ae250b9`) | An ordered scan and a per-buffer prefix-max query find writes fully covered by a single later write. Differential tests matched survivor masks and overlap-barrier indices, including unsigned endpoint wraparound. The 1,024-write shuffled CPU check took 373 → 61 µs. Across six headless GPU A/B pairs, median completion improved by 1.29 ms and p99 by 1.75 ms. Both memory pools matched byte for byte. |
| Vertex/index staging (`e372929`) | A reusable epoch-tagged table preserves first-use order and the largest range per address. Differential tests matched ranges, staged bytes, scan limits, and the exact stop position. The 180-draw CPU scan took 4.09 → 2.08 µs with reused ranges. GPU oracles matched and end-to-end timings varied between runs. |
| Recorder buffers (`029d3be`) | The final list owner can return word storage to a bounded try-lock pool. All 32 recorder tests passed with sharing off and on and recycling off, on, and unset. The tests held aliases through overwrite, eviction, and teardown. The repeated 16,384-draw CPU fixture took 1,026 → 894 µs. |

The separate stock sharing A/B counted 214 eligible submit copies totaling
24,544,944 bytes per arm. Sharing reduced median submit time from 1.60 to
0.50 µs for that fixture. The recycling change preserves submit copy behavior.
Set `EDEN_NX2_NVN_RECYCLE_RECORDED_WORDS=0` to compare with recycling disabled.

The headless drive fixture produced identical full readbacks across five paired
runs of 52 measured frames per arm. Khronos Vulkan synchronization validation
reported zero synchronization hazards in the inline, indexed staging, and
combined drive fixtures. Both arms reported the same device-extension
dependency error. The broad suite passed 851 cases and reproduced the base
build's seven failing cases and three skips.

The CPU and headless results measure fixture performance. The next gameplay
test is a warm FIFO A/B on the same route and cache. Compare p95 and p99
present intervals, count gaps over 50 ms, and measure large inline-batch
frequency and CPU time spent classifying writes in a separate profiling run.
Consider detached texture preallocation only if a cold-course trace shows
create and bind spikes with preparation lead. Consider recording later passes
on one worker only if warm traces identify independent pass recording on the
critical path. Keep the first submit serial in that experiment.

## Replay alias and mirror follow-up

The prior warm standing-still capture averaged 43.71 FPS over 1,311 frames. Its median was
22.09 ms, p95 was 29.46 ms, and p99 was 35.28 ms, with no interval above
50 ms. NVN list recording averaged 15.39 ms per present, including 11.30 ms
of draw preparation. The new paths target that work.

- Dense texture pools can search an exact index of GPU-written textures.
  Across six headless RTX 5080 pairs, median completion improved by 1.83 ms
  and p95 by 1.99 ms. The readbacks matched in every pair.
- Eligible read-only vertex and index mirrors rearm dirty pages when replay
  schedules a copy. The late-read Vulkan test reduced page-protection calls
  from 41 to 22 across 20 draws and verified the returned samples after
  the cold page was used again.
- The optional replay CSV records eligibility and fence phases, including
  terminal queue acceptance, host observation of GPU completion, and publication
  of guest-visible results. [Capture settings](docs/user/Performance.mdx#safe-benchmarking)

The focused Vulkan synchronization tests reported zero hazards. The broad suite
with the texture and mirror changes enabled passed 853 cases and reproduced the
base's seven failing cases and three skips. The later default-switch change was
built without a new test run. It enables these replay paths and the earlier
pipeline preparation, reuse, recorded-list sharing, and batching paths under
their existing eligibility rules. The shader-cache key stayed the same.

Measure the combined defaults on the same warmed gameplay route and cache.
Use separate diagnostic and frametime captures so CSV overhead stays out of
the p95 and p99 comparison.

## Prepared draws and scalar recorder calls

The warm driving capture on `e9b64f45` averaged 34.52 FPS, with a 27.75 ms
median and 38.14 ms p95. NVN replay averaged 19.10 ms per present, including
13.81 ms of draw preparation. Per-call guest NVN cost remains unmeasured.

- Consecutive draws can reuse a prepared read-only resource plan within the
  same Vulkan render pass. Indirect arguments still follow their ordered
  path, and each use of a read-only mirror checks for guest writes. RTX 5080
  tests matched all readback bytes across resource rebinds and a tracked CPU
  write. Median completion fell from 0.386 to 0.238 ms in the reuse-heavy
  fixture. Seven paired runs of the mixed driving fixture had no eligible
  runs and showed no measurable median change.
- Eligible scalar viewport and scissor calls can resume inside x86-64
  Dynarmic, using the normal recorder and preserving the guest return state.
  An AArch64 JIT fixture matched recorded bytes and guest registers, and
  exercised exhaustion, interruption, and fallback. Its timing left any
  speedup unproven.

Both paths are enabled by default under their eligibility checks. Set
`EDEN_NX2_NVN_PASS_RESOURCE_REUSE=0` or `EDEN_NX2_NVN_FAST_SVC=0` for an A/B.
The focused suite passed 245 assertions with zero Vulkan synchronization
hazards. The broad suite reproduced the same seven baseline failures. The
next warm FIFO drive should measure actual reuse frequency and frame timing
on the same route and cache.

## Material batching, sealed lists, and the 17:29 FIFO capture

The 30-second capture `mkw-fifo-pilot-trace-20261205-172742` matches the
packaged `eglantine_2.exe` by SHA-256. The comparison uses complete
guest-present intervals inside each marked window. Both drives used replay
diagnostics and covered different sequences of gameplay work.

| Moving FIFO capture | Frames | FPS | Median | p95 | p99 | Over 50 ms | Max |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Previous build `c3c1f4c` | 1,157 | 38.56 | 24.83 ms | 34.52 ms | 46.05 ms | 6 | 82.37 ms |
| `eglantine_2.exe` | 1,233 | 41.08 | 23.61 ms | 28.97 ms | 33.25 ms | 3 | 427.75 ms |

**Sustained throughput is still limited by NVN replay recording, especially
draw preparation.** Among the 1,226 intervals at or below 50 ms with zero
recorded pipeline time, list replay averaged 16.34 ms per present. It included 11.51 ms
of draw preparation, with descriptor building at 2.56 ms and mirror copy
preparation at 2.84 ms. Those scopes nest and can overlap. Guest fence waits
averaged 1.14 ms and queue submission averaged 0.79 ms. Replay GPU wait and
guest present-depth timers stayed at zero. The full run had zero intervals
at or under the 16.67 ms budget. Even an optimistic per-frame model
that removes half of draw preparation from the 1,226 ordinary intervals
leaves a 17.88 ms median and a 21.78 ms p95.

**Two graphics pipeline misses dominate the worst gaps.** The 114.35 ms
interval included 92.37 ms of pipeline lookup and creation, matching a 92.3 ms
graphics fast link in the log. The 427.75 ms interval included 400.68 ms in
that scope and coincided with five fast links totaling 400.0 ms. The loader
had already read 1,019 saved pipelines before the marked window. In the
85.79 ms interval with zero pipeline time, a 62.77 ms guest fence wait split
into 21.61 ms before queue acceptance and 41.15 ms from acceptance to host
completion observation. The second phase can include queue backlog, GPU
execution, and completion-thread scheduling. Device timestamps are needed
to separate those costs.

The shutdown report recorded zero material multi-draw calls, zero prepared
draw-plan hits, and zero parallel transfer bodies posted across the session.
The material and transfer paths therefore had no execution coverage in this
drive. Consumption of seal-time uniform templates is unmeasured in this
capture. Count rejection reasons by opcode, argument backing, material change,
and pass boundary in a marked warm window before widening the batching path.

In the eligible 512-draw RTX 5080 fixture, rotating snapshot-backed uniform
bindings reduced median completion from 326.3 to 174.4 µs across seven paired
runs. The sealed-list tests exercised 20 ready secondary transfer bodies and
four forced-late inline fallbacks. Pixels, buffer bytes, and completion order
matched. Seven pairs of the mixed headless replay matched every readback and
had zero gaps above 50 ms. The broad suite passed 863 cases and reproduced the
same seven baseline failures and three skips. [Performance switches](docs/user/Performance.mdx)
