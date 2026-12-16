# SPDX-License-Identifier: GPL-3.0-or-later
# vulkan.cmake: the Vulkan of a kit for Android is the NDK's (cmake/androidapi.cmake, xspe_android_vulkan), in script
# mode on an NDK's sysroot laid out in OUT: the header folder and libvulkan.so of the API and the ABI, none below API
# 24, and none where the NDK has not got them; never the building system's /usr/include or libvulkan.so. Then the
# refusal of a kit whose GPU host needs Vulkan where the NDK has none (xspe_android_vulkan_refuse).
# cmake -DSRC=<source> -DOUT=<scratch> -P vulkan.cmake
cmake_minimum_required(VERSION 3.28)
include(${SRC}/cmake/androidapi.cmake)
set(ndk ${OUT}/ndk)
set(sr ${ndk}/toolchains/llvm/prebuilt/linux-x86_64/sysroot)
file(REMOVE_RECURSE ${OUT})
file(WRITE ${sr}/usr/include/vulkan/vulkan.h "")
file(WRITE ${sr}/usr/lib/aarch64-linux-android/33/libvulkan.so "")
file(WRITE ${sr}/usr/lib/arm-linux-androideabi/24/libvulkan.so "")
set(failed "")
# abi|api|the include folder (or empty)|the library (or empty)|a word of the error (or empty)
foreach(c "arm64-v8a|33|${sr}/usr/include|${sr}/usr/lib/aarch64-linux-android/33/libvulkan.so|"
        "armeabi-v7a|24|${sr}/usr/include|${sr}/usr/lib/arm-linux-androideabi/24/libvulkan.so|"
        "arm64-v8a|23|||from API 24" "x86_64|33|||has no")
    string(REPLACE "|" ";" f "${c}")
    list(GET f 0 abi)
    list(GET f 1 api)
    list(GET f 2 want_inc)
    list(GET f 3 want_lib)
    list(GET f 4 want_err)
    xspe_android_vulkan(${ndk} ${api} ${abi} inc lib err)
    if(NOT inc STREQUAL want_inc OR NOT lib STREQUAL want_lib OR (want_err STREQUAL "" AND NOT err STREQUAL "")
       OR (NOT want_err STREQUAL "" AND NOT err MATCHES "${want_err}"))
        string(APPEND failed "\n  ${abi} API ${api}: include '${inc}', library '${lib}', error '${err}'")
    endif()
endforeach()
# the configure's refusal (cmake/kit.cmake): a GPU host that draws through Vulkan where the NDK has none is refused,
# naming the API and the library; a GPU host without Vulkan, or the NDK's Vulkan, configures.
# gpu|needs vk|with vk|api|abi|a word of the refusal (or empty)
foreach(c "vk|ON|ON|23|arm64-v8a|API 23 has no libvulkan.so" "vk-rocm|ON|ON|23|arm64-v8a|from API 24"
        "vk|ON|ON|33|x86_64|has no vulkan/vulkan.h" "adreno|OFF|ON|23|arm64-v8a|" "sw|OFF|ON|23|arm64-v8a|"
        "vk|ON|OFF|23|arm64-v8a|" "vk|ON|ON|33|arm64-v8a|")
    string(REPLACE "|" ";" f "${c}")
    list(GET f 0 gpu)
    list(GET f 1 needs)
    list(GET f 2 with)
    list(GET f 3 api)
    list(GET f 4 abi)
    list(GET f 5 want)
    xspe_android_vulkan(${ndk} ${api} ${abi} inc lib why)
    if(inc STREQUAL "")
        set(inc XSPE_VULKAN_INCLUDE-NOTFOUND)
    endif()
    if(lib STREQUAL "")
        set(lib XSPE_VULKAN_LIB-NOTFOUND)
    endif()
    xspe_android_vulkan_refuse(${gpu} ${needs} ${with} ${api} "${inc}" "${lib}" "${why}" err)
    if((want STREQUAL "" AND NOT err STREQUAL "") OR (NOT want STREQUAL "" AND NOT err MATCHES "${want}")
       OR (NOT want STREQUAL "" AND NOT err MATCHES "XSPE_GPU=${gpu} "))
        string(APPEND failed "\n  XSPE_GPU=${gpu} at API ${api} (${abi}): refusal '${err}', want '${want}'")
    endif()
endforeach()
if(failed)
    message(FATAL_ERROR "android_vulkan:${failed}")
endif()
message(STATUS "android_vulkan: the NDK's header folder and libvulkan.so for each API and ABI, none below 24; "
    "a Vulkan GPU host without them refused, adreno and sw configured")
