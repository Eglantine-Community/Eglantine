# NVN pipeline preload follow-up

The native preload registers saved graphics and compute recipes before workers rebuild them. A synchronous request previously waited for the loader to finish indexing a miss, then joined every pending recipe with the same base key. A registered recipe could sit behind unrelated builds, and a same-key build could have different texture or image answers. [Earlier drive and fixture](../../../hle-pacing.md)

Required requests can build their registered saved recipe immediately. A worker and the request share one completion for that recipe. A request joins a running saved recipe only when the key and every stored query answer match current bindings. Graphics identity includes stage hashes, canonical state and render targets. Compute identity includes the program and local and shared memory overrides. The Vulkan call runs outside the cache registry lock. Unindexed misses can still wait for the loader, and a cold missing variant still follows normal translation and creation. The course gate, async draw policy and portable continuation retain their existing schedules.

## Upstream implementations

- ANGLE compares the draw's descriptor against the warmed pipeline subset before it waits for program post-link tasks. Its Vulkan design warms shader libraries at link time and reuses them when linking complete pipelines at draw time. NVN program registration currently lacks draw state and live descriptor answers. [Wait path](https://github.com/google/angle/blob/18529a15d8ad7f9535f69121d875e6bbc6cc35a6/src/libANGLE/renderer/vulkan/ProgramExecutableVk.cpp#L1089-L1115) · [Pipeline creation](https://github.com/google/angle/blob/18529a15d8ad7f9535f69121d875e6bbc6cc35a6/src/libANGLE/renderer/vulkan/doc/PipelineCreation.md)
- Fossilize captures Vulkan creation inputs and dependencies for replay on each host. Its replay checks resource type and hash before enqueuing graphics and compute creation. NVN already captures portable observations and rebuilds per host. A Vulkan capture by itself leaves guest shader bindings and never-observed recipes to the emulator. [Format purpose](https://github.com/ValveSoftware/Fossilize/blob/556da9ff7d7616704dda515756219ab1dab693ec/README.md#L4-L18) · [Replay queue](https://github.com/ValveSoftware/Fossilize/blob/556da9ff7d7616704dda515756219ab1dab693ec/cli/fossilize_replay.cpp#L2357-L2449)
- Dolphin puts on-demand compiles ahead of persistent-cache work. Its hybrid mode uses accurate GX ubershaders while specialized pipelines compile. NVN guest programs can have different GPU writes, descriptor layouts and resource behavior, so that fallback needs a separate measured implementation with rendering parity. [Compile priorities](https://github.com/dolphin-emu/dolphin/blob/d15875a37476671217867c7f794ce903d1993493/Source/Core/VideoCommon/ShaderCache.h#L168-L177) · [Draw path](https://github.com/dolphin-emu/dolphin/blob/d15875a37476671217867c7f794ce903d1993493/Source/Core/VideoCommon/VertexManagerBase.cpp)
- PPSSPP waits on a promise for the exact render-pass variant, and compiles a missing variant on the render thread outside the registry lock. Its MoltenVK study also measured contention inside a shared Vulkan pipeline cache. This points to measuring Vulkan call spans separately from queue wait when benchmarking NVN across drivers. [Exact render-pass variant](https://github.com/hrydgard/ppsspp/blob/bb39b048659872b258d84d533108f396440af795/Common/GPU/Vulkan/VulkanQueueRunner.cpp#L1202-L1226) · [Shared-cache measurements](https://github.com/hrydgard/ppsspp/blob/bb39b048659872b258d84d533108f396440af795/docs/shader-compilation.md#L35-L46)

## Coverage

- The earlier drive recorded a 1,051 ms synchronous wait on the first required compute dispatch with 1,367 preloaded recipes. The available summary does not separate indexing, queued delay and active Vulkan creation during that wait.
- The later course capture found a fast graphics link with 152.5 ms inside driver creation and two shaders missing from the seed. Prioritizing an exact saved recipe can help subsequent use of a recorded key. The first-ever build requires earlier knowledge, faster assembly or a correct rendering fallback. Registration found at most one exact slow match in 117 builds under the tested strict rule. [Course capture](README.md) · [Registration results](registration-predictions.md)
- The headless preload fixture gates all graphics driver calls and checks that a required cached compute dispatch returns while the gate is still closed, with one driver creation and no live retranslation. A second fixture gates a matching graphics variant, checks that the matching request joins it and checks that a different texture variant resolves while the gate is closed.

## First-seen graphics keys

The cold link for key `016242f1ff2b31b2` took 1.4 ms in translation and 152.5 ms in Vulkan assembly. Its vertex stage needed five live texture answers and its fragment stage needed two. Both stage hashes were absent from the carried-over seed. The assembly number covers graphics library creation and final linking together.

A CRC-checked join of the final native recipes to earlier fast links in the same run found 26 keys with matching vertex-input inputs and 218 with matching fragment-output inputs. No earlier key had the same complete fixed state. The vertex-input comparison used the capture's dynamic vertex-input form, the stage mask, topology, restart enable and color attachment presence. The fragment-output comparison used the stage mask, attachment formats and samples, saved blend and multisample words, sample mask and color-0 output presence. Each earlier key counted only when all its saved variants matched that projection. These comparisons reconstruct inputs from records. The capture did not log the actual part lookups or their durations. The existing library cache shares vertex-input and fragment-output libraries across shader programs, so the projection counts give little reason to schedule extra fixed-function builds for this hitch. [Vulkan library cache](../../../src/video_core/renderer_vulkan/vk_pipeline_library.cpp)

Program registration can prepare native stage analysis. Full translation uses the linked stages, relevant draw state and live texture and image answers. Shader-library creation also needs a compatible pipeline layout and render pass. Command-list sealing retains stable records and can collect uniform address ranges. The submitted list can inherit bindings, and recorded handles or uniform addresses alone do not establish the later contents used for texture queries. Replay lookahead can resolve exact requests with a frozen oracle across supported state commands, with a 350 µs scan deadline. Its opt-in list-entry path stops at controls such as barriers, clears and dispatches, where later answers can depend on earlier execution. The saved trace does not show whether the cold key was eligible for lookahead or how far before demand its full request first became available. [Sealed lists](../../../src/video_core/nvn/sealed_list_work.cpp) · [Replay lookahead](../../../src/video_core/renderer_vulkan/nvn/nvn_draw.cpp)

For a cold repeat, record the first registration and list-seal times and the first successful exact frozen request for each slow key. Record the first reason lookahead abstains, worker start, each Vulkan library hit, library creation or wait, final link, and first actual bind on the same clock as accepted presents. Compare the lead from the earliest exact request with the longest dependent creation path. A fixed-function warmup is worth testing if one of those subsets misses and accounts for a material share of the gap. If shader creation dominates, only move it earlier when the trace supplies sufficient exact stage, layout and oracle lead. A repeat with the recorded recipe can isolate readiness from cold creation.

## Startup recipe order

The initial background pass now resumes at the first observation left by the startup gate and reads
forward. A new native cache profile can then prepare recipes for the title and menus during the
same bounded startup window. The later continuation still alternates between recent and older
observations, pauses for GPU memory pressure and live work, and retains its time and work limits.

Three December 8 Windows/RTX 4070 launches used a fresh 2× native profile with an existing portable
seed and reached the verified Mario Bros. Circuit. The comparison joined CRC-checked final graphics
recipes to the documented seed by their stage tuple, normalized fixed state, host attachment formats
and complete stored query answers. Seed file hashes matched the launch manifests. The table counts
logged synchronous graphics builds lasting at least 50 ms. The two ordering columns use each run's
actual initial background visit count and calculate how many of those exact seed observations each
ordering could reach. Translation time, driver work and memory pressure can change the actual
number of visits and readiness time.

| December 8 run | Slow synchronous builds | Exact in seed | Initial background visits | Prior mixed order | Chronological order |
| --- | ---: | ---: | ---: | ---: | ---: |
| Baseline 2× | 133 | 71 | 242 | 0 | 12 |
| Refined 2× | 36 | 9 | 513 | 0 | 5 |
| Final 2× | 38 | 22 | 513 | 0 | 18 |

The newly reachable builds took 852.0, 360.6 and 1,261.6 ms summed across the respective runs. This
measures the opportunity to move known exact work earlier. In the final run, none of the 19 accepted
real-present intervals over 50 ms inside the verified grid, acceleration or released windows overlapped
a logged graphics compile after aligning the log's capture-start marker to the host clock. The title
window had graphics builds inside several of its largest gaps. Those results distinguish pipeline
readiness during startup from the remaining circuit pacing problem.

The guest frame statistics and accepted Vulkan present CSVs can be matched by exact NVN submission
sequence in `nvn_seq`. Their `steady_ns` fields share a monotonic clock. Guest rows aggregate scopes
sampled between guest presents, so nested scopes and work across threads can overlap. [Capture procedure](../../../docs/user/Performance.mdx)

## First encounters on the longer circuit route

The December 9 baseline held the accelerator for 30 seconds on the same verified 50cc circuit.
About 22 seconds into acceleration, three consecutive real-present intervals lasted 370.72,
160.00 and 225.24 ms. Synchronous graphics compiles overlapped approximately 345.8, 137.8 and
201.5 ms, respectively, using the capture-start clock alignment. The two largest individual
builds spent 98.6 and 139.7 ms creating Vulkan objects. A separate diagnostic run also recorded
bursts of first-time graphics compiles, with up to 310.8 ms of pipeline scope time in one guest
frame. Its specific keys and time into the route varied. Nearby BC uploads in the first run took
8.1 ms total on the GPU in the enclosing 60-present reporting window.

None of the 15 graphics keys building in the first burst had an exact recipe or a matching
graphics stage tuple in the SHA-verified starting seed. Both shaders were absent for 13 of the
15 keys. The CRC-checked final records for all 15 use either no texture queries or only the
explicit handle tables in bank 2. The eight synchronous keys inside the main diagnostic-run
burst use the same bank. This permits replay to take an owned snapshot of handle-table answers
across commands that can change uniform memory. The opt-in table-only experiment keeps the
existing scan budgets and admits jobs only while a compiler slot is available. The compiler
rejects unexpected uniform queries, and required draws compare all actual query answers before
using a prepared pipeline.

The 13 synchronous recipes from the first burst occupy a consecutive block near the end of the
extended portable seed. On the next diagnostic launch, a changed translation epoch selected a
new native file. By about 100 seconds, while that launch was still selecting menus, the new file
contained all 13 exact recipes. The comparison checked stage identities, canonical graphics
state, attachment formats and all stored query answers. Derived records are appended only
after the corresponding Vulkan objects have been built and published. This verifies pre-course
readiness across the cache migration. The extended seed cannot cover a different effect that
has yet to be observed.

A further 30-second cold repeat traced registration, demand and individual Vulkan library calls.
No list-entry request reached the compiler under the widened rule. Demand-triggered lookahead
still ran. Two previously unseen graphics variants on submission 42201 built during the 269.74 ms
real-present gap ending at host sequence 6998. Their matching programs had been registered about
169 seconds earlier. Neither variant had a frozen request before demand.

| Graphics key | Pre-raster part | Fragment part | Final link | Vertex queries |
| --- | ---: | ---: | ---: | ---: |
| `5c19e31f50f39061` | 126.814 ms | 19.399 ms | 0.014 ms | 5 |
| `8368b4e38253b744` | 104.936 ms | 10.232 ms | 0.013 ms | 6 |

Each pre-raster part ran alongside its fragment part. The two pre-raster builds ran in sequence.
The vertex shaders themselves need actual bound handle-table answers. A seed-only study compared
vertex or fragment identity and shader-header or interface matches. It ranked donor observations
without reading the held-out draw's state. The top two entries per rule yielded zero matching
pre-raster projections across the baseline's 13 synchronous keys and these two later keys. The
projection checked the stage set, attachment formats and samples, reconstructed descriptor
layout, raster and translation state, and stored vertex query answers. Even discarding raster
and SPIR-V differences and checking every seed donor yielded no matching layout, render targets
and vertex query set for either of the two new keys. These are offline coverage tests.

The same cold repeat also recorded a larger 400.89 ms host interval. Its exact guest submission
42029 reported 388.47 ms of guest synchronization wait and zero pipeline scope time. The scope
does not identify the waited producer by itself.
