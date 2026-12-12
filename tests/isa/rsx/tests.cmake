# SPDX-License-Identifier: GPL-3.0-or-later
# The RSX: command buffers through the FIFO, the methods' effects on the
# abstract graphics state, and their Vulkan plans (ctil --eval, golden output).
set(rsx_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(rsx_fifo ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/util.lisp ${rsx_t}/fifo.lisp)
# what makes the frames, with no presenter: copies, blits, draws, clears, the CPU's frames
xspe_eval_test(rsx_frames ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/util.lisp ${rsx_t}/frames.lisp)
# immediate vertex data: the SET_VERTEX_DATA*_M methods' current values and the vertices they make
xspe_eval_test(rsx_immediate ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/util.lisp ${rsx_t}/immediate.lisp)
# a flip done when the machine's display takes it: at once, or later (RSX-FLIP-LATCH, RSX-FLIP-DONE)
xspe_eval_test(rsx_latch ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/util.lisp ${rsx_t}/latch.lisp)
# occlusion queries: GET_REPORT's report, local and in main memory
xspe_eval_test(rsx_report ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/util.lisp ${rsx_t}/report.lisp)
# RSX -> Vulkan: the method table, format tables against the registry, plans
xspe_eval_test(rsx_plan ${XSPE_CORE} ${XSPE_RSX} ${XSPE_VK_PINNED} ${rsx_t}/util.lisp ${rsx_t}/plan.lisp)
# the plans the spec's limits leave out (BC, D24S8), with a device's support forced in
xspe_eval_test(rsx_plan_forced ${XSPE_CORE} ${XSPE_RSX} ${XSPE_VK_PINNED} ${PROJECT_SOURCE_DIR}/tests/vk/forced-bc-d24s8.lisp
    ${rsx_t}/util.lisp ${rsx_t}/planforced.lisp)
# every format plan against the format primitives' meaning (tests/isa/vk/fmtdiff.lisp)
xspe_eval_test(rsx_fmtdiff ${XSPE_CORE} ${XSPE_RSX} ${XSPE_VK_PINNED} ${PROJECT_SOURCE_DIR}/tests/vk/forced-bc-d24s8.lisp
    ${PROJECT_SOURCE_DIR}/tests/isa/vk/fmtdiff.lisp)
# the vertex and fragment programs: decoders, listings of GTA SA's programs, the interpreters
xspe_eval_test(rsx_vp ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/gta.lisp ${rsx_t}/vp.lisp)
xspe_eval_test(rsx_fp ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/gta.lisp ${rsx_t}/fp.lisp)
# bidirectional RSX guest/host ISA: enums, memory spaces, FIFO round-trip, runtime emit -> guest run, VP/FP words, passplan
xspe_eval_test(rsx_bidir ${XSPE_CORE} ${XSPE_RSX} ${rsx_t}/util.lisp ${rsx_t}/bidir.lisp)
# declarative RSX & Cell heterogeneous cost models: PPU/SPU/RSX composition, contention, and workload placement
xspe_eval_test(rsx_cost ${XSPE_CORE} ${PROJECT_SOURCE_DIR}/src/core/contend.lisp ${XSPE_PPC} ${XSPE_SPU} ${XSPE_RSX} ${rsx_t}/cost.lisp)
