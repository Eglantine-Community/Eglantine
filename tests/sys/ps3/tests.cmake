# SPDX-License-Identifier: GPL-3.0-or-later
# The PS3 (src/sys/ps3), in any build:
# - ps3_funcs_regen: the committed table src/sys/ps3/gen/funcs.lisp against a fresh run of its generator on the
#   RPCS3 tree XSPE_RPCS3_DIR names (XSPE_REGEN, tools/isagen/sources.cmake)
# Bidirectional Cell (PPU + 6x SPU + RSX) multi-domain passplan dispatch, real ISA lowering, and handwritten assembly benchmark
xspe_eval_test(ps3_cell_dispatch ${XSPE_CORE} ${XSPE_PPC} ${XSPE_SPU} ${XSPE_RSX}
    ${PROJECT_SOURCE_DIR}/src/sys/ps3/cellplan.lisp ${CMAKE_CURRENT_LIST_DIR}/cell_dispatch.lisp)
xspe_eval_test(ps3_cellbench_export ${XSPE_CORE} ${XSPE_PPC} ${XSPE_SPU} ${XSPE_RSX}
    ${PROJECT_SOURCE_DIR}/src/sys/ps3/cellplan.lisp ${CMAKE_CURRENT_LIST_DIR}/cellbench/export_payloads.lisp
    ${CMAKE_CURRENT_LIST_DIR}/cellbench_export.lisp)
if(XSPE_MACHINE STREQUAL "ps3")
    # the pad's solve onto the abstract HID state, its transform proved (hidpad.lisp)
    xspe_eval_test(ps3_hidpad ${XSPE_CORE} ${XSPE_LIB} ${XSPE_PPC} ${XSPE_SPU} ${XSPE_RSX} ${XSPE_LV2}
        ${XSPE_HID_PROVE} ${CMAKE_CURRENT_LIST_DIR}/hidpad.lisp)
endif()
