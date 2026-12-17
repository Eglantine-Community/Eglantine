# PS4 handoff (branch ps4, ~/lisp-ps3-ps4)

## Commits (rebased on main 297a938)
- 622c50e ps4: skeleton + src/os/orbis (XSPE_MACHINE_BASE in src/files.cmake)
- 18b3041 orbis: the loader (SELF/ELF, modules, NIDs, linking)  <- what the PS5 builds on
- 62a33c8 orbis: SELF magics are a build-time list (*self-magics*, self-magic-p)
- 8c8f8be x86: guest role (memory forms, control flow, decoder/executor, sdmgen L-20..L-33), orbis HLE/CPU, ps4 runs eboot
- cb6101a gcn: tools/gcngen + src/isa/gcn (formats/opcodes, errata G-1..G-6)

## Build / run
    cmake -S ~/lisp-ps3-ps4 -B /tmp/xspe-ps4 -DXSPE_MACHINE=ps4 && make -C /tmp/xspe-ps4 -j3 kit
    /tmp/xspe-ps4/kit --no-gpu --log 2 --insns 50000000 /tank/ps4/Rain-World-EU
ctil takes 1-2 min. Helpers outside the tree: /tmp/xspe-ps4/go.sh (sdmgen -> copy gen -> build -> run),
/tmp/sdm/regen.sh (sdmgen on /tmp/sdm/sdm.txt, pdftotext of ~/ScarletNX/.cache/cpm/intelsdm/325383-093US/671110),
/tmp/xspe-ps4/forms.py REGEX (read/unread status of forms; GEN=dir), cerr.py (C errors by function), parens.py.
GCN: /tmp/gcnpdf/amd.pdf (the pinned PDF), si.txt, gcngen binary.

## State
- Loader: eboot.bin (ET_SCE_DYNEXEC) at 0x400000, sce_module/libc.prx and libSceFios2.prx after it, linked;
  614 imports unresolved (543 functions: libkernel, libScePosix, libSceVideoOut, ... and Il2CppUserAssemblies,
  the game's Media/Modules/Il2CppUserAssemblies.prx, presumably loaded by the game with sceKernelLoadStartModule;
  link-module rebinds those imports when it is loaded).
- CPU: the interpreter runs ~25 700 instructions of eboot's entry (libc start-up, AVX copies, SSE, string ops).
  77 calls to unknown imports so far (they return 0). Stops at 0x18948FC on `66 8C 8F ...` = MOV r/m16, Sreg
  (libc saving a context after FXSAVE/PUSHFQ). Next: read Sreg moves as 0 (flat), ignore loads (MOV page's Sreg rows).
- Suspicious: RSP is E07FF2BC (not 8-aligned) at that stop: some stack form moved RSP by 4. Check push/pop forms of
  32-bit operand size (push.imm32, pop.r/m64 '8F /0', the C7 after it) before going on.
- Module starts: *mod-init* comes from DT_INIT; libc and Fios2 have none, so no module_start ran. Check whether a
  PRX's e_entry (base+0 here) is its module_start and whether libc needs it before eboot's entry.
- HLE: only kit::_kit_exit. The registry (defhle, src/os/orbis/hle.lisp) and dispatch (src/sys/ps4/dispatch.lisp)
  work. Next: libkernel (pthread mutex/cond/once/key, __tls_get_addr, sceKernelGetProcParam, memory:
  AllocateDirectMemory/MapDirectMemory/MapFlexibleMemory/mmap in +kmem-base+..+kmem-end+, time, file calls mapping
  /app0 to *game-dir*, sceKernelLoadStartModule = module-load + link-module + guest-call of its entry),
  libSceSysmodule, libSceUserService, libSceSystemService, libScePad, libSceVideoOut, libSceGnmDriver.
  Unknown NIDs print as their 11 characters; shadPS4's src/core/libraries name them (defhle takes the real name,
  orbis-nid computes the NID).
- Threads: none (one x86 state). Unity creates threads early: a scheduler (several states, switching at blocking
  HLE calls) belongs in src/os/orbis (shared with the PS5).
- GCN: encodings only. Next: semantics from the descriptions (gcngen), src/isa/pm4 (PM4 type-3 packets and
  registers on the gfx state, as src/isa/rsx), gcnspv (GCN -> SPIR-V, docs/shade.md), V#/T#/S# through
  docs/texfmt.md, tiling, VideoOut flip -> presenter.

## x86 guest design (src/isa/x86/README.md, "The guest role")
X86M/<name> memory functions; rip/nrip with defcontrol :insn-bytes :variable; decoder with prefix fallbacks;
decode cache of 64K slots; REP loop; VEX.256 as halves (lane-wise list + hand-written halves); run-time values
are at most 128 bits (ctil) so 256-bit bodies never run. Not runnable: IDIV r/m64 (signed 128), BZHI-like
variable fields, PSHUFLW (a ctil lowering bug), AH..BH (stop code 4), CPUID (needs a Jaguar model table: AMD
Family 16h BKDG), x87. Forms still unread that games use: movmskps/pmovmskb, pinsr*/pextr*, ldmxcsr/stmxcsr,
pmullw/pmulld, pminub/pmaxub, psrld, paddus*, psadbw, shufpd, palignr, crc32, xlat (forms.py '.' | grep UNREAD).

## Decisions taken (to confirm with the user)
1. Address space: all below 4 GiB (core flat memory), layout in src/sys/ps4/params.lisp; direct memory 1.25 GiB.
2. Game-shipped PRXs (sce_module, Media/Modules) are LLE; system libraries HLE by NID; an LLE export wins.
3. HLE resolution by NID only (libkernel and libScePosix share NIDs).
4. x86 guest files load only when x86 is a guest; the memory functions are defined in every build (ctil emits only
   what is reachable).
5. VEX.256 forms run as 128-bit halves rather than extending ctil to 256-bit values.
6. sdmgen overrides may give 'FORM <name>' sections (new) where a page heads its sections in prose.
7. GCN guide from docs.amd.com's API (document 70653, Rev 1.3, Dec 2013); the old developer.amd.com URL now
   redirects to a JavaScript portal; web.archive.org has Rev 1.0 (Feb 2013), not used.

## Tests expected to change (none run)
x86_regen, x86_enc, x86_sem, x86 semall, isel_* (Jcc/CALL/PUSH/LEA... now have bodies; mval split in two slots;
RFLAGS has df), all_areas and lowering goldens touching flow.lisp / gstruct.lisp; new gcn_regen. No PS4 game test
yet: add one reading XSPE_TEST_PS4_GAME (skip when absent), committing only counts and hashes.

## Round 2 (stopped early: the agent's context ran out)
Commits on 5a55976: 9757b29 (the Orbis HLE in its own areas: src/os/orbis/hle, src/sys/ps4/hle; the loader, the CPU
and the start call hooks only: hle-resolve, hle-call, hle-name, orbis-exit-thunk), 84f3884 (PUSHFQ/POPFQ 64-bit:
the RSP-by-4 bug). No mode variable (the lead designs the kit-wide toggle; wire os/orbis/hle and sys/ps4/hle to it).

Game: same stop, 0x18948FC `66 8C 8F` MOV r/m16, Sreg; RSP now aligned (E07FF2B8).

### Next, in the user's order
1. ctil: first-class 256-bit integers (the user's decision; before more AVX work). Plan:
   - resolute/common/ctilrt.h: kit_u256 {uint64_t w[4]} and the ops the 128-bit path has (mk256, from64/from128,
     lo64, lo128, add/sub/mul256 mod 2^256, and/or/xor/not256, shl/shr/sar256 by a count, eq/lt256, dpb256 and
     ldb256 with constant and variable positions, the checked conversions 256->64/128).
   - src/lower.c: lt_clamp/lt_storage/lt_ctype allow 256 (>128 -> kit_u256); is_wide covers both; every
     PFX "...128" call site picks the 128 or 256 function by the operand types' bits (a helper wfn(t, "add")),
     lw_mod128 generalised to lw_modw(c, form, n) for n <= 256; constants via iv_length <= 256 (ival.c is limited
     to 128? check iv's limb count).
   - Then: drop guest.lisp's *x86-lanewise-256*, x86-split-arm, *x86-halves-256* and x86-h-* (keep FXSAVE),
     x86-guest-runnable-p's 256 test; state.lisp's mval may become one u256 again; generate the VEX.256 forms
     from the SDM (VINSERTF128/VEXTRACTF128 'the name TEMP', 'no Operation section'), lowering tests.
2. MOV r/m16, Sreg / MOV Sreg, r/m16: sdmgen leaves the Sreg rows unread ('an operand it can't read'): add a segment
   register operand class (reads 0: flat 64-bit segments, Vol. 3A 3.4.4; writes ignored) to forms.c/defx86.
3. PRX module_start: libc.prx/libSceFios2.prx have no DT_INIT, so nothing starts them; find their module_start
   (an export with STT_SCE type 11, or e_entry) and call it before eboot's entry (shadPS4 Module::Start).
4. IDIV r/m64 (needs signed 128 -> fine once ctil has wider ints), BZHI-like variable-width fields (ctil: ldb/dpb with
   a variable size), PSHUFLW (ctil lowering of (wrap 16 (ash u128 (- k)))), AH..BH (a register-number convention for
   the high bytes in the decoder and x86-reg), CPUID (a Jaguar model table, AMD Family 16h BKDG), x87 if used.
5. HLE: libkernel (memory, pthreads, TLS, files under /app0, module loading), HLE libc replacing libc.prx (the user:
   libc HLE-replaced, an exception to 'a loaded export wins'; Fios2 and Unity modules stay LLE), a scheduler in
   src/os/orbis, VideoOut/GnmDriver/Pad/SystemService/UserService.
6. GCN semantics (gcngen), PM4, gcnspv, descriptors, tiling, the flip.

## Round 3 (ended: context)
Branch rebased by the lead; current commits (newest last): 0069a29 ctil u256, 00982b0 sdmgen VEX.256 etc.,
a66ffc3 x86 ymm native (halves gone), 8ae705a Sreg class, 9adaa67 AH..BH, 089465f libc.prx HLE-replaced + BEXTR/BZHI
+ 66/REX.W, f199bf7 libkernel/libc HLE first part. (Hashes may change again on rebase: use git log.)

### State
- ctil: (unsigned-byte 256) = <prefix>_u256 ({u128 lo, hi}); helpers are the 128 ones' twins (WN() renames).
  Arithmetic of operands <= 128 bits stays checked 128 (no cascade into the PS3 soft float): compose 256-bit values
  with DPB or (wrap 256 ...), never (ash hi 128). Joins of <=128 values stay <=128. lw_modw has IF. dpb_vs: DPB of
  run-time size into <=64-bit unsigned. Test lower_wide256 (golden = ECL).
- x86: every read ymm form runs; VZEROALL/UPPER state forms; Sreg class (x86-sreg reads 0); AH..BH by swapping into
  SPL..DIL in x86-step; 66+REX.W padding. Unread ymm forms left: VPSHUFB, VPMAXUB/VPMINUB/VPMINSB/VPSUBUSB/VPSADBW
  (elided 'Repeat'), VPSRLW/VPSLLW/VPSRLQ (procedures '..._256b' no page defines), VPUNPCK*BW, VPMULUDQ, VPBLENDVB,
  VBLEND*, VPABS*, VPMULDQ, VPACKUSDW, VPSUBW typo, VRCPPS/VRSQRTPS, VSHUFPD IMM0, VPCMPGTQ.
- HLE (src/os/orbis/hle): kernel.lisp, libc.lisp (see orbis/README). libc.prx not loaded in hle mode.
- Game: ~1.44M instructions. Fios2 starts, creates 5 threads (recorded, not run); PS4Util.prx and
  Il2CppUserAssemblies.prx load+start via sceKernelLoadStartModule; then `call [rip+0x932B2A]` at 0xC8F718 (slot
  0x15C2248) calls address 0: a function at 0xC8F6F0 loops over two tables calling an import whose slot is 0.
  Not a relocation bound to 0 (no 'unbound symbol' at --log 2). Suspects: Il2CppUserAssemblies imports from eboot
  ('xSxPHmpcNzY', library unresolved: an import of the executable's own exports?), or a slot the game fills itself.
  Next: find who writes 0x15C2248 (add a watch in mem-write? or dump the rela entry with that offset).
- Unknown imports, named: /tmp/nid/nid.py (computes NIDs of FreeBSD libc/libm/libthr/libc++ symbols + all_extra.txt
  + shadPS4 LIB_FUNCTION names) < a --log 2 run -> /tmp/nid/imports.txt; /tmp/nid/ann.py annotates 'hle: unknown'
  lines. 155/207 libc NIDs named. ~52 unnamed libc NIDs (Dinkumware internals?).
- Tools: /tmp/sdm/regen.sh (needs /tmp/sdm/sdm.txt: pdftotext -layout of ~/ScarletNX/.cache/cpm/intelsdm/325383-093US/671110),
  GEN=/tmp/sdm/out/ python3 /tmp/xspe-ps4/forms.py REGEX; build dirs /tmp/ps4base (hle), /tmp/ps4lle.
  Run: timeout 200 /tmp/ps4base/kit --no-gpu --log 1|3 --insns 100000000 /tank/ps4/Rain-World-EU

### Next, in order
1. The null call above. 2. Remaining libc: stdio over kernel fds (fopen/fread/fseek/ftell/fclose/feof/fgets...),
   strtol/strtod/atof, sscanf, qsort, setjmp/longjmp (save/restore regs), math (sin.. via core IEEE or host),
   wide-char functions, the 16 libSceLibcInternal ones, __cxa_* exceptions (needs unwinding: maybe LLE-like),
   data imports (vtables _ZTVN10__cxxabiv1..., __stack_chk_guard, _Stdout...): defhle has no data objects yet:
   add a defhle-data kind (an address in +hle-data+). 3. The scheduler: threads (Fios2's five workers), switching at
   blocking calls (cond wait, sema wait, usleep), per-thread TCB/TLS and stack. 4. CPUID (Jaguar table),
   x87 if used. 5. VideoOut, GnmDriver, Pad, SystemService, UserService, AppContent, Sysmodule. 6. GCN/PM4/flip.

### Decisions taken this round (to confirm)
1. ctil: 128-bit operands' exact results beyond 128 bits stay checked 128 (no automatic promotion to 256), to keep
   the PS3's generated code as it was; 256-bit values come from 256-bit operands or 256-bit contexts.
2. sext of more than 128 bits is written as the complement of the complement's field (core bits.lisp).
3. HLE libc: libc.prx is simply not loaded in hle mode (hle-replaces-p); lle loads it.
4. Guest time = instructions at 1.6 GHz (deterministic); created threads don't run until the scheduler exists.
5. sceKernelLoadStartModule returns into the module start as guest code (no nested guest-call from HLE): ctil
   can't settle a recursive guest-call type.
6. VZEROALL/VZEROUPPER hand-written as state forms (the SDM's loop over simd_reg_file has no notation).

## Round 4 (ended: context)
Commits on ps4 (newest last; hashes may change on rebase): 0ed094c MOVDQA/MOVDQU 128/256 + MAXVL zeroing, f73eab5
libc.prx loads in hle mode (HLE takes over its functions), 463725d PEXTR*/PINSR*/CMPXCHG8B/16B, 85eb391 VCVTSI2SS,
PMUL*W ymm, VPACKUSWB + say-trail, ff0599a threads/scheduler + POSIX/mmap + module info + layout, 2bd14e9 ctil arena
zeroed + lowering GC roots, 3334cbb accumulator forms (ADD/AND/... AL..RAX, imm) + heap free checks, 6a08fa7 PCMPGTQ,
9e21f52 PMOVSX/PMOVZX.

### State
- Game: 25.5M instructions (was 1.44M). Fios2 starts and its 5 threads run on the scheduler; PS4Util and
  Il2CppUserAssemblies load; il2cpp API lookups work (il2cpp_api_lookup_symbol); Unity's 2 GiB "System Memory" pool
  maps. Stop: 0x186CA42 `D9 79 40` FNSTCW [rcx+0x40] in libc.prx (a getcontext/setjmp-like save, after
  _sigprocmask 6xVpy0Fdq+I, unknown). x87 has no forms (sdmgen skips the x87 pages): next is FNSTCW/FLDCW (and
  FSTSW?) as hand-written state forms or an fcw slot in the x86 state (guest.lisp's *x86-state-forms* needs a
  defx86 row to hang on; none exists for D9 /7, D9 /5).
- No GPU-facing call reached yet (no sceGnm*/sceVideoOut* call in the log).
- The root of the null call at 0xC8F718 (round 3): AND EAX, imm32 and the other accumulator forms threw their
  result away (L-49), plus (V)MOVDQA/(V)MOVDQU moving 64 bits (L-43): Il2Cpp's std::map of API symbols lost its
  values. The slot is il2cpp_add_internal_call, filled by eboot from il2cpp_api_lookup_symbol.
- libc: libc.prx (C and Dinkumware C++) loads in both modes; in hle mode hle-patch-module puts a JMP rel32 to the
  HLE thunk at each libc.prx export the HLE defines (56): one heap. stdio, strtod, sscanf, qsort, setjmp, math,
  wide chars, the C++ library and exceptions run as libc.prx's code. libSceLibcInternal imports (Fios2's fflush,
  _Stdout, gmtime...) are still unknown: bind them to libc.prx's libc exports (a library alias hook) next.
- Threads (src/os/orbis/hle/thread.lisp): see the file's header. The blocking primitive for others (the GPU
  agent's equeue-block): (thread-block KIND OBJ USEC) -> 1 when the thread blocked (the caller returns at once;
  its call is made again when woken), 0 in a guest-call; (thread-wake KIND OBJ) / (thread-wake-one KIND OBJ);
  (thread-timed-out-p) -> 1 when the wait timed out; kind +wait-equeue+ (7) is reserved for event queues. Recipe
  for equeue-block: (cond ((= (thread-timed-out-p) 1) (setf (aref *thr-timed-out* *cur-thread*) 0)
  +kernel-etimedout+) ((= (thread-block +wait-equeue+ handle usec) 1) 0) (t +kernel-etimedout+)), and
  equeue-trigger calls (thread-wake +wait-equeue+ <handle>) for each queue it triggers.
- Layout (params.lisp): modules < 0x0C000000; stacks 0x0C000000 (main 8 MiB, then 1 MiB each, 56 threads); TCBs
  0x10000000; kdata 0x10400000; kmem part 1 0x10800000-0x60000000; staging 0x60000000 (32 MiB used); kmem part 2
  0x62000000-0xFFFF0000 (allocations > 256 MiB). Unity maps 2 GiB for its heap; HLE mspaces use the one heap, so
  sceLibcMspaceCreate gives the 2 GiB back when it is the latest allocation. Unity's garlic (GPU) heap may ask
  2 GiB more (g_GarlicHeapSize = 0x800 in Il2CppUserAssemblies): watch the next allocations.
- ctil: nondeterministic '(unsigned-byte ~490) has no runtime storage' failures came from ctil_alloc's arena not
  being zeroed (bind_local's has_const read garbage). Fixed in 2bd14e9 (calloc) + lowering roots. If such a failure
  ever reappears: ctil --gc-stress 300000 makes GC bugs deterministic; gdb on an -O0 build of tools/btil/src.

### Next, in order
1. x87 control word (FNSTCW/FLDCW, maybe FNSTSW/FWAIT), _sigprocmask/sigaction (no-ops), libSceLibcInternal ->
   libc alias, sceKernelInstallExceptionHandler (WkwEd3N7w0Y, libkernel_unity: return 0).
2. UserService (Initialize j3YMu1MVNNo, GetInitialUser CdWp0oHWGr0: user 1), AppContent (R9lA82OraNs Initialize,
   AppParam), CommonDialog (uoUpLGNkygk), Sysmodule (LoadModule g8cM39EUZ6o: 0), SystemService, Pad, DiscMap
   (lbQKqsERhtE, fJgP+wqifno: Fios2), then whatever Unity asks until its render thread reaches Gnm/VideoOut.
3. Unread x86 forms as they appear (VPMOVZXDQ xmm has no row; ADCX/ADOX; the ymm list in the x86 README).
4. Event-queue blocking: the lead wires equeue-block to thread-block (above).

### Decisions taken this round (to confirm)
1. libc.prx loads in hle mode too; the HLE takes over only the functions it defines (JMP to the thunk at each
   export), the rest (C++ library, stdio...) runs as guest code. The user's "libc HLE-replaced" becomes "libc's C
   functions HLE, its C++ library LLE": the C++ objects' layouts are the game's.
2. Guest address layout changed (above), lib's staging limited to 32 MiB for the PS4 (module-load refuses more).
3. An HLE mspace gives back the memory it was created over (Unity's 2 GiB) when that was the latest allocation.
4. Threads: cooperative-preemptive on one CPU, slices of 1M instructions, index order; blocked calls are retried.
5. Errata L-42..L-51 as overrides / sdmgen rules (x86 README).

### Tools (outside the tree)
/tmp/ps4tools: self2img.py (SELF -> flat image), relas.py (relocations), syms.py (symbols, import/export libs),
names.py (imports named from shadPS4's aerolib.inl), nidname.sh NID..., eboot.asm (ndisasm of eboot's text: grep
it), il2.img. ndisasm -b 64 -o ADDR -e OFF FILE for a quick look. /tmp/ctildbg.sh (ctil debug build printing
over-wide bindings). /tmp/ctilcmd.sh (the ps4 ctil command, output /tmp/bis.c).

### Tests expected to change (none run)
x86_regen and the x86 goldens (gen/*.lisp changed: MOVDQA/MOVDQU, MAXVL zeroing, PEXTR/PINSR, CMPXCHG8B/16B,
VCVTSI2SS, PMUL*W, PACKUSWB, accumulator forms, PCMPGTQ, PMOVSX/ZX), x86 semall/sem/enc, isel_* goldens touching
those forms; any ctil golden whose output depended on arena garbage (should not change); ps4 kit output.

## Round 5 (ended: report)
Commits on ps4 (oldest first; the lead rebased once, hashes as of now): a14b3ec x87 words + LDMXCSR/STMXCSR,
5be1468 PACKUSDW, 8f8682f BLEND*/BLENDV*, 2996b08 VPMOVZXDQ xmm, d8ebe8d INSERTPS, 3b44612 VCVTDQ2PS/VROUNDPS rows +
FNSTENV/FLDENV/FNSAVE/FRSTOR, 5292eed <math.h> HLE + ctil TAN/ASIN/ACOS/ATAN, 352d7a7 PUNPCK*, 7c38680 RCP/RSQRT,
b2d6a29 unknown-call args in the log, 76e3e1b services.lisp + LibcInternal alias, 4ceb9a0 VBLENDPS ymm, ca06f58
exception handlers (GC stop-the-world) + thread list, 9aaf58f PSLL*/PSRL*, d36c4cb EXTRACTPS, 080af1f DPPS,
019b956 scheduler timer hooks. (ps4-gpu merged in by the lead between b2d6a29 and 76e3e1b.)

### State
- Game: no stop any more. `kit --headless --log 1 --insns 500000000`: 356 submits, 711 draws, 351 flips, 350 shown;
  it keeps submitting ~2 draws per 961-dword DCB and flipping (43k flips in a 300 s run). The shown frame is a dark
  red triangle over half the screen (GPU side: likely a full-screen quad drawn as one triangle / RECT_LIST).
  ~22 modules load (PS4Util, Il2CppUserAssemblies, SavedGames.prx x2 ...); dlsym misses Unity plugin entry points
  (UnitySetGraphicsDevice etc.: normal for plugins without them).
- GPU-facing calls (first ones, args rdi rsi rdx rcx): sceVideoOutOpen(0xFF, 0, 0, NULL); sceKernelCreateEqueue;
  sceVideoOutAddFlipEvent; sceVideoOutRegisterBuffers(h, 0, 0xC7FB0F0, 2) -> two 1920x1080 buffers, format 80000000,
  tiling 0, at 13AD8000/14AD8000; SubmitFlip(h, -1, 1, 0) first; sceGnmDrawInitDefaultHardwareState350,
  InsertWaitFlipDone, Push/PopMarker, SetVgtControl, SetVsShader, SetPsShader350, DrawIndexAuto(cmd, 7, 3)...
  Still unknown on the VideoOut side: sceVideoOutModeSetAny_ (pjkDsgxli6c), sceVideoOutConfigureOutputMode_
  (N1bEoJ4SRw4) (reported to the lead).
- x87: fcw/fsw/ftw registers (state.lisp), the control/status/env forms read or written; the register stack is
  NOT modelled. libc.prx's math uses it: hle mode takes over the imported <math.h> functions (math.lisp);
  lle mode would stop at the first x87 arithmetic. Thread switches don't save fcw/fsw yet (per-thread x87
  control word: add to thread-save/load when a game changes it).
- Signals: sceKernelInstallExceptionHandler/RaiseException (thread.lisp, "signals"); POSIX sigaction keeps
  nothing (services.lisp).
- Tools: /tmp/sdm/regen.sh (rebuilds sdmgen, regenerates into /tmp/sdm/out, says which gen files changed; needs
  /tmp/sdm/sdm.txt: pdftotext -layout of the pinned PDF), /tmp/r5.sh [INSNS] [LOG] (copy gen, build /tmp/ps4base,
  run --no-gpu), /tmp/ps4tools/nidname.sh, libc.syms/libc.asm/ps4util.img there. --log 2 ends with each thread's
  wait and the HLE call it waits in.

### Decisions taken this round (to confirm)
1. x87: control/status/tag words as state registers read from the SDM; the register stack (80-bit) deferred;
   libc.prx's math HLE'd instead (exact functions with core IEEE primitives, transcendental ones the host's libm,
   not bit-exact with the PS4's).
2. RCP/RSQRT approximations: the quotient rounded once (within the SDM's 1.5*2^-12), not the Jaguar's table.
3. Exception handlers run at the target thread's next switch-in; a woken blocking call is restarted (SA_RESTART).
4. AudioOut plays nothing: an output call sleeps grain/rate of guest time. Pad from host-pad-state (select = the
   touch pad's click).
5. ldexp's subnormal results may be rounded twice (documented in math.lisp).
6. Errata L-52..L-62 (x86 README); overrides PACKUSDW, PUNPCKH*/L*, RSQRTPS, PSLL*/PSRL*, EXTRACTPS, DPPS rewrite the
   pages' sections as each form's statements.

### Tests expected to change (none run)
x86_regen and the x86 goldens (gen/*.lisp: x87 forms, (V)LDMXCSR/STMXCSR, PACKUSDW, BLEND*, VPMOVZXDQ, INSERTPS,
VCVTDQ2PS/VROUNDPS VEX, FNSTENV..., PUNPCK* (rewritten bodies, same semantics for the ones read before), RCP/RSQRT,
PSLL*/PSRL* (rewritten), EXTRACTPS, DPPS), x86 semall/sem/enc, cost tables listing forms, isel goldens touching
renamed forms (fninit1 -> fninit, fnstsw1.ax -> fnstsw.ax, fnclex1 -> fnclex); ctil tests if any list its builtins;
ps4 kit output (new log lines, unknown-call args).

### Next
1. GPU side (lead/GPU agent): the half-screen triangle, VideoOut ModeSetAny_/ConfigureOutputMode_.
2. Whatever x86 forms come next (unread list: PMOVMSKB, MOVMSKPS/PD, PMINUB/PMAXUB, PSADBW, PADDUS*, CRC32, DPPD...).
3. x87 register stack if lle mode or another game needs it; per-thread fcw.
4. AudioOut to the host sink (host-audio-block wants big-endian f32 blocks of 256 frames).

## Round 6 (ended: report)
Commits on ps4 (oldest first, hashes after the lead's rebases): 73f3aeb --log 2 file opens, --log 3 HLE lines with
thread and return address; f65ff77 SystemService safe area (ratio 1.0) / ReceiveEvent, Ime keyboard; d71e2e8 a module
is loaded once (sceKernelLoadStartModule), sceSysmoduleLoadModule loads the game's own system modules
(sce_module/libSceNpToolkit.prx...); 9eaf8b4 --log 3 frame-pointer chains; cd82408 user 1's login event, user
colour, sigsets, getpagesize; 65a92c1 save data + save data dialog, the kernel's file layer (writable mounts),
sceKernelMapNamedFlexibleMemory; 78e4d3c (V)MOVMSKPS/PD, (V)PMOVMSKB (errata L-63, L-64); bb34170 per-thread x87
words; then this README/handoff commit.

### Why the game only cleared, and what moved it
1. Unity duplicated plugins: every sceKernelLoadStartModule of UnityNpToolkit.prx / SavedGames.prx loaded a new
   copy (12 + 6), each with its own state. Now the loaded module's id comes back.
2. Unity's PS4 player fills its 4 user slots (0x1647CE0 in eboot, stride 0x2E88: status, user id, colour, name,
   pad handle) only from sceUserServiceGetEvent login events. We never sent one, so Curve.Users.UserManager's
   OnInitialise coroutine polled PS4Input.PadGetUsersDetails forever (found with the --log 3 chains + il2.map).
3. Then the SavedGames plugin mounted save data (unknown -> garbage mount point) and polled the save data dialog.
   Now: mount NOT_FOUND on first boot -> "LoadNoData", the game creates autoSaveData, writes unitySaveData,
   "GameSaved".
4. libc.prx's unwinder called getpagesize (unknown -> 0): "Fatal error during phase 1 unwinding" at the first
   managed exception (Rain World probes CC/properties.txt; the file is Properties.txt, the exception is caught).
5. VMOVMSKPS stopped the CPU right after the first save.

### State
- First boot (rm -rf ./kit-fs/ps4), `kit --no-gpu --log 1 --insns 60000000000`: runs to the end, 2013 submits,
  17831 draws (~9 per frame, was 2), save created and written; RainWorld.Start reads World/Regions/*.
- With the GPU (--headless) the host dies of SIGFPE (integer divide by zero in libnvidia-eglcore) under
  vk-emit-draw <- present-ps4-draw a few frames after the new draws begin: GPU agent's (reported). No screenshot
  with content yet from this side.
- Save data lives in FS-ROOT/ps4/savedata/1/<title>/<dir> (FS-ROOT: --fs-root, cwd-relative ./kit-fs by default; title from
  sce_sys/param.sfo, else the game directory's name: Rain-World-EU has no param.sfo). Second boots see the save.
- Unknown imports still called (return 0): NpToolkit's system side (sceNp*, sceNpTrophy*, sceNetCtl*, sceNet*,
  sceHttp/Ssl init), sceMove* (Open/GetDeviceInfo/ReadStateRecent), sceSaveDataInitialize3 now HLE, libSceDiscMap
  fJgP+wqifno (unnamed). None blocks the game so far.

### Tools (outside the tree)
/tmp/ps4tools/il2map.py PRX IMG METADATA BASE > il2.map (Il2Cpp v21: method pointers from CodeRegistration, names
from global-metadata.dat; il2.map is Rain World's at 0x1D00000), il2name.sh ADDR... (method at an address),
stacks.py LOG (counts the managed chains of --log 3 lines). Recipe: `kit --log 3 ... | grep " t0 from" | tail -30000`
then stacks.py.

### Decisions taken this round (to confirm)
1. Save data on the host below --fs-root (as the PS3's dev_hdd0), not in memory: runs depend on what an
   earlier run saved (tests should give --fs-root a fresh directory). Blocks/free space not counted, params and
   icon kept nowhere.
2. The save data dialog has no UI: list/message/error dialogs finish at their first update with OK/YES and the
   first item; a progress bar runs until closed.
3. The game's own system modules (sysmodule table flag 4: NpToolkit, JobManager, Face/Hand/Head trackers...) run
   LLE from sce_module/, as the console loads them; their system imports (sceNp*, ...) are unknown stubs.
4. One login event for user 1 at boot; GetUserColor blue.
5. /app0 stays case-sensitive (shadPS4 searches case-insensitively on non-Windows hosts); not needed yet.

### Tests expected to change (none run)
x86 regen/semall/sem/enc goldens (gen/sse.lisp, avx.lisp, unread.lisp: MOVMSK forms read, 9 unread rows gone);
isel goldens touching movmsk; ps4 kit output (open lines at --log 2, savedata lines, frame-pointer chains at
--log 3, fewer unknown calls); any test of the PS4 HLE file calls (stat of a directory now says S_IFDIR, regular
files 0666).

### Next
1. GPU: the nvidia SIGFPE on Rain World's first real draws; then a screenshot of the title.
2. Input: the title screen likely waits for a button; try --pad-script.
3. NpToolkit's system calls if a later stage waits on them (sceNpGetNpId, trophies: shadPS4's np/ for answers).
4. Unread x86 forms as they appear (PMINUB/PMAXUB, PSADBW, PADDUS*, CRC32, DPPD...).

## Round 7 (ended: the lead's wrap-up)
Commits on ps4 (on 84911ce): cd9f682 a timed-out wait's flag is spent by the call made again (the magenta fix);
13bad25 each thread's frame-pointer chain at --log 2's end ("  frames ...").

### The magenta screen (fixed, CPU/HLE side)
A wait that timed out sets *thr-timed-out* for the call made again; sema-wait/evf-wait/equeue-block cleared it
only on their timeout path. When the retried call found its object free, the flag stayed and the thread's next
wait of any kind (an untimed sem_wait too) returned ETIMEDOUT at once. Unity's player logged "Failed to wait on a
semaphore (Operation timed out)" and its loading lost work: every draw used Unity's error shader (PS 18BA7100).
hle-call now clears the caller's flag after a call that did not block again (thread-call-done, thread.lisp).
Ruled out on the way: Shader.Find finds every Futile shader, no "not supported"/"Failed to load GpuProgram"
path is taken, no Unity error after the fix (up to 24G insns). The GPU agent's "cbuffer 12 bytes late" was a
miscount (retracted).

### State
First boot (rm -rf ./kit-fs), headless with the GPU: publisher logo at 10G insns, the rain intro at 21G,
the title screen at flip 650 (logo, rain, later "Press any button to continue" at flip 1200 without input).
A cross press at flip 1150 (or 700) makes the screen black from then on: the game keeps drawing the title's
draws (Menu.IntroRoll stays the main process, Futile redraws), no file opens, no Unity error.
Why (partly known): IntroRoll asks ProcessManager.IsReadyToSwitchProcess(0) (Il2CppUserAssemblies 0x2420910)
every frame; for process 0 it returns ([[static 0x2ECC500]+0xA0][0]+0x58 == 12), and that state stays 0:
some PS4-side state machine (likely Curve's platform/user/save start-up: UserManager, SavedGames, NpToolkit)
never reaches 12. The class name read at that slot was not trustworthy (a nested class name). Next: name the
class (its static fields' owner: Il2CppClass via the metadata usage slot), find who writes +0x58, and which HLE
answer it waits for (likely NpToolkit/save data/trophy calls that are unknown stubs returning 0).

### Reproduce
    cmake -S ~/lisp-ps3-ps4 -B /tmp/ps4base -G Ninja -DXSPE_MACHINE=ps4 && ninja -C /tmp/ps4base -j3
    cd /tmp/r7 && rm -rf kit-fs
    timeout 295 /tmp/ps4base/kit --headless --shot --log 1 --frames 650 --insns 60000000000 /tank/ps4/Rain-World-EU
    # the black frames: --pad-script /tmp/r7/pad2.txt (1150 press cross / 1156 release cross) --frames 1500
    # (/tmp/r7/pad.txt presses cross every 300 flips from 700)
~10G insns per minute headless; 1500 flips ~3 min.

### Tools (outside the tree, local patches, not committed: game addresses)
- /tmp/r7/unitylog.patch: prints Unity's log (DebugStringToFile at eboot 0xC5D470: rdi the message, edx the
  line) as "unitylog" lines. Apply on cpu.lisp for any Unity investigation.
- /tmp/r7/probes-cpu.patch: PC probes (registers + frame chain at given addresses), periodic stack samples
  after N insns (name them with /tmp/r7/py/name.py SAMPLES: counts managed chains through il2.map),
  IsReadyToSwitchProcess probes. /tmp/r7/debug-probes.patch: a store watch (core mem-write hook matching a
  value) used to find the constant-buffer writers.
- /tmp/r7/sx.py IMG BASE STRING: a string's address and its rip-relative references; /tmp/r7/py/gd.py IMG BASE
  ADDR LEN: capstone disassembly of a flat image (eboot.img at 400000, il2.img at 1D00000).
- /tmp/r7/psarc.py: the archive's file list (Media/level*, sharedassets*, resources.assets, unity default
  resources live in archive.psarc, read by Fios2 LLE).
- Icall table: names at eboot 0x152BC80, functions at 0x152BE90 (unrelocated, +0x400000).

### Decisions (to confirm)
1. The timed-out flag is per call: any HLE call that does not block again spends it (rather than each wait
   primitive clearing it on its success path).

### Tests expected to change (none run)
ps4 kit output at --log 2 (a "  frames" line per thread at the end); runs that hit a timed wait then a wait
(fewer ETIMEDOUT returns; Rain World now renders). No golden of other machines touched.

### Screenshots (not committed)
/tmp/r7/shot-a.png (publisher logo), /tmp/r7/shot-b.png (rain intro), /tmp/r7/f650.png (title screen),
/tmp/r7/nopad1200.ppm (title + prompt), /tmp/r7/p1500.ppm (black after the press).
