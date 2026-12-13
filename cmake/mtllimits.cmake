# SPDX-License-Identifier: GPL-3.0-or-later
# The build's Metal limits (src/isa/mtl/limits.lisp).
# Resolved at configure time and folded into build-time constants:
#
#   XSPE_MTL_LIMITS  auto (the default): try device via mtldevice.m on Apple; fall back
#                    cleanly to spec without ending the build if absent or unsupported
#                    device: probe local Apple GPU XSPE_MTL_GPU via mtldevice.m (strict)
#                    spec:   pinned Metal Feature Set Tables [MTLFST] for XSPE_MTL_FAMILY
#   XSPE_MTL_FAMILY  minimum Apple GPU family (apple7..apple11; default apple7,
#                    the Metal 4 baseline [MTLFST] Footnote 1)
#   XSPE_MTL_GPU     Metal GPU index for device mode (0)
#
# Writes <build>/gen/mtllimits.lisp (XSPE_MTL_LIMITS_LISP),
# <build>/gen/mtllimits.h, <build>/gen/mtlformats.lisp (XSPE_MTL_FORMATS_LISP),
# and (in device mode) <build>/gen/mtlgpu.cmake.
include_guard(GLOBAL)

set(XSPE_MTL_FAMILY "apple7" CACHE STRING "the Metal Apple GPU family baseline (apple7..apple11)")
set_property(CACHE XSPE_MTL_FAMILY PROPERTY STRINGS apple7 apple8 apple9 apple10 apple11)
if(NOT XSPE_MTL_FAMILY MATCHES "^apple(7|8|9|10|11)$")
    message(FATAL_ERROR "XSPE_MTL_FAMILY=${XSPE_MTL_FAMILY}: Metal 4 requires apple7..apple11")
endif()
set(XSPE_MTL_GPU 0 CACHE STRING "the Metal GPU index a device build probes")

set(XSPE_GEN_DIR ${PROJECT_BINARY_DIR}/gen)
file(MAKE_DIRECTORY "${XSPE_GEN_DIR}")

set(xspe_mtldevice_bin "")
set(xspe_mtl_probe_ok FALSE)
if(APPLE)
    set(xspe_mtldevice_bin "${XSPE_GEN_DIR}/mtldevice")
    execute_process(
        COMMAND ${CMAKE_C_COMPILER} -x objective-c -fno-objc-arc -Wall -Wextra -Werror
            -framework Metal -framework Foundation
            ${CMAKE_CURRENT_LIST_DIR}/mtldevice.m -o "${xspe_mtldevice_bin}"
        RESULT_VARIABLE xspe_mtl_cc_rc OUTPUT_QUIET ERROR_VARIABLE xspe_mtl_cc_err)
    if(xspe_mtl_cc_rc EQUAL 0 AND EXISTS "${xspe_mtldevice_bin}")
        execute_process(COMMAND "${xspe_mtldevice_bin}" "${XSPE_MTL_GPU}"
            RESULT_VARIABLE xspe_mtl_probe_rc OUTPUT_VARIABLE xspe_mtl_probe_json ERROR_QUIET)
        if(xspe_mtl_probe_rc EQUAL 0 AND xspe_mtl_probe_json)
            string(JSON xspe_mtl_has4 ERROR_VARIABLE xspe_mtl_jerr GET "${xspe_mtl_probe_json}" supportsMetal4)
            if(NOT xspe_mtl_jerr AND (xspe_mtl_has4 STREQUAL "ON" OR xspe_mtl_has4 STREQUAL "true" OR xspe_mtl_has4 EQUAL 1))
                set(xspe_mtl_probe_ok TRUE)
            endif()
        endif()
    endif()
endif()

set(XSPE_MTL_LIMITS auto CACHE STRING
    "where Metal limits come from: auto (device when mtldevice probe succeeds, else spec), device or spec")
set_property(CACHE XSPE_MTL_LIMITS PROPERTY STRINGS auto device spec)
if(NOT XSPE_MTL_LIMITS MATCHES "^(auto|device|spec)$")
    message(FATAL_ERROR "XSPE_MTL_LIMITS=${XSPE_MTL_LIMITS}: auto, device or spec")
endif()
if(XSPE_MTL_LIMITS STREQUAL "device" AND NOT xspe_mtl_probe_ok)
    message(FATAL_ERROR "XSPE_MTL_LIMITS=device needs a Metal 4 Apple GPU and mtldevice probe (or -DXSPE_MTL_LIMITS=spec or auto)")
endif()

set(XSPE_MTL_LIMITS_LISP ${XSPE_GEN_DIR}/mtllimits.lisp)
set(XSPE_MTL_FORMATS_LISP ${XSPE_GEN_DIR}/mtlformats.lisp)
set(XSPE_MTL_LIMITS_IS ${XSPE_MTL_LIMITS})
if(XSPE_MTL_LIMITS STREQUAL "auto")
    if(xspe_mtl_probe_ok)
        set(xspe_mtl_try_args -DMODE=device
            -DSPEC=${PROJECT_SOURCE_DIR}/src/isa/mtl/gen/limits.lisp
            -DFORMATS=${PROJECT_SOURCE_DIR}/src/isa/mtl/gen/formats.lisp
            -DFAMILY=${XSPE_MTL_FAMILY} -DPREFIX=${XSPE_PREFIX} -DOUT=${XSPE_GEN_DIR}
            -DPROBE=${xspe_mtldevice_bin} -DGPU=${XSPE_MTL_GPU}
            -P ${CMAKE_CURRENT_LIST_DIR}/mtldevice.cmake)
        execute_process(COMMAND ${CMAKE_COMMAND} ${xspe_mtl_try_args}
            RESULT_VARIABLE xspe_mtl_try_rc ERROR_VARIABLE xspe_mtl_try_err)
        if(xspe_mtl_try_rc EQUAL 0)
            set(XSPE_MTL_LIMITS_IS device)
        else()
            string(STRIP "${xspe_mtl_try_err}" xspe_mtl_try_err)
            string(REPLACE "\n" " " xspe_mtl_try_err "${xspe_mtl_try_err}")
            set(XSPE_MTL_LIMITS_IS spec)
            message(STATUS "Metal limits: XSPE_MTL_LIMITS=auto falls back to spec (device probe failed: ${xspe_mtl_try_err})")
        endif()
    else()
        set(XSPE_MTL_LIMITS_IS spec)
    endif()
endif()
set(xspe_mtldevice_args -DMODE=${XSPE_MTL_LIMITS_IS}
    -DSPEC=${PROJECT_SOURCE_DIR}/src/isa/mtl/gen/limits.lisp
    -DFORMATS=${PROJECT_SOURCE_DIR}/src/isa/mtl/gen/formats.lisp
    -DFAMILY=${XSPE_MTL_FAMILY} -DPREFIX=${XSPE_PREFIX} -DOUT=${XSPE_GEN_DIR}
    -DPROBE=${xspe_mtldevice_bin} -DGPU=${XSPE_MTL_GPU}
    -P ${CMAKE_CURRENT_LIST_DIR}/mtldevice.cmake)

set(xspe_mtl_gpu_note "")
if(XSPE_MTL_LIMITS_IS STREQUAL "device")
    set(xspe_mtl_gpu_note ", GPU ${XSPE_MTL_GPU}")
endif()
if(NOT (XSPE_MTL_LIMITS STREQUAL "auto" AND XSPE_MTL_LIMITS_IS STREQUAL "device"))
    execute_process(COMMAND ${CMAKE_COMMAND} ${xspe_mtldevice_args} COMMAND_ERROR_IS_FATAL ANY)
endif()
if(XSPE_MTL_LIMITS STREQUAL "auto")
    message(STATUS "Metal limits: auto -> ${XSPE_MTL_LIMITS_IS} (Metal 4 ${XSPE_MTL_FAMILY}${xspe_mtl_gpu_note}), ${XSPE_MTL_LIMITS_LISP}")
else()
    message(STATUS "Metal limits: ${XSPE_MTL_LIMITS_IS} (Metal 4 ${XSPE_MTL_FAMILY}${xspe_mtl_gpu_note}), ${XSPE_MTL_LIMITS_LISP}")
endif()
add_custom_target(mtl_limits ALL COMMAND ${CMAKE_COMMAND} ${xspe_mtldevice_args}
    COMMENT "Metal limits (${XSPE_MTL_LIMITS_IS})" VERBATIM)

# xspe_mtl_pinned(VAR SOURCE): VAR is XSPE_MTL with the build's limits/formats
# replaced by SOURCE's (`spec` or a probed device JSON file), in
# <build>/gen/mtl-pinned-<name>/.
function(xspe_mtl_pinned var source)
    if(source STREQUAL "spec")
        set(dir ${XSPE_GEN_DIR}/mtl-pinned-spec)
        set(mode spec)
        set(json)
    else()
        if(NOT EXISTS "${source}")
            message(FATAL_ERROR "xspe_mtl_pinned: ${source} is not spec and does not exist")
        endif()
        get_filename_component(stem "${source}" NAME_WE)
        set(dir ${XSPE_GEN_DIR}/mtl-pinned-${stem})
        set(mode device)
        set(json -DJSON=${source})
    endif()
    execute_process(COMMAND ${CMAKE_COMMAND} -DMODE=${mode}
        -DSPEC=${PROJECT_SOURCE_DIR}/src/isa/mtl/gen/limits.lisp
        -DFORMATS=${PROJECT_SOURCE_DIR}/src/isa/mtl/gen/formats.lisp
        -DFAMILY=${XSPE_MTL_FAMILY} -DPREFIX=${XSPE_PREFIX} -DOUT=${dir} ${json}
        -P ${PROJECT_SOURCE_DIR}/cmake/mtldevice.cmake
        COMMAND_ERROR_IS_FATAL ANY)
    set(out)
    foreach(f ${XSPE_MTL})
        if(f STREQUAL XSPE_MTL_LIMITS_LISP)
            list(APPEND out ${dir}/mtllimits.lisp)
        elseif(f STREQUAL XSPE_MTL_FORMATS_LISP)
            list(APPEND out ${dir}/mtlformats.lisp)
        else()
            list(APPEND out ${f})
        endif()
    endforeach()
    set(${var} ${out} PARENT_SCOPE)
    set(cc ${CMAKE_C_COMPILER} ${XSPE_NATIVE_CFLAGS} -I${dir} -I${XSPE_GEN_DIR})
    string(REPLACE ";" "\\;" cc "${cc}")
    set(${var}_CC_ARG "-DCC=${cc}" PARENT_SCOPE)
endfunction()
