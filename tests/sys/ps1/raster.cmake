# SPDX-License-Identifier: GPL-3.0-or-later
# Assemble in the build tree on every run. The executable is a side effect
# of evaluation, so a cached transcript cannot stand in for the assembler.
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../../goldcmp.cmake)
file(MAKE_DIRECTORY "${OUT}")
file(REMOVE "${OUT}/raster.exe")
execute_process(COMMAND ${CTIL} ${CTIL_OPTS} --eval ${INPUT} ${CMAKE_CURRENT_LIST_DIR}/raster.lisp
    WORKING_DIRECTORY "${OUT}" COMMAND_ERROR_IS_FATAL ANY)
if(VALIDATE)
    find_file(layer VkLayer_khronos_validation.json PATHS ENV VK_LAYER_PATH /usr/share/vulkan/explicit_layer.d
        /usr/local/share/vulkan/explicit_layer.d)
    if(layer)
        set(ENV{VK_INSTANCE_LAYERS} VK_LAYER_KHRONOS_validation)
    endif()
endif()
execute_process(COMMAND "${KIT}" --headless --deterministic --frames 2 --present-every 1 --frame-hash 1
    --exe "${OUT}/raster.exe" --raster 1 --raster-check 1
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
file(WRITE "${OUT}/log.txt" "${out}${err}")
if(NOT rc EQUAL 0 OR "${out}${err}" MATCHES "Validation (Error|Warning)|VUID-")
    message(FATAL_ERROR "PS1 raster run failed (${rc}), see ${OUT}/log.txt\n${err}")
endif()
if(out MATCHES "no presenter")
    message("SKIP: no GPU presenter")
    return()
endif()
# Keep the draw count at each VBlank so moving all work into one frame
# changes the golden even if both VRAM comparisons still succeed.
string(REGEX MATCHALL "raster check frame [0-9]+: VRAM equal" checks "${out}")
list(LENGTH checks comparisons)
string(REGEX MATCHALL "frame [0-9]+ hash [^\n]* draws [0-9]+" frames "${out}")
list(LENGTH frames samples)
string(REGEX REPLACE " hash [^;]* draws " " draws " frames "${frames}")
string(REGEX MATCH "frames [0-9]+, draws [0-9]+, pixels [0-9]+, flips [0-9]+" counts "${out}")
if(NOT comparisons EQUAL 2 OR NOT samples EQUAL 2 OR NOT counts MATCHES "frames 2, draws [1-9][0-9]*, pixels [1-9]")
    message(FATAL_ERROR "Expected two equal VRAM comparisons and nonempty draws, see ${OUT}/log.txt\n${out}")
endif()
string(JOIN "\n" lines ${checks} ${frames} "${counts}")
golden_check("${lines}\n" "${EXPECTED}")
