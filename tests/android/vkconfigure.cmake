# SPDX-License-Identifier: GPL-3.0-or-later
# vkconfigure.cmake: a kit for Android configured below API 24, where the NDK has no libvulkan (cmake/kit.cmake,
# cmake/gpuslots.cmake): XSPE_GPU=vk refused, naming the API and the library; adreno, sw and auto configured with both
# Vulkan entries NOTFOUND and no libvulkan.so of the building system's in build.ninja (a NOTFOUND entry made the finds
# take the building system's before). Then API 33 with vk: the NDK's.
# cmake -DSRC=<source> -DNDK=<an NDK r23 or later> -DOUT=<scratch> -DGEN=<generator> -DCC=<C compiler>
#       [-DCPM=<CPM_SOURCE_CACHE>] -P vkconfigure.cmake
cmake_minimum_required(VERSION 3.28)
foreach(v SRC NDK OUT GEN CC)
    if(NOT DEFINED ${v} OR "${${v}}" STREQUAL "")
        message(FATAL_ERROR "vkconfigure.cmake: -D${v}= is required")
    endif()
endforeach()
set(extra "")
if(DEFINED CPM AND NOT CPM STREQUAL "")
    list(APPEND extra -DCPM_SOURCE_CACHE=${CPM})
endif()
file(REMOVE_RECURSE ${OUT})
set(failed "")
# api|XSPE_GPU|a word of the refusal (or empty: it configures)
foreach(c "23|vk|API 23 has no" "23|adreno|" "23|sw|" "23|auto|" "33|vk|")
    string(REPLACE "|" ";" f "${c}")
    list(GET f 0 api)
    list(GET f 1 gpu)
    list(GET f 2 want)
    set(b ${OUT}/api${api}-${gpu})
    execute_process(COMMAND ${CMAKE_COMMAND} -S ${SRC} -B ${b} -G ${GEN} -DCMAKE_C_COMPILER=${CC} ${extra}
            -DXSPE_PLATFORM=android -DXSPE_ANDROID_NDK=${NDK} -DXSPE_ANDROID_API=${api} -DXSPE_MACHINE=n64
            -DXSPE_GPU=${gpu}
        RESULT_VARIABLE rc OUTPUT_VARIABLE o ERROR_VARIABLE o)
    string(REGEX REPLACE "[ \t\r\n]+" " " o1 "${o}")
    if(NOT want STREQUAL "")
        if(rc EQUAL 0 OR NOT o1 MATCHES "XSPE_GPU=${gpu} draws through Vulkan" OR NOT o1 MATCHES "${want}")
            string(APPEND failed "\n  API ${api} XSPE_GPU=${gpu}: exit ${rc}, not the refusal")
        endif()
        continue()
    endif()
    if(NOT rc EQUAL 0)
        string(APPEND failed "\n  API ${api} XSPE_GPU=${gpu}: exit ${rc}")
        continue()
    endif()
    file(STRINGS ${b}/CMakeCache.txt vk REGEX "^XSPE_VULKAN_(INCLUDE|LIB):")
    file(READ ${b}/build.ninja ninja)
    string(REGEX MATCHALL "[^ \t\n\"]*libvulkan\\.so" libs "${ninja}")
    foreach(l IN LISTS vk libs)
        if(api LESS 24 AND NOT l MATCHES "NOTFOUND$")
            string(APPEND failed "\n  API ${api} XSPE_GPU=${gpu}: ${l}, where the NDK has none")
        elseif(NOT api LESS 24 AND NOT l MATCHES "^(XSPE_VULKAN_[A-Z]+:[A-Z]+=)?${NDK}/")
            string(APPEND failed "\n  API ${api} XSPE_GPU=${gpu}: ${l}, not the NDK's")
        endif()
    endforeach()
endforeach()
if(failed)
    message(FATAL_ERROR "android_vulkan_configure:${failed}")
endif()
message(STATUS "android_vulkan_configure: below API 24 vk refused, adreno, sw and auto with no Vulkan of the "
    "building system's; API 33 the NDK's")
