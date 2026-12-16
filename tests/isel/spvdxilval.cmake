# SPDX-License-Identifier: GPL-3.0-or-later
# Translate SPIR-V -> DXIL with ctil, compare byte for byte against golden .dxo,
# and validate with dxc -dumpbin and dxil.dll IDxcValidator when present.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(MAKE_DIRECTORY ${OUT})
# the run prints the file (fileout.lisp, loaded before the test's file), which this writes in OUT
# (xspe_files_from_out): ctil's run cache keeps such a run
file(WRITE ${OUT}/out-ctil.lisp "(setf (symbol-value (quote isel::*spvdxil-out*)) \"spvdxil-ctil.dxo\")\n")
file(REMOVE ${OUT}/spvdxil-ctil.dxo)
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} ${CMAKE_CURRENT_LIST_DIR}/fileout.lisp
        ${OUT}/out-ctil.lisp ${test}
    OUTPUT_FILE ${OUT}/ctil.out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
xspe_files_from_out(${OUT}/ctil.out ${OUT})
if(ACCEPT)
    file(COPY_FILE ${OUT}/spvdxil-ctil.dxo ${EXPECTED})
    message("accepted ${EXPECTED}")
    set(ref ${EXPECTED})
else()
    set(ref ${EXPECTED})
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/spvdxil-ctil.dxo ${ref}
    RESULT_VARIABLE d)
if(NOT d EQUAL 0)
    message(FATAL_ERROR "ctil wrote another DXIL container than ${ref} (${OUT}/spvdxil-ctil.dxo)")
endif()
if(DXC)
    execute_process(COMMAND ${DXC} -dumpbin ${OUT}/spvdxil-ctil.dxo
        OUTPUT_QUIET ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "dxc -dumpbin rejects translated DXIL container: ${err}")
    endif()
else()
    message(STATUS "dxc not found: spv->dxil DXIL disassembly skipped")
endif()
if(DXILVAL AND DXIL_DLL)
    execute_process(COMMAND ${DXILVAL} ${DXIL_DLL} ${OUT}/spvdxil-ctil.dxo
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "dxil.dll validator rejects translated DXIL container: ${out}${err}")
    endif()
else()
    message(STATUS "dxil.dll not found: spv->dxil IDxcValidator validation skipped")
endif()
