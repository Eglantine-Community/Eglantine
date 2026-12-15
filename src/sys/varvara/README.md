<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Varvara (src/sys/varvara)

A build with `-DXSPE_MACHINE=varvara` runs Uxn ROMs on the Varvara computer of
Hundred Rabbits ([VARVARA], docs/refs.md), the Uxn CPU of src/isa/uxn with its
devices:

    kit.varvara.uxn.lle [options] ROM [-- ARGS...]

- ROM is uxnasm's output, the bytes from #0100. A ROM larger than 65280 bytes
  goes on into the next banks of the expansion memory (16 banks of 64 KiB).
  src/isa/uxn/asm.lisp assembles Uxntal to a ROM (tests/sys/varvara/rom.lisp).
- The devices follow [VARVARA], and [UXN11] where the page is silent:

| Device | Port | File | What it does here |
|---|---|---|---|
| System | #00 | `system.lisp` | expansion (fill, copy left and right), the stack pointers, the palette, debug (the stacks to standard error), state (the halt and the exit status) |
| Console | #10 | `system.lisp`, `loop.lisp` | write to standard output, error to standard error, the debug hex ports; input from `--input` (type 1) and from ARGS (types 2, 3 and 4) |
| Screen | #20 | `screen.lisp` | two layers, pixels and fills, 1- and 2-bit sprites with blends, flips and auto; 512 x 320 at boot, resized up to 4095 x 4095 |
| Audio | #30-#60 | `dev.lisp` | not described yet: the notes are counted and said once, not played |
| Controller | #80 | `input.lisp` | the host pad and the keyboard as the buttons, the keys as US ASCII characters |
| Mouse | #90 | `input.lisp` | the host pointer while a button is held; no moves without a button, no scroll |
| File | #a0, #b0 | `file.lisp` | read, write, append, stat, delete, directory listings |
| Datetime | #c0 | `system.lisp` | UTC (the host gives no time zone); with `--deterministic` 2026-01-01 00:00:00 plus the virtual clock |

- Frames: 60 a second on the virtual clock. A frame runs the console's
  input, the controller's and the mouse's vectors, then the screen's vector,
  then shows the picture. A vector that runs past 4,000,000 instructions goes
  on in the next frame, and no other vector starts until it ends.
- The run ends at the halt (System/state not 0 at the end of a vector), with
  the exit status of state's low 7 bits. It ends also when no vector can run
  again: no screen, controller or mouse vector, and the console's input
  ended, after one frame so that a picture drawn by the reset vector shows.
- The File device opens the host's paths as they are. [VARVARA] says that it
  "may not access files outside of the working directory": that is not
  checked. Run a ROM that you do not trust in a folder of its own.
- [UXN11]'s Console port #1f (a child process) and the screenshot of
  System/debug bit 1 are refused, each said once.

<!-- modes -->
Modes: `lle` (the only one: the ROM is the program, and there is no firmware to answer for).

<!-- options -->
| Option | Default | |
|---|---|---|
| `--input FILE` | none | the console's input: FILE's bytes (type 1), then the end (type 4) |
| `--no-input-end` | off | no end event after the input |
| `--frame-hash N` | 0 | a hash of the screen every N frames |
| `-- ARGS` | none | the console's arguments (types 2, 3 and 4) |

Tests: tests/sys/varvara/tests.cmake (`ctest -R varvara` in this build).
`tests/isa/uxn/fetch.sh` gets [UXN11]'s test ROMs' sources to ~/.cache/uxn for
the `varvara_u_*` tests.
