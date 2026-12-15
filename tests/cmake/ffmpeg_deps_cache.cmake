# SPDX-License-Identifier: GPL-3.0-or-later
# cmake_ffmpeg_deps_cache: cmake/ffmpeg.cmake and tests/media/tests.cmake configure and generate cleanly both on a
# XSPE_DEPS_CACHE miss (ffmpeg_build exists and media_nvdec_vp9 depends on it) and on a hit (no ffmpeg_build target,
# FFmpeg::avcodec/swscale/avutil and media_nvdec_vp9 resolve to the cached prefix, and FFmpeg_SOURCE_DIR stays valid).
#   cmake -DSRC=<source tree> -DBIN=<scratch dir> -DCC=<c compiler> -DGEN=<generator> -P ffmpeg_deps_cache.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE "${BIN}")
file(MAKE_DIRECTORY "${BIN}")

set(fake_ff_src "${BIN}/ffmpeg-src")
file(MAKE_DIRECTORY "${fake_ff_src}/libavcodec")
file(WRITE "${fake_ff_src}/.cpm_patch_key" "test-patch-key\n")
file(WRITE "${fake_ff_src}/libavcodec/vp9.c" "/* stub */\n")

set(proj "${BIN}/proj")
file(MAKE_DIRECTORY "${proj}")
file(WRITE "${proj}/CMakeLists.txt" [=[cmake_minimum_required(VERSION 3.28)
project(ffmpeg_deps_cache LANGUAGES C)
enable_testing()
set(PROJECT_SOURCE_DIR "${XSPE_SRC}")
set(XSPE_PREFIX kit)
set(XSPE_I915_MODEL cfl)
set(XSPE_CORE "")
set(XSPE_ISEL_GRV "")
set(XSPE_ISEL_HOSTISA "")
set(XSPE_MEDIA_HOST ffmpeg)
add_executable(ctil IMPORTED)
set_target_properties(ctil PROPERTIES IMPORTED_LOCATION "${CMAKE_COMMAND}")
function(xspe_eval_test name)
endfunction()
include("${XSPE_SRC}/cmake/ffmpeg.cmake")
include("${XSPE_SRC}/tests/media/tests.cmake")
if(TARGET ffmpeg_build)
    set(has_ffmpeg_build TRUE)
else()
    set(has_ffmpeg_build FALSE)
endif()
if(TARGET FFmpeg::avcodec)
    set(has_avcodec TRUE)
else()
    set(has_avcodec FALSE)
endif()
if(TARGET media_nvdec_vp9)
    set(has_nvdec TRUE)
    get_target_property(nvdec_deps media_nvdec_vp9 MANUALLY_ADDED_DEPENDENCIES)
    get_target_property(nvdec_inc media_nvdec_vp9 INCLUDE_DIRECTORIES)
else()
    set(has_nvdec FALSE)
    set(nvdec_deps "")
    set(nvdec_inc "")
endif()
get_target_property(bench_inc media_bench INCLUDE_DIRECTORIES)
get_target_property(avutil_inc FFmpeg::avutil INTERFACE_INCLUDE_DIRECTORIES)
get_target_property(avcodec_loc FFmpeg::avcodec IMPORTED_LOCATION)
message(STATUS "PROBE cache_found=${xspe_ffmpeg_cache_FOUND} cache_dir=${xspe_ffmpeg_cache_DIR} has_ffmpeg_build=${has_ffmpeg_build} has_avcodec=${has_avcodec} has_nvdec=${has_nvdec}")
message(STATUS "PROBE nvdec_deps=${nvdec_deps}")
message(STATUS "PROBE nvdec_inc=${nvdec_inc}")
message(STATUS "PROBE bench_inc=${bench_inc}")
message(STATUS "PROBE avutil_inc=${avutil_inc}")
message(STATUS "PROBE avcodec_loc=${avcodec_loc}")
]=])

set(cache_dir "${BIN}/deps-cache")
file(MAKE_DIRECTORY "${cache_dir}")

set(common_args
    "-G" "${GEN}"
    "-DCMAKE_C_COMPILER=${CC}"
    "-DXSPE_SRC=${SRC}"
    "-DFFmpeg_SOURCE_DIR=${fake_ff_src}"
    "-DXSPE_DEPS_CACHE=${cache_dir}"
    "-DXSPE_FFMPEG_SH=${CMAKE_COMMAND}"
    "-DXSPE_FFMPEG_MAKE=${CMAKE_COMMAND}"
    "-DXSPE_FFMPEG_ASM=OFF")

# 1. Cache miss: ffmpeg_build exists and media_nvdec_vp9 depends on it
set(miss_dir "${BIN}/miss")
execute_process(COMMAND ${CMAKE_COMMAND} -S "${proj}" -B "${miss_dir}" ${common_args}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
set(miss_log "${out}${err}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "cache miss configure/generate failed (${rc}):\n${miss_log}")
endif()
if(NOT miss_log MATCHES "PROBE cache_found=FALSE[^\n]*has_ffmpeg_build=TRUE has_avcodec=TRUE has_nvdec=TRUE")
    message(FATAL_ERROR "cache miss did not report expected targets:\n${miss_log}")
endif()
if(NOT miss_log MATCHES "PROBE nvdec_deps=[^\n]*ffmpeg_build")
    message(FATAL_ERROR "cache miss media_nvdec_vp9 missing ffmpeg_build dependency:\n${miss_log}")
endif()

# 2. Populate synthetic cached FFmpeg prefix matching the computed deps-cache key
file(READ "${miss_dir}/xspe-deps/ffmpeg.dir" ff_subdir)
string(STRIP "${ff_subdir}" ff_subdir)
set(cached_prefix "${cache_dir}/${ff_subdir}")
file(MAKE_DIRECTORY "${cached_prefix}/include/libavcodec" "${cached_prefix}/lib" "${cached_prefix}/private")
file(WRITE "${cached_prefix}/include/libavcodec/avcodec.h" "/* stub */\n")
file(WRITE "${cached_prefix}/lib/libavcodec.a" "")
file(WRITE "${cached_prefix}/lib/libswscale.a" "")
file(WRITE "${cached_prefix}/lib/libavutil.a" "")
file(WRITE "${cached_prefix}/private/config.h" "/* stub */\n")
file(WRITE "${cached_prefix}/private/config_components.h" "/* stub */\n")
file(COPY_FILE "${miss_dir}/xspe-deps/ffmpeg.key" "${cached_prefix}/xspe-complete")

# 3. Cache hit: ffmpeg_build is NOT created, configure+generate must succeed, and targets point to cached_prefix
set(hit_dir "${BIN}/hit")
execute_process(COMMAND ${CMAKE_COMMAND} -S "${proj}" -B "${hit_dir}" ${common_args}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
set(hit_log "${out}${err}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "cache hit configure/generate failed (${rc}):\n${hit_log}")
endif()
if(NOT hit_log MATCHES "PROBE cache_found=TRUE[^\n]*has_ffmpeg_build=FALSE has_avcodec=TRUE has_nvdec=TRUE")
    message(FATAL_ERROR "cache hit did not report expected targets:\n${hit_log}")
endif()
if(hit_log MATCHES "PROBE nvdec_deps=[^\n]*ffmpeg_build")
    message(FATAL_ERROR "cache hit media_nvdec_vp9 unexpectedly depends on ffmpeg_build:\n${hit_log}")
endif()
cmake_path(SET expected_priv NORMALIZE "${cached_prefix}/private")
cmake_path(SET expected_src NORMALIZE "${fake_ff_src}")
cmake_path(SET expected_inc NORMALIZE "${cached_prefix}/include")
cmake_path(SET expected_lib NORMALIZE "${cached_prefix}/lib/libavcodec.a")
foreach(check
        "nvdec_inc|${expected_priv}"
        "nvdec_inc|${expected_src}"
        "bench_inc|${expected_src}"
        "avutil_inc|${expected_inc}"
        "avcodec_loc|${expected_lib}")
    string(REPLACE "|" ";" pair "${check}")
    list(GET pair 0 key)
    list(GET pair 1 want)
    string(REGEX MATCH "PROBE ${key}=[^\n]*" line "${hit_log}")
    string(FIND "${line}" "${want}" pos)
    if(pos EQUAL -1)
        message(FATAL_ERROR "cache hit ${key} missing ${want} (line: ${line})\n${hit_log}")
    endif()
endforeach()
message(STATUS "cmake_ffmpeg_deps_cache: miss and hit configure+generate passed")
