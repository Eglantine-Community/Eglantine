# SPDX-License-Identifier: GPL-3.0-or-later
# The Metal emitter through ctil --emit, linked against a C trace of the
# mtltrace resolute that tests/isa/mtl/tracec.lisp writes from the registry
# and flat :desc layouts (cross-platform, runs on Linux and macOS).
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../prefix.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../../goldcmp.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${LISP} ${TRACEH}
    OUTPUT_FILE ${OUT}/mtltrace.h ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil (traceh) failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CTIL} --eval ${LISP} ${TRACEC}
    OUTPUT_FILE ${OUT}/trace.c ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil (tracec) failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${CTIL} --emit ${OUT}/emit.c -R unix,mtltrace ${ctil_prefix} ${LISP} ${EMIT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label
        -Wno-unused-parameter -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix}
        -I${RT}/common -I${RT}/unix -I${OUT}
        ${OUT}/emit.c ${OUT}/trace.c ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c -lm -pthread -o ${OUT}/emit
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the Metal emitter and trace failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/emit OUTPUT_VARIABLE c_out ERROR_VARIABLE c_err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the Metal emitter failed (${rc}): ${c_err}")
endif()
if(NOT ECL)
    golden_check("${c_out}${c_err}" "${EXPECTED}")
    return()
endif()
set(loads)
foreach(f ${LISP} ${EMIT})
    list(APPEND loads --load ${f})
endforeach()
execute_process(COMMAND ${ECL} --norc -q
        --eval "(setq *debugger-hook* (lambda (c h) (declare (ignore h)) (format *error-output* \"~A~%\" c) (ext:quit 1)))"
        ${loads} --eval "(ext:quit 0)"
    OUTPUT_VARIABLE ecl_out ERROR_VARIABLE ecl_err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ecl failed (${rc}): ${ecl_err}")
endif()
if(NOT c_out STREQUAL ecl_out)
    file(WRITE ${OUT}/emit.c.got "${c_out}")
    file(WRITE ${OUT}/emit.ecl.got "${ecl_out}")
    message(FATAL_ERROR "the Metal C trace and ECL's disagree; see ${OUT}/emit.*.got")
endif()
