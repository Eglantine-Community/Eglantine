# src/isa/prop1 — the Parallax Propeller 1 (P8X32A)

One description of a Propeller 1 cog and the hub that it shares ([P1MAN], [P1DS]), a guest and a host.
The package is ISA.PROP1, and the ISA is `prop1`.

## The machine

- A cog has 512 longs of RAM. $000-$1EF hold code and data, and $1F0-$1FF are the special
  registers. A special register read as S gives its own value (PAR, CNT, INA, INB, PHSA, PHSB).
  Read as D, or written, it is the RAM long at its address, its "shadow".
- An instruction is INSTR ZCRI CON DEST SRC. WZ, WC and WR (Z, C, R) select its effects. CON is one
  of the 16 conditions: the instruction runs when bit (2C + Z) of CON is set ([P1MAN] table 3-3).
- The pipeline. The next instruction is fetched before this one writes D ([P1DS] 4.x), so an
  instruction that changes the next one is not seen. The state keeps IR and a pending write, and
  `prop1-step` does the fetch before the write.
- The hub has 64 KB: 32 KB of RAM, then 32 KB of ROM. It also has the 8 locks, the cogs that run,
  the clock mode, and the boot requests of COGINIT for a machine. The hub gives each cog a window
  once every 16 clocks, cog 0 to cog 7 ([P1MAN] p.24). Cog N's window is at CNT mod 16 = 2N (*our
  choice* of the phase). A hub instruction takes 8 clocks and the wait for the window (8..23).

## The table

`enc.lisp` holds the rows of the "Propeller Assembly Instruction Master Table" of [P1MAN] (pp.254
and 255). The manual is a reference only (the maintainer's choice): no generator reads it, and no
copy is kept. The encodings also agree with [FLEXSPIN]'s base words. The 79 rows become 72
decode rows and 7 aliases. CMP is SUB with NR, TEST is AND with NR, JMP, CALL and RET are JMPRET,
and CMPX is SUBX. The R bit is a field, except where it selects RDxxx or WRxxx. I is a field,
except in the hub operations, whose S field is fixed. `sem.lisp` holds what each row does, from its
page in [P1MAN].

## Choices (where the sources disagree or say nothing)

1. JMPRET's C: set unless PC+1 is 0 (the JMPRET page, p.299). The Master Table gives "---".
2. WAITVID's Z: Result = 0 (the Master Table). Its page says that Z is set when the colours equal
   the pixels.
3. WAITCNT ends when CNT reaches D, and takes at least 6 clocks. A D that has just passed takes
   2^32 clocks, as on the chip.
4. COGINIT with no free cog, and LOCKNEW with no free lock: the result is 7 and C is set *(our
   choice, unverified)*.
5. A HUBOP with I = 0 takes its operation from the register S's low 3 bits *(unverified)*.
6. The opcodes 000100 to 000111 ("future" in [P1DS] 6.4): `:refused`.

**Refused**:

- the counter modules (CTRA and CTRB do not count);
- the video generator (WAITVID only records its colours and pixels);
- the PLL and the oscillator (CLKSET only records the mode);
- the ROM's contents (Parallax's tables and Spin interpreter; a machine loads them).

**Refused**: the Propeller 2. Its sheet ([P2SHEET]) is data (491 rows, every encoding), but it
states no licence, and the chip has much more than the P1: the egg-beater hub, hub execution,
events, interrupts, the CORDIC, the streamer and the smart pins. This is the open question below.

## As a host

- `src/isel/prop1.lisp` makes the tiles from the semantics with INSN-TILE. A tile is the
  instruction with WR, without WZ and WC, with S a register, and with CON = always. Symbolic
  execution gives the pipeline's pending write, `(if <CON holds> value old)`, and VALUE is the
  tile's result into D.
- 29 tiles. An instruction whose value reads a flag, the hub or the counter is no tile, and no
  instruction that jumps is a tile. A tile costs 4 clocks.
- **Refused**: a kit binary with `XSPE_HOST=prop1`. No C compiler in the build targets a cog (496
  longs of code), and src/rec has no back end for it.

## Tests (tests/isa/prop1)

- `prop1_sem`: 42 checks. The encodings are checked against [FLEXSPIN]'s base words. The other
  checks are the Master Table's flags and notes (ADDABS, CMPSUB, RCL and RCR with C, REV, MUXC and
  parity), the conditions, DJNZ, JMPRET, the pipeline (MOVS of the next instruction), and the hub
  (its window, the ROM, the locks, COGINIT). They also cover WAITCNT, WAITPEQ and the special
  registers.
- `prop1_prog`, `lower_prop1`: our program, booted from the hub: a DJNZ loop, WRLONG and RDLONG
  at PAR + 4, parity and MUXC, and a JMPRET subroutine. It is evaluated and lowered to C.
- `prop1_host`: the tiles. Each instruction with a tile's form is covered and run as host code.
  Our program of 9 instructions is covered and run on the cog.

## Sources

The keys are in docs/refs.md, "Parallax Propeller": [P1MAN], [P1DS], [FLEXSPIN], [P2SHEET].
