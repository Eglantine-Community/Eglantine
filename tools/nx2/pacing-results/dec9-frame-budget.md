# Mario Kart World frame budget, December 9

The fixed route starts at the visually verified Mario Bros. Circuit grid. It measures successful real Vulkan presentations at 100% emulation speed. The short comparison uses 30 seconds of acceleration and a separately scored release. The longer course uses 30 seconds of acceleration, 16 seconds of release and a further 254 seconds of acceleration. Menu navigation and loading precede the scored window. Windows/NVIDIA measurements use a hidden window with audio muted. The 1440p setting selects a nominal internal render target. The V7 pacing capture used a 1280×720 drawable. Separate picture checks used a physical 2560×1440 drawable. There are no frame-generated samples in the results.

## Where a 16.67 ms frame goes

| Observation | Measured cost | Architectural consequence |
| --- | --- | --- |
| Replay during the original instrumented acceleration window | 20.72 ms dispatch per present. The queue separately spent 3.94 ms per present empty and 2.33 ms with parked work. | A 15 ms replay target leaves 1.67 ms for variability. Reducing dispatch from 20.72 to 15 ms requires about 28% less time on that thread. An empty queue needs a producer-side explanation. |
| GPU commands in the instrumented acceleration window | About 4.93 ms of measured GPU command execution per present. Work spanned about 28 ms with gaps. | GPU execution has room in typical frames. GPU completion remains a dependency for several large stalls. |
| Graphics preparation in a detailed 960-frame sample | 16.90 ms per frame, including 4.33 ms for beginning passes, 3.20 ms building descriptors, 1.75 ms finishing and pushing them, 1.67 ms resolving pipelines, 1.66 ms preparing resources outside passes and 1.65 ms preparing vertex/index streams. | Reusing only descriptor packing cannot close the frame budget. Test reusable portions of a draw independently, retaining the live synchronization and resource checks required for each use. |
| Mirror prefetch in the extended diagnostic | 2.32 ms per present. Tracker work accounted for 1.62 ms, explicit page arming 0.29 ms, and bitmap operations 0.075 ms. | Count protection changes that affect the effective page permissions before changing the tracker. Measure both the CPU cost and the GPU cost of any additional host-memory reads. |

These measurements come from different instruments and partly overlapping scopes. Adding the rows would double-count work. For each change, compare the same phase on the same machine, keep a clean control and inspect both accepted real presentation intervals and the stage the change is meant to shorten.

## Approaches from other renderers

- ANGLE creates shader libraries at program link, uses dynamic state to limit variants, and rate-limits background optimization. Two cold NVN pipelines spent 126.8 and 104.9 ms in pre-raster driver creation and about 0.01 ms each on the final link. An NVN program can arrive minutes before the live render-pass layout and guest resource bindings become available. Test whether preparing the vertex code with a different valid render pass warms the driver enough to shorten the eventual exact pipeline build. Only the exact pipeline is bound. [ANGLE pipeline creation](https://github.com/google/angle/blob/main/src/libANGLE/renderer/vulkan/doc/PipelineCreation.md) · [Vulkan graphics pipeline library specification](https://docs.vulkan.org/features/latest/features/proposals/VK_EXT_graphics_pipeline_library.html)
- DXVK makes shader registration an opportunity to compile graphics libraries. The held-out NVN sample predicts all 53 vertex resource answers from earlier observations at the same stage, bank and offset. It predicts only 64 of 91 answers across all shader stages. A prediction can justify a budgeted compilation experiment, and the draw still needs to verify the complete actual recipe. [DXVK](https://github.com/doitsujin/dxvk) · [NVN pipeline experiments](pipeline-followup.md)
- Fossilize records the inputs to Vulkan object creation and replays them on the target device. NVN's equivalent opportunity is local portable recipe history. The candidate gives early chronological observations more startup work, which lets a new native cache epoch rebuild known course recipes before play. First-ever state still needs live information. [Fossilize](https://github.com/ValveSoftware/Fossilize) · [Archive coverage study](archive-coverage.md)
- Dolphin can use a generic shader during first-use specialization. An equivalent for arbitrary NVN guest shaders would need to implement the guest shader operations and descriptor semantics correctly under a bounded GPU budget. No such fallback has been validated here. [Dolphin performance guide](https://dolphin-emu.org/docs/guides/performance-guide/)
- Lichii build 596 improved the emulated GPU path by overlapping frame work and reducing follower stalls. NVN uses a different recorder and replay queue. The relevant experiment is to link a waiting marker to its actual producer, its earlier work on that queue, any wait on the other queue and the GPU completion. The observed long waits have same-queue predecessors. Reordering the marker ahead of them would report unfinished work as complete. [Lichii PR 3190](https://github.com/zortos293/Lichii/pull/3190) · [Local comparison](lichii-comparison.md)

## What can cause a visible gap

1. **A missing pipeline.** The short-seed reference had a cluster of thirteen missing graphics recipes. The largest real gap exceeded 370 ms. On a later build, two different cold keys spent most of their time in the pre-raster library. A later short-seed route had 23 on-course graphics demands, all ready within 6.49 ms. Compare keys and their actual demand timestamps before attributing a change to preloading.
2. **Sparse residency or texture upload.** A 678-bind operation occupied a replay-thread fence wait for 65.4 ms in one capture. Eligible residency work can now wait on the GPU while replay continues, with in-flight storage retained. A different 7640×7664 texture repeatedly appeared during that part of the course. In the detailed run its initial upload covered all 13 mip levels and produced 78,079,728 BC3 bytes. The measured GPU conversion and copies took 7.9 ms. The adjacent sparse binds belonged to a different image. [Cache and texture investigation](cache-pressure-dec9.md)
3. **A wait after recording or GPU completion.** A 211 ms real gap included about 188 ms between physical queue submission and observed completion of its producer. A different 105 ms gap included 73 ms between observed NVN GPU completion and accepted host presentation. The latter capture used a hidden Windows surface and heavy diagnostics. Measure queue handoff, wakeup, swapchain acquisition, locks and presentation separately before changing a wait. Neither gap contained a corresponding pipeline build.
4. **Runtime memory pressure.** Pipeline record counts remained below the configured bounds. At 1× the texture cache nevertheless suffered 3,392 pressure removals in ten seconds while its allocator accumulated reusable space. At legacy 2×, a 2560×1440 display run used about 1,492 MiB beyond the reported device budget, and reported 625 restores of demoted objects. The two pressure cases call for different policies. [Cache pressure and allocation accounting](cache-pressure-dec9.md)

## The five-minute drive

V5 used the 1440p docked target, Normal process priority and a native cache trained on the short course. The 300-second scoring period began at the verified grid. The Vulkan presenter reported 9,639 intervals, zero dropped samples and a clean shutdown. Cache-pressure counters recorded zero pressure evictions in this run.

| Window | Real intervals | Real FPS | p95 | p99 | Worst gap | Intervals over 50 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| First 30 seconds accelerating | 959 | 31.98 | 46.50 ms | 56.90 ms | 108.95 ms | 33 |
| Last 254 seconds accelerating | 8,129 | 32.01 | 50.13 ms | 72.88 ms | 379.57 ms | 413 |
| All 300 seconds, including release | 9,639 | 32.13 | 49.81 ms | 68.70 ms | 379.57 ms | 473 |

Seven synchronous graphics pipeline builds occupied 355.70 ms of the 379.57 ms gap. All seven stage combinations were absent from the starting portable and native histories. All seven were saved in the completed run at portable positions 1,953–1,959. A subsequent launch with the resulting native archive reported all seven ready by 21.31 seconds from launch. They recurred together in submission 65,075 at 329.58 seconds. The trace confirmed zero demand misses or overlapping driver compilation for those keys. The enclosing real-present interval was 32.39 ms. This verifies readiness at the repeat encounter under a different race trajectory.

Across all 300 seconds, the traced repeat averaged 32.32 FPS with 508 intervals over 50 ms and a different 382.62 ms worst gap. Resolving that identified pipeline burst did not resolve the longer drive's other hitches.

Five previously unseen vertex programs accounted for 340.08 ms of driver compilation in the second gap. The scanner saw four upcoming materials 27–302 ms before demand. It declined them because it lacked the vertex attribute masks needed to compute exact pipeline keys. The game had registered their programs about five minutes earlier. V7 retains a compact mask after evicting the much larger shader analysis. A regression test forces eviction and verifies that the scanner and the draw still compute the same key. Programs that have never completed analysis can still miss.

The completed portable file contained 2,001 valid recipes in 35,031,459 bytes. A read-only check of the user's existing archive found 1,321 valid recipes in 21,185,563 bytes, with no damaged tail. Both were below the 4,096-record and 64 MiB bounds. The previous writer stopped recording once a bound was reached. V7 preserves that primary file and can record new observations in a rotating companion file limited to 512 records and 12 MiB. A forced-limit test exercises retention and recovery from a failed replacement. The original seven missing recipes all reached ready state within 34 seconds of a V7 launch supplied with just the portable records and an empty native cache. They recurred together at 257.83 seconds in submission 53,102. The enclosing real presentation interval was 37.15 ms.

Two attempts to prepare a substitute for an unknown recipe failed offline checks. Across 18 native recipe trials, warming the vertex code with a different render-pass or pipeline layout still left the real target taking 23–90 ms. Building the exact target again took about 0.015 ms. Across 14 expensive vertex shaders, none shared an instruction and operand-count profile with an earlier shader in its respective cache. Changing only constants or debug information cannot make these observed shaders equivalent.

The V7 portable-only 1440p run finished with 9,856 accepted intervals, 32.86 FPS, a 27.15 ms median, 49.51 ms p95 and 70.49 ms p99. There were 472 intervals over 50 ms. Its worst gap was 279.26 ms. None of its 29 gaps of at least 100 ms overlapped any of the 1,354 recorded pipeline driver spans. The trace for this run lacks the producer, GPU completion and presentation-worker timestamps needed to assign those residual gaps. Just 57 intervals met the 16.67 ms goal. Across the full five minutes, the average interval was 30.44 ms, leaving a gap of 13.77 ms per frame to sustained 60 FPS. The cache seed and race trajectories differ across runs, so their average FPS difference does not isolate a build speedup.

One V5 training launch before the completed drive lost the Vulkan device before the title screen. Windows recorded an NVIDIA driver reset. The same build completed training on the next attempt from the untouched seed. Several December 6 runs exhibited a similar startup failure on earlier builds. The failed V5 run was at 1:1 scale with zero pressure passes. The cause remains unresolved.

## Preparing a first-use pipeline

On a five-minute drive starting from a shorter 1,790-record portable history, the ordinary V7 scanner reached genuinely new vertex programs. In one submission, seven pre-raster driver calls totaled 49.65 ms and overlapped within 25.71 ms. In another, four calls totaled 29.01 ms within 8.11 ms. Their enclosing presentation intervals were 74.22 and 45.69 ms. This confirms the driver executed exact preparation concurrently on this machine.

A separate trial allowed a worker to prepare an upcoming draw even when the scanner lacked its vertex mask. A deterministic two-worker fixture passed. Across the full drive, 296 graphics demands and 194 ordinary prefetch-use events occurred, with zero missing-mask admissions for the experimental worker. The release keeps the ordinary scanner and compact vertex facts enabled. The additional worker remains a lab experiment.

## Where the remaining long frames waited

A five-minute repeat from the same 2,001 portable observations recorded guest submission, replay, GPU completion observation and presentation-worker milestones. It averaged 32.54 real FPS and captured all 23 intervals over 100 ms without a reported sample drop. The slowest intervals ended at different stages.

| Real interval | What had happened by the end of the gap |
| --- | --- |
| 199.50 ms | The guest enqueued the closing NVN submission 178.42 ms into the interval. Replay recorded that submission in 0.023 ms. The guest-side reason for the late enqueue remains open. |
| 196.28 ms | The presentation queue received the frame at 20.94 ms and GPU completion was observed at 22.55 ms. The presentation worker dequeued it at 196.13 ms, then reached accepted presentation in 0.14 ms. |
| 149.49 ms | Another queued frame waited 128.28 ms for the presentation worker to dequeue it. |
| 154.76 and 140.01 ms | Earlier work on the closing frame's queue spent 150.92 and 136.60 ms in the replay recording stage. The guest waited on the downstream fence. In the 154.76 ms gap, another virtual stream created seven pipeline keys with 127.75 ms of overlapping driver activity. Its first two were cold at demand. Subsequent draws used exact keys prepared by the scanner. The overlapping recording window alone does not establish how long each thread was running. |

Waiting for a drawable, driving the GPU and preparing pipelines require different fixes. The queue timestamps establish which work had finished. CPU scheduling samples or finer recording scopes are needed to explain the elapsed time inside the remaining stages.

A second instrumented drive captured the present worker waiting for a queue item at the beginning of all 48 measured queue delays of at least 50 ms. There were zero simultaneous drain waiters. In the longest example, the previous frame had already been recycled 25.72 ms before enqueue. The new frame waited 179.53 ms between the enqueue stamp and dequeue, then reached accepted presentation in 0.56 ms. The enqueue stamp precedes the actual notification. The trace cannot distinguish a delayed notifier, delayed wakeup or host scheduling.

In that same drive a lab scanner tried to prepare exact pipelines immediately after a guest event wait had completed. It made 37,685 attempts during the scored course and admitted zero pipelines. All 13 admissions occurred in menus or loading, and only three were ready before live demand. The experiment added about 17.6 MB of diagnostic text across the full launch. V7 retains the ordinary scanner.

A controlled build sent NVN frames directly to the existing Vulkan presentation path with the separate presentation worker disabled. It completed the route with the same 2,001 portable seed records. Relative to the worker capture, average FPS fell from 32.54 to 32.03, p99 rose from 73.65 to 82.40 ms, and intervals over 50 ms rose from 456 to 1,286. In the worst three gaps (762, 385 and 312 ms), 741, 364 and 289 ms had already elapsed before the closing NVN submission was enqueued. The closing swapchain acquire and present calls each took under 0.1 ms. Removing the worker did not cure the long frames. V7 keeps asynchronous presentation.

## Clean package comparison

These five-minute drives used the same ten starting cache files, no detailed pipeline or replay tracing, Normal process priority and the same input schedule. The seed included 1,885 portable observations. V5 recognized its native cache. V7 rebuilt against its new native epoch. The course trajectories can diverge after the initial grid.

| Build | Real FPS | Median | p95 | p99 | Worst | Intervals over 50 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| V5 | 32.13 | 27.86 ms | 49.81 ms | 68.70 ms | 379.57 ms | 473 |
| V7 | 32.27 | 27.81 ms | 51.02 ms | 72.73 ms | 440.88 ms | 546 |

The 254-second sustained-acceleration phase produced exactly 8,129 accepted intervals and 32.01 FPS on each build. V7 completed the route with zero reported capture drops, device losses or texture pressure evictions. It removed the previously measured seven-pipeline hitch when their portable observations were available. This clean run found no steady-state throughput gain and had more long frames.

An earlier short comparison suggested that changing how the guest timer thread waits might help throughput. A four-run crossover used identical executable and cache bytes. In the first pair, switching to the experimental wait increased speed from 33.85 to 36.93 FPS. In the reverse pair, the experimental wait scored 31.20 FPS and the stock wait scored 32.14 FPS. Timer-thread CPU use was 27.64–27.69 seconds in each 28-second measurement. The result did not reproduce, so the release retains the existing timer behavior.

## Handoff at pause

The tested V7 source is commit `5e62346`. The five-minute clean comparison above is the release baseline. The observations below came from separate instrumented Windows/RTX 4070 runs. AMD and Linux performance remain unmeasured.

- **Guest submission stalls.** In all 42 sampled long intervals between the guest thread's presentation calls, that thread spent more than half the interval waiting for another guest thread to signal an address. Its median wait was 114.61 ms. Once runnable, it resumed in a median 0.005 ms and at most 0.007 ms. For one 300.49 ms real presentation gap, the producer spent 310.23 ms in an arbitration wait in its overlapping guest interval. It resumed about 0.004 ms after the signal. The guest and host intervals have different endpoints.
- **CPU compilation and protection work.** In a separate capture, total completed guest JIT block compilation accounted for at most 2.51 ms in any of 40 sampled long producer intervals. Across 9,240 accepted presentations in complete scored sampling windows, redundant memory-protection calls cost about 0.18 ms per frame. A four-run CPU benchmark preserved dirty-page results. The release uses the measured stock behavior, and the data bound the potential value of this particular optimization.
- **Where to resume.** Follow the address-arbitration signal back to the guest thread that supplied it. Compare that thread's preceding waits, NVN submissions and time running on its host CPU. This separates late guest work from a late dependency. The final diagnostic for following this chain passed 335 assertions in 21 cases. Its game run stopped cleanly at the title screen after 57.6 seconds when work was paused, before the scored course began. Presentation-worker delays after GPU completion are a separate remaining source of stalls.
