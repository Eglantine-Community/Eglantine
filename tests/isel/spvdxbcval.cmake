# SPDX-License-Identifier: GPL-3.0-or-later
# Translate SPIR-V -> DXBC with ctil, compare byte for byte against golden .dxbc,
# and validate with fxc /dumpbin and d3dcompiler_47.dll D3DDisassemble when present.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(MAKE_DIRECTORY ${OUT})
# the run prints the file (fileout.lisp, loaded before the test's file), which this writes in OUT
# (xspe_files_from_out): ctil's run cache keeps such a run
file(WRITE ${OUT}/out-ctil.lisp "(setf (symbol-value (quote isel::*spvdxbc-out*)) \"spvdxbc-ctil.dxbc\")\n")
file(REMOVE ${OUT}/spvdxbc-ctil.dxbc)
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} ${CMAKE_CURRENT_LIST_DIR}/fileout.lisp
        ${OUT}/out-ctil.lisp ${test}
    OUTPUT_FILE ${OUT}/ctil.out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
xspe_files_from_out(${OUT}/ctil.out ${OUT})
if(ACCEPT)
    file(COPY_FILE ${OUT}/spvdxbc-ctil.dxbc ${EXPECTED})
    message("accepted ${EXPECTED}")
    set(ref ${EXPECTED})
else()
    set(ref ${EXPECTED})
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/spvdxbc-ctil.dxbc ${ref}
    RESULT_VARIABLE d)
if(NOT d EQUAL 0)
    message(FATAL_ERROR "ctil wrote another DXBC container than ${ref} (${OUT}/spvdxbc-ctil.dxbc)")
endif()
if(FXC)
    execute_process(COMMAND ${FXC} /dumpbin ${OUT}/spvdxbc-ctil.dxbc
        OUTPUT_QUIET ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "fxc /dumpbin rejects translated DXBC container: ${err}")
    endif()
else()
    message(STATUS "fxc not found: spv->dxbc disassembly skipped")
endif()
if(DXBCVAL AND DXBC_DLL)
    execute_process(COMMAND ${DXBCVAL} ${DXBC_DLL} ${OUT}/spvdxbc-ctil.dxbc
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "d3dcompiler_47.dll rejects translated DXBC container: ${out}${err}")
    endif()
else()
    message(STATUS "d3dcompiler_47.dll not found: spv->dxbc D3DDisassemble validation skipped")
endif()
