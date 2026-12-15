# SPDX-License-Identifier: GPL-3.0-or-later
# kit_runcache: the build's kit.c, which ctil made with its run cache (cmake/ctilcache.cmake: kept, or
# taken from a run another build kept), is byte for byte the kit.c ctil gives now without a cache.
# cmake -DCTIL=<ctil> -DKIT=<build>/kit.c "-DARGS=<ctil's arguments after --emit FILE>" -DWORKERS=<n>
#     -DOUT=<dir> -P kitcache.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} ${CTIL_OPTS} --workers ${WORKERS} --emit ${OUT}/kit.c ${ARGS}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit without a cache: exit ${rc}, stderr '${err}'")
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${KIT} ${OUT}/kit.c RESULT_VARIABLE rc)
file(SIZE ${KIT} kept)
file(SIZE ${OUT}/kit.c now)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "${KIT} (${kept} bytes, made with the run cache) is not ${OUT}/kit.c (${now} bytes, made "
        "now without one) byte for byte")
endif()
message("${KIT} is the kit.c ctil gives without a cache (${now} bytes)")
