# SPDX-License-Identifier: GPL-3.0-or-later
# xcc where no system C compiler is (tools/xcc/README.md, "With no system C compiler"): a dist's folder (DIST, as
# tools/dist/dist.sh makes it) holds an xcc built with no XCC_LIBC_DIR and no XCC_CBCAOT (NODIRS), cbcaot, its runtime
# cbcaot_exe and xcc's C library in libc/. With a PATH that names no directory:
# - that xcc links tests/xcc/hello.c with the library and cbcaot beside it, and the program runs;
# - a C compiler's command line on Linux defines __linux__ and __unix__ (C3), and takes -fwrapv and
#   -fno-strict-overflow;
# - cmake/hostcpu.cmake with CMAKE_C_COMPILER_ID XCC (xcc --host-cpu) gives the vendor, family, model, features and
#   core that it gives with the build's C compiler (CC), which compiles and runs cmake/hostcpu.c.
# cmake -DNODIRS=... -DCBCAOT=... -DRUNTIME=<cbcaot_exe> -DCC=... -DSRC=<the source tree> -DOUT=dir -P nocc.cmake
set(t ${SRC}/tests/xcc)
set(dist ${OUT}/dist)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${dist}/libc)
foreach(pair "${NODIRS}|xcc" "${CBCAOT}|cbcaot" "${RUNTIME}|cbcaot_exe")
    string(REPLACE "|" ";" pair "${pair}")
    list(GET pair 0 from)
    list(GET pair 1 to)
    get_filename_component(name ${from} NAME)
    file(COPY ${from} DESTINATION ${OUT})
    file(RENAME ${OUT}/${name} ${dist}/${to})
endforeach()
file(GLOB libc ${SRC}/tools/xcc/libc/*.c)
file(COPY ${libc} DESTINATION ${dist}/libc)
set(bad)

execute_process(COMMAND ${CMAKE_COMMAND} -E env --unset=XCC_LIBC_DIR --unset=XCC_CBCAOT PATH=/nonexistent
    ${dist}/xcc -O2 -fwrapv -fno-strict-overflow -o ${OUT}/hello ${t}/hello.c
    OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc TIMEOUT 600)
if(NOT rc EQUAL 0)
    string(APPEND bad "the dist's xcc -o hello (${rc}):\n${o}${e}\n")
else()
    execute_process(COMMAND ${OUT}/hello one OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc TIMEOUT 60)
    if(NOT rc EQUAL 7 OR NOT o STREQUAL "hello from xcc, 1 argument\n")
        string(APPEND bad "hello (${rc}):\n${o}${e}\n")
    endif()
endif()

if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
    file(WRITE ${OUT}/os.c "linux=__linux__ unix=__unix__ elf=__ELF__\n")
    execute_process(COMMAND ${dist}/xcc -E ${OUT}/os.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0 OR NOT o MATCHES "linux=1 unix=1 elf=1")
        string(APPEND bad "-E of the system's macros (${rc}):\n${o}${e}\n")
    endif()
endif()

# hostcpu.cmake both ways, in script mode, into two folders
foreach(way XCC CC)
    set(PROJECT_BINARY_DIR ${OUT}/${way})
    set(XSPE_GEN_DIR ${OUT}/${way}/gen)
    set(XSPE_PREFIX kit)
    set(XSPE_X86_FEATURES native)
    set(XSPE_NATIVE_CFLAGS -march=native -mtune=native)
    file(MAKE_DIRECTORY ${OUT}/${way}/CMakeFiles)
    if(way STREQUAL "XCC")
        set(CMAKE_C_COMPILER ${dist}/xcc)
        set(CMAKE_C_COMPILER_ID XCC)
    else()
        set(CMAKE_C_COMPILER ${CC})
        set(CMAKE_C_COMPILER_ID GNU)
    endif()
    include(${SRC}/cmake/hostcpu.cmake)
    set(${way}_facts "${xspe_hc_vendor} ${xspe_hc_family} ${xspe_hc_model}")
    set(f ${xspe_hc_features})
    list(SORT f)
    set(${way}_features "${f}")
    set(${way}_cost ${XSPE_HOST_COST_CPU})
    unset(CMAKE_C_COMPILER)
endforeach()
if(NOT XCC_facts STREQUAL CC_facts OR NOT XCC_features STREQUAL CC_features)
    string(APPEND bad "xcc --host-cpu gave\n  ${XCC_facts}: ${XCC_features}\ncmake/hostcpu.c\n  ${CC_facts}: ${CC_features}\n")
endif()
# the core of -march=native, as xcc and the build's C compiler name it, may differ (xcc's cores are those a cost
# model exists for): their cost models may not
if(NOT XCC_cost STREQUAL CC_cost)
    string(APPEND bad "the cost model of -march=native: ${XCC_cost} with xcc, ${CC_cost} with ${CC}\n")
endif()

if(bad)
    message(FATAL_ERROR "${bad}")
endif()
