# SPDX-License-Identifier: GPL-3.0-or-later
# Hexagon (src/isa/hexagon): semantics and packet rules on hand-worked values;
# every encoding against llvm-mc's text (encref.lisp, made by encref.py from
# encgen.lisp's packets; the test itself needs no llvm-mc); small programs
# (qprog/) against qemu-system-hexagon's final registers (qemuref.lisp).
set(hexagon_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(hexagon_sem ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/run.lisp ${hexagon_t}/sem.lisp)
xspe_eval_test(hexagon_enc ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/run.lisp ${hexagon_t}/encref.lisp ${hexagon_t}/enc.lisp)
xspe_eval_test(hexagon_qemu ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/run.lisp ${hexagon_t}/qemuref.lisp ${hexagon_t}/qemu.lisp)
# the element pairs QEMU aborts on (tests/sys/cdsp/qfabort.lisp, qfgen.py) are those qfloat.lisp refuses
xspe_eval_test(hexagon_qfabort ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/run.lisp
    ${PROJECT_SOURCE_DIR}/tests/sys/cdsp/qfabort.lisp ${hexagon_t}/qfabort.lisp)
# the instructions refused at each arch level of qfloat and the gathers (hex-refusal-count, printed)
foreach(v v68 v73 v79)
    xspe_hexagon_files(hexagon_refusals_${v}_l "${v}")
    xspe_eval_test(hexagon_refusals_${v} ${XSPE_CORE} ${hexagon_refusals_${v}_l} ${hexagon_t}/refusals.lisp)
endforeach()
# which version has which instruction: v5, v66 and v79 (vers.lisp)
xspe_hexagon_files(hexagon_vers_l "v5;v66;v79")
xspe_eval_test(hexagon_vers ${XSPE_CORE} ${hexagon_vers_l} ${hexagon_t}/run.lisp ${hexagon_t}/vers.lisp)
# FastRPC KMD (src/isa/hexagon/kmd.lisp): Linux mainline & Android adsprpc ABI numbers, scalars, and trace dry-runs
xspe_eval_test(hexagon_kmd ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/kmd.lisp)
# Minimal Hexagon ELF32 (EM_HEXAGON=164) emission and packet decode/exec round-trip
xspe_eval_test(hexagon_elf ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/run.lisp ${hexagon_t}/elf.lisp)
# Declarative Hexagon NPU / cDSP / aDSP cost model and passplan DAG integration
xspe_eval_test(hexagon_cost ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/cost.lisp)
# Linux mainline <misc/fastrpc.h> C struct sizes, field offsets, ioctl numbers, and UAPI constants
if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    add_test(NAME hexagon_kmd_layout
        COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} -DCTIL_OPTS=@${xspe_ctil_optdir}/hexagon_kmd_layout.rsp ${XSPE_CC_ARG}
            "-DINPUT=${XSPE_CORE};${XSPE_HEXAGON};${hexagon_t}/kmdlayout.lisp"
            -DOUT=${CMAKE_CURRENT_BINARY_DIR}/hexagon_kmd_layout -P ${hexagon_t}/kmdlayout.cmake)
    set(fastrpc_rt ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/fastrpc)
    xspe_lower_run(lower_hexagon_kmd hexagon_kmd NO_ECL ${XSPE_CORE} ${XSPE_HEXAGON} ${hexagon_t}/lowerkmd.lisp
        ${fastrpc_rt}/fastrpc.h ${fastrpc_rt}/fastrpc.c)
endif()
# the committed src/isa/hexagon/gen against a fresh run of its generator: hexagon_<part>_regen
# (tools/isagen/sources.cmake)
