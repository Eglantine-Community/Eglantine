# SPDX-License-Identifier: GPL-3.0-or-later
# Direct3D 8 (src/hostisa/d3d8): its calls inverted by the shared planner for the PS1's states, run again on
# a fresh device, each want checked (ctil --eval, golden output)
set(d3d8_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(d3d8_plan ${XSPE_CORE} ${XSPE_LIB} ${XSPE_HOSTISA_D3D8} ${d3d8_t}/plan.lisp)
# the PS1's semi-transparency modes matched onto D3D8's measured blend (src/isel/d3d8.lisp)
xspe_eval_test(d3d8_blend ${XSPE_CORE} ${XSPE_HOSTISA_D3D8} ${XSPE_ISEL_CORE} ${XSPE_ISEL_D3D8} ${d3d8_t}/blend.lisp)
# the baseline cost model (src/hostisa/d3d8/cost.lisp): the build's GPU model and its prices
xspe_eval_test(d3d8_cost ${XSPE_CORE} ${XSPE_HOSTISA_D3D8} ${d3d8_t}/cost.lisp)
