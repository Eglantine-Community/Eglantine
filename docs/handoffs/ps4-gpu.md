# PS4 GPU handoff (branch ps4-gpu, ~/lisp-ps3-ps4gpu, from ps4 at 1a52b39)

## Commits
- 15c8338 pm4: the command processor as an ISA (src/isa/pm4), Liverpool's tiled layouts (tile.lisp)
- 67ae4d6 ps4: VideoOut and Gnm HLE, event queues (src/os/orbis/hle/equeue.lisp), the display: a flipped buffer on screen
- 812e374 pm4: registers -> abstract graphics state at each draw (derive.lisp); draw trace (--log 2); GCN program listings (--log 3)

## Build / run
    cmake -S ~/lisp-ps3-ps4gpu -B /tmp/ps4gpu -G Ninja -DXSPE_MACHINE=ps4 ; ninja -C /tmp/ps4gpu -j3 kit   (~4 min)
    lle: -B /tmp/ps4gpu-lle -DXSPE_MODE=lle (builds)
    /tmp/ps4gpu-b.sh       build + the ctil errors only
    /tmp/ps4gpu-ev.sh T    run eval test T's ctil --eval (inputs from CTestTestfile; reconfigure after files.cmake changes)
    /tmp/ps4gpu-flip.cmd   the ps4_flip test's cmake -P command: cd /tmp && eval "$(cat /tmp/ps4gpu-flip.cmd)"
    kit: timeout 200 /tmp/ps4gpu/kit --log 2 --insns N /tank/ps4/Rain-World-EU  (--log 2: flips, submits, draws; 3: GCN listings)

## What renders
- A flipped VideoOut buffer: read from guest memory, detiled (Display2DThin, isa.pm4:tile-offset) or linear,
  A8R8G8B8 / A8B8G8R8 / A2R10G10B10 / A16R16G16B16F, shown as a picture through the presenter (window or offscreen).
  Test ps4_flip (tests/sys/ps4, golden flip.out): a GPU-cleared (PM4 DMA_DATA) + CPU-drawn tiled 256x128 buffer and a
  linear one; screenshot /tmp/ps4gpu-shots/flip.png.
- Nothing the GPU draws with shaders yet: draws are run through the command processor, derived into gfx, traced; not
  rendered. Rain World does not reach the GPU yet (CPU side stops at ~1.44M instructions, the null call).

## State
- src/isa/pm4 (README.md): packets (SET_*_REG, CLEAR_STATE, draws, DISPATCH_DIRECT, WRITE_DATA, WAIT_REG_MEM, EOP/
  RELEASE_MEM/EOS + interrupt, DMA_DATA, INDIRECT_BUFFER, NOPs, types 0/2); synchronous (a failing wait is counted);
  tile.lisp (addrlib: linear, 1D, 2D/3D/PRT macro tiling; thick: slice 0); derive.lisp (targets, viewport 0, scissor 0,
  topology, programs, index; formats: only 8_8_8_8 -> a8b8g8r8).
- src/sys/ps4/display.lisp (scan-out, flips, labels at +display-labels+ = kdata+0xC0000), gpu.lisp (gpu-submit,
  gpu-take-irq; pm4-event defined again here: GCN listings).
- HLE (src/sys/ps4/hle): videoout.lisp, gnm.lisp; src/os/orbis/hle/equeue.lisp (agreed with the lead).
  SEAM: equeue-block (a wait with nothing triggered) times out at once (ETIMEDOUT); the scheduler must rewire it to
  block/wake (equeue-trigger is the wake point).
- Gnm TODO (defhle-todo): SetEmbeddedVs/PsShader (needs our own GCN programs: the console's are firmware), compute
  queues (MapComputeQueue, DingDong), indirect draws/dispatches, Es/Gs/Hs/Ls shaders.

## Next, in order
1. GCN semantics, generated (docs/norm.md, docs/isa.md): 263 of the 790 opcodes have a "D.x = expr. [SCC = ...]"
   description in gen/enc.lisp (count by python over enc.lisp). Extend tools/gcngen to transliterate those into
   core-vocabulary bodies (a wave state with defregs: sgpr 104, vgpr 256 x 64 lanes (norm topic 5 "Lanes"), exec, vcc,
   scc, m0, its role for the lanes), errata for what the guide spells oddly ("= D.f = ...", "carry-out"); the
   memory/export/interp/image ops (prose) hand-written, listed as such in the README.
2. gcnspv (src/isel/gcnspv*.lisp, like rsxspvt.lisp): VS/PS/CS to SPIR-V: user SGPRs (SPI_SHADER_USER_DATA_*), V#
   (buffer descriptors) and the fetch shader (the VS's s_swappc to a fetch subroutine: inline it), T#/S# -> pushed
   descriptors, exp pos0/param0..N/mrt0..7, v_interp_p1/p2 -> inputs, s_endpgm; per-program cache by address+hash.
3. pm4vk (src/isel/pm4vk*.lisp): the presenter's draw from the derived gfx (targets as images per address; a flip
   whose buffer address is a target shows the image instead of detiling). Formats: GCN data/num formats into
   core texfmt (docs/texfmt.md), CB COMP_SWAP; depth (DB_Z_INFO), blend (CB_BLEND*), cull (PA_SU_SC_MODE_CNTL).
4. Our own embedded shaders for sceGnmSetEmbeddedVs/PsShader (full-screen triangle, clear colour from user data).
5. Follow the game once the CPU branch reaches VideoOut/Gnm: --log 2 shows buffers, submits, draws; --log 3 lists
   the GCN programs (to the log only: never commit them).

## Decisions taken (to confirm)
1. PM4 is its own ISA area, src/isa/pm4 (package ISA.PM4, guest of the PS4), as the GCN README planned; the display
   (scan-out) and submissions are the machine's (src/sys/ps4), HLE only as front end.
2. The GPU is synchronous: a submission runs whole at the submit call; WAIT_REG_MEM is not waited for (counted).
3. Default hardware state = CLEAR_STATE + NOP filler: the console's InitSequence register values (firmware data,
   as shadPS4 carries them) are not reproduced.
4. Registers hand-named from AMD's reference (Mesa sid.h); a generator from Mesa's register JSON is not pinned yet.
5. VideoOut: one port at 1920x1080 59.94 Hz; flips complete at once (labels 0); a vblank wait advances the guest
   clock by 1/60 s. Flip/GPU events are clear-on-read; a VideoOut event counts its triggers in data bits 15:12.
6. Event queues live in src/os/orbis/hle/equeue.lisp (mine, by the lead's agreement).

## Goldens / tests added
pm4_tile, pm4_packets (tests/golden/*.out), ps4_flip (tests/sys/ps4/flip.out, Vulkan device; skipped without).
tests/CMakeLists.txt: sys/ps4 added to the test areas. None run by ctest (the lead's merge test).

## Touched outside my areas
src/os/orbis/hle/files.cmake: equeue.lisp added (one line). src/sys/ps4/main.lisp: one summary line (gpu counts).

# Round 2

## Commits
- e484978 gcngen: semantics from the guide's descriptions (tools/gcngen/sem.c -> src/isa/gcn/gen/sem.lisp, 279 opcodes;
  errata G-7..G-14 in src/isa/gcn/README.md; the rest in gen/unread.lisp as (:sem name why)); VOPC compare families
  (196 + VOP3's 196); src/isa/gcn/sem.lisp (defgcnsem, lane forms, hand-written v_bfe_i32/s_bfe_i32)
- ada89be gcnspv/gcnspvt/pm4vk: semantics compiled to SPIR-V emitters; the scalar walk; the translator; the draw path
- a608b74 merge ps4 (authorized by the lead: ctil GC fix 2bd14e9, the scheduler)
- e11cab6 equeue-block/-trigger wired to thread.lisp (as the lead specified)
- f13a336 first GCN-shaded draws on screen: test ps4_draw; GCN 8_8_8_8 format; CB_BLEND, target mask

## What renders
tests/sys/ps4/draw.lisp (ps4_draw, golden draw.out): hand-assembled VS (vertex-index full-screen triangle, colour per
vertex as param0) + PS (v_interp_p1/p2, exp mrt0) via a PM4 buffer (SET_SH/CONTEXT/UCONFIG_REG, DRAW_INDEX_AUTO), then
a second VS fetching positions with buffer_load_format_xyzw from a V# in user SGPRs (a triangle strip quad). Flip shows
the target image. Screenshot /tmp/ps4gpu-shots/draw.png. No validation-layer errors.
Run: sh /tmp/ps4gpu-draw.sh (the test's cmake -P; /tmp/ps4gpu-flip.sh likewise).

## Design (src/isel/gcnspv*.lisp, pm4vk.lisp)
- One SPIR-V invocation = one lane. SGPR/VGPR = Private u32, SCC a bool. Lane masks (EXEC, VCC, compare SGPR pairs):
  this lane's bit as bit 0 of the low dword; 64-bit bitwise SALU ops run dword-wise, so saveexec etc. stay right.
  VALU writes are OpSelect'ed by EXEC. Cross-lane ops (bcnt of EXEC, literal lane masks) are not modelled.
- gcnspv.lisp: GX-COMPILE maps the core vocabulary onto SPIR-V at build time (gcnspv-sem-N functions, 32 each).
- gcnspvt.lisp: GCN-WALK runs the scalar part on the CPU at each draw (SALU semantics evaluated, SMRD values into a
  per-draw table, s_swappc/s_setpc followed = fetch shader inlined, V#/T#/S# found); the module depends only on the
  walk's hash. Draw data = set 1 binding 2 storage buffer (host-vkp-bind-gcn): VS table dwords 0.., PS 2048.., buffers
  from 4096. Forward s_cbranch_exec*/vcc* = selections; loops and if/else via s_branch: not yet (walk follows s_branch,
  the else block is lost) -> shadPS4's structurizer is the reference.
- Hand-written: SMRD, s_getpc/swappc/setpc, exp (pos0, param N -> location N, mrt N, mrtz, compr halves), v_interp
  (location = attr: SPI_PS_INPUT_CNTL OFFSET TODO), MUBUF/MTBUF format loads (32-bit comps, 8_8_8_8 unorm, 16-bit float),
  PS initial VGPRs from SPI_PS_INPUT_ENA (FragCoord).

## Next
1. image_sample* (MIMG: T#/S# from the walk -> texture cache: GCN formats, tiling via tile.lisp) + textured-quad test.
2. SPI_PS_INPUT_CNTL mapping; depth (DB_*), cull (PA_SU_SC_MODE_CNTL), index buffers check, more formats (texfmt).
3. Write-back of targets to guest memory (tiled) for CPU reads.
4. sceGnmSetEmbeddedVs/PsShader with our own programs (src/sys/ps4/hle/gnm.lisp).
5. Control flow: loops/if-else (structurizer), then Rain World --log 3 listings once the CPU reaches Gnm.

## Decisions (to confirm)
1. Lane-local mask model (above) instead of subgroup ballots.
2. Scalar walk on the CPU per draw; SMRD results come from a per-draw table, not shader memory reads.
3. Precision: Vulkan's (RNE, GLSL.std.450 Exp2/Log2/Sin/Cos/InverseSqrt...), not GCN's; v_cvt_pkrtz rounds to nearest
   (PackHalf2x16); out-of-range float->int conversions not saturated.
4. gcn-say-op prints format + opcode index (1182 names exceeded ctil at the time; may be restorable after 2bd14e9).
5. present.c: set 1 gains binding 2 (STORAGE_BUFFER_DYNAMIC, 16 MiB); host_vkp_bind_programs binds 3 offsets.

## Goldens / tests
Added: ps4_draw (tests/sys/ps4/draw.out). Changed: tests/sys/ps4/tests.cmake (ps4_flip and ps4_draw inputs include the
isel pair files). ps4_flip output unchanged (passes). lle build: builds.

# Round 3

## Commits (after the lead's rebase onto ps4; hashes as of c17d213)
- 87b7f83 gcnspvt: structured control flow (if/else on per-lane branches, per-lane loops with a 2^16 iteration cap,
  breaks; uniform SCC loops unrolled by the walk). After shadPS4's structurizer / Erosa-Hendren [ERH94] (docs/refs.md);
  the trace's branches are marked (gw-kind), the translator rebuilds OpSelectionMerge/OpLoopMerge and checks the nesting
  (failures: gx-failed #x10000+why). Goto movements of the general case not done.
- 8e76dbf tests/sys/ps4/asm.lisp: the shared hand assembler (draw/flip/flow/tex use it).
- e28f493 textures: GCN formats (format.lisp, little-endian texfmt words via :props (:endian :little), a 1-line core
  texfmt change), gcn-derive-image (T#/S# -> gfx texture/sampler unit), image_sample/_cl/_l/_b/_b_cl/_lz and _c forms,
  pm4vktx.lisp texture cache (detiled level-0 upload via tile-offset, content hash per frame, views by DST_SEL, samplers
  per S#, render-to-texture = sampling a colour target's image). Core gfx: texture-layout amd-tiled, texture tile-mode.
- 523e9e2 SPI_PS_INPUT_CNTL mapping (offset/default/flat), depth targets + test/write/func (Z_16, Z_32_FLOAT), cull/face,
  colour formats by FORMAT/NUMBER_TYPE/COMP_SWAP.
- a809d76 our own embedded Gnm VS/PS (kdata +#xD0000), VideoOut ModeSetAny_/ConfigureOutputMode_, a vblank every 1/60 s
  (display-tick from main.lisp's run loop; display.lisp's default does nothing for LLE).
- c17d213 gcn-say-op prints names (1182 strings: fine since 2bd14e9).

## What renders (synthetic; screenshots /tmp/ps4gpu-shots/)
flow.png (if/else red/green; loops staircase), tex.png (tiled 8888 checker + linear BC1 blue quad), draw.png, flip.png.
Test scripts: sh /tmp/ps4gpu-t-{flip,draw,flow,tex}.sh (regenerated from /tmp/ps4gpu/tests/CTestTestfile.cmake).

## The game
Reaches the GPU: frame 0 submit (InitDefaultHardwareState + WaitFlipDone, 0 draws) and 2 flips. Frame 1's commands are
written (Set Vs/Ps shader, DrawIndexAuto 3) but never submitted: the game deadlocks in the IL2CPP Boehm GC's
stop-the-world (sceKernelRaiseException il03nluKfMk to 2 threads with signal 30, then sceKernelWaitSema(...,2) forever).
Reported to the lead (CPU/kernel side: InstallExceptionHandler/RaiseException). No sceKernelWaitEqueue was ever called.

## Goldens / tests
Added: ps4_flow (tests/sys/ps4/flow.out), ps4_tex (tex.out). Changed: tests.cmake (asm.lisp in the inputs, two tests),
draw.lisp/flip.lisp (helpers moved to asm.lisp; outputs unchanged). draw/flip/flow/tex pass; lle builds.

## Decisions (to confirm)
1. Structurizer covers the compiler forms only (no goto movement); a GPU-side loop cap of 2^16.
2. Textures: base level only (levels 1); cube maps, arrays' slice, _o and _d samples, image_load not translated.
3. sRGB number formats = the unorm format + an _SRGB view; GCN texel words described little-endian in texfmt.
4. Render-to-texture samples the target image with the T#'s swizzle as is (a BGRA target read as 8_8_8_8: TODO).
5. Embedded shaders: own programs; the VS's triangle (-1,-1)(3,-1)(-1,3) covers the screen as a triangle or rect.
6. Vblank: from the run loop every 26.67M instructions; a thread blocked forever on a vblank with every other thread
   blocked still deadlocks (the scheduler would need a timer seam).

## Open / next
- Rect lists (DI_PT_RECTLIST #x11) still drawn as triangle lists (half a rectangle).
- Write-back of targets to guest memory (re-tiled) when the CPU reads them; depth sampling (shadow units on depth images).
- Stencil (DB_STENCIL_*), MRT > 4 (the presenter's pass has 4), blend constants.
- Once the GC is fixed: run --log 3 for the game's VS/PS listings and fix what the translator refuses.

# Round 4

## Commits (on ps4 019b956)
- 1d8261f rectangle lists (DI_PT_RECTLIST #x11): two triangles per rectangle, the vertex stage runs the program for the
  three corners given and emits its own (the fourth by shadPS4's EmitRectListTCS weights, emit_spirv_quad_rect.cpp);
  indexed ones read their indices from the draw data (VS table slot 2047); not culled. DRAW_INDEX_OFFSET_2's offset
  (lvp-draw-first). --log 2: a line per skipped draw (why, failed op: #x20000+ module words/arena/creation); the run
  summary counts drawn and skipped. Test ps4_rect.
- 977b225 thread.lisp thread-next (authorized by the lead): the idle jump repeats while nothing runs and a deadline is
  left (a timer deadline that wakes nobody was reported as a deadlock).
- 12dcb60 flips queued (4) and done at vblanks, one per vblank (SetFlipRate), labels 1 while pending, flip event at the
  vblank (shadPS4 videoout driver.cpp); vblank clock DISPLAY-VBLANK-DUE (display.lisp) from the run loop and the
  scheduler timer (sched-timer-next/due in src/sys/ps4/main.lisp: display.lisp is built without Orbis in tests);
  WaitVblank moves the clock to the vblank; machine-frames = flips. equeue.lisp: WaitEqueue no longer collects after
  equeue-block blocked (the re-made call lost the event: a lost wake-up).
- f8497b6 vk arena 512 KiB (Rain World's VS module > 16K words); --log 3 prints the first 64 draws' tables.

## What renders
Synthetic: rect.png = /tmp/ps4gpu/tests/rect/rect.ppm (two rectangles with implied corners), and the earlier tests.
The game: frames shown, clears only: /tmp/ps4gpu-game/frame-clear.png. 60G insns: 2245 submits, 4489 draws (all drawn),
2236 flips paced to vblank, 24 s real. Every frame: two rect-list clears (Unity's own clear VS/PS at 188DAF00/188DAD00)
of the 1920x1080 buffers; early on an 8x8 RGBA16F target gets a 5040-vertex draw and a compute dispatch (image_load_mip
+ image_store: compute not run by the presenter yet).

## Open
1. The game does not progress past clears (CPU/HLE side): unknown sceSystemServiceGetDisplaySafeAreaInfo (1n37q1Bvc5Y)
   polled every frame leaves its struct unwritten; sceImeUpdate, NpToolkit FutureImpl::isBusy polled too.
2. The clear PS reads its colour V# from s[0:3]; the DCB writes no SPI_SHADER_USER_DATA_PS_0..3 for it but SET_SH_REG
   to SH offsets #x21/#x24 (VS: #x5E/#x60/#x72), beyond the 16 user-data registers, values = pointers into a 0x270-byte
   block the game memcpy's just before the draw (block+0x140 = the colour V#). Not understood yet: compare with what
   Gnm's/Unity's user-data path writes (the leftover V# of the previous PS is what the clear reads now: (10,0,0)).
3. Not done from the round's list: write-back of targets to guest memory, stencil, depth-texture sampling; compute
   dispatches on the presenter.

## Decisions (to confirm)
1. Rect lists in the vertex stage (program inlined 3 times) instead of a tessellation/geometry stage; a 0 weight on an
   infinite/NaN output spoils that output.
2. Flip queue of 4; a full queue moves the guest clock to the next vblank (the submitter waits).
3. vk arena 512 KiB for every machine (shared file src/isa/vk/arena.lisp).

## Goldens / tests
Added ps4_rect (tests/sys/ps4/rect.out). flip/draw/flow/tex unchanged and pass. Script: sh /tmp/ps4gpu-t.sh NAME runs a
ps4 test from the CTestTestfile.

# Round 5

## Commits (on 384236b)
- bd35e97 x86 (authorized by the lead): AH..BH written back only when the byte changed from its value before the
  instruction. MOVZX EAX, AH gave 0x101 for AX = 0x0102 (x86-hi-out compared with RAX after the instruction had
  zero-extended into it). Regression checks in tests/isa/x86/sem.lisp (MOVZX EAX,AH; XCHG AL,CH via x86-step).
- 01548a2 gcnspvt: the walk's scalar loads take their address before writing their destination
  (s_buffer_load_dwordx4 s[0:3], s[0:3] read dwords 1-3 from the loaded colour as address). rect.lisp: a third
  rectangle encoded as Unity's clear (V# in PS user data 0..3 by one SET_SH_REG, cbuf as a NOP body in the DCB,
  s_buffer_load, v_cvt_pkrtz, exp mrt0 compr, COL_FORMAT FP16_ABGR).
- 7e5cee9 ps4: machine-peek (--peek ADDR works for the PS4: 64 guest words at the end of a run).
- 72b8b29 write-back of GPU-drawn flipped buffers to guest memory, re-tiled (Display2DThin via tile-offset, or
  linear); build switch ps4-write-back (-DXSPE_PS4_WRITE_BACK=ON, off by default: waits for the device every flip).

## The clear colour (item 1)
The SET_SH_REG decode was right (shadPS4 liverpool.cpp/regs.h: SH base 0x2C00, PS user data 0x2C0C, VS 0x2C4C).
The offsets 0x21/0x24 came from the game's Gnmx LCUE: setPointerInUserData (eboot 0x407D10, stage base table
0x128CA50 = 2E40 2C0C 2C4C 2C8C 2CCC 2D0C 2D4C) with SGPRs from the shader's InputResourceOffsets table, which
generateInputResourceOffsetTable (eboot 0x4237E0) built wrongly: its MOVZX EAX, AH read numInputUsageSlots as
0x101. Found by tracing our interpreter against Unicorn on the same function (/tmp/ps4gpu-ana: SELF reader,
capstone disassembler, unicorn emulator scripts; not committed). Now the clear's PS gets its V# in s[0:3]; the
game's clear colour is (0,0,0,0): frames are black, which is right. /tmp/ps4gpu-game/frame-r5.png.
The VS writes at 0x5E/0x60/0x72 were the same bug (VS tables).

## What renders
Synthetic: /tmp/ps4gpu-shots/rect.png (r1, r2 rectangles; r3 the clear-encoded blue (0.25,0.5,1)).
The game: 60G insns, 2249 submits, 4497 draws all drawn, 2240 flips; still loading (CPU side), clears only.

## Not done: compute dispatches (item 2), design for the next round
The game's one CS (--log 3 "gcn: cs"): s_mul (group id * size), v_sad_u32 (thread id + base), s_buffer_load_dwordx2
(the size), v_cmp_gt + s_and_saveexec + s_cbranch_execz (bounds), s_load_dwordx8 (T#), image_load_mip, image_store,
on an 8x8 RGBA16F target. Needed:
1. gcnspvt: a GLCompute entry: LocalSize = COMPUTE_NUM_THREAD_X/Y/Z (0x2E07..09); v0..v2 = LocalInvocationId
   (COMPUTE_PGM_RSRC2.TIDIG_COMP_CNT); after the USER_SGPR user SGPRs, WorkgroupId x/y/z for TGID_X/Y/Z_EN
   (shadPS4 shader_recompiler/frontend/translate: the CS runtime info; regs.h ComputeProgram).
2. image_load(_mip)/image_store: storage images (OpImageRead/OpImageWrite; format from the T#), set 0 bindings.
3. present.c: a compute pipeline layout (set 0: pushed sampled + storage images; set 1 binding 2: the data
   buffer), host-vkp-compute-pipeline/-dispatch (outside a rendering pass; a barrier after), images with
   VK_IMAGE_USAGE_STORAGE_BIT (pm4vktx's texture cache and targets).
4. pm4: DISPATCH_DIRECT -> pm4vk present-ps4-dispatch from gpu.lisp's pm4-event (dispatch).

## Still open
Stencil (DB_STENCIL_*), depth-texture sampling (shadow units on depth images), MRT > 4, write-back for targets
read by the CPU or sampled in another format (only flipped buffers now, and only with the switch).

## Decisions (to confirm)
1. ps4-write-back is a build switch, off by default (it waits for the GPU at every flip).
2. Write-back stores the image's bytes as they are (texel = CB memory bytes), no format conversion.

## Goldens / tests
Changed: tests/golden/x86_sem.out (131 checks), tests/sys/ps4/rect.out (third rectangle, write-back lines).
Run: x86_sem (sh /tmp/ps4gpu-ev.sh x86_sem), ps4 rect/draw/tex/flow/flip (sh /tmp/ps4gpu-t.sh NAME): pass.
lle build: builds.

# Round 6

## Commits (on ps4 84911ce, after the lead's rebases)
- e15317e pm4vk: quad lists through upstream's declared topology rewrites (gfx-rewrite-topology/-count/-source).
  THE HOST CRASH: Rain World's last draw of a frame is DI_PT_QUADLIST (#x13); it reached
  vkCreateGraphicsPipelines as topology 11 (not a Vulkan topology) and the NVIDIA driver divided by zero
  at the draw. Also: degenerate viewports not drawn (why 6), depth range clamped to [0, 1];
  DB_RENDER_CONTROL.DEPTH_CLEAR_ENABLE = clear depth to DB_DEPTH_CLEAR + draw with depth writes off
  (shadPS4 vk_rasterizer.cpp) -- without it every draw after Unity's clear failed its depth test;
  frame.lisp present-target ends the rendering before making an image (a barrier inside a dynamic
  rendering: VUID-vkCmdPipelineBarrier-None-09553); pm4vktx binds textures through a pool set without
  VK_KHR_push_descriptor (as rsxvktx since upstream's change); s_wqm_b64 hand-written; GCN programs
  listed at --log 2 (once each); a skipped draw names its failed opcode.
- 84911ce compute dispatches (design of round 5): gcnspvt compute stage (LocalSize, user SGPRs + WorkgroupId
  per TGID_*_EN, v0..v2 LocalInvocationId), storage images (image_load(_mip)/image_store(_mip), set 0
  binding 20+k, base ImageFormats only, mip level ignored), buffer stores (EXEC-guarded, written back to
  guest memory after a flush+wait), LDS (ds_read/write 1-4 dwords, one or two addresses, Workgroup array of
  RSRC2.LDS_SIZE*128 dwords, address clamped), s_barrier; v_sad_u32; shade.lisp sps-begin-compute and
  storage images; pm4vkwg.lisp present-ps4-dispatch; present.c compute layout/pipeline/dispatch,
  STORAGE usage where the format allows, image use 4 = GENERAL, upload->guest copy; pm4 SET_BASE and
  DISPATCH_INDIRECT.
- e901827 tests: ps4_cs (golden tests/sys/ps4/cs.out): workgroup ids + image_store, the image sampled by a
  draw, LDS + barrier + buffer stores read back from guest memory, image_load under EXEC, DISPATCH_INDIRECT.
  Every value as computed by hand, no validation message. Screenshot /tmp/ps4gpu-shots/cs.png.

## The game (first boot: rm -rf ./kit-fs; runs from /tmp/ps4run)
- 20G insns with VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation: 4433 draws all drawn, 6 dispatches run,
  0 validation errors, no crash.
- /tmp/ps4gpu-game/r6-magenta.png (10G): the screen is magenta. Most new draws (60/300/3000 indices into a
  1368x768 target, and the final full-screen quad onto the display buffer) use PS 18BA7100 =
  `v_mov v2, 0x3C00; v_mov v3, 0x3C003C00; exp mrt0 compr` = Unity's error shader (1,0,1,1): the game's
  real shaders failed to load (CPU/HLE side; reported, the CPU agent is on it).
- The one real textured PS (1DFEED00, 60 indices, alpha blend SRC_ALPHA/ONE_MINUS_SRC_ALPHA, one tiled
  BC1 T# (DATA_FORMAT 35, tile mode 13)) outputs white with alpha ~0: invisible with blending. With
  blending forced off (local hack, not committed) it covers a large rectangle offset right/down
  (/tmp/ps4gpu-game/r6-noblend.png, the 1368x768 target shown instead of the display). Not settled:
  the BC1 tiled decode (alpha), the shader's alpha math (v_bfm_b32, floor, rcp), or the vertex data.

## Decisions (to confirm)
1. Rect lists keep their own expansion (the 4th corner is computed); other host-lacking topologies use
   upstream's declared rewrites.
2. Depth clear draws: clear the whole attachment (shadPS4 does the same via the load op), not the scissor.
3. Storage images: only Rgba32f/Rgba16f/R32f/Rgba8/Rgba8Snorm (no shaderStorageImageExtendedFormats in the
   pinned limits); textures whose views may be sRGB (8_8_8_8 unorm) are made without STORAGE, so a dispatch
   storing to one is skipped (why 7). Mip level of _mip forms ignored (level 0 only exists).
4. Buffer stores: written back to guest memory at once (flush + wait per such dispatch). Storage images are
   NOT written back to guest memory (only GPU-side visibility).
5. TG_SIZE_EN ignored (as shadPS4); out-of-range LDS addresses clamped to the last dword.
6. GCN program listings moved from --log 3 to --log 2 (--log 3 is too slow to reach the game's draws).

## Goldens / tests
Added ps4_cs (tests/sys/ps4/cs.out; tests.cmake). flip/draw/flow/tex/rect pass unchanged. lle builds.
Not run: ctest.

## Open
1. 1DFEED00's alpha (above). 2. Stencil (DB_STENCIL_*), depth-texture sampling, MRT > 4, HTILE fast clears
(IsMetaCleared in shadPS4: a depth buffer cleared through its HTILE is not cleared here). 3. Write-back of
render targets / storage images the CPU reads (only flipped buffers, behind ps4-write-back). 4. Atomics
(ds_add, buffer_atomic, image_atomic), image_get_resinfo, 3D/array storage images.

# Round 7

## Commits (on 64bab3f)
- c76a035 gcnspvt: VOP3 OMOD (x2, x4, /2) applied before the clamp (shadPS4 translate.cpp SetDst): it was decoded
  and dropped. PS 1DFEED00 (v_sqrt ... clamp mul:2) and Unity's procedural skybox VS 18FAB500 (many div:2) use it.
  gpu.lisp: --log 2 listings size v_madmk/v_madak's K (the listing showed v_bfm_b32 that are not there), go on past
  EXP, and print a "gcn-words ADDR:" line per program.
- 7b2f459 pm4: CLEAR_STATE (and the first submission) load Sea Islands' context clear state (clearstate_ci.h via
  shadPS4 regs.cpp SetDefaults): scissor BRs 16384, WINDOW_OFFSET_DISABLE, depth ranges, masks. Scissor 0 =
  screen ^ (window + offset) ^ (generic + offset) ^ viewport scissor (GetCombinedScissor); viewport honours
  PA_CL_VTE_CNTL enables and DX_CLIP_SPACE_DEF. Stencil (STENCIL_8 with Z_16/Z_32_FLOAT -> one D32S8/D24S8 host
  image: gcn-z16-s8, gcn-z32-float-s8), faces/ops/refs from DB_DEPTH_CONTROL, DB_STENCIL_CONTROL,
  DB_STENCILREFMASK(_BF); stencil clear draws (DB_RENDER_CONTROL bit 1). HTILE fast clears (shadPS4's meta model):
  a DMA_DATA fill or a CS buffer store marks the address; the next draw whose HTILE is there clears depth+stencil to
  DB_DEPTH_CLEAR/DB_STENCIL_CLEAR. Blend constants. --log 2: a depth line per draw ("pm4:   z ..."), fills.
  Tests set PA_CL_VTE_CNTL now (outputs unchanged). New test ps4_state.
- 13d6599 image_get_resinfo (the walk puts the T#'s sizes/levels in the table; >> level per lane); a T# at a depth
  buffer's address samples its depth aspect (DEPTH_STENCIL_READ_ONLY_OPTIMAL); the draw after a fast clear writes
  depth.

## Item 1, the "white, alpha 0, offset right/down" PS 1DFEED00: not a GPU bug
Dumped the draw's tables, V#s and cbuffer memory (a local hack, removed). The VS's matrix (cbuffer 8D6DBB20) is a
proper ortho for 1366x768; the vertex buffer (pos3 col4 uv2, stride 36) puts the quad at virtual (200..1400,
50..1150): it runs off screen right and down, as the game asks. Vertex colour alpha is 0 (a fade-in). Every
PA/VTE/scissor register of the draw is sane (VTE 0x43F, DX clip space, no window offset). The PS's alpha =
(1-(2r)^2)^(3.5*...) * vertex alpha. I first reported a 12-byte cbuffer shift to the lead; that was my miscount of
the table (the fetch shader loads 15 dwords), retracted. The tiled BC1 path (tile mode 13, 64-bit elements, pitch
in blocks) was checked against addrlib's formula in ps4_state: right.

## What renders
Synthetic: /tmp/ps4gpu-shots/state-1..6.png (omod colour; tiled BC1 block grid; window-offset scissor;
stencil-masked red; HTILE fast clear (blue bottom, green top); depth sampled + resinfo). The game (10G insns):
/tmp/ps4gpu-game/r7e.png, still magenta (Unity's error shader; CPU side). 1136 draws all drawn, 0 skipped.
The game's programs so far: 9 (clear VS/PS, error VS/PS, 8EB2C400/1DFEED00, skybox 18FAB500/18FC5600, CS 188DFB00).
Rain World's depth: a 1920x1080 Z_32_FLOAT + STENCIL_8 buffer with HTILE, cleared by clear draws
(DB_RENDER_CONTROL 3); no HTILE fills seen yet. No atomics/resinfo in the game's programs yet.

## Tools (outside the tree)
/tmp/ps4gpu-ana/gcndis.py WORDS.hex: a gfx7 GCN disassembler from src/isa/gcn/gen/enc.lisp (llvm-mc cannot
disassemble SI/CI); feed it a "gcn-words" line's dwords. Listings of r7: /tmp/ps4gpu-r7/*.hex.

## Decisions (to confirm)
1. CLEAR_STATE = the hardware clear state (was zeros, round 1 decision 3); the power-on state is the same.
2. Stencil ops as shadPS4: ONES -> replace, AND/OR/XOR/NAND/NOR/XNOR -> keep; REPLACE_OP's reference STENCILOPVAL.
3. Z_16 + STENCIL_8 on whatever host depth/stencil format the plan picks (D24S8 here).
4. HTILE: any fill/store to the HTILE address = a full clear (no zmask decoding); partial clears not modelled.
5. resinfo: a 1D image's height and a 2D one's depth are 1 (shadPS4 0).
6. VTX_WINDOW_OFFSET_ENABLE (vertices moved by the window offset) and CLIP_DISABLE (screen-space positions) not
   modelled (shadPS4 neither / patches the shader).

## Goldens / tests
Added ps4_state (tests/sys/ps4/state.lisp, state.out; tests.cmake). cs/draw/flow/rect/tex .lisp gain one
PA_CL_VTE_CNTL line; their goldens unchanged. flip/draw/tex/rect/flow/cs/state pass; lle builds. No ctest.

## Open
1. Real frame: waits for the CPU side (error shader fallback). Then: rebase, run, fix what the translator refuses.
2. Atomics (ds_add, buffer_atomic, image_atomic), MRT > 4, write-back of render targets/storage images,
   3D/array storage images, cube maps.
