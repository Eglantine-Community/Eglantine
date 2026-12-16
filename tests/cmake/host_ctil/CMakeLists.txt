# SPDX-License-Identifier: GPL-3.0-or-later
# tools/ctil and one step that runs ctil, as the build's own steps do (tests/cmake/host_ctil.cmake): -DCROSS=ON
# says the build is a cross build (CMAKE_CROSSCOMPILING) with the native compiler.
cmake_minimum_required(VERSION 3.28)
project(host_ctil_test LANGUAGES C)
if(CROSS)
    set(CMAKE_CROSSCOMPILING ON)
endif()
# tools/ctil names the tree's files from PROJECT_SOURCE_DIR, the build's own project's
set(PROJECT_SOURCE_DIR ${ROOT})
add_subdirectory(${ROOT}/tools/ctil ctil)
file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/in.lisp "(+ 1 2)\n")
add_custom_command(OUTPUT ${CMAKE_CURRENT_BINARY_DIR}/out.txt
    COMMAND $<TARGET_FILE:ctil> --read ${CMAKE_CURRENT_BINARY_DIR}/in.lisp > ${CMAKE_CURRENT_BINARY_DIR}/out.txt
    DEPENDS ctil ${CMAKE_CURRENT_BINARY_DIR}/in.lisp)
add_custom_target(lowered ALL DEPENDS ${CMAKE_CURRENT_BINARY_DIR}/out.txt)
