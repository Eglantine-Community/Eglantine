# SPDX-License-Identifier: GPL-3.0-or-later
# Qualcomm's Hexagon (src/isa/hexagon/README.md, package ISA.HEXAGON): one
# description, instantiated for each version of XSPE_HEXAGON_MODELS
# (model/<name>.lisp). Encodings and semantics from QEMU's tables (gen/,
# tools/isagen/hexagon.lisp); the guest role (packet, asm).
# the build's models of the family (cmake/models.cmake)
xspe_isa_models(hexagon ${CMAKE_CURRENT_LIST_DIR} v73)
# xspe_hexagon_files(<var> <models> [<bus>]): the files of a description of MODELS
# (a list of model names) in load order, with the machine's memory map
# (bus.lisp, after state.lisp) when BUS is true
function(xspe_hexagon_files var models)
    set(d ${CMAKE_CURRENT_FUNCTION_LIST_DIR})
    xspe_isa_model_files(model_files hexagon ${d} "${models}")
    set(l ${d}/package.lisp ${d}/model.lisp ${model_files} ${d}/state.lisp)
    # a machine with devices in the address space sets XSPE_HEXAGON_BUS in its
    # machine.cmake: every load, store and fetch then goes through functions
    # it defines again (core's defbus and defbusmap, src/core/bus.lisp)
    if(ARGC GREATER 2 AND ARGV2)
        list(APPEND l ${d}/bus.lisp)
    endif()
    list(APPEND l ${d}/csem.lisp ${d}/macros.lisp ${d}/ctrl.lisp ${d}/sys.lisp ${d}/fp.lisp ${d}/hvx.lisp ${d}/hvxfp.lisp ${d}/qfloat.lisp ${d}/vtcm.lisp ${d}/defhex.lisp
        ${d}/gen/tables.lisp ${d}/gen/insns.lisp ${d}/gen/hvx.lisp ${d}/packet.lisp ${d}/asm.lisp
        ${d}/cost.lisp ${d}/kmd.lisp)
    set(${var} ${l} PARENT_SCOPE)
endfunction()
xspe_hexagon_files(xspe_hexagon_l "${XSPE_HEXAGON_MODELS}" "${XSPE_HEXAGON_BUS}")
list(APPEND XSPE_LISP ${xspe_hexagon_l})
