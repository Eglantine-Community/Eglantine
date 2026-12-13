<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# src/sys/gb: Nintendo Game Boy

The machine: the GBSM83 (`src/isa/gbsm83`) at 4.19 MHz, its PPU, its APU, the timer
and the divider, the buttons, the serial port and the cartridge's memory bank
controller. A build with `-DXSPE_MACHINE=gb` runs it (`build-gb/kit.gb.gbsm83.hle`, docs/run.md).

The GBSM83 runs in its interpreter (the interp switch: no GBSM83 -> x86-64
recompiler yet). Every access it makes to its bus is one M-cycle, and the
machine moves its devices there (`bus.lisp`, `mem.lisp`): the timer and the
serial port with the system counter, the OAM DMA, the PPU's and the APU's dots,
the cartridge's clock. The machine has no firmware the games call: its boot ROM
only starts them, and the machine starts where that ROM leaves them, or runs
one (`--boot-rom`). hle, mle and lle are therefore the same machine.

## The areas

| File | What it holds |
|---|---|
| `sched.lisp` | the clock (dots at 4194304 Hz), where each memory sits in guest memory, the frames, IF and IE |
| `cart.lisp` | the header, MBC1, MBC2, MBC3 with its clock, MBC5, the RAM, the saves (`--saves`) |
| `timer.lisp` | the system counter (DIV), TIMA, TMA, TAC, their edges and the overflow's two M-cycles; the DIV-APU event |
| `joypad.lisp` | JOYP's matrix, the joypad interrupt, the host pad's buttons |
| `serial.lisp` | SB, SC, the internal clock, no partner on the cable; the bytes sent (`--serial`) |
| `dma.lisp` | the OAM DMA and the bus it holds |
| `ppu.lisp` | the modes and their lengths, LY and LYC, the STAT interrupt, a line's pixels |
| `apu.lisp` | NR10-NR52 and the wave RAM over `src/dev/audio/psg`'s four channels, the DIV-APU steps, the mixer, out as the audio state's held level at the host's rate |
| `mem.lisp` | the memory map, the I/O registers, an M-cycle of every device |
| `present.lisp` | the screen's hash (`--frame-hash`) and its hand-off to the presenter |
| `boot.lisp` | power on, and the state the boot ROM leaves at $0100 |
| `bus.lisp` | the GBSM83's bus, its interrupt lines and STOP, the CPU's start |
| `loop.lisp` | the run loop: an instruction at a time, a frame at a time |
| `show.lisp` | the screen through the presenter (the binary's) |
| `main.lisp` | the binary's entry: its options, boot, a frame's run, the status and the summary |

## The facts and where they come from

Each fact is [PANDOCS]'s (docs/refs.md); the files name the section they used.

- The clock and the frame: a dot is one period of 2^22 Hz, an M-cycle four
  of them (two in the Color's double speed); a line is 456 dots, a frame 154
  lines ("Rendering overview").
- The timer: DIV the system counter's upper byte; TIMA counts on the falling
  edge of the counter's bit TAC picks, ANDed with its enable, so writes to DIV
  and TAC can tick it; the overflow's TMA copy and interrupt one M-cycle later,
  with the writes in those two M-cycles ("Timer obscure behaviour").
- The modes: 80 dots of OAM scan, 172 dots of pixels plus SCX mod 8, 6 for the
  window and the OBJ penalty algorithm, the rest of the line HBlank; LY reads 0
  early in line 153; the STAT line and its rising edge; the monochrome's spurious
  STAT interrupt on a write ("Rendering overview", "LCD Status Registers").
- The pixels: the tile data and maps by LCDC, the window's own line counter,
  10 objects a line in OAM order, the smaller X first, BG-over-OBJ ("OAM",
  "Tile Data", "Tile Maps", "Window", "Palettes").
- The controllers' registers and their banking rules ("MBC1", "MBC2", "MBC3",
  "MBC5", "The Cartridge Header").
- The APU: its registers' read masks, NR52's power, the DIV-APU event, the
  mixer's panning and volumes ("Audio Registers", "Audio Details"). The
  channels are `src/dev/audio/psg`'s, [NBA]'s port that the GBA's sound makes too
  (the GBA's sound is the Game Boy's four channels and two FIFOs).
- The state at $0100 without a boot ROM: the CPU's registers and the I/O
  registers of the DMG column ("Power-Up Sequence").

## Choices this description makes

Where no source gave a value, the model chose one, and says so:

- The CPU's access comes first in an M-cycle, then the devices move (the
  order mooneye's timer and PPU interrupt timings pass with).
- After the boot ROM's end: the system counter $ABCC (DIV $AB as Pan Docs
  gives, its low byte chosen), the PPU in line 153 at dot 400 (LY reads 0,
  STAT $85), OBP0 and OBP1 $FF, the memories $00 (the boot ROM's logo is not in
  VRAM), CH1 on at volume 0.
- LY reads 0 four dots into line 153; the OAM DMA's first byte two M-cycles
  after its write; $FEA0-$FEFF reads $00 (or $FF while OAM is blocked).
- The serial port's internal clock is the system counter's bit 8, shifting on
  its falling edge.
- MBC2's RAM reads its high nibble as 1; the cartridge's RAM starts at $FF
  without a save; the MBC3 clock counts the machine's own time.
- STOP halts the CPU with DIV cleared until a selected button line is low,
  looked at once a frame; the devices go on meanwhile.
- The four shades are shown as greys; the mixer has no high-pass filter (the
  channels' samples are centred instead, src/dev/audio/psg); NR50's VIN bits read
  back and mix nothing.

## What is not described yet

Named here so that a run says what it cannot do, and not silently:

- Changes within a line: a register written during mode 3 shows from the next
  line (the pixel FIFO is not described).
- The OAM corruption bug, the first line after the LCD is turned on, the
  wave RAM read or written while the wave channel plays (Blargg's dmg_sound 09,
  10 and 12), its corruption on a retrigger, the "zombie" envelope writes.
- The MBC1 multicarts' wiring, MMM01, MBC6, MBC7, HuC1, HuC3, the camera and
  TAMA5: an image that names one is refused by name (`cart.lisp`).
- A link partner, the infrared port, the Super Game Boy.

## What it shares with the other machines

- The sound channels: `src/dev/audio/psg`, moved out of the GBA's sound (its
  `XSPE_MACHINE_BASE`); the GBA keeps its FIFOs, its mixer and its addresses.
- The run interface (`src/run`): the options, the run loop, the control mode,
  save states, the summary's line of times (`say-run-times`); the screen's
  hash, its hand-off to the presenter and the frame's end, from
  `src/lib/picture.lisp`.
- The saves' place: a file under `FS-ROOT/<machine>/`, as the GBA's
  (`gba/<game code>.sav`) and the N64's, written after a change. The GBA's clock is a different chip (an
  S-3511 on the cartridge's GPIO port, BCD over a serial line): nothing of it
  fits the MBC3's latched counters.
- The per-access model: an instruction's bus cycles move the devices, as the
  Atari 2600's 6507 does (`src/sys/a2600/mem.lisp`).

## Quirks to keep in mind

- HALT has a bug when an interrupt is pending with IME off (`src/isa/gbsm83`).
- A program reads JOYP a few times in a row; the host pad is read once a frame.

## Options

The options of every machine are in
[docs/run.md](../../../docs/run.md#options-of-every-machine). This page has
the machine's own.

<!-- modes -->
Modes: `hle`, `mle`, `lle` (the first is the default; `-DXSPE_MODE`). They are the same machine: it has no firmware
the games call.

<!-- options -->
| Option | Default | |
|---|---|---|
| `--boot-rom FILE` | none: the state it leaves at $0100 | a boot ROM image (256 bytes) run from power on |
| `--saves` | off: none kept | battery RAM and the MBC3 clock kept in `FS-ROOT/gb/NAME.sav`, NAME the image's file name |
| `--serial FILE` | none written | the bytes the link port sends, to FILE; no partner answers |
| `--frame-hash N` | 0: never | print `frame F hash H size 160x144` every N frames: an FNV-1a hash of the screen's RGB, row by row |

Its own settings (environment variables; the Option cell has the option that sets one):

<!-- settings -->
| Variable | Option | |
|---|---|---|
| `KIT_GB_SERIAL_OUT` | `--serial` | the file the link port's bytes go to (default: none written) |

## Inputs

- Cartridge images (local only); a boot ROM is optional (local only). No game,
  ROM, BIOS, firmware or key goes into git; tests take them through
  `xspe_test_input` (`tests/input.cmake`) or are left out (docs/tests.md).

## Tests

`tests/sys/gb/dev.lisp` (gb_dev): the hardware on hand-made cases, the bus driven
from the test with no CPU: the boot ROM's end state against Pan Docs' table, the
timer's worked example and its edges, the controllers' banking, the PPU's mode
lengths, blocking, STAT and a line's pixels, the OAM DMA, the buttons, the
serial port, the APU's masks, power and length.
