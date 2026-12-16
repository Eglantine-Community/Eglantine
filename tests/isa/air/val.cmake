# SPDX-License-Identifier: GPL-3.0-or-later
# Emit vertex, fragment ([[color(0)]]), and compute .metallib libraries from
# src/isa/air, validate offline with metal-readobj and llvm-dis, and run
# val_test.m on Apple Metal 4 hardware under strict MTL_DEBUG_LAYER=1.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/set-outdir.lisp "(setf (symbol-value (quote isa.air::*air-out-dir*)) \"${OUT}\")\n")

execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${LISP} ${OUT}/set-outdir.lisp ${EMIT}
    OUTPUT_VARIABLE emit_out ERROR_VARIABLE emit_err RESULT_VARIABLE emit_rc)
if(NOT emit_rc EQUAL 0)
    message(FATAL_ERROR "air emit failed (${emit_rc}): ${emit_err}\n${emit_out}")
endif()

foreach(mod vs fs cs)
    set(mlib "${OUT}/${mod}.metallib")
    if(NOT EXISTS "${mlib}")
        message(FATAL_ERROR "missing emitted metallib: ${mlib}")
    endif()
    if(READOBJ)
        execute_process(COMMAND ${READOBJ} --all "${mlib}"
            OUTPUT_VARIABLE ro_out ERROR_VARIABLE ro_err RESULT_VARIABLE ro_rc)
        if(NOT ro_rc EQUAL 0)
            message(FATAL_ERROR "metal-readobj rejected ${mlib} (${ro_rc}): ${ro_err}\n${ro_out}")
        endif()
    endif()
    if(LLVMDIS)
        # Extract wrapped 0x0B17C0DE bitcode module from MTLB ModuleListOffset (u64 at byte 72)
        file(READ "${mlib}" hdr_hex OFFSET 72 LIMIT 16 HEX)
        # Parse little-endian ModuleListOffset (bytes 0..7) and ModuleListSize (bytes 8..15)
        string(SUBSTRING "${hdr_hex}" 0 2 b0)
        string(SUBSTRING "${hdr_hex}" 2 2 b1)
        string(SUBSTRING "${hdr_hex}" 4 2 b2)
        string(SUBSTRING "${hdr_hex}" 6 2 b3)
        math(EXPR mod_off "0x${b3}${b2}${b1}${b0}")
        math(EXPR bc_hdr_off "${mod_off} + 8")
        file(READ "${mlib}" bc_hex OFFSET ${bc_hdr_off} LIMIT 8 HEX)
        string(SUBSTRING "${bc_hex}" 0 2 o0)
        string(SUBSTRING "${bc_hex}" 2 2 o1)
        string(SUBSTRING "${bc_hex}" 4 2 o2)
        string(SUBSTRING "${bc_hex}" 6 2 o3)
        string(SUBSTRING "${bc_hex}" 8 2 s0)
        string(SUBSTRING "${bc_hex}" 10 2 s1)
        string(SUBSTRING "${bc_hex}" 12 2 s2)
        string(SUBSTRING "${bc_hex}" 14 2 s3)
        math(EXPR bc_off "0x${o3}${o2}${o1}${o0}")
        math(EXPR bc_sz "0x${s3}${s2}${s1}${s0}")
        math(EXPR total_bc "${bc_off} + ${bc_sz}")
        file(READ "${mlib}" mod_bytes OFFSET ${mod_off} LIMIT ${total_bc} HEX)
        # Write raw wrapped bitcode via python3 or check directly with llvm-dis
        execute_process(COMMAND python3 -c
            "import sys,struct; d=open(sys.argv[1],'rb').read(); mo=struct.unpack('<Q',d[72:80])[0]; off,sz=struct.unpack('<II',d[mo+8:mo+16]); open(sys.argv[2],'wb').write(d[mo:mo+off+sz])"
            "${mlib}" "${OUT}/${mod}_inner.air"
            RESULT_VARIABLE py_rc)
        if(NOT py_rc EQUAL 0)
            message(FATAL_ERROR "extract inner bitcode failed for ${mlib}")
        endif()
        execute_process(COMMAND ${LLVMDIS} "${OUT}/${mod}_inner.air" -o "${OUT}/${mod}.ll"
            ERROR_VARIABLE dis_err RESULT_VARIABLE dis_rc)
        if(NOT dis_rc EQUAL 0)
            message(FATAL_ERROR "llvm-dis rejected ${mod}_inner.air (${dis_rc}): ${dis_err}")
        endif()
        file(READ "${OUT}/${mod}.ll" ll_txt)
        if(NOT ll_txt MATCHES "air\\.compile\\.fast_math_disable")
            message(FATAL_ERROR "${mod}.ll missing air.compile.fast_math_disable")
        endif()
        if(mod STREQUAL "vs" AND NOT ll_txt MATCHES "air\\.invariant")
            message(FATAL_ERROR "vs.ll missing air.invariant on position")
        endif()
        if(mod STREQUAL "fs" AND NOT ll_txt MATCHES "air\\.compile\\.framebuffer_fetch_enable")
            message(FATAL_ERROR "fs.ll missing air.compile.framebuffer_fetch_enable")
        endif()
    endif()
endforeach()

execute_process(COMMAND ${CC} -fno-objc-arc -Wall -Wextra -Werror
        ${TESTSRC} -framework Metal -framework Foundation -o ${OUT}/val_test
    ERROR_VARIABLE cc_err RESULT_VARIABLE cc_rc)
if(NOT cc_rc EQUAL 0)
    message(FATAL_ERROR "val_test compile failed: ${cc_err}")
endif()

execute_process(COMMAND ${CMAKE_COMMAND} -E env
        MTL_DEBUG_LAYER=1
        MTL_DEBUG_LAYER_ERROR_MODE=assert
        MTL_DEBUG_LAYER_WARNING_MODE=assert
        MTL_DEBUG_LAYER_VALIDATE_LOAD_ACTIONS=1
        MTL_DEBUG_LAYER_VALIDATE_STORE_ACTIONS=1
        ${OUT}/val_test ${OUT}
    OUTPUT_VARIABLE run_out ERROR_VARIABLE run_err RESULT_VARIABLE run_rc)
if(NOT run_rc EQUAL 0 OR NOT run_out MATCHES "air_val ok")
    message(FATAL_ERROR "val_test failed (${run_rc}): ${run_out}\n${run_err}")
endif()
