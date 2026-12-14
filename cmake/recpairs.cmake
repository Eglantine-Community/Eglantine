# SPDX-License-Identifier: GPL-3.0-or-later
# The recompiler pairs of a machine onto a CPU host (cmake/switch.cmake, docs/rec.md): of the guests its
# machine.cmake names in XSPE_MACHINE_REC, each one whose register map onto the host is in src/rec
# (<guest><host>m.lisp, its DEFINE-REGMAP: what declares the pair to the recompiler, and the file src/rec/files.cmake
# always loads for it) is a pair, <guest><host>. The pair's glue may be its own file (<guest><host>.lisp) or the
# guest's for every host (mips.lisp): neither says whether the pair is there.
#   xspe_rec_pairs(OUT RECDIR HOST CPU GUEST...)  OUT: the pairs, in the guests' order; CPU: the machine's
#   XSPE_MACHINE_CPU (empty when it names none)
# A guest ISA with models runs the machine's CPU model in its glue (MIPS: src/rec/mips.lisp), and a register map
# holds the registers of the models it names: XSPE_REC_PAIR_MODELS_<pair> below, which the map refuses any other
# model with. A machine whose CPU is not among them has no such pair.
# The test cmake_rec_pairs (tests/cmake/rec_pairs.cmake) runs it on every machine that names XSPE_MACHINE_REC.
set(XSPE_REC_PAIR_MODELS_mipsx86 vr4300 r5900 r3000a allegrex)
set(XSPE_REC_PAIR_MODELS_mipsi386 vr4300 r3000a)
set(XSPE_REC_PAIR_MODELS_m68kx86 m68000)
function(xspe_rec_pairs out recdir host cpu)
    set(pairs)
    foreach(guest ${ARGN})
        if(EXISTS ${recdir}/${guest}${host}m.lisp)
            if(NOT DEFINED XSPE_REC_PAIR_MODELS_${guest}${host} OR cpu IN_LIST XSPE_REC_PAIR_MODELS_${guest}${host})
                list(APPEND pairs ${guest}${host})
            endif()
        endif()
    endforeach()
    set(${out} ${pairs} PARENT_SCOPE)
endfunction()
