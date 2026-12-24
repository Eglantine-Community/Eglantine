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
        "${PROJECT_SOURCE_DIR}/${source}" "${DECLARATIVE_GENERATED_DIR}/${output}")
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
        "${PROJECT_SOURCE_DIR}/${source}")
endfunction()

file(GLOB declarative_codegen CONFIGURE_DEPENDS "${DECLARATIVE_CODEGEN_DIR}/*.py")
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    ${declarative_codegen})

generate_settings(src/common/settings.lisp common/settings_values.inc)
generate_settings(src/qt_common/config/uisettings.lisp qt_common/config/uisettings_values.inc)
generate_settings(src/android/app/src/main/jni/android_settings.lisp android_settings_values.inc)

include_directories("${DECLARATIVE_GENERATED_DIR}")
