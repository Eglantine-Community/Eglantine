# SPDX-License-Identifier: GPL-3.0-or-later
# vk_limits_regen: src/isa/vk/gen/limits.lisp made again into the build tree, and required identical.
# cmake "-DLIMITS_ARGS=..." -DLIMITS=tools/isagen/vklimits.cmake -DOUT=<dir> -DREF=<limits.lisp> -P regen.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CMAKE_COMMAND} ${LIMITS_ARGS} -DOUT=${OUT}/limits.lisp -P ${LIMITS} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "tools/isagen/vklimits.cmake failed (${rc})")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/limits.lisp ${REF} RESULT_VARIABLE d)
if(NOT d EQUAL 0)
    message(FATAL_ERROR "src/isa/vk/gen/limits.lisp is stale: diff ${OUT}/limits.lisp ${REF}")
endif()
