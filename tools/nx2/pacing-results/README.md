# NVN pipeline readiness and Mario Kart World frame pacing

## December 9 follow-up

On Windows with an RTX 4070, V7 completed a five-minute drive at 32.86 real FPS with the nominal 1440p target. Seven previously unseen pipelines had taken 355.70 ms to create together in an earlier drive. Starting V7 with only the learned portable records made all seven ready within 34 seconds of launch. The frame that reused them took 37.15 ms. The worst interval elsewhere on the course was 279.26 ms. All 29 intervals of 100 ms or more were clear of recorded pipeline driver calls. The frame budget report gives the cache conditions, timings and limits of this comparison. [Five-minute drive and frame budget](dec9-frame-budget.md) · [Cache pressure](cache-pressure-dec9.md)

## December 8 follow-up

The follow-up build gives live draws priority for exact saved pipeline recipes. It also corrects cropped image reduction and resolves a 5120×2880 host raster image into a 1280×720 window using all 16 contributing source pixels. On the verified 2× circuit comparison, acceleration improved from 30.29 to 32.57 real FPS against the preceding ScaleForce build, while the release phase fell from 34.56 to 31.93 FPS. The original December 6 measurements follow below. [Pipeline research](pipeline-followup.md) · [Image quality and measured frame times](nvn-image-quality.md) · [Lichii release comparison](lichii-comparison.md)

## December 6 course measurements

The 10-second Mario Bros. Circuit acceleration improved from 28.03 to 36.93 real FPS across two development builds. Its 95th-percentile frame interval fell from 53.80 to 41.40 ms. A steady 60 FPS requires 16.67 ms per frame. The last packaged build adds a queue-finish correction after this comparison.

## What ships

- Eligible NVN titles with a known title and build identity and disk shader caching enabled learn exact observed pipeline recipes automatically. The renderer checks portable observations against the current translation and device profile before publishing rebuilt pipelines to the normal lookup path. Bounded launch work continues in the background and yields to live demand, replay backlog and memory pressure.
- The archive scanner retains supported shader candidates, reuses a validated inventory when inputs are unchanged, and avoids equating archive membership with a complete graphics recipe. A 491-candidate comparison produced identical results and cut an unchanged inventory check from 17.86 s to 0.08 s. The explicit Vulkan pipeline-binary experiment was removed.
- Program registration starts CPU-side stage preparation. Sparse uploads reuse staging space, and capable Vulkan devices can feed complete sparse ASTC 8×8 tiles straight into the GPU conversion path for BC3. Edge tiles and unsupported configurations retain the existing path. Indexed page-owner lookup and generation-based mirror checks reduce repeated CPU work.
- Linked graphics executables retain the pipeline libraries they depend on across refresh. An End-only Vulkan marker can independently wake the exact queue-finish waiter after GPU completion and retirement of its own queue's predecessors. Ordered guest writes, fences and resource destruction still use the global completion prefix.

## Reproduce the comparison

1. Use the same game build, save, RNG seed (12345) and separate copies of the same initial recipe cache. Record the selected native cache key, translation epoch and counts restored. The earlier build could load 1,047 native graphics and compute entries. The later build migrated observations to a fresh epoch and checked all 1,184 seed records before the grid.
2. Use Vulkan NVN HLE, docked 1×, 100% speed, dynamic FPS, FIFO Relaxed, graphics pipeline libraries enabled and frame generation disabled. Capture accepted real host presents with `EDEN_VK_PRESENT_TIMING` set to an output CSV path. Disable detailed per-frame profiling for the comparison. The measured system ran Windows with an i5-13400F and RTX 4070, driver 610.88.
3. Select 50cc Mushroom Cup, Wiggler and Chargin’ Truck. Verify the Mario Bros. Circuit HUD and start arch after the countdown. Idle for five seconds, hold A for ten, then release it and observe for about 46 seconds. Count only real-to-real intervals with both ends inside the phase and check the recorder's dropped count.

| Phase | Earlier real FPS | Updated real FPS | Earlier / updated p95 | Earlier / updated intervals over 50 ms |
| --- | ---: | ---: | ---: | ---: |
| Grid idle | 26.74 | 35.86 | 55.75 / 39.95 ms | 13 of 138 / 3 of 187 |
| Hold A | 28.03 | 36.93 | 53.80 / 41.40 ms | 20 of 280 / 4 of 369 |
| Release | 30.06 | 37.76 | 53.98 / 41.68 ms | 147 of 1,383 / 45 of 1,744 |

Both recorders dropped zero samples. Race time, other racers and subsequent trajectories varied. Cache maturity and multiple code changes also differed between runs. The updated run still had a 263.81 ms interval after releasing A. The original five-minute no-input attract capture averaged 33.2 real FPS overall and 28.94 FPS from 110 to 260 seconds. The rotating demo changes scenes between launches. [Earlier phase statistics](earlier-course.json) · [Updated phase statistics](updated-course.json)

## Open issues and next experiments

[Pipeline preload follow-up](pipeline-followup.md) covers exact-recipe demand priority and related implementations in ANGLE, Fossilize, Dolphin and PPSSPP.

[Dec 9 cache-pressure audit](cache-pressure-dec9.md) covers pipeline coverage, texture residency and storage allocator accounting during the 30-second course protocol.

The [December 9 frame budget and five-minute drive](dec9-frame-budget.md) separates the remaining CPU, pipeline, texture and host-presentation costs. It includes the exact-seed comparison and the measured limits of each experiment.

1. **Prove warm readiness on a newly discovered hitch.** A graphics fast link took 154.0 ms, including 152.5 ms in driver creation, inside a 177.0 ms real-present interval. Both constituent shaders were missing from the seed. The resulting native cache contains the exact recipe and both shaders. Repeat the course from a copy of that cache and record the first actual bind and whether it waited. Pairing a successful bind with a ready timestamp distinguishes a cache hit from a route that simply missed the effect.
2. **Find an earlier source of exact draw state.** At command-list sealing or material activation, measure the lead before the first draw at which shaders, fixed state, attachments and live texture-query answers are all available. Compare that lead with driver creation time on held-out routes. Registration alone predicted only one of 117 slow builds under strict validation in one study. Four sampled archives supplied none of the stage identities for a separate set of 19 slow builds. A course readiness check becomes worthwhile when it reliably covers real demand at an acceptable loading cost. [Registration experiments](registration-predictions.md) · [Archive coverage](archive-coverage.md)
3. **Reduce serial draw preparation.** During the measured circuit segment, replay submission consumed roughly 16–21 ms of elapsed time per present and the guest speed limiter reported zero time. An independent instrumented run observed roughly 1,071 draw preparations per frame. Sample pass and list identities across adjacent frames, verify equality, classify changing inputs and measure exclusive CPU time that a cache hit could avoid. Preserve guest writes, alias changes, barrier order and in-flight lifetimes. A two-worker replay model estimated only 0.90 ms median improvement. [Draw reuse evidence](draw-reuse.md)
4. **Verify the queue fix and device-loss behavior independently.** A 20.15-second transition had four waits on one guest event. A real Vulkan fixture reproduced the peer-queue blockage. Seek an in-game independent marker wake and record the waiting and signaling sequences. Earlier trials also reported Vulkan device loss. A passing transition does not establish its cause.
5. **Repeat on AMD and Linux.** Compare cold and warm runs on each platform with the same route and cache procedure. Record first-use waits, p95, p99, the worst real-present gap, drops and rendering correctness. If exact lookahead still leaves expensive first-ever effects, a precompiled generic shader for one *measured* family is a research option. Check rendering equivalence and ordinary frame cost before expanding it.

## December 6 validation boundary

The measured earlier and updated CLI hashes begin with `347cc6bc` and `cc10955d`. The packaged CLI with the queue correction begins with `4bf4479a`. It passed all 308 assertions in the focused queue-finish and guest-wakeup fixtures. The broader rendering suite had 1,060 passing cases, two failures reproduced on the earlier build (ASTC smart-BC selection and a no-target asynchronous draw), and 20 skips. The packaged build's five-minute repeat was stopped at 94 seconds and its fixed-course repeat is outstanding. Hardware coverage in these results is Windows/NVIDIA.
