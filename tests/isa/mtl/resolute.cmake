# SPDX-License-Identifier: GPL-3.0-or-later
# Compiles metal.h as pure C99, compiles metal.m and present.m with
# -fno-objc-arc -Wall -Wextra -Werror, runs the offscreen Metal 4 test under
# strict [MTLVAL] Tier 3 validation, and verifies KIT_MTL_CAPTURE .gputrace.
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../../prefix.cmake)
file(MAKE_DIRECTORY ${OUT})

file(WRITE ${OUT}/c99_check.c
    "#include \"metal.h\"\nint main(void) { return 0; }\n")
execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -Wall -Wextra -Werror ${cc_prefix}
        -c ${OUT}/c99_check.c -I${RT}/common -I${RT}/metal -o ${OUT}/c99_check.o
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "metal.h C99 check failed: ${err}")
endif()

foreach(src metal.m present.m)
    get_filename_component(name ${src} NAME_WE)
    execute_process(COMMAND ${CC} -x objective-c -fno-objc-arc -Wall -Wextra -Werror ${cc_prefix}
            -c ${RT}/metal/${src} -I${RT}/common -I${RT}/metal -o ${OUT}/${name}.o
        ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${src} MRC compile failed: ${err}")
    endif()
endforeach()

execute_process(COMMAND ${CC} -fno-objc-arc -Wall -Wextra -Werror ${cc_prefix}
        ${T}/resolute_test.m ${OUT}/metal.o ${OUT}/present.o
        -I${RT}/common -I${RT}/metal
        -framework Metal -framework QuartzCore -framework Foundation
        -o ${OUT}/resolute_test
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "resolute_test link failed: ${err}")
endif()

set(ppm_path ${OUT}/frame.ppm)
file(REMOVE ${ppm_path})
execute_process(COMMAND ${CMAKE_COMMAND} -E env
        MTL_DEBUG_LAYER=1
        MTL_DEBUG_LAYER_ERROR_MODE=assert
        MTL_DEBUG_LAYER_WARNING_MODE=assert
        MTL_DEBUG_LAYER_VALIDATE_LOAD_ACTIONS=1
        MTL_DEBUG_LAYER_VALIDATE_STORE_ACTIONS=1
        MTL_DEBUG_LAYER_VALIDATE_UNRETAINED_RESOURCES=4
        ${OUT}/resolute_test ${ppm_path}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT out MATCHES "mtl_resolute ok")
    message(FATAL_ERROR "resolute_test under MTL_DEBUG_LAYER failed (${rc}): ${out}\n${err}")
endif()

if(NOT EXISTS ${ppm_path})
    message(FATAL_ERROR "PPM dump missing: ${ppm_path}")
endif()
file(SIZE ${ppm_path} ppm_size)
if(ppm_size LESS 12299)
    message(FATAL_ERROR "PPM dump too small (${ppm_size} bytes)")
endif()
file(READ ${ppm_path} ppm_hdr LIMIT 12 HEX)
# "P6\n64 64\n255\n" in hex: 50360a36342036340a323535
if(NOT ppm_hdr STREQUAL "50360a36342036340a323535")
    message(FATAL_ERROR "unexpected PPM header: ${ppm_hdr}")
endif()

set(cap_path ${OUT}/capture.gputrace)
file(REMOVE_RECURSE ${cap_path})
execute_process(COMMAND ${CMAKE_COMMAND} -E env
        MTL_CAPTURE_ENABLED=1
        ${prefix_env}_MTL_CAPTURE=${cap_path}
        ${OUT}/resolute_test
    OUTPUT_VARIABLE cap_out ERROR_VARIABLE cap_err RESULT_VARIABLE cap_rc)
if(NOT cap_rc EQUAL 0 OR NOT cap_out MATCHES "mtl_resolute ok")
    message(FATAL_ERROR "resolute_test capture run failed (${cap_rc}): ${cap_out}\n${cap_err}")
endif()
if(NOT EXISTS ${cap_path})
    message(FATAL_ERROR "capture .gputrace not created at ${cap_path}")
endif()
file(GLOB cap_files "${cap_path}/*")
list(LENGTH cap_files cap_len)
if(cap_len EQUAL 0)
    message(FATAL_ERROR "capture .gputrace is empty at ${cap_path}")
endif()
