# The UNIVAC 1219 (`ISA.U1219`)

The UNIVAC 1219 (Sperry Rand, 1960s): an 18-bit one's complement computer with a 36-bit accumulator A
(AU, the upper half, and AL), an index register B in memory, and up to 65536 words of core. The source
is [PX3943] (the *Programming Study Guide*, PX 3943-0-1, 1967), with [PX5010] (the 1219B *Technical
Description*) where [PX3943] is not clear. [U1219-SE] (an emulator of the museum's machine, MIT) gives
the teletype and is the oracle of the tests. `docs/refs.md` gives the versions.

One model, `u1219` (`model/u1219.lisp`), its own ISA on the state `u1219`. Guest and host are roles.

## Files

| File | What it holds |
| --- | --- |
| `package.lisp` | `ISA.U1219` and its exports |
| `model.lisp`, `model/u1219.lisp` | the model family and the one model (`:words 40960`, the museum's memory) |
| `state.lisp` | the state: AL, AU, the view A, ICR, SR, the designators `des`, P, the stop and skip keys, the time `us`, the teletype; `defregs`, `defcontrol`, `defmem`, `defexceptions` |
| `ops.lisp` | the table of codes, shapes and times; `defu12`; the one's complement adder; the operand addresses |
| `io.lisp` | the teletype on channel 0 |
| `sem.lisp` | each instruction, with its table of [PX3943] |
| `exec.lisp` | the executor, the decoder, the time of an instruction, the step and the run |
| `asm.lisp` | a compile-time assembler and the loaders |
| `enc.lisp` | the host role: a run-time encoder for each instruction, and the emitter |
| `cost.lisp` | the cost of an instruction: its time in microseconds |

## The interface

- `(u1219-step cpu)`: one instruction. `(u1219-run cpu max)` -> the steps run, until a STOP stops the
  computer, an exception, or `max` steps.
- `(u1219-start cpu p)`: P, the computer running. `(u1219-set-keys cpu stop skip)`: the console's keys
  (bits 4-0).
- `(u1219-us cpu)`: the time in microseconds, the sum of the times of the instructions run (the oracle's
  count, `exec.lisp`).
- `(u1219-stop cpu)`: `+stop-run+` (0) or `+stop-key+` (1); `(u1219-stopped cpu)`: the keys of the STOP.
- `(u1219-exc cpu)`: `+exc-fault+` (an illegal code, in `u1219-bad`) or `+exc-refused+` (a code that is
  not described; the reason in `u1219-refused`, the word in `u1219-bad`). P stays at the instruction;
  its time is not counted.
- `(u1219-word cpu a)`, `(u1219-set-word cpu a v)`: word `a`. The memory is the core's `defmem`, word `a` at
  byte `4a`, little endian; every state shares it.
- `(u1219-assemble program origin)` -> the image, `((address . word) ...)`, and the labels (`asm.lisp`).
  `(u1219-load cpu image)` writes it now; `(u1219-load-image cpu form)` is the run-time loader.
- `(u1219-enc/NAME field)` -> the word, or `+enc-refused+`; `(u1219-emit cpu a word)` (`enc.lisp`).
- The teletype: `(u1219-tty-out cpu c)` prints one character (`host-write-char`; a machine or a test
  defines it again, it is `notinline`); `(u1219-tty-type cpu c)` types a key.

## The semantics

- The adder is subtractive ([PX5010] "Arithmetic"): `a + b` is `a - not b`, with the end-around borrow. So
  `-0 + -0` and `-0 - +0` give -0, and no other sum gives -0 ([PX3943] Table 1.2-9). The overflow is two
  operands of one sign and a result of the other *(unverified: [PX3943] does not define it)*.
- ADDA and SUBA do not make the end-around borrow from AU: it goes to the borrow designator, A is left
  uncorrected (the NOTE of Table 1.2-9). +0 + +0 gives +1 ([PX5010] "Programming considerations" 10).
- An address is 16 bits. `y = u_P` is P's bits 15-12 and u; `y = u_SR` is SR4, SR2-0 and u when SR3 is
  set, else `u_P` (1.2-4b). The B forms add B by the adder, the low 16 bits kept *(unverified for a
  negative B: the manual's one example has B positive)*. B is the word at the address in the ICR, 010 for
  ICR 0.
- The comparison designator: set by CMAL, CMALB, CMSK, CMSKB; kept through a string of jumps 60 to 67;
  cleared by every other instruction (1.2-4d.4c). With it set, the jumps read equal and less-than.
- The 36-bit word (Y + 1, Y) of ADDA, SUBA: the upper half at Y + 1. Y should be even. For an odd Y this
  model reads Y and Y + 1 *(model-choice)*.
- DIVA: an overflow (a quotient past 17 bits, or a divisor of +0 or -0) sets the overflow designator and
  AL to 0 ([PX5010] 26). AU is kept *(model-choice: neither manual says)*. The remainder has the sign of
  the dividend, a zero remainder too. The quotient is complemented when the signs differ, a zero quotient
  too *(unverified)*.
- MULAL: the product of the magnitudes, complemented when the signs differ (a product of 0 gives -0).
- ADDALK does not set the overflow designator: its entry does not say so *(unverified)*.
- A right shift past the width gives the sign in every bit. A left shift is circular (k mod the width).
- SF: the manual's example 2 (600000 000000, k = 3) prints 400000 000000 after one shift. A circular
  shift gives 400000 000001, as here.
- A compare is algebraic: -0 equals +0 *(unverified)*.
- STOP and SKP: k's bit 5 stops or skips always; bits 4-0 select the keys.

## The time

[PX3943] Table 1.2-2, in microseconds. ADDALK takes 2: Table 1.2-2 prints 4, its own entry (Table 1.2-9)
and [PX5010] give 2. A shift by k takes 2 for k = 0, else 4 + 2 (k / 4): the footnote of Table 1.2-11
("2 microseconds for every 4 shifts after shifting has been initiated"), read as [U1219-SE] reads it. SF
takes 4, and 2 for each 4 shifts that it makes. The I/O buffers move their words with no time.

## The teletype (`io.lisp`)

Channel 0 is a teletype, as [U1219-SE] `io.rs` describes it. IN, OUT and EXF put (P + 1) (the terminal
address) and (P + 2) (the current address) in the buffer control words (040 and 041 for output and the
functions, 060 and 061 for input, Table 1.2-14), and the next instruction is at P + 3. The word at the
terminal address is moved too *(unverified on the machine: the PT BOOT of [U1219-SE] reads one character
with both words 2)*. The function words: 9 and 11 put the teletype in output, 25 in input. An output
word prints its low 7 bits: 10 and 13, 32 to 95 as they are (94 and 95, the teletype's up and left
arrows, as ASCII `^` and `_`), 96 to 123 less 32, the rest nothing. A key typed goes, upper case, to the
input buffer when input is active and the teletype is in input, one key after each instruction, and is
printed back. SKPIIN skips when input is not active; SKPOIN and SKPFIN always skip (output is instant).

## Refused

Each refusal sets `+exc-refused+` and names the reason:

| Instruction | Reason |
| --- | --- |
| WTFI, RTC | `+refused-interrupt+`: no interrupt is described |
| SRSM, SKPNR | `+refused-intercomputer+`: the intercomputer channel is not described |
| OUTOV, EXFOV | `+refused-override+`: no device holds a word to override |
| IN, OUT, EXF, the S, STP and SKP I/O codes, channel k /= 0 | `+refused-channel+`: only channel 0, the teletype |
| a buffer in the continuous data mode or with the monitor bit | `+refused-io-mode+` |
| EXF of function word 105 (the paper tape reader) | `+refused-tape+` |
| EXF of any other unknown function word | `+refused-function+` |

The illegal codes 00, 01, 77, 50:00, 50:77 ([PX3943] Table 1.2-15), and the codes "Not Used" (50:04 to
50:10, 50:64 to 50:71, 50:74 to 50:76), are the fault interrupt on the machine: here `+exc-fault+`. The
interrupt modes and the lockouts' effect are not described: SIL, SXL, RIL, EXL only set or clear the
designators.

## Checked against the oracle

The program of `tests/isa/u1219/prog.lisp` (180 words) was run on [U1219-SE]'s emulator (its fork, the
`emulator` binary, `--stop 0 --stop 2`) as `DATA` words. The oracle first runs the museum's loader from its
memory image: the program's time is the total less the time at its first instruction. Result: the 180
words are the same, the time is the same (1596 microseconds), the teletype prints the same `S=5050`. This
is a manual check, not a ctest: the oracle needs the image, which stays out of git.

## Where the oracle and the manual differ

This description follows the manual. Each case was run on both (a probe of the same words):

| Instruction | The manual, and here | The oracle |
| --- | --- | --- |
| STRICR with ICR 0 | stores 10 ([PX5010] 6), (y) 777777 gives 777710 | stores 0: 777700 |
| STRSR | clears the SR: a second STRSR stores 0 | clears only SR3: a second STRSR stores 21 (SR was 31) |
| a compare, then two jumps 60 to 67 | the second jump reads the designator too (1.2-4d.4c) | the second reads AL: after CMAL 5 : 5 and JPALNZ, JPALZ jumps here, not there |
| JPALP, JPAUP after an equal compare | jumps: not less-than | no jump: it reads a greater-than stage |
| RSHAU 22 of 400000 | 777777: the sign in every bit | 000000 |
| DIVA -4 / 2 | remainder -0 (777777): the sign of the dividend | remainder +0 |
| DIVA overflow (A = 2^18, divisor 1) | AL 0 ([PX5010] 26), AU kept (1) | AL 777777, AU 1 |
| STOP 40 | stops: "Stop unconditionally" | goes on: only the keys stop |
| a shift by 0 | 2 microseconds | 4 |
| SF | 4, and 2 for each 4 shifts made | not run ("Unknown instruction") |
| ADDALK's time | 2 | 2 (the same; Table 1.2-2 prints 4) |
| ↑ and ← (94, 95) | the ASCII `^` and `_` (one byte for `host-write-char`) | UTF-8 arrows |

The oracle runs none of CMALB, CMSK, CMSKB, IJPEI, SF, SKP, SKPNBO, SKPOV, SKPNOV, SKPODD, SKPEVN,
SKPNR, SIN, SOUT, SEXF, INSTP, OUTSTP, EXFSTP, SRSM, WTFI, OUTOV, EXFOV, RIL, EXL, SIL, SXL: it logs
"Unknown instruction" and goes on. Those are checked only against the manual (`tests/isa/u1219/sem.lisp`).

## The museum's memory image

[U1219-SE]'s `data/MEMORY.0` is the memory of the museum's machine: firmware. It is not in git, and no
test reads it.
