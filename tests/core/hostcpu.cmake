# SPDX-License-Identifier: GPL-3.0-or-later
# hostcpu.cmake: cmake/hostcpu.cmake for an Android A64 kit with the device's features named, in script mode:
# the model is ISA.A64's, the features are the list's, and no x86 cost model is chosen. cmake -DSRC=<source>
# -P hostcpu.cmake
cmake_minimum_required(VERSION 3.28)
set(PROJECT_BINARY_DIR ${CMAKE_CURRENT_BINARY_DIR}/hostcpu)
set(XSPE_GEN_DIR ${PROJECT_BINARY_DIR}/gen)
file(MAKE_DIRECTORY ${XSPE_GEN_DIR})
set(XSPE_PREFIX KIT)
set(XSPE_NATIVE_CFLAGS "")
set(XSPE_PLATFORM android)
set(XSPE_ANDROID_ABI arm64-v8a)
set(XSPE_A64_FEATURES "sve2;i8mm;bf16;mte;dotprod")
include(${SRC}/cmake/hostcpu.cmake)

set(fails 0)
macro(want_match what got re)
    if(NOT "${got}" MATCHES "${re}")
        message(SEND_ERROR "${what}: \"${got}\" does not say ${re}")
        math(EXPR fails "${fails} + 1")
    endif()
endmacro()

file(READ ${XSPE_GEN_DIR}/hostcpu.lisp lisp)
want_match("the A64 package" "${lisp}" "in-package :isa.a64")
want_match("the host model" "${lisp}" "defmodel host :family a64 :isa a64 :role :host")
want_match("the features" "${lisp}" ":features .:sve2 :i8mm :bf16 :mte :dotprod.")
want_match("the source" "${lisp}" ":source \"sve2;i8mm;bf16;mte;dotprod\"")
if(NOT XSPE_HOST_COST_CPU STREQUAL "generic")
    message(SEND_ERROR "the A64 host's cost model: ${XSPE_HOST_COST_CPU}, not generic")
    math(EXPR fails "${fails} + 1")
endif()

file(READ ${XSPE_GEN_DIR}/hostcpu.h h)
want_match("the C feature" "${h}" "#define KIT_A64_HAS_SVE2 1")
want_match("the C feature" "${h}" "#define KIT_A64_HAS_MTE 1")

if(fails GREATER 0)
    message(FATAL_ERROR "hostcpu: ${fails} failed")
endif()
