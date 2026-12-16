# SPDX-License-Identifier: GPL-3.0-or-later
# AArch64 A64 (docs/a64-from-sail.md, src/isa/a64/README.md): the
# encodings from ScarletNX's a64.sail (gen/, tools/sailscaf --a64), the
# semantics by hand, and the guest role (exec).
# gen/stubs.lisp is not loaded: it is the scaffold the semantics are copied from.
#
# XSPE_A64_MODEL: the CPU model the build loads (model/<name>.lisp, a core defmodel of the ISA a64): el0 (a
# Switch program at EL0 under an HLE system, Horizon's, with the Cortex-A57's instructions: the default), a78c
# (a Switch 2 program at EL0 under an HLE system, with the Cortex-A78C's instructions) or a57 (the Switch's
# Cortex-A57 at EL0 to EL3, with its MMU, its exceptions and interrupts, every physical access through the
# machine's bus); a machine sets its default before this (src/sys/nx/machine.cmake: a57 in lle;
# src/sys/ounce/machine.cmake: a78c). sreg.lisp, el.lisp, mmu.lisp
# and bus.lisp are loaded for every model and define nothing without the a57 model's features.
file(GLOB xspe_a64_models RELATIVE ${CMAKE_CURRENT_LIST_DIR}/model ${CMAKE_CURRENT_LIST_DIR}/model/*.lisp)
list(TRANSFORM xspe_a64_models REPLACE "\\.lisp$" "")
set(XSPE_A64_MODEL el0 CACHE STRING "AArch64 CPU model: src/isa/a64/model/<model>.lisp (el0, a78c, a57, g4)")
set_property(CACHE XSPE_A64_MODEL PROPERTY STRINGS ${xspe_a64_models})
if(NOT XSPE_A64_MODEL IN_LIST xspe_a64_models)
    message(FATAL_ERROR "XSPE_A64_MODEL=${XSPE_A64_MODEL}: no such model (${xspe_a64_models})")
endif()
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/model/${XSPE_A64_MODEL}.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sreg.lisp
    ${CMAKE_CURRENT_LIST_DIR}/state.lisp
    ${CMAKE_CURRENT_LIST_DIR}/el.lisp
    ${CMAKE_CURRENT_LIST_DIR}/bus.lisp
    ${CMAKE_CURRENT_LIST_DIR}/mmu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/defa.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/enc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/int.lisp
    ${CMAKE_CURRENT_LIST_DIR}/move.lisp
    ${CMAKE_CURRENT_LIST_DIR}/cond.lisp
    ${CMAKE_CURRENT_LIST_DIR}/mul.lisp
    ${CMAKE_CURRENT_LIST_DIR}/branch.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ldst.lisp
    ${CMAKE_CURRENT_LIST_DIR}/lse.lisp
    ${CMAKE_CURRENT_LIST_DIR}/pauth.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sys.lisp
    ${CMAKE_CURRENT_LIST_DIR}/mte.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sve.lisp
    ${CMAKE_CURRENT_LIST_DIR}/fp.lisp
    ${CMAKE_CURRENT_LIST_DIR}/fpmode.lisp
    ${CMAKE_CURRENT_LIST_DIR}/fpu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vldst.lisp
    ${CMAKE_CURRENT_LIST_DIR}/simd.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vint.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vlong.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vshift.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vperm.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vfp.lisp
    ${CMAKE_CURRENT_LIST_DIR}/crypto.lisp
    ${CMAKE_CURRENT_LIST_DIR}/exec.lisp
    ${CMAKE_CURRENT_LIST_DIR}/cost.lisp)
