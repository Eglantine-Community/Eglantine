# SPDX-License-Identifier: GPL-3.0-or-later
# DXIL -> grv -> RDNA 2 kernels (grvop.lisp, grvrdna.lisp) read back by llvm-mc's disassembler, an assembler that is not
# ours ([LLVMMC-AMDGPU]): its text for each kernel is compared with a golden file. A kernel whose bytes llvm-mc
# reads otherwise (another register, another operand, an instruction it does not know) fails.
# cmake -DCTIL=... -DLLVM_MC=... -DMCPU=gfx1030 -DINPUT="a.lisp;b.lisp" -DOUT=<dir> -DEXPECTED=f.out
#       [-DSRC=...] [-DBIN=...] [-DACCEPT=ON] -P dxilrdnallvm.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../goldcmp.cmake)
if(NOT LLVM_MC)
    message(STATUS "SKIP: no llvm-mc")
    return()
endif()
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} OUTPUT_FILE ${OUT}/kernels.txt RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --eval dxilrdnallvm.lisp failed (${rc})")
endif()
file(STRINGS ${OUT}/kernels.txt kernels)
set(all "")
foreach(k ${kernels})
    string(REGEX MATCH "^([^\t]+)\t(.*)$" m "${k}")
    file(WRITE ${OUT}/k.txt "${CMAKE_MATCH_2}\n")
    string(APPEND all "${CMAKE_MATCH_1}:\n")
    execute_process(COMMAND ${LLVM_MC} --disassemble --triple=amdgcn -mcpu=${MCPU} ${OUT}/k.txt
        OUTPUT_VARIABLE dis ERROR_VARIABLE err RESULT_VARIABLE rc)
    # LLVM 19 prints "\t.text" first, LLVM 23 does not
    string(REGEX REPLACE "[ \t]*\\.text\n" "" dis "${dis}")
    string(APPEND all "${dis}${err}")
endforeach()
golden_check("${all}" "${EXPECTED}")
