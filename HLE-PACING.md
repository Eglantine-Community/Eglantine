# VTX-HLE frame pacing and performance

## Status

This branch preserves the VTX-HLE PGO work from `pgo-frame-pacing` at `d38c69716e5b86c7f780e62a6703f8455b45f76c`. That is the base used for the measurements below. The work used whole Vulkan graphics pipelines and the faster PGO configuration selected after the FXAA comparison. The final ASTC revision built and passed standalone byte-parity checks. Its integrated tests and game runs are pending.

The target is 50–60 real rendered FPS with frame times flat enough to avoid perceptible stutters in two independent Mario Kart World Press L+R runs. The recorded FPS reached that range, but the tail latencies still miss the pacing target. The game can show different scenery on each launch, so those FPS readings cannot establish a change's effect by themselves.

## Ordinary Press L+R results

Each row uses a verified 60-second window of host-present intervals. The rig was a Core i5-13400F, RTX 4070, and 32 GiB RAM on Windows with NVIDIA 610.88. Runs used docked 1× VTX-HLE, PGO, whole Vulkan graphics pipelines, and a warmed portable recipe seed. FXAA, frame generation, Vulkan validation, and high-volume tracing were disabled.

| Run suffix | Rendered FPS | Median ms | P95 ms | P99 ms | Worst ms | Gaps >50 ms | Gaps >100 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `gpu-write-history-raw8063a` | 54.07 | 16.63 | 27.07 | 62.34 | 132.84 | 56 | 9 |
| `native-host-timer-raw8066a` | 50.21 | 18.86 | 27.12 | 44.61 | 68.54 | 20 | 0 |
| `native-host-timer-raw8066b` | 55.68 | 16.69 | 23.40 | 56.56 | 141.80 | 43 | 3 |
| `indexed-submit-raw8076a` | 50.00 | 19.12 | 25.25 | 39.39 | 83.67 | 20 | 0 |
| `batched-writeback-raw8076a` | 50.02 | 19.34 | 25.08 | 41.38 | 79.44 | 15 | 0 |
| `batched-writeback-raw8076b` | 51.91 | 16.21 | 38.22 | 72.26 | 138.02 | 82 | 14 |

The two write-back runs averaged 24.4% and 22.2% CPU use and 26.4% and 39.4% GPU use, respectively. Neither had a compile near its largest gap. The second run's final screenshot showed dark silhouettes in a coastal scene. Their cause is unverified.

### Earlier 30-second checkpoints

| Checkpoint | Rendered FPS | P99 ms | Worst ms | Gaps >50 ms |
| --- | ---: | ---: | ---: | ---: |
| Both attachment crops, waterfront route | 59.0 | 39.6 | 116.9 | 6 |
| Same crop executable, different route | 47.0 | 78.7 | 110.8 | 51 |
| Direct BC3 stripes, previously recommended for manual testing | 46.2 | 42.3 | 80.2 | 9 |

The archived baseline completed a 44.0 FPS retry after one launch lost the Vulkan device. The earlier 48.4 FPS baseline used the same executable with a different backdrop. The stripe build passed in-game synchronization validation with 28 stripes exercised. Its ordinary stripe-off control is pending.

## Changes and evidence

### Texture decoding and streaming

- An early hitch included 93.2 ms filling 132 tiny ASTC textures on the CPU. Matched batch replay cut scheduling P95 from 20.6 ms with nested queues to 3.3 ms with outer mip workers and inline row decoding, with identical output. Scratch reuse cut the gather phase of three matched 8192×8192 uploads from 5.8–6.6 ms to 2.4–3.4 ms. An earlier eight-mip case cut matched GPU time by about 18% and CPU recording time by about half.
- CPU ASTC now uses cached block modes, exact packed interpolation, direct block-linear reads, flat decode work, and direct grouped trit/quint endpoint and weight reads. The earlier broad benchmark was about 198 ms. The grouped-read and weight stages measured 102.58 → 96.93 ms, and the direct-endpoint stage measured 96.19 → 94.40 ms. The 90,512,428-byte broad fixture, 13,536,424-byte mode sweep, and 384,384 grouped bit cases matched byte for byte. An exact AVX2 blend showed no measurable gain and was removed.
- GPU ASTC/BC work added prepared and packed dispatch variants. The 8×4 variant cut GPU time 4.9–16.4% in tested cases while preserving RGBA and BC3 output. Large 8×8 prepared jobs measured about 65.5 → 48.1 µs at 513×523, 97.3 → 80.9 µs at 1024×1023, and 369.7 → 331.8 µs at 2307×2289. Selected packed mip cases improved 2.1–7.3%.
- Direct compressed staging removed an intermediate copy for eligible discontiguous 8–64 MiB inputs and used existing workers for larger copies. A validation run exercised five reads totaling 111,795,200 bytes and eleven copies totaling 146,087,936 bytes. Early texture submission advanced eligible work while preserving ordering. In 61 calibrated waves the median and maximum observed CPU/GPU overlap were 0.754 ms and 6.971 ms. The ordered foreign-signal batching experiment activated in ordinary runs. Its cross-batch dependency path still needs live validation.
- Bounded GPU-write history is available through `EDEN_NX2_NVN_GPU_WRITE_HISTORY=1`. It matched the previous scan across 154,668 disjoint claims and 16.61 million reference spans. The live shadow pool index also recorded zero disagreements. These checks establish matching lookup results for the observed inputs.
- Typed integer gathers and attachment crops reduced the work needed for compatible aliases. Coverage tracking skipped 1,628 writes in one ordinary run. Diagnostic captures showed both texture-heavy GPU segments and long segments dominated by RGBA16F attachment initialization, depending on the route.

### Pipeline creation and replay

- The portable whole-pipeline recipe seed reached 8,076 CRC-checked records. Replaying a known recipe avoids later creation misses for that exact state. In one problem frame, two new pipelines cost 128.3 ms and 91.3 ms, with about 214 ms in the NVIDIA driver. Other gaps over 100 ms had no compile. The four-worker asynchronous path and bounded lookahead remain the basis for testing exact-state precreation.
- Whole pipelines remained the performance baseline. Experiments with opaque NVIDIA cache reuse produced visual corruption. PGO plus ThinLTO produced 48.4 and 49.0 FPS on two trial runs, so the selected PGO configuration kept LTO disabled.
- An earlier graphics pipeline library trial reached 22.9 FPS with more compile stutter. Additional compile workers gave inconclusive results. A native driver-cache trial crashed in the driver. The portable seed was exercised in isolated per-run copies.
- Recorder improvements cut repeated expansion and uniform lookup work while preserving submit-time reads. Both unit modes passed 52 cases and 14,061 assertions. The live index checker reported no disagreements. Queue telemetry releases the replay mutex before driver and OS queries, and replay wakeups are sent on the empty-to-nonempty transition.
- Exact word write-back combines up to four disjoint ranges from one pool into a dispatch. GPU parity passed for two, three, and four ranges. Khronos synchronization validation exercised 156,628 ranges in 41,718 batches with no reported hazard. Ordinary runs grouped 491,675 and 520,769 ranges into 132,201 and 143,268 dispatches. The route variation and one unresolved visual anomaly leave the frame-pacing effect unverified.

### Host timing and stall attribution

- The Windows blocking timer, enabled with `EDEN_NX2_HOST_TIMING_NATIVE_WAIT`, took HostTiming from about 98% of one logical CPU to 1–2%. Tests covered pause and earlier-deadline wakeups. The ordinary runs show that substantial frame gaps can persist.
- The presenter resumed a median 5 µs after its guest address signal. Time before the signal exceeded 200 ms in some frames. Guest worker 87 or one of 188–192 often delivered the final signal. Several long nongraphics gaps overlapped an address wait in that worker, so attribution needs to follow the upstream producer.
- Replay and GPU delay both appear in traces. One calibrated fence waited about 50 ms before recording and another had over 30 ms of measured GPU work. The texture trace had 607 async ASTC uploads out of 629 and 0.682 ms total for 113 measured joins. Decoder workers were idle in one major hitch. CPU decoding improved substantially in isolation, while the remaining long stalls need separate attribution.
- In a thresholded recorder trace, 23 slow mapped-write calls spent a median 2.323 ms waiting for the recorder mutex and 2 µs enqueuing. Among 1,861 thresholded submissions, expansion took a median 1.704 ms and commit 0.572 ms. These samples describe the slow calls selected by the trace.

## Reproduce and resume

The benchmark build used Windows MSYS2 UCRT64 Clang/LLVM 23, Ninja Release, and LLVM IR PGO with LTO off. The profiling file has SHA-256 `2D769A1ADADC4D911295E540229D1B01E7CB01F379FABCC3E7051E1ED8647144`. The portable recipe SHA-256 is `79FA5FCFDF3E2C1D584823028009F0C50EAB4664408029D08F584CD820FE3395` and its epoch is `7fe0ed13548d109502146c8f57f46b143b359dbe2a41a9d1bcca26300995e815`.

The existing `Eglantine-VTX-HLE-Handoff.zip` contains the profile, seed, exact configure flags, runner, source-control snapshot, and raw evidence. `handoff/REPRODUCE.md` documents the runner, `evidence/run-index.csv` locates the captures, and the frame-pacing and next-steps text files contain the longer chronology. The tested write-back CLI SHA-256 is `E816C075EC56DF481E57F27F8CF32A6ECE2ED18111A9DF1D7FA66FB699778B8F`. The final grouped ASTC CLI SHA-256 is `D33D81EAF83389D0B69B0D87A6A0AA932E5A7ADDF0E8A3D2E1FC17CC923936FB`.

1. Run focused PGO ASTC, recorder, and Vulkan tests on the final source. Capture two independent ordinary Press L+R windows and inspect the host-present graph, P95/P99, gap counts, and screenshots. Try to match the scenery before assigning a performance or visual change to a patch.
2. Extend the bounded address trace one producer upstream. Correlate each signaler's queued, ready and resume times with NVN work and fence spans. Preserve guest wait semantics and priorities.
3. Compare write-back batching with its same-binary control. Measure CPU recording, time before fence recording, GPU execution, and texture pressure separately. Investigate the coastal silhouettes with an equivalent scene if reproducible.
4. Try pipeline lookahead when the exact state for a missing whole-pipeline key is available within the safe prefix. Time driver creation independently of replay admission. Preserve recorder ingress, descriptor and uniform snapshot timing, resource retirement, and same-queue fence ordering if moving work outside the mutex.

VTX-HLE by Vortex727 (https://github.com/Vortex727/FUKKO).

References consulted during development. [NVN manual](https://scarletnx.github.io/manual/nvn/) and [NVN driver bugs](https://scarletnx.github.io/manual/driver-bugs/).
