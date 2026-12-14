# SPDX-License-Identifier: GPL-3.0-or-later
# tools/isameas's target (README.md): the model of this machine's CPU, written to
# src/isa/<host>/cost/${XSPE_ISAMEAS_NAME}.lisp. A tool, not a test: it is here, so a tree without tests
# (XSPE_ENABLE_TESTING OFF, a new tree's default) has it too. The tests isameas_x86 and isameas_a64 are in
# tests/isa/x86 and tests/isa/a64. It loads the build's files of the CPU host (XSPE_CORE, XSPE_<HOST>) and the
# base model's (isameas.cmake), on a Linux host whose ISA has a file here (x86.lisp, a64.lisp).
set(XSPE_ISAMEAS_BASE "" CACHE STRING "tools/isameas: the model whose rows the measured one starts from (znver4)")
set(XSPE_ISAMEAS_NAME "" CACHE STRING "tools/isameas: the model the target isameas writes (znver5)")
set(XSPE_ISAMEAS_DOC "" CACHE STRING "tools/isameas: the model's :doc")
set(XSPE_ISAMEAS_CPU "" CACHE STRING "tools/isameas: the CPU the target's runs are pinned to")
# the tool's name was x86meas (x86-64 only) until it measured more than one ISA
if(DEFINED CACHE{XSPE_X86MEAS_NAME} AND NOT XSPE_X86MEAS_NAME STREQUAL "")
    message(WARNING "XSPE_X86MEAS_NAME: tools/x86meas is tools/isameas now; set XSPE_ISAMEAS_NAME, "
                    "XSPE_ISAMEAS_BASE, XSPE_ISAMEAS_DOC and XSPE_ISAMEAS_CPU, and build the target isameas")
endif()
if(XSPE_ISAMEAS_NAME AND CMAKE_SYSTEM_NAME STREQUAL "Linux" AND EXISTS ${CMAKE_CURRENT_LIST_DIR}/${XSPE_HOST}.lisp)
    if(NOT XSPE_ISAMEAS_BASE)
        message(FATAL_ERROR "XSPE_ISAMEAS_NAME=${XSPE_ISAMEAS_NAME}: XSPE_ISAMEAS_BASE names no base model")
    endif()
    string(TOUPPER ${XSPE_HOST} host)
    # the files joined with |: a ; would split the argument
    string(REPLACE ";" "|" isameas_input "${XSPE_CORE};${XSPE_${host}}")
    # VERBATIM: the shell would read each | of the list as a pipe
    add_custom_target(isameas
        COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> -DCC=${CMAKE_C_COMPILER} -DISA=${XSPE_HOST}
            -DINPUT=${isameas_input} -DBASE=${XSPE_ISAMEAS_BASE} -DNAME=${XSPE_ISAMEAS_NAME} "-DDOC=${XSPE_ISAMEAS_DOC}"
            -DCPU=${XSPE_ISAMEAS_CPU} -DWORK=${CMAKE_CURRENT_BINARY_DIR}/run
            -DOUT=${PROJECT_SOURCE_DIR}/src/isa/${XSPE_HOST}/cost/${XSPE_ISAMEAS_NAME}.lisp
            -P ${CMAKE_CURRENT_LIST_DIR}/isameas.cmake
        COMMENT "Measuring ${XSPE_ISAMEAS_NAME} on this CPU (tools/isameas)"
        VERBATIM)
endif()
