# SPDX-License-Identifier: GPL-3.0-or-later
# The building CPU (README, "Builds are specific to the building system"):
# its x86-64 features are build-time facts, like the Vulkan limits
# (vklimits.cmake). Resolved at configure time; constants of the generated
# code (docs/cost.md, "The build CPU").
#
#   XSPE_X86_FEATURES  native: the features cmake/hostcpu.c reads with CPUID
#                      on the building CPU (the default; xcc --host-cpu where
#                      the C compiler is xcc); or a list of the
#                      x86 forms' :cpuid keywords (sse2;avx;avx2;fma;...);
#                      all: every feature (no CPU can run every form chosen)
#
# Writes <build>/gen/hostcpu.lisp (XSPE_HOST_CPU_LISP: (defmodel host ...),
# loaded by src/isa/x86/files.cmake; instruction selection uses only forms
# whose :cpuid features it lists) and <build>/gen/hostcpu.h (the same as C
# #defines, XSPE_GEN_DIR). Sets XSPE_HOST_COST_CPU: the cost model of
# src/isa/x86/cost that matches the building CPU's core, or generic (core's
# generic-cpu, src/core/cost/generic.lisp) when it is none of theirs, for
# XSPE_COST_CPU=auto (src/isa/x86/files.cmake).
include_guard(GLOBAL)
set(XSPE_X86_FEATURES native CACHE STRING
    "x86-64 features instruction selection may use: native (CPUID of the building CPU), all, or a list")

set(xspe_hc_vendor unknown)
set(xspe_hc_family 0)
set(xspe_hc_model 0)
set(xspe_hc_features)
if(XSPE_X86_FEATURES STREQUAL "native")
    if(CMAKE_C_COMPILER_ID STREQUAL "XCC")
        # xcc (with no other C compiler, tools/xcc/README.md): its program cannot read CPUID, xcc can, and
        # writes what hostcpu.c writes
        execute_process(COMMAND ${CMAKE_C_COMPILER} --host-cpu OUTPUT_VARIABLE out RESULT_VARIABLE rc
            ERROR_VARIABLE err)
        if(NOT rc EQUAL 0)
            message(FATAL_ERROR "hostcpu: ${CMAKE_C_COMPILER} --host-cpu: ${err}")
        endif()
    else()
        # the probe runs here: in a cross build, made by the building machine's compiler (cmake/buildcc.cmake)
        include(${CMAKE_CURRENT_LIST_DIR}/buildcc.cmake)
        set(xspe_hc_bin ${PROJECT_BINARY_DIR}/CMakeFiles/hostcpu)
        execute_process(COMMAND ${xspe_build_cc} -O1 -o ${xspe_hc_bin} ${CMAKE_CURRENT_LIST_DIR}/hostcpu.c
            RESULT_VARIABLE rc ERROR_VARIABLE err)
        if(NOT rc EQUAL 0)
            message(FATAL_ERROR "hostcpu: cannot compile cmake/hostcpu.c: ${err}")
        endif()
        execute_process(COMMAND ${xspe_hc_bin} OUTPUT_VARIABLE out RESULT_VARIABLE rc)
        if(NOT rc EQUAL 0)
            message(FATAL_ERROR "hostcpu: the probe failed")
        endif()
    endif()
    string(REPLACE "\n" ";" lines "${out}")
    foreach(l ${lines})
        if(l MATCHES "^vendor (.*)$")
            set(xspe_hc_vendor ${CMAKE_MATCH_1})
        elseif(l MATCHES "^family ([0-9]+)$")
            set(xspe_hc_family ${CMAKE_MATCH_1})
        elseif(l MATCHES "^model ([0-9]+)$")
            set(xspe_hc_model ${CMAKE_MATCH_1})
        elseif(l MATCHES "^feature (.*)$")
            list(APPEND xspe_hc_features ${CMAKE_MATCH_1})
        endif()
    endforeach()
elseif(XSPE_X86_FEATURES STREQUAL "all")
    set(xspe_hc_features all)
else()
    set(xspe_hc_features ${XSPE_X86_FEATURES})
endif()

# The core the C compiler resolves the build's -march to (clang: -target-cpu of
# -###; gcc: -march= of -Q --help=target), for the cost model: -march=native,
# or the level XSPE_CPU_MODEL names (cmake/buildmodel.cmake).
set(xspe_hc_march "")
execute_process(COMMAND ${CMAKE_C_COMPILER} ${XSPE_NATIVE_CFLAGS} "-###" -x c -c /dev/null
    OUTPUT_VARIABLE o1 ERROR_VARIABLE o2 RESULT_VARIABLE rc)
if("${o1}${o2}" MATCHES "\"-target-cpu\" \"([^\"]+)\"")
    set(xspe_hc_march ${CMAKE_MATCH_1})
else()
    execute_process(COMMAND ${CMAKE_C_COMPILER} ${XSPE_NATIVE_CFLAGS} -Q --help=target
        OUTPUT_VARIABLE o1 ERROR_QUIET RESULT_VARIABLE rc)
    if(o1 MATCHES "-march=[ \t]+([a-z0-9_.-]+)")
        set(xspe_hc_march ${CMAKE_MATCH_1})
    endif()
endif()

# that core's cost model (src/isa/x86/cost/<model>.lisp, cmake/costauto.cmake):
# the closest microarchitecture a model of the same core exists for; generic
# when none
include(${CMAKE_CURRENT_LIST_DIR}/costauto.cmake)
set(XSPE_HOST_MARCH "${xspe_hc_march}")
xspe_cost_cpu_for(XSPE_HOST_COST_CPU "${xspe_hc_march}")

# ---- the files: rewritten only when they change ----
set(XSPE_HOST_CPU_LISP ${XSPE_GEN_DIR}/hostcpu.lisp)
file(MAKE_DIRECTORY ${XSPE_GEN_DIR})
if(xspe_hc_features STREQUAL "all")
    set(feat_lisp ":all")
else()
    list(TRANSFORM xspe_hc_features PREPEND ":" OUTPUT_VARIABLE kw)
    list(JOIN kw " " feat_lisp)
    set(feat_lisp "(${feat_lisp})")
endif()
set(lisp ";;;; hostcpu.lisp - the building CPU (cmake/hostcpu.cmake). GENERATED at configure time.
(in-package :isa.x86)
(defmodel host :family x86 :isa x86 :role :host :vendor \"${xspe_hc_vendor}\"
  :cpu-family ${xspe_hc_family} :cpu-model ${xspe_hc_model}
  :march \"${xspe_hc_march}\" :source \"${XSPE_X86_FEATURES}\"
  :features ${feat_lisp})
")
string(TOUPPER "${XSPE_PREFIX}_X86_" cpre)
set(h "/* hostcpu.h - the building CPU's x86-64 features (cmake/hostcpu.cmake). GENERATED. */\n")
string(APPEND h "#ifndef ${cpre}HOSTCPU_H\n#define ${cpre}HOSTCPU_H\n")
foreach(f ${xspe_hc_features})
    string(TOUPPER "${f}" F)
    string(REPLACE "-" "_" F "${F}")
    string(APPEND h "#define ${cpre}HAS_${F} 1\n")
endforeach()
string(APPEND h "#endif\n")
foreach(pair "hostcpu.lisp;lisp" "hostcpu.h;h")
    list(GET pair 0 name)
    list(GET pair 1 var)
    set(old "")
    if(EXISTS ${XSPE_GEN_DIR}/${name})
        file(READ ${XSPE_GEN_DIR}/${name} old)
    endif()
    if(NOT old STREQUAL "${${var}}")
        file(WRITE ${XSPE_GEN_DIR}/${name} "${${var}}")
    endif()
endforeach()
list(LENGTH xspe_hc_features nfeat)
set(xspe_hc_cost ${XSPE_HOST_COST_CPU})
if(DEFINED XSPE_COST_CPU AND NOT XSPE_COST_CPU STREQUAL "auto")
    set(xspe_hc_cost "${XSPE_COST_CPU} (XSPE_COST_CPU)")
endif()
list(JOIN XSPE_NATIVE_CFLAGS " " xspe_hc_flags)
message(STATUS "Build CPU: ${xspe_hc_vendor} family ${xspe_hc_family} model ${xspe_hc_model}, ${xspe_hc_flags} is "
    "'${xspe_hc_march}', ${nfeat} x86 features (XSPE_X86_FEATURES=${XSPE_X86_FEATURES}), cost model ${xspe_hc_cost}")
