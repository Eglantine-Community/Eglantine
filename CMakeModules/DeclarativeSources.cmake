# SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
# SPDX-License-Identifier: GPL-3.0-or-later

find_package(Python3 3.9 REQUIRED COMPONENTS Interpreter)

set(DECLARATIVE_GENERATED_DIR "${PROJECT_BINARY_DIR}/generated")
set(DECLARATIVE_CODEGEN_DIR "${PROJECT_SOURCE_DIR}/tools/codegen")

function(generate_declarative)
    execute_process(
        COMMAND "${Python3_EXECUTABLE}" -I ${ARGN}
        COMMAND_ERROR_IS_FATAL ANY)
endfunction()

function(generate_settings source output)
    generate_declarative("${DECLARATIVE_CODEGEN_DIR}/settings.py"
        "${PROJECT_SOURCE_DIR}/${source}" "${DECLARATIVE_GENERATED_DIR}/${output}" ${ARGN})
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
        "${PROJECT_SOURCE_DIR}/${source}")
endfunction()

file(GLOB declarative_codegen CONFIGURE_DEPENDS "${DECLARATIVE_CODEGEN_DIR}/*.py")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    ${declarative_codegen})

generate_settings(src/common/settings.lisp common/settings_values.inc
    --declarations "${DECLARATIVE_GENERATED_DIR}/common")
generate_settings(src/qt_common/config/uisettings.lisp qt_common/config/uisettings_values.inc)
generate_settings(src/android/app/src/main/jni/android_settings.lisp android_settings_values.inc)

AddJsonPackage(NAME xspe DOWNLOAD_ONLY)
generate_declarative("${DECLARATIVE_CODEGEN_DIR}/ipc.py"
    --xspe "${xspe_SOURCE_DIR}"
    --output "${DECLARATIVE_GENERATED_DIR}/core/hle/service/xspe")

file(GLOB_RECURSE declarative_services CONFIGURE_DEPENDS
    "${PROJECT_SOURCE_DIR}/src/core/hle/service/*.lisp")
generate_declarative("${DECLARATIVE_CODEGEN_DIR}/ctors.py"
    --root "${PROJECT_SOURCE_DIR}/src"
    --output "${DECLARATIVE_GENERATED_DIR}"
    ${declarative_services})
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    ${declarative_services})

generate_declarative("${DECLARATIVE_CODEGEN_DIR}/svc.py"
    --table "${xspe_SOURCE_DIR}/src/os/horizon/gen/svc.lisp"
    --output "${DECLARATIVE_GENERATED_DIR}/core/hle/kernel")

foreach(declarations IN ITEMS types version)
    generate_declarative("${DECLARATIVE_CODEGEN_DIR}/hos.py"
        --input "${xspe_SOURCE_DIR}/src/os/horizon/kernel/${declarations}.lisp"
        --output "${DECLARATIVE_GENERATED_DIR}/core/hle/kernel/svc_${declarations}.inc")
endforeach()

generate_declarative("${DECLARATIVE_CODEGEN_DIR}/hos.py"
    --input "${xspe_SOURCE_DIR}/src/os/horizon/kernel/results.lisp"
    --output "${DECLARATIVE_GENERATED_DIR}/core/hle/results")

generate_declarative("${DECLARATIVE_CODEGEN_DIR}/vulkan.py"
    --xspe "${xspe_SOURCE_DIR}"
    --output "${DECLARATIVE_GENERATED_DIR}")

generate_declarative("${DECLARATIVE_CODEGEN_DIR}/nvn.py"
    --xspe "${xspe_SOURCE_DIR}"
    --functions "${PROJECT_SOURCE_DIR}/src/video_core/nvn/nvn_functions.inc"
    --output "${DECLARATIVE_GENERATED_DIR}/video_core/nvn")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${PROJECT_SOURCE_DIR}/src/video_core/nvn/nvn_functions.inc")

set(ctil_build "${PROJECT_BINARY_DIR}/ctil")
execute_process(
    COMMAND "${CMAKE_COMMAND}" -S "${xspe_SOURCE_DIR}/tools/ctil/host" -B "${ctil_build}"
    OUTPUT_QUIET
    COMMAND_ERROR_IS_FATAL ANY)
execute_process(
    COMMAND "${CMAKE_COMMAND}" --build "${ctil_build}" --config RelWithDebInfo --target ctil1
    OUTPUT_QUIET
    COMMAND_ERROR_IS_FATAL ANY)
file(GLOB_RECURSE ctil_programs "${ctil_build}/ctil/ctil1" "${ctil_build}/ctil/ctil1.exe")
list(GET ctil_programs 0 ctil_program)

function(generate_xspe_engine engine prefix entries output)
    generate_declarative("${DECLARATIVE_CODEGEN_DIR}/ctil.py"
        --ctil "${ctil_program}"
        --xspe "${xspe_SOURCE_DIR}"
        --engine ${engine}
        --prefix ${prefix}
        --entries "${PROJECT_SOURCE_DIR}/${entries}"
        --output "${DECLARATIVE_GENERATED_DIR}/${output}"
        ${ARGN})
    set_property(DIRECTORY "${PROJECT_SOURCE_DIR}" APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
        "${PROJECT_SOURCE_DIR}/${entries}")
endfunction()

generate_xspe_engine(texfmt xspe src/video_core/textures/texfmt.lisp video_core/textures/xspe_texfmt.c
    --source lib/texfmt/bc.lisp
    --source lib/texfmt/astc.lisp)
generate_xspe_engine(nvdec xspe_nvdec src/video_core/host1x/codecs/nvdec.lisp video_core/host1x/codecs/xspe_nvdec.c
    --extract os/horizon/service/nvdrv.lisp
        *nvdec-hdr-buf* *nvdec-rbsp* *nvdec-zig4* *nvdec-zig8*
        nvdec-bw-bit nvdec-bw-bits nvdec-bw-ue nvdec-bw-se nvdec-bw-end nvdec-bw-scaling-list
        nvdec-h264-nal-unit nvdec-h264-compose-ps nvdec-vp8-header)

generate_xspe_engine(audio xspe_audio src/audio_core/renderer/dsp/dsp.lisp audio_core/renderer/dsp/xspe_dsp.c
    --source "${PROJECT_SOURCE_DIR}/src/audio_core/renderer/dsp/dsp_state.lisp"
    --extract os/horizon/service/audrdsp.lisp
        ard-bessel-i0 ard-define-luts ard-tap ard-resample ard-adpcm)
set_property(DIRECTORY "${PROJECT_SOURCE_DIR}" APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${PROJECT_SOURCE_DIR}/src/audio_core/renderer/dsp/dsp_state.lisp")

include_directories("${DECLARATIVE_GENERATED_DIR}")
