# src/isa/hexagon: the Qualcomm Hexagon DSP

Package `ISA.HEXAGON`. Hexagon as a guest ISA at the user level: the
scalar instructions of V5 to V85, packets and their rules, an
interpreter. There is no machine yet: the tests load the description
alone (tests/isa/hexagon). Every encoding, syntax, attribute, version and
the semantics of each instruction come from QEMU's copy of Qualcomm's
tables ([QEMUHEX]) through `tools/isagen/hexagon.lisp` (`gen/`, committed); what the
tables cannot say is written in Lisp here.

## Models

One file a version, `model/vNN.lisp` (`defhexmodel`): v5, v55, v60, v62,
v65, v66, v67, v68, v69, v71, v73, v75, v79, v81, v83, v85. A model has the
instructions whose `:since`/`:removed` (tag_rev_info.c.inc) take it in,
and its own control register masks (USR's FPSAT bit is writable from V79).
The build's models are `xspe_isa_models(hexagon ...)` in `files.cmake`
(v73). The HVX vector length of each model (`:hvx`): 128 bytes from V66,
as each of QEMU's boards gives it (`hvx_vec_log_length` 7, V66G_1024's
0x80), *unverified* beyond QEMU; 64 bytes for V60-V65, *unverified*:
QEMU has no such board and fixes 128 in its macros.h. The V73 PRM does
not give it.

## What is modelled

- Packets: parse bits, up to four words, the duplexes (two
  sub-instructions in a word, the 15 duplex classes), the extender
  (immext) and the extended operand of the next instruction, the loop-end
  bits (endloop0, endloop1, both), slot assignment and its refusal.
- Packet semantics: every read sees the state before the packet; writes
  are logged and committed at the end; `.new` registers (the producer
  found as QEMU's decoder finds it), `.new` predicates, `.new` stores;
  predicate writes AND together; two stores in one packet (slot 1 first),
  a slot 1 store before a slot 0 load (the load sees it);
  compare-and-jump split; the first branch taken wins, a call writes LR
  only then; a store or load that is not aligned is an exception.
- Registers: R0-R31 and pairs, P0-P3, the user control registers (SA0/1,
  LC0/1 with endloop, P3:0, M0/1, USR with sticky OVF and the immutable
  bits, PC, UGP, GP, CS0/1, UPCYCLE, FRAMELIMIT, FRAMEKEY, PKTCOUNT,
  UTIMER). The G and S register files are system mode's (below).
- Addressing: offsets, post-increment, circular (M and CS), bit-reversed,
  register offsets, absolute-set, absolute; allocframe and deallocframe
  with FRAMEKEY and the FRAMELIMIT check (exception 0x27).
- Exceptions: the V73 PRM's cause codes (Table 8-15): invalid packet
  0x15, two writes of one register 0x1D, a misaligned packet 0x1E, a
  misaligned load or store 0x20/0x21, stack limit 0x27.
- Classes: ALU32, ALU64, XTYPE (multiply, shift, permute, bit, complex,
  vector of halves and bytes), CR, J, JR, LD, ST, MEMOP, NV, the
  sub-instructions.

## Refused (counted, never wrong results)

An instruction the description cannot run is refused with a reason
(`refuse`, state.lisp): its execution stops with exception
`+exc-refused+` and the reason. `hex-refusal-count` counts them
(`(hex-refusal-count '+refused-hvx+)` those of a kind; `*hex-refusals*`
names them); `ctil --eval` of the description's files and a
`(format t "~D" (hex-refusal-count))` prints it. In v68, v73 and v79 every
instruction lowers (0 refused, tests/golden/hexagon_refusals_v*.out). At run time
qfloat.lisp refuses where QEMU's legacy qfloat (V68-V78) aborts (a NaN
operand, inf - inf, inf * 0, the asserts of legacy_round_n); the
extended format of V79 and later has no such case. At run time (sys.lisp) the system mode
refuses: tlbpp, a second TLB match (QEMU's imprecise 0x44), setimask
and setprio of another thread, an interrupt to the guest through the
L2VIC (CCR.VV1-3), a tlblock or k0lock already held.

## HVX (hvx.lisp)

The vector extension: V0-V31 and Q0-Q3 in one array of words (`vbuf`,
state.lisp), each with a future copy the commit copies and a `.tmp` copy
that is never committed; a `.cur` load makes the packet's readers read
its future copy, a `.tmp` load its `.tmp` copy. The HVX instructions
before the first `.cur`/`.tmp` load run after it, the first HVX `.new`
store runs last, and an Os8 field counts back HVX instructions only
(QEMU's decode_ext_mmvec.c). Vector loads are translated at once; vector
stores are translated at once and written at the commit, after the
scalar stores, slot 0 then 1, under their byte mask. In system mode an
HVX packet with SSR.XE clear raises 0x16. In the semantics a vector is
its base in `vbuf` and an element (`VdV.w[i]`, the pair's `v[k]`) a place
(`hex-velt`, csem.lisp); a vector local takes a scratch vector.

From V79 each vector register has qfloat's extension bits beside it
(`vext`, 4 bits a word: qfloat.lisp): a written vector's bits are set to
#xA before its instruction runs (under a conditional instruction's
predicate), as QEMU's hex_common.py gen_clear_ext does; the qfloat
instructions, vsetqfext and vmerge then write their own; the copies of a
vector (future, commit, a read-write operand) carry them.

Two points of QEMU's C, as it compiles them: `fVSATW(A)` casts only A's
leftmost operand to 64 bits (an unparenthesised macro argument), so
`vaddcarrysat`'s sum saturates; `fSETQBITS` reads its value before it
clears the bits.

## Floating point (fp.lisp)

Single and double precision on core's IEEE primitives (docs/float.md):
add, sub, mpy, fma, fms, min, max, the compares, class, every
conversion. From the V73 PRM: USR.FPRND, the sticky flags and their
trap enables, min/max choose the number, conversions saturate with
invalid. From QEMU, where the PRM is silent: the default NaN of all
ones, tininess before rounding, a NaN to an integer gives all ones, a
negative value to an unsigned integer gives 0 with invalid. The trap
follows the PRM (after the commit, a sticky flag with its enable):
cause 0xBF, event 0xB, ELR the next packet. QEMU traps before the
commit, only for a flag newly set: a QEMU idiosyncrasy, deviating from
the PRM.

The library instructions (PRM 11.10.4): sfrecipa, sfinvsqrta and their
fixups sffixupn/d/r, sffma and sffms :lib (to nearest even, an overflow
to the largest finite value, no flags; a true zero product leaves Rx,
infinity minus infinity is +0), sffma :scale ((Rs*Rt+Rx)*2^Pu with one
rounding: core's `ffma-scale`), dfmpyfix, dfmpyhh (the high words'
product added to the dfmpyll/dfmpylh accumulator, one rounding). The PRM
names recip_common, invsqrt_common and their 128-entry tables without
giving them: those are QEMU's (arch.c), with its scalbn flags in USR's
rounding. sfrecipa and sfinvsqrta write Pe 0 where the PRM assigns none,
as QEMU (*unverified* on hardware). `cdsp_fplib` (tests/sys/cdsp) runs
them on 400 single and 225 double precision cases against QEMU: the
same results and flags.

HVX's IEEE floating point (hvxfp.lisp): the sf, hf and bf elements,
their arithmetic, min/max, compares and conversions on core's
primitives, as QEMU's hvx_ieee_fp.c: always to nearest even, no flags,
the default NaN 0x7FFFFFFF/0x7FFF. `cdsp_hvx` checks them against QEMU
but the bf instructions and vconv (llvm-mc assembles them from v73 only)
and vcvt between hf and the integers (QEMU 11.2.0-rc1 crashes on them:
its ext.idef calls the _scalbn conversions without a float_status, a
QEMU idiosyncrasy). FP8 (V79): the f8 element as QEMU defines it
(E4M3FNUZ, bias 8, no infinity, the one NaN 0x80; the PRM not read,
*unverified*), widened exactly to hf for vadd, vsub, vmpy (and its
accumulate), vfmin, vfmax, narrowed to nearest even by vcvt (USR.FPSAT
saturates, else an overflow is the NaN); `cdsp_qfx` checks them.

## System mode (sys.lisp)

A state is one hardware thread. `sysmode` 0 is the user level alone:
the mode is User, an exception stops the run (stop 2). `sysmode` 1
(`reset-sys`) is the whole thread, from QEMU's system emulation
([QEMUHEX]; the V73 PRM describes the user level only):

- the S registers (S0-S15 the thread's, S16 and above the global ones,
  with QEMU's immutable bits) and the G registers; BADVA by SSR.BVS,
  IMASK of 16 bits before V81, GPCYCLE by SSR.CE;
- the modes from SSR (Monitor, Guest, User): a `:priv` instruction
  outside Monitor raises 0x1B, a `:guest` one in User 0x1A;
- events: SSR.EX and CAUSE, ELR, pc EVB + 4 * the event; a double
  exception (cause 3, DIAG); trap0 and the faults to the guest with
  CCR.GTE and CCR.GEE (GSR, GELR, GBADVA, pc GEVB + the offset); rte;
  trap1's virtual instructions (vmrte, setie, getie, spswap) with CCR.GRE;
- the TLB (`tlbn` entries, 128 as QEMU's v73 configuration): tlbw,
  tlbr, tlbp, tlboc, ctlbw, tlbinvasid, the locks; with SYSCFG.MMUEN the
  fetch, loads and stores are translated, a miss is event 4 (0x60, 0x61)
  or 6 (0x70, 0x71), a permission 0x11, 0x12, 0x22-0x25 with BADVA0/1;
- interrupts: IPENDAD (V81: IPEND, IAD), IMASK, SYSCFG.GIE, SSR.IE;
  swi, cswi, ciad, siad, iassignw, iassignr, getimask, setimask,
  setprio; taken before a packet (pc EVB + 4 * (16 + n)); with
  SCHEDCFG.EN only by the qualified thread of the lowest priority (the
  numerically largest STID.PRIO: QEMU's is_lowest_prio, the machine's
  `hex-int-lowest-p`); a machine's
  devices raise CPU interrupts in `*hex-irq-lines*`, and VID, VID1,
  TIMERLO, TIMERHI and ciad reach its devices (`hex-dev-sreg-read`,
  `hex-dev-sreg-write`, `hex-dev-ciad`, defined again by the machine:
  src/sys/adsp/dev.lisp);
- threads: wait (stop 4, out at an interrupt), stop (stop 5); start,
  resume and nmi are requests to the machine (`startmask`,
  `resumemask`, `nmimask`); the cache, L2 and tag instructions do
  nothing, their reads give 0, as in QEMU.

## Files

| File | Contents |
|---|---|
| `package.lisp`, `model.lisp`, `model/*.lisp`, `files.cmake` | the package, `defhexmodel`, the models, the build's models |
| `state.lisp` | the CPU struct (registers, logs, the packet), the exception and refusal codes, memory |
| `csem.lisp` | C trees of the tables lowered to Lisp with C99's typing |
| `macros.lisp` | the f-macros of the semantics (QEMU's macros.h as facts) |
| `ctrl.lisp` | control register reads and writes by version |
| `fp.lisp` | floating point: USR's rounding and flags, the trap, the F2 instructions |
| `hvxfp.lisp` | HVX's IEEE floating point: the sf, hf, bf and f8 elements |
| `qfloat.lisp` | HVX's qfloat: qf16 and qf32, QEMU's legacy path (V68-V78) and extended one (V79+, the extension bits), add, multiply, convert, vilog2, max/min |
| `vtcm.lisp` | HVX's gathers and scatters, the scatter release |
| `hvx.lisp` | HVX: vector elements, the operands' copies, vector loads and stores, the commit, the HVX f-macros |
| `sys.lisp` | system mode: S and G registers, modes, events, the TLB, interrupts, the system instructions |
| `bus.lisp` | with `XSPE_HEXAGON_BUS`: the accesses through the machine's memory map (core's `defbus`, src/core/bus.lisp) |
| `defhex.lisp` | `defhexinsn`, operands, immediates and their extension, the instruction tables |
| `gen/insns.lisp`, `gen/hvx.lisp`, `gen/tables.lisp` | generated by `tools/isagen/hexagon.lisp` |
| `packet.lisp` | the packet decoder, slots, `.new`, shuffle, commit, step and run |
| `asm.lisp` | an assembler of packets (tests) and `hex-render`, an instruction's text |
| `cost.lisp` | declarative Hexagon NPU / cDSP / aDSP cost model, FastRPC latency/coherency pricing, and `passplan` host facts (`:hexagon-cdsp`, `:hexagon-adsp`) |
| `kmd.lisp` | Qualcomm FastRPC kernel interfaces (Linux mainline `misc/fastrpc.c` and Android `adsprpc_shared.h`), `FASTRPC_SCALARS`, submission steps, and minimal Hexagon ELF32 (`EM_HEXAGON = 164`) payload builder (resolute `tools/ctil/resolute/fastrpc`) |

## FastRPC kernel backend (`kmd.lisp`, `cost.lisp`)

Direct `/dev/` submission to Qualcomm Hexagon cDSP / aDSP / sDSP / mDSP kernel drivers with no
`libcdsprpc` / `libadsprpc` between:

- **Linux mainline `misc/fastrpc.c`** (`[LNXFASTRPC-UAPI]`, `/dev/fastrpc-cdsp`, `/dev/fastrpc-adsp`,
  `/dev/fastrpc-sdsp`, `/dev/fastrpc-mdsp`, `/dev/fastrpc-cdsp-secure`): magic `'R'` (`0x52`),
  `FASTRPC_IOCTL_ALLOC_DMA_BUFF`, `FREE_DMA_BUFF`, `INVOKE`, `INIT_ATTACH`, `INIT_CREATE`,
  `MMAP`, `MUNMAP`, `INIT_ATTACH_SNS`, `INIT_CREATE_STATIC`, `MEM_MAP`, `MEM_UNMAP`, `INVOKEV2`,
  and `GET_DSP_INFO`. Every mainline UAPI struct size, field offset, ioctl number, and constant is
  checked against `<misc/fastrpc.h>` by `hexagon_kmd_layout`.
- **Android / Qualcomm downstream `adsprpc`** (`[QCOM-ADSPRPC]`, `/dev/adsprpc-smd`,
  `/dev/adsprpc-smd-secure`, `/dev/cdsprpc-smd`): `ADSPRPC_IOCTL_INVOKE`, `INVOKE_FD`,
  `INVOKE_ATTRS`, `MMAP`, `MUNMAP`, `INIT`, `INIT_ATTRS` (`FASTRPC_MODE_UNSIGNED_MODULE`),
  `GETINFO`, `SETMODE`, and `CONTROL`.
- **Minimal Hexagon ELF32 builder** (`hex-elf-write`, `hex-elf-pack-packets`): packages assembled
  Hexagon/HVX packets (`asm.lisp`) into a valid little-endian ELF32 (`EM_HEXAGON = 164`,
  `EF_HEXAGON_MACH_Vxx`, `PT_LOAD`, `.text`, `.shstrtab`) for unsigned PD initialisation.
- **Raw C resolute** (`tools/ctil/resolute/fastrpc/{fastrpc.h,fastrpc.c}`): aligned 4 KiB argument
  block, bounds-checked reads/writes, `open` (char-device verified), `ioctl`, `mmap`/`munmap`,
  and graceful `-ENOSYS` off Linux.
- **Declarative cost model** (`cost.lisp`): models cDSP (128 B HVX, optional HMX on v68+, 256 KiB–8 MiB
  VTCM, 4–6 threads), aDSP, FastRPC ioctl round-trip latency, and zero-copy DMA-buf vs bounce-copy
  coherency, plus `define-pass-host` entries (`:hexagon-cdsp`, `:hexagon-adsp`) for `src/core/passplan.lisp`.

## Tests

`ctest -R hexagon`:

- `hexagon_kmd_layout`: checks `kmd.lisp`'s Linux mainline structs, field offsets, ioctl numbers,
  and UAPI constants directly against `<misc/fastrpc.h>` via Clang (`-Wall -Wextra -Werror`).
- `hexagon_kmd`: checks both mainline and Android `adsprpc` ioctl numbers and struct layouts,
  `FASTRPC_SCALARS` encoding/decoding, and reference-kernel dry-run traces for `:none`,
  `:mainline-cdsp`, `:mainline-adsp`, `:adsprpc-cdsp`, and `:adsprpc-adsp`.
- `hexagon_elf`: packages assembled v73 packets into a minimal Hexagon ELF32, verifies ELF/program/section
  headers, extracts `.text`, and executes the round-tripped words on the v73 interpreter.
- `hexagon_cost`: verifies core HVX cost models, CPU vs cDSP vs aDSP offload decisions, DMA-buf
  zero-copy vs bounce-copy and VTCM fit pricing, and `passplan-solve`/`passplan-verify` on
  `:hexagon-cdsp` and `:hexagon-adsp`.
- `lower_hexagon_kmd`: lowers `kmd.lisp` with `tools/ctil/resolute/fastrpc/{fastrpc.h,fastrpc.c}`
  and verifies graceful device-unavailable reporting, scalar packing, and ELF32 emission in C.

- `hexagon_sem`: semantics and packet rules on hand-worked values (181
  checks: read before write, `.new`, two stores, endloop, immext,
  circular and bit-reversed, USR overflow; system mode: the modes,
  events, double exception, guest trap0, rte, the TLB and its faults,
  interrupts, wait; floating point: rounding modes, flags, NaNs,
  conversions, the trap).
- `hexagon_enc`: two packets for each scalar and duplex instruction of
  v73 (encgen.lisp) against llvm-mc's text ([LLVMMC-HEX], encref.py,
  encref.lisp): every packet decodes to its instruction and every text
  llvm-mc gives is ours (23 packets llvm-mc refuses).
- `hexagon_qemu`: the programs of `qprog/` against qemu-system-hexagon's
  final registers ([QEMUHEX-RUN], qemuref.py, qemuref.lisp; a QEMU
  11.2.0-rc1 built here); 9 programs, 45 registers each, all the same.
  The sys* programs run from reset in system mode. `sys.s`: EVB, tlbw,
  a translated load, tlbp, a TLB miss, rte to User, trap0. `sysprv.s`:
  a privileged instruction in User mode (0x1B). `sysswi.s`: swi, then
  interrupt 1. The FreeBSD package qemu-system-hexagon 11.1.2 has two
  QEMU idiosyncrasies there, which deviate from its own source: no
  privilege check in User mode, and an interrupt sent to EVB + 8.
- `hexagon_vers`: v5, v66 and v79 loaded together: which has which
  instruction, an illegal packet before V60, USR's FPSAT from V79.
- `hexagon_insns_regen`, `hexagon_hvx_regen`, `hexagon_tables_regen` (with `-DXSPE_REGEN=ON`): a fresh
  run of `tools/isagen/hexagon.lisp` equals `gen/`.

HVX is tested in the cDSP machine's build (src/sys/cdsp): `cdsp_hvx`
runs every HVX instruction of v68 the description does not refuse (382
cases) and 24 load and store cases against QEMU's output; `cdsp_qf` the
qfloat instructions of v68 on their types' edge values and random pairs
(qfgen.py; the pairs QEMU aborts on are in qfabort.lisp, which
`hexagon_qfabort` checks are refused); in a build whose model is v79,
`cdsp_qfx` V79's extended qfloat, vgetqfext, vsetqfext, vmerge and the
f8 instructions, each output vector with its extension bits (qfxgen.py,
809 cases; QEMU with -cpu v79 aborts on none); `cdsp_sg` the gathers and scatters
on the VTCM (sggen.py); `cdsp_prio` an interrupt's target thread by
priority.

The reference files are committed: the tests need neither LLVM nor QEMU.
To make them again: encgen.lisp through `ctil --eval`, then `encref.py
WORDS llvm-mc23`; `qemuref.py 23 qprog/*.s`.

## Next

- HVX: vhist's tests, the 64-byte length of V60-V65 against a reference; V81's qfloat (vconv_bf_qf32, the f8 and qf16 conversions, USR.FPDAZ) is described but not yet tested against QEMU.
- An interrupt to the guest through the L2VIC's VID (CCR.VV1-3).
- A recompiler after the interpreter.
