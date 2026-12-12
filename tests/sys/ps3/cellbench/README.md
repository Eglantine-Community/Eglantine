# tests/sys/ps3/cellbench - PS3 Cell Broadband Engine hardware benchmark harness

Declaratively lowers Cell Broadband Engine machine-code payloads from
`src/sys/ps3/cellplan.lisp` (`isa.ppc:ppu-assemble` and `isa.spu:spu-assemble`)
and the zero-allocation C99 runtime Cell dispatcher (`ctil --emit`) into a
standalone PS3 `EBOOT.BIN` built with `ps3dev` (`spu-gcc`, `ppu-gcc`, PSL1GHT).

Every benchmark workload compares three implementations on the same inputs with
bit-exact output verification and 5× interleaved 79.8 MHz hardware timebase
(`mftb`) measurements:

| Workload | Solver (`cellplan.lisp`) | Handwritten optimal Cell | Naive baseline |
|---|---|---|---|
| **W1** Tiny scalar control (128 B) | `:ppu` (`cell-emit-ppu-scalar-ctrl`) | `:ppu` (`lwzu`/`stwu` update loop) | `:spu` (vectorized SPU + 128 B MFC DMA) |
| **W2** 64 KiB SIMD SAXPY | `:spu` (1 SPE, 4× dual-pipe + 16 KiB MFC DMA) | `:spu` (1 SPE, 8× dual-pipe + 16 KiB MFC DMA) | `:ppu` (VMX `vmaddfp` loop) |
| **W3** 2 MiB tiled SIMD (>256 KiB LS) | 6× `:spu` (double-buffered ping-pong, 64 KiB tiles) | 6× `:spu` (8×-unrolled ping-pong, 64 KiB tiles) | `:ppu` (VMX L2-thrashing stream) |
| **W4** Mixed PPU+SPU+RSX frame | PPU prep + SPU 64 KiB + RSX clear + NV0039 copy + backend label | Handwritten PPU + 8× SPU + RSX clear + NV0039 copy + backend label | PPU VMX + RSX clear + direct PPU 64 KiB GDDR3 readback |
| **W5** C99 runtime dispatcher | `cell-rt-pick-domain` & `cell-rt-solve-dag` lowered via `ctil --emit`, compiled with `ppu-gcc -O2` | 19/19 golden self-check on big-endian PowerPC64 | — |

## Files

| File | Role |
|---|---|
| `export_payloads.lisp` | Evaluates `cell-plan-dag` + `cell-lower-plan` and emits build-time `cell_payloads_gen.h` and `ppu_kernels_gen.S` (nothing pre-generated is committed) |
| `rt_dispatch_entry.lisp` | Static-subset `define-entry` wrapper lowered by `ctil --emit` to C99 for real PPE execution |
| `spu_runner.c`, `spu_trampoline.S` | Persistent 6-SPE worker ELF loaded below LS `0x2000`; preserves `$lr`/`$sp` in static LS slots and times kernels with the 79.8 MHz SPU decrementer |
| `ps3_ctilrt_shim.h` | Freestanding C99 shim for compiling pure static-subset `ctil --emit` output with `ppu-gcc` |
| `ps3_main.c` | PPU harness: 64 KiB-aligned XDR buffers, in-place `ilhu $3` EA relocation, bounded SPU/RSX waits, 5× interleaved timing, JSON report writer |
| `build_ps3.py` | End-to-end build driver producing `eboot.elf` and signed `EBOOT.BIN` |
| `plot_silicon.py` | Plots 5-run individual points over medians and model-predicted vs measured latency from `cell_silicon_report.json` |

## Building and verifying

1. Build host `ctil` (and optionally `kit.ps3.cell.hle`):
   ```sh
   cmake --build <build> --target ctil kit
   ```
2. Cross-compile `eboot.elf` and `EBOOT.BIN` using a `ps3dev` toolchain:
   ```sh
   python3 tests/sys/ps3/cellbench/build_ps3.py \
     --src . --xspe-build <build> --ps3dev "$PS3DEV" --out <build>/cellbench-ps3
   ```
3. Verify bit-exact execution and clean exit inside `xspe`'s PS3 kit:
   ```sh
   mkdir -p <build>/cellbench-ps3/kit-fs/dev_hdd0/game/XSPECELL1/USRDIR
   KIT_FS_ROOT=<build>/cellbench-ps3/kit-fs <build>/kit.ps3.cell.hle <build>/cellbench-ps3/eboot.elf
   ```
4. Plot a captured `cell_silicon_report.json`:
   ```sh
   python3 tests/sys/ps3/cellbench/plot_silicon.py --report cell_silicon_report.json --out cell_ps3_silicon_ab.png
   ```

Host CTest `ps3_cellbench_export` (in `tests/sys/ps3/tests.cmake`) checks that
`export_payloads.lisp` lowers and verifies all W1–W3 payloads cleanly without
requiring `ps3dev`.
