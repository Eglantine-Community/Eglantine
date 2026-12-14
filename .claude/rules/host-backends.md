---
paths:
  - "src/hostisa/**"
  - "src/present/**"
  - "src/isa/vk/**"
  - "src/isa/spirv/**"
  - "src/isa/mtl/**"
  - "src/isa/air/**"
  - "src/isa/dx12/**"
  - "src/isa/cuda/**"
  - "src/isa/i915/**"
  - "src/isa/adreno/**"
  - "src/isa/mali/**"
  - "src/isa/voodoo/**"
  - "tools/ctil/resolute/**"
  - "cmake/switch.cmake"
  - "cmake/*limits*.cmake"
---

# Host back ends, solvers and build models

- **The build pays, the run does not.** The build computes rules, fusion tables, costs, schedules and plans as tables
  or constants. At run time, use linear passes over tables, structures of arrays, integer IDs and arenas, with no
  per-node or per-call allocation.
- **Select each host back end at build time, one for each build.** This covers GPU, audio (`XSPE_AUDIO_HOST`), input
  (`XSPE_INPUT_HOST`), window (`XSPE_WINDOW_HOST`), media (`XSPE_MEDIA_HOST`), waits and Android API level. Declare
  each option with `xspe_host_option` in `cmake/switch.cmake`. Never add a run-time switch between back ends.
- **A generic host name is a configure alias.** Examples: window `x11` gives `x11_raw`, `x11_xcb` or `x11_xlib`. Input `x11` gives `x11_raw`, `x11_xinput` or
  `x11_core`. `sdl` gives `sdl3`, and `pcm` gives the OS host. Configure refuses incompatible pairs and unsupported back ends.
- **Zero copies and low latency.** Write straight into the host buffer (audio, window pictures, scanout) where the host
  allows it. Count and document each copy that stays. Never block on window event dispatch.
- **A host API is a command ISA (`docs/hostisa.md`).** Describe each call as data: kind (issue, wait, poll, sync or work), reads, writes and events. Also give its wait
  target, file descriptor, cost and smaller steps. The solver orders calls,
  chooses block, thread, fiber or interleaved polls, and places the frame before vsync.
  - `src/hostisa/` holds APIs that we do not want as guests. Examples are X11, ALSA, OSS, PulseAudio, PipeWire, DRM,
    KMS, `kevent`, `epoll`, `io_uring`, threads, fibers, Win32, Android NDK and FFmpeg.
  - Do not declare again an API that `src/isa/` holds (`vk`, `mtl`, `dx12`, `cuda`, `i915`, `adreno`, `mali`). Add its
    wait and event data to `src/isa/`.
  - Turn a resolute that is mostly host calls into a hostisa. Write by hand only what you cannot describe.
- **Use a dynamic run-time value only when a measurement proves a gain.** Example: guest frame time that shifts frame
  start.
- **Let the solver choose mappings and codecs.** Do not hand-write voice, controller, MMIO, fiber or codec mappings for
  one pair. Describe codec bit layouts and rules as data so the solver builds decoders and encoders. The codecs in Lisp
  act as test oracles, and FFmpeg kernels act as benchmarks.
- **GPU back ends:**
  - Only Vulkan uses SPIR-V. Every other GPU back end gets its own RVSDG from the lowerer through the shared `grv`
    layer.
  - A build selects one GPU host: a raw GPU or Vulkan, never both.
  - Each float kind keeps its exact core meaning. The unsafe-IEEE build option (off by default) lets non-primitive operations use the fastest native form. It also
    lets the solver contract or split `a*b+c` with no ULP limit.
- **Build models (`docs/build-models.md`).** Each fact family (CPU, GPU, window, OS) uses `native`, a named baseline or `dynamic`. `native` (the default) probes
  this machine with no run-time checks. A named baseline uses a target such as `x86-64-v2`, and `dynamic` checks at
  run time (used in CI).
- **Multiplexed windows (`docs/window.md`).** Enable two or more windows by default only on dual-screen machines (NDS,
  3DS). Other machines pay zero cost. Each window owns a swapchain or present target, or falls back to one picture
  with a host-aspect layout. Close stops the run.
- **Android (`docs/android.md`).** Support API level 1 and higher. Configure refuses back ends above
  `XSPE_ANDROID_API`. Below API 21, support rooted builds only. With a raw GPU driver, never load the Vulkan loader.
- **Window tests do not touch the user's display.** Use Xvfb (`tests/window/xvfb.sh`), lavapipe or SDL's offscreen
  driver, or use the `dynamic` model.
- **Firmware:** you can run firmware. Never disassemble a firmware module.
