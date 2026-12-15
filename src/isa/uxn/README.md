# src/isa/uxn — Uxn, the stack machine of Varvara

One description of Uxn ([UXNTAL7], [UXN11]), the 8-bit stack machine of the
Varvara computer. The package is `ISA.UXN`. It has one
model: the opcodes have no variants.

## The machine

- A 16-bit address space of bytes, the program at `#0100`. A pc of 16 bits.
- Two stacks of 256 bytes, the working stack and the return stack. Their
  pointers (`wsp`, `rsp`) wrap: an overflow or an underflow is not an error
  ([UXNTAL7]: "the stacks are circular").
- 256 bytes of device memory, read by DEI and written by DEO. A machine
  gives the devices their effects (`uxn-device-in`, `uxn-device-out`).
- Shorts are big-endian, in memory and on the stacks.

## The instructions

An opcode is a base operation in its low 5 bits and three modes above it:
`2` (#x20, shorts), `r` (#x40, the return stack) and `k` (#x80, keep the
inputs). One entry of `*uxn-ops*` (sem.lisp) is a base operation's stack
effect; `defuxn-regular` makes its 8 instructions from it. The base 0x00 is
the special instructions: BRK, JCI, JMI, JSI and the four LITs. All 256
opcodes are defined.

The instruction word for the decoder is the opcode in bits 0-7 and the two
bytes after it above it (exec.lisp). LIT has 2 bytes, LIT2, JCI, JMI and JSI
have 3, the others 1.

Choices where [UXNTAL7] does not say, all as [UXN11] does:

- An instruction reads all its inputs, then the stack pointer drops (unless
  `k`), then it pushes its outputs.
- LDZ2 and STZ2 at `#ff` use `#ff` and `#00`: the zero page wraps. LDA2 at
  `#ffff` uses `#ffff` and `#0000`.
- DEI2 reads the port through the device and the next port from the page;
  DEO2 writes the high byte to the page and the low byte through the device.
  The device sees one effect, at the low byte's port.
- SFT shifts right by the low nibble, then left by the high nibble
  ([UXNTAL7]'s effect and examples; its prose says the reverse).

## Files

- `state.lisp`: the state, the places in flat memory, the device calls.
- `sem.lisp`: the 256 instructions.
- `exec.lisp`: `uxn-step`, `uxn-run`, `uxn-eval` (a vector to its BRK),
  `uxn-reset`.
- `asm.lisp`: an assembler of Uxntal text ([UXNASM]'s syntax: runes,
  scopes, lambdas, macros, includes), a ROM writer and a disassembler. It
  runs at transpile time only (tests and tools).

## Tests (tests/isa/uxn)

- `uxn_sem`: the instructions on sample programs, the values from
  [UXNTAL7]'s examples and stack effects, worked out by hand.
- `uxn_asm`: the opcodes by name and decoded, each rune's bytes, the
  errors, the disassembler.
- `uxn_prog`, `lower_uxn`: programs of ours, evaluated and lowered to C.
- `uxn_opctest`: [UXN11]'s opcode tester, which checks every opcode and the
  wraps itself. `tests/isa/uxn/fetch.sh` fetches it to `~/.cache/uxn`.

## Sources

The keys are in docs/refs.md, "Uxn and Varvara": [UXNTAL7], [UXN11],
[UXNASM], [VARVARA].
