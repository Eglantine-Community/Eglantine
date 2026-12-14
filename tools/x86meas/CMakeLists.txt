# SPDX-License-Identifier: GPL-3.0-or-later
# tools/x86meas's target (README.md): the model of this machine's CPU, written to
# src/isa/x86/cost/${XSPE_X86MEAS_NAME}.lisp. A tool, not a test: it is here, so a tree without tests
# (XSPE_ENABLE_TESTING OFF, a new tree's default) has it too. The test x86meas is in tests/isa/x86/tests.cmake.
# It loads the build's x86-64 files (XSPE_CORE, XSPE_X86) and the base model's (x86meas.cmake), on an x86-64
# Linux host only.
set(XSPE_X86MEAS_BASE znver4 CACHE STRING "tools/x86meas: the model whose rows the measured one starts from")
set(XSPE_X86MEAS_NAME "" CACHE STRING "tools/x86meas: the model the target x86meas writes (znver5)")
set(XSPE_X86MEAS_DOC "" CACHE STRING "tools/x86meas: the model's :doc")
set(XSPE_X86MEAS_CPU "" CACHE STRING "tools/x86meas: the CPU the target's runs are pinned to")
if(XSPE_X86MEAS_NAME AND CMAKE_SYSTEM_PROCESSOR MATCHES "^(amd64|AMD64|x86_64)$"
   AND CMAKE_SYSTEM_NAME STREQUAL "Linux" AND XSPE_X86)
    # the files joined with |: a ; would split the argument
    string(REPLACE ";" "|" x86meas_input "${XSPE_CORE};${XSPE_X86}")
    # VERBATIM: the shell would read each | of the list as a pipe
    add_custom_target(x86meas
        COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> -DCC=${CMAKE_C_COMPILER} -DINPUT=${x86meas_input}
            -DBASE=${XSPE_X86MEAS_BASE} -DNAME=${XSPE_X86MEAS_NAME} "-DDOC=${XSPE_X86MEAS_DOC}"
            -DCPU=${XSPE_X86MEAS_CPU} -DWORK=${CMAKE_CURRENT_BINARY_DIR}/run
            -DOUT=${PROJECT_SOURCE_DIR}/src/isa/x86/cost/${XSPE_X86MEAS_NAME}.lisp
            -P ${CMAKE_CURRENT_LIST_DIR}/x86meas.cmake
        COMMENT "Measuring ${XSPE_X86MEAS_NAME} on this CPU (tools/x86meas)"
        VERBATIM)
endif()
