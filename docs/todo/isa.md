<!-- SPDX-License-Identifier: GPL-3.0-or-later -->

# Open work: ISAs

Back to [docs/todo.md](../todo.md).

## Hexagon

[src/isa/hexagon/README.md](../../src/isa/hexagon/README.md). Open decisions after V79's extended qfloat and FP8.

1. **A standing v79 test build.** `cdsp_qfx` exists only in a build whose model is v79, and it needs llvm-mc 23.
   Such a build was made with `-DXSPE_HEXAGON_MODELS=v79 -DXSPE_ENABLE_TESTING=ON -DXSPE_MEDIA_HOST=none`.
   In it, `cdsp_hvx`, `cdsp_qf`, `cdsp_sg` and `cdsp_fplib` are left out. Proposal: keep it as the standing v79
   test build.
2. **V81: described, not tested.** vconv_bf_qf32, vconv_qf16_f8, vconv_f8_qf16 and the DAZ read of subnormals
   come from QEMU. Proposal: add a v81 build and run qfxgen with `-cpu v81`; otherwise make them refuse at v81
   until they are tested.
3. **vilog2 on qf16.** QEMU passes the element sign-extended, so a negative NaN or infinity pattern gives an
   exponent and not the code. xspe follows QEMU and marks it as QEMU's rule. Proposal: keep it until the PRM or
   hardware says otherwise.
4. **The extension bits are 0 at reset.** QEMU's reset value cannot be seen, because a write always sets the bits
   before a read. Proposal: keep it.

## Xtensa

[src/isa/xtensa/README.md](../../src/isa/xtensa/README.md). The guest ISA and all configured options across `de233`, `kc705be`, and `lx106` (including single- and double-precision FPU `:fp`/`:dfp`, MMU/TLB, debug, timer, cache and system; `:undescribed` is `()` on all three models) are described and tested. This is
the work that is not done, and the decisions that the maintainer must make.

Open decisions (the current choice is the first option):

1. **The default configuration.** (a) `de233` (QEMU's de233_fpu, LX7, every option described here) (b) `kc705be`
   (c) `lx106` (the ESP8266) (d) the configuration of the first machine that uses Xtensa.
2. **The default byte order.** (a) little-endian (b) big-endian. `kc705be` is the big-endian test.
3. **The form of the register window.** (a) a view of 16 registers and a copy at each rotation, as IA-64 and QEMU
   do (b) a physical file indexed through WindowBase in each access (c) a core form `defregs :window` that the
   matcher knows.
4. **The encodings.** (a) written by hand in the manual's formats, checked by llvm-mc (b) a generator
   `tools/xtgen` from a configuration's `xtensa-modules.c.inc` (MIT, in QEMU) or binutils' `xtensa-modules.c`,
   with a `_regen` test.
5. **The loop-back's `taken` flag.** (a) a scratch register of the state (b) a field of core's `defcontrol`.
6. **ENTRY and RETW in the undefined cases.** (a) an illegal instruction exception, as QEMU does (b)
   `undefined`.

Work not done:

- **The QEMU run as a test.** The program's registers were compared with qemu-xtensa and qemu-xtensaeb by hand. Add
  a `qemuref.py` and a committed reference, as Hexagon has.
- **Not checked by an assembler:** SSA8B, L32AI and S32RI (llvm-mc-22 has none of them), and every big-endian
  encoding (llvm-mc-22 has no big-endian Xtensa; the program agrees with qemu-xtensaeb).

- **Not described:** SIMCALL, FLIX, ATOMCTL, the MPU, the region protection.
- **Not tested:** the interrupts (levels, NMI, WAITI), RFI, RFWO and RFWU in a window handler, MAC16's semantics,
  the Boolean Option's semantics, double exceptions.
- **SBCL and ECL** are not on the machine where the description was written: the ECL oracle has not run.

## CDC

The 6600 deadstarts KRONOS 2.1 to ENTER DATE / ENTER TIME; the Cyber 175 reaches "NOW LOADING THE NOS SOFTWARE
SYSTEM"; the Cyber 18 runs core images with its teletypewriter.

1. **The 885-42 and 844 disks** (DtCyber's dd8xx.c as the cross-check), so KRONOS and NOS load past their
   prompts; then the Cyber 175's ESM.
2. **MSOS on the Cyber 18** needs a disk controller first.
3. **Cyber 18 host tiles:** the enhanced instructions name their register by Rb, so none is a tile yet;
   tiles under an assumed Rb.
4. **The Cyber 18's 65K mode and paging,** and SIO, SPS, DMI and EMS (refused today).
5. **Unverified, marked in the source:** pp6000's EXN/MXN/MAN (CEJ/MEJ option, not checked against the 6000
   hardware reference); the Cyber 18's Reject for an absent device, DVI's remainder sign, the LRG/SRG table order
   and overflow bit, ECC's status, and its basic-set times (the 1700's are used).
6. **The KRONOS and NOS tests** (`cdc6600_kronos`, `cy175_nos`) need a tape path and have not run under ctest.

## Older open questions

1. **subleq.** The default variant (sq32), end of input as -1, and the stats golden file: confirm or change.

## Classic MAME CPUs

Missing classic microprocessors and sound/graphics CPUs tracked for MAME oracle parity (see [MAME oracle coverage](sys.md#mame-oracle-coverage)):

- [x] `src/isa/m6809`: Motorola MC6809 / MC6809E (Page 1/2/3, full indexed postbyte, `IRQ`/`FIRQ`/`NMI`/`SWI*`, `CWAI`/`SYNC`, assembler and C99 lowering).
- [ ] `i8080` / `i8085`: exact parity-flag (`P` vs Z80 `V`) and `N`-flag semantics for 8080 arcade and early S-100 / Model 100 boards.
- [ ] `mcs48` / `mcs51` (`i8035`/`i8039`/`i8048`/`i8049`, `i8031`/`i8051`/`i8052`): classic arcade sound/protection MCUs and keyboard controllers.
- [ ] `m6800` / `m6801` / `m6803` / `m6808` / `m68hc11`: classic Williams/Bally/Gottlieb sound boards, early arcade and pinball MCUs.
- [ ] `spc700`: 8-bit 6502-lineage audio CPU completing 16-bit `w65c816` console audio.
- [ ] `tms34010` / `tms34020`: bit-addressed Texas Instruments GSP graphics CPUs (Midway Y/T/Wolf/X-Unit, 3D driving boards).
- [ ] `hd6309` / `k052001`: Hitachi 6309 native-mode extensions (`E`/`F`/`W`/`Q`/`V`/`MD`, bit ops, block moves) on top of `src/isa/m6809`.
- [ ] `v20` / `v30` / `v33`: NEC 16-bit x86-lineage CPUs for Irem M72/M92, Toaplan, and WonderSwan (`v30mz`).

## Open GitHub issues

- [#40](https://github.com/scarletnx/xspe/issues/40) — ppc: a differential test of the PowerPC against QEMU, evaluated and lowered (`src/isa/ppc`, `src/isa/ppc/`, `src/isa/spu`)
- [#170](https://github.com/scarletnx/xspe/issues/170) — isa/mips: does the R5900's rsqrt.s update O and U on a console? (`src/isa/mips/fpu.lisp`, `tests/isa/mips/rsqflag.lisp`)
- [#414](https://github.com/scarletnx/xspe/issues/414) — isa/mips: the R5900's DIV.S, SQRT.S and RSQRT.S last place: two models fit the suite
- [#453](https://github.com/scarletnx/xspe/issues/453) — isa/gx: what GX still lacks (lighting, clipping, lines and points, fog, indirect texturing)
- [#458](https://github.com/scarletnx/xspe/issues/458) — isa/mips: the VUs still use eefloat's exact product, not the R5900's Booth multiplier
- [#525](https://github.com/scarletnx/xspe/issues/525) — isa/wasm: describe WebAssembly binary bytecode as a bidirectional CPU ISA (`docs/isa.md`, `docs/norm.md`, `README.md`)
- [#549](https://github.com/scarletnx/xspe/issues/549) — isa/gcn: three generated semantics look wrong (alignbit/alignbyte, s_cmpk_*_u32, v_bfe_i32 past 32 bits) (`tools/gcngen`)
- [#961](https://github.com/scarletnx/xspe/issues/961) — x86_enc, x86_semall, x86_vec, x86_cost and x86_costgeneric fail on main (`tests/isa/x86/enc.lisp`)
