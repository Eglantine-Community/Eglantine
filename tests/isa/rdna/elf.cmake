# SPDX-License-Identifier: GPL-3.0-or-later
# rdna_elf_llvm: the code object tests/isa/rdna/elf.lisp writes (src/isa/rdna/elf.lisp), read by llvm-readelf:
# it must name the processor, find both symbols in both tables, parse the metadata note and warn of nothing.
# Prints "SKIP: " without llvm-readelf.
# cmake -DCTIL=... -DREADELF=... -DINPUT="a.lisp;...;elf.lisp" -DOUT=<dir> -P elf.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
if(NOT READELF)
    message("SKIP: no llvm-readelf (XSPE_LLVM_READELF)")
    return()
endif()
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/file.lisp "(in-package :cl-user)\n(defvar *rdna-elf-file* \"${OUT}/kernel.co\")\n")
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} ${OUT}/file.lisp ${test} OUTPUT_VARIABLE out ERROR_VARIABLE err
    RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --eval elf.lisp failed (${rc}): ${err}")
endif()
execute_process(COMMAND ${READELF} --file-header --program-headers --sections --symbols --dyn-syms --dynamic-table
        --notes ${OUT}/kernel.co
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
file(WRITE ${OUT}/readelf.txt "${out}${err}")
if(NOT rc EQUAL 0 OR "${out}${err}" MATCHES "[Ww]arning|[Ee]rror")
    message(FATAL_ERROR "llvm-readelf does not read ${OUT}/kernel.co cleanly (${rc}): ${OUT}/readelf.txt\n${err}")
endif()
foreach(want "OS/ABI: +AMDGPU - HSA" "Machine: +EM_AMDGPU" "Flags: +0x36, gfx1030" "NT_AMDGPU_METADATA"
        "\\.kernarg_segment_size: +24" "\\.sgpr_count: +13" "\\.vgpr_count: +6" "\\.wavefront_size: +32"
        "\\.symbol: +xspe_main\\.kd" "amdhsa\\.version:\n +- 1\n +- 2"
        "Symbol table '\\.dynsym' contains 3 entries" "Symbol table '\\.symtab' contains 3 entries"
        "FUNC +GLOBAL +PROTECTED +[0-9]+ xspe_main\n" "OBJECT +GLOBAL +DEFAULT +[0-9]+ xspe_main\\.kd"
        "\\(HASH\\)" "LOAD .* R E 0x1000")
    if(NOT out MATCHES "${want}")
        message(FATAL_ERROR "llvm-readelf's reading of ${OUT}/kernel.co has no '${want}': ${OUT}/readelf.txt")
    endif()
endforeach()
message(STATUS "PASS: llvm-readelf reads the code object: gfx1030, two symbols in both tables, the metadata note")
