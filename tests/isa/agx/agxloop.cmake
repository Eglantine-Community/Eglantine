# SPDX-License-Identifier: GPL-3.0-or-later
# The loop through Mesa (src/isa/agx/README.md): a Vulkan program of our own (vkfill.c, vkfill.comp) on Mesa's Asahi
# driver, whose DRM requests drm-shim takes in the process and the xspe AGX guest answers (agxshim.c, the guest
# lowered by ctil). The words must all agree, and the guest must refuse nothing.
# cmake -DCTIL=... -DCC=... "-DINPUT=core;agx;shim.lisp" -DMESA_SRC=... -DMESA_BUILD=... -DT=<tests/isa/agx>
#       -DRT=<tools/ctil/resolute/common> -DOUT=<dir> -DGLSLANG=<glslangValidator> -DN=... -DMUL=... -DADD=...
#       [-DEXPECT_HASH=<8 hex digits>] -P agxloop.cmake
# It skips (exit 77, with the reason) when a tool is missing or the program cannot run with /dev/dri empty (a
# user and mount namespace, unshare -r -m): it never runs where the real nodes are.
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
function(skip why)
    message("skipped: ${why}")
    cmake_language(EXIT 77)
endfunction()
file(MAKE_DIRECTORY ${OUT})
if(NOT GLSLANG)
    skip("no glslangValidator to compile vkfill.comp")
endif()
find_program(UNSHARE unshare)
if(NOT UNSHARE)
    skip("no unshare: the loop runs only in a mount namespace with /dev/dri empty")
endif()
execute_process(COMMAND ${UNSHARE} -r -m sh -c "mount -t tmpfs none /dev/dri" RESULT_VARIABLE rc OUTPUT_QUIET ERROR_QUIET)
if(NOT rc EQUAL 0)
    skip("unshare -r -m cannot mount over /dev/dri here (user namespaces off?)")
endif()
set(icd ${MESA_BUILD}/src/asahi/vulkan/asahi_devenv_icd.x86_64.json)
if(NOT EXISTS ${icd} OR NOT EXISTS ${MESA_BUILD}/src/drm-shim/libdrm_shim.a)
    skip("${MESA_BUILD} has no Asahi Vulkan driver or no libdrm_shim.a (src/isa/agx/README.md)")
endif()
# the program
execute_process(COMMAND ${GLSLANG} -V ${T}/vkfill.comp -o ${OUT}/vkfill.spv RESULT_VARIABLE rc OUTPUT_VARIABLE o ERROR_VARIABLE e)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "glslangValidator failed: ${o}${e}")
endif()
execute_process(COMMAND ${CC} -std=c99 -O1 -Wall -Wextra ${T}/vkfill.c -o ${OUT}/vkfill -lvulkan RESULT_VARIABLE rc ERROR_VARIABLE e)
if(NOT rc EQUAL 0)
    skip("vkfill.c does not build here (no Vulkan headers or loader?): ${e}")
endif()
# the guest's C and the library
execute_process(COMMAND ${CTIL} --emit ${OUT}/agxguest.c ${ctil_cache_args} --prefix agxg -R agxshim ${INPUT} RESULT_VARIABLE rc ERROR_VARIABLE e)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${e}")
endif()
set(mesa_libs ${MESA_BUILD}/src/drm-shim/libdrm_shim.a ${MESA_BUILD}/src/util/libmesa_util.a
    ${MESA_BUILD}/src/util/libmesa_util_clflush.a ${MESA_BUILD}/src/util/libmesa_util_clflushopt.a
    ${MESA_BUILD}/src/util/libmesa_util_simd.a ${MESA_BUILD}/src/util/blake3/libblake3.a
    ${MESA_BUILD}/src/c11/impl/libmesa_util_c11.a)
execute_process(COMMAND ${CC_LAUNCHER} ${CC} -O2 -fPIC -std=c11 -D_GNU_SOURCE -DHAVE_PTHREAD -DHAVE_STRUCT_TIMESPEC -Wall -Wextra
        -Wno-unused-parameter -I${RT} -I${T} -I${MESA_SRC}/src -I${MESA_SRC}/include -I${MESA_BUILD}/src
        -I/usr/include/libdrm -c ${T}/agxshim.c -o ${OUT}/agxshim.o
    RESULT_VARIABLE rc ERROR_VARIABLE e)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "agxshim.c: ${e}")
endif()
execute_process(COMMAND ${CC_LAUNCHER} ${CC} -O2 -fPIC -std=c99 -ffp-contract=off -Wall -Wno-unused-variable -Wno-unused-label
        -Wno-unused-function -Wno-unused-but-set-variable -Wno-unused-parameter -I${RT} -I${T}
        -c ${OUT}/agxguest.c -o ${OUT}/agxguest.o
    RESULT_VARIABLE rc ERROR_VARIABLE e)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the guest's C: ${e}")
endif()
execute_process(COMMAND ${CC} -shared -fPIC -o ${OUT}/libagxshim.so ${OUT}/agxshim.o ${OUT}/agxguest.o -Wl,--no-undefined
        -Wl,--start-group ${mesa_libs} -ldrm -lz -pthread -lm -lzstd -Wl,--end-group
    RESULT_VARIABLE rc ERROR_VARIABLE e)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "linking libagxshim.so: ${e}")
endif()
# the run, /dev/dri empty, only the Asahi driver, no layers, no shader cache written
execute_process(COMMAND ${UNSHARE} -r -m sh -c "mount -t tmpfs none /dev/dri && exec env LD_PRELOAD=\"$0\" VK_DRIVER_FILES=\"$1\" VK_LOADER_LAYERS_DISABLE='*' MESA_SHADER_CACHE_DISABLE=true \"$2\" \"$3\" ${N} ${MUL} ${ADD}"
        ${OUT}/libagxshim.so ${icd} ${OUT}/vkfill ${OUT}/vkfill.spv
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
message("${o}${e}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "vkfill failed (${rc})")
endif()
if(NOT o MATCHES "vkfill: ${N} of ${N} words agree, hash ([0-9a-f]+)")
    message(FATAL_ERROR "not every word agrees")
endif()
set(hash ${CMAKE_MATCH_1})
if(NOT e MATCHES "agxshim: [0-9]+ submits, [1-9][0-9]* computes.* 0 refusals; 0 faults")
    message(FATAL_ERROR "the guest ran no compute, refused or faulted")
endif()
if(EXPECT_HASH AND NOT hash STREQUAL EXPECT_HASH)
    message(FATAL_ERROR "hash ${hash}, the evaluated guest's ${EXPECT_HASH}")
endif()
