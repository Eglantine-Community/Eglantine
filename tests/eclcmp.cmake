# SPDX-License-Identifier: GPL-3.0-or-later
# Evaluate files with ctil and with ECL (the reference CL); outputs must match.
# cmake -DCTIL=... -DECL=... -DINPUT="a.lisp;b.lisp" -P eclcmp.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/caches.cmake)
set(ecl_args)
foreach(f ${INPUT})
    list(APPEND ecl_args --load ${f})
endforeach()
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT}
    OUTPUT_VARIABLE ctil_out ERROR_VARIABLE ctil_err RESULT_VARIABLE ctil_rc)
execute_process(COMMAND ${ECL} --norc -q
        --eval "(setq *debugger-hook* (lambda (c h) (declare (ignore h)) (format *error-output* \"~A~%\" c) (ext:quit 1)))"
        ${ecl_args} --eval "(ext:quit 0)"
    OUTPUT_VARIABLE ecl_out ERROR_VARIABLE ecl_err RESULT_VARIABLE ecl_rc)
if(NOT ctil_rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${ctil_rc}): ${ctil_err}")
endif()
if(NOT ecl_rc EQUAL 0)
    message(FATAL_ERROR "ecl failed (${ecl_rc}): ${ecl_err}")
endif()
if(NOT ctil_out STREQUAL ecl_out)
    list(GET INPUT -1 last)
    get_filename_component(name ${last} NAME_WE)
    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/${name}.ctil.got "${ctil_out}")
    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/${name}.ecl.got "${ecl_out}")
    message(FATAL_ERROR "ctil and ECL disagree; see ${name}.ctil.got / ${name}.ecl.got")
endif()
