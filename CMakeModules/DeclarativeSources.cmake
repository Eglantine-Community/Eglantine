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

include_directories("${DECLARATIVE_GENERATED_DIR}")
