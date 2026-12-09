# Dec 9 NVN cache capacity and texture pressure

Both 1× Mario Bros. Circuit runs used the same seed, Dec 8 package, Vulkan driver and 30-second acceleration protocol. The diagnostic run enabled replay and GPU instrumentation. The guest trajectories and available Vulkan memory budget varied between runs.

## Pipeline cache

- The selected native file started at 25,521,089 bytes, and both runs read 2,314 shader, 1,658 graphics and 146 compute records. Portable discovery read 1,790 observations, all already covered. The file and observation counts are below the 64 MiB and 4,096-record portable bounds. The cache directory held four native profiles, below the six-profile prune threshold.
- The ordinary run grew from 1,658 graphics and 148 compute entries at the first memory heartbeat to 1,771 and 150 at the last. The diagnostic grew to 1,802 and 151. Memory heartbeats reported zero shader refreshes. The bound on translating whole pipelines and interning whole-pipeline shader modules cannot evict a published graphics or compute pipeline. The capture used graphics pipeline libraries, which keep their translations and module ownership.
- The thirteen mandatory links around launch 216.446–217.202 s were absent from the native seed. The live map showed growth during their appearance. Larger cache limits cannot supply their missing recipes. See the [pipeline follow-up](pipeline-followup.md) for the first-use and lookahead investigation.

The native file name includes the translation epoch. The generator hashes whole files that currently mix shader/key logic with loader scheduling and logging. A scheduling-only edit in one of those files starts a new native profile, and portable observations must rederive the recipes the profile needs. Dec 9 baseline selected `kd2fe8a9b53b68fe9`. The V1 diagnostic selected `k70cf55540be4601d` with the same device/driver/profile/switch IDs. It derived 128 of its 1,885 carried-over observations in startup work and another 512 in the first continuation report. The V1 source had several edits, so that run does not isolate one change as the source of the new epoch.

Splitting the files is practical. Keep the translation code, profile construction, key normalization, portable-input validation, persisted SPIR-V metadata and their dependencies in explicitly hashed units. Move queueing, scheduling and logging behind that boundary. Verify that a scheduling-only edit keeps the same generated epoch and restores the same seed. Separately verify that a translation or canonical key change changes the epoch and rejects unsuitable native entries. The memory-only fix does not alter the epoch generator. [Translation epoch inputs](../../../CMakeModules/GenerateTranslationEpoch.cmake)

## Texture and buffer residency

The configured ordinary storage cap was 4,096 MiB in both runs. Pressure may make the working cache smaller even under that cap. The separate pool mirror budget is 4,096 MiB by default, with only 226 MiB in the last diagnostic sample and zero mirror refusals. Sparse pages stayed near 1,759 MiB on the diagnostic course, below the page pool's separate device budget, and the sparse staging reuse wait counter stayed at 87 ms through the reported race checkpoints. The related fallback counters are cumulative. Each run reported zero allocator-class host spills in those checkpoints.

| Diagnostic time, application seconds | Driver device use / budget, MiB | NVN VMA blocks / live allocations, MiB | Storage cache, MiB | Cumulative pressure removals |
| --- | ---: | ---: | ---: | ---: |
| 200.81, near the end of acceleration | 8,333 / 9,689 | 8,016 / 7,938 | 3,842 | 3,016 |
| 210.86, during release | 8,250 / 9,689 | 7,933 / 7,008 | 3,067 | 3,892 |
| 220.90, near the end of release | 8,155 / 9,369 | 7,838 / 5,787 | 2,075 | 7,284 |

The last ten-second interval recorded 3,392 pressure removals and 992 MiB less resident texture storage. Driver device use fell only 95 MiB as unused space in NVN's allocated blocks grew by 1,126 MiB. The independent 1× baseline showed zero additional pressure removals between its 200.62 s and 220.70 s heartbeats, spanning the large cold pipeline cluster. These samples establish a pressure-accounting problem during the diagnostic's released phase. They cannot attribute individual present gaps to storage scans, allocation stalls or reuploads. The separate Dec 8 2× run reached 11,607 of 12,282 MiB of board use, which limits headroom for a larger cache.

## Default policy and verification

Use a matching physical usage and budget sample. Credit only the main device-local heap of NVN's own VMA allocator against soft pressure, up to 1/16 of the effective budget. Soft trim can still start by roughly 91.25% physical use with the maximum credit. The credit is removed after a new within-budget allocator failure for 120 presents. Hard pressure follows physical use. The storage cap and age-based collection still apply. A pass skips the full candidate scan when there is neither an age nor a budget trim to perform.

Tests with the `[nvn-storage-pressure]` selector cover missing budget support, bounded credit, hard pressure and a synthetic multiheap case. Existing NVN memory fixtures cover alias preservation, superseded GPU contents, and storage restoration. Compare matching 1× and 2× route phases with separate copies of the same seed. Record VMA block and live MiB, total evictions, pressure passes, demotions, demoted images restored, uploads, and real-present intervals. The restore counter is a lower bound on re-creation because it follows only the same Storage object. Pressure removals can overlap the superseded classification. The revised pressure count includes removals while both the storage cap and device pressure apply.

## Sparse atlas streaming

The V1 1× diagnostic's real present 8,080 ended a 130.935 ms gap at launch time 221.593252 s. Replay submission 49,144 recorded for 126.881 ms. The adjacent guest sample for submission 49,153 reported 112.962 ms in texture upload, 123.899 ms in guest synchronization and zero pipeline time. The application log reported a 65.4 ms sparse residency fence wait for 678 image binds, followed by a 7,640×7,664 BC3 stand-in upload of 74 MiB and 13.7 ms of GPU work. This aligns a sparse residency wait with the gap. The BC3 upload log does not establish which image the residency operation bound, and the scopes overlap.

On the physical graphics queue, a residency change waits for previously accepted replay work and the most recent sparse bind. The bind signals a dedicated timeline. Later replay submissions and immediate command buffers wait on the GPU while host recording and upload staging can continue. A replay-owned ledger retains the affected image and detached pages until completion. Existing CPU waits remain when the recorder already used the image in the same flight or when the ledger is full. A format replacement fences residency of its old image before swapping the handle. [Vulkan sparse ordering](https://docs.vulkan.org/spec/latest/chapters/sparsemem.html)

The `[nvn-sparse-bind-async]` fixtures check that a bind is accepted with an earlier GPU dependency deliberately held, that a dependent immediate submission stays blocked, that image ownership and page claims survive until the timeline advances, and that a rejected bind publishes no wait. Existing sparse row and lightmap readbacks exercise map, unmap, remap, reclamation and partially updated images. A matching route run should confirm whether the large bind uses the deferred path, then compare the driver submission call, observed timeline completion, remaining host fence waits, upload scopes and real-present tails. Completion observation includes the time between the GPU signal and the replay's next poll.
