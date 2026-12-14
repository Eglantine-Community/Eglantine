# SPDX-License-Identifier: GPL-3.0-or-later
# The Voodoo (src/isa/voodoo): the register tables and fields against the
# specifications (voodoo_regs), the reference rasterizer on cases computed from
# the specifications' equations, the combine matcher; and the committed gen/
# against a fresh run of its generator (REGEN mode only).
set(voodoo_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(voodoo_regs ${XSPE_CORE} ${XSPE_VOODOO} ${voodoo_t}/regs.lisp)
xspe_eval_test(voodoo_raster ${XSPE_CORE} ${XSPE_VOODOO} ${voodoo_t}/raster.lisp)
xspe_eval_test(voodoo_splan ${XSPE_CORE} ${XSPE_VOODOO} ${voodoo_t}/splan.lisp)
xspe_eval_test(voodoo_plan ${XSPE_CORE} ${XSPE_VOODOO} ${voodoo_t}/plan.lisp)
xspe_eval_test(voodoo_display ${XSPE_CORE} ${XSPE_VOODOO} ${voodoo_t}/display.lisp)
# the combine matcher (src/isel/vd.lisp): search, samples, then SAT (about 7 minutes)
xspe_eval_test(voodoo_combine ${XSPE_CORE} ${XSPE_VOODOO} ${PROJECT_SOURCE_DIR}/src/isel/package.lisp
    ${PROJECT_SOURCE_DIR}/src/isel/satcore.lisp ${PROJECT_SOURCE_DIR}/src/isel/fexact.lisp
    ${PROJECT_SOURCE_DIR}/src/isel/prove.lisp ${PROJECT_SOURCE_DIR}/src/isel/vd.lisp
    ${voodoo_t}/combine.lisp)
set_tests_properties(voodoo_combine PROPERTIES TIMEOUT 1500)
set_property(TEST voodoo_combine APPEND PROPERTY LABELS slow)
# the presenter on the Voodoo (src/present/vd*.lisp, FULL: no build model) against the PS1 GPU's
# reference: flat primitives equal pixel for pixel, Gouraud within a step, every semi-transparency
# mode planned, the textured and the masked refused (present.lisp)
if(XSPE_PSXGPU AND XSPE_PRESENT_VD)
    xspe_eval_test(voodoo_present ${XSPE_CORE} ${XSPE_VOODOO} ${XSPE_PSXGPU} ${PROJECT_SOURCE_DIR}/src/isel/package.lisp
        ${PROJECT_SOURCE_DIR}/src/isel/satcore.lisp ${PROJECT_SOURCE_DIR}/src/isel/fexact.lisp
        ${PROJECT_SOURCE_DIR}/src/isel/prove.lisp ${PROJECT_SOURCE_DIR}/src/isel/vd.lisp
        ${XSPE_PRESENT_VD} ${voodoo_t}/present.lisp)
    set_tests_properties(voodoo_present PROPERTIES TIMEOUT 600)
endif()
xspe_lower_test(voodoo_lower ${XSPE_CORE} ${XSPE_VOODOO} ${voodoo_t}/lower.lisp)
# gen/*.lisp against a fresh run of their generator: voodoo_sst1_regen, voodoo_v2_regen (tools/isagen/sources.cmake)
