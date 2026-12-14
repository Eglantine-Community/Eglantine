# SPDX-License-Identifier: GPL-3.0-or-later
# Direct3D 8 (src/hostisa/d3d8): the device's fixed-function calls described, for the shared planner
#   XSPE_HOSTISA_D3D8:      the baseline cost model, the formats, the state, its derivation, the calls, their planner's names
#   XSPE_HOSTISA_D3D8_HOST: the calls made (the reference device until the dx8 GPU host's resolute)
set(XSPE_HOSTISA_D3D8
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/cost.lisp
    ${CMAKE_CURRENT_LIST_DIR}/format.lisp
    ${CMAKE_CURRENT_LIST_DIR}/state.lisp
    ${CMAKE_CURRENT_LIST_DIR}/derive.lisp
    ${CMAKE_CURRENT_LIST_DIR}/blend.lisp
    ${CMAKE_CURRENT_LIST_DIR}/cmd.lisp
    ${CMAKE_CURRENT_LIST_DIR}/plan.lisp)
set(XSPE_HOSTISA_D3D8_HOST ${CMAKE_CURRENT_LIST_DIR}/host.lisp)
