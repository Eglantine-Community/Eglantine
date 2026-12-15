# SPDX-License-Identifier: GPL-3.0-or-later
# XSPE_TOOLS_CC (cmake/kitcc.cmake): each of TOOLS was made the way CC (cc or xcc) says. A tool xcc made through
# cbcaot carries the runtime its object links with, whose step is aot_rec_step; the build's C compiler's never
# does. Each tool made the other way is named, with what nm found.
# cmake -DNM=... -DCC=cc|xcc "-DTOOLS=a;b" -P toolscc_built.cmake
cmake_minimum_required(VERSION 3.28)
set(wrong "")
foreach(t ${TOOLS})
    execute_process(COMMAND ${NM} --defined-only ${t} OUTPUT_VARIABLE syms ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${NM} --defined-only ${t} ended with ${rc}:\n${err}")
    endif()
    if(syms MATCHES "[ \t]T aot_rec_step\n")
        set(by xcc)
    else()
        set(by cc)
    endif()
    if(NOT by STREQUAL CC)
        string(APPEND wrong "\n  ${t}: made by ${by} (aot_rec_step ")
        if(by STREQUAL "xcc")
            string(APPEND wrong "defined)")
        else()
            string(APPEND wrong "not defined)")
        endif()
    endif()
endforeach()
if(NOT wrong STREQUAL "")
    message(FATAL_ERROR "XSPE_TOOLS_CC=${CC}, but these tools were made otherwise:${wrong}")
endif()
