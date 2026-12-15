# SPDX-License-Identifier: GPL-3.0-or-later
# An option that the build's mode needs (src/run/machine.lisp, "The options a mode needs"; needs.lisp is the
# machine, built as lle): a run without it is refused in one line on stderr with exit status 2, before the
# machine boots; with it the machine boots; an option that only another mode needs stays optional; --help
# still works without it.
# cmake -DCTIL=... -DCC=... -DRT=<resolute dir> -DVKINC=... -DVKLIB=... -DINPUT="files" -DOUT=dir -P needs.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/needs.c -R unix,vulkan ${ctil_prefix} ${INPUT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
set(flags -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label -Wno-unused-parameter
    -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix})
execute_process(COMMAND ${CC} ${flags} -I${RT}/common -I${RT}/unix -I${RT}/vulkan -I${VKINC}
        ${OUT}/needs.c ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c ${RT}/vulkan/vulkan.c ${RT}/vulkan/present.c ${VKLIB} -lm -pthread
        -o ${OUT}/needs
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the binary failed: ${err}")
endif()
set(failed "")

# no --rom: refused, named with what it is and the mode, and nothing booted
execute_process(COMMAND ${OUT}/needs --no-gpu --frames 1 image
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
set(want "kit: --rom FILE is needed in this build's mode, lle: a ROM image, needed in lle; kit --help lists the options\n")
if(NOT rc EQUAL 2 OR NOT out STREQUAL "" OR NOT err STREQUAL "${want}")
    string(APPEND failed "\n  no --rom: exit ${rc} (wanted 2), stdout [${out}] (wanted none), stderr [${err}], wanted [${want}]")
endif()
message("no --rom: ${err}")

# --rom given, --keys not (mle's only): the machine boots
execute_process(COMMAND ${OUT}/needs --no-gpu --frames 1 --rom r.bin image
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
if(NOT rc EQUAL 0 OR NOT out MATCHES "boot: rom [0-9]+ keys 0\n")
    string(APPEND failed "\n  --rom r.bin: exit ${rc}, stderr [${err}]:\n${out}")
endif()

# --help needs no --rom
execute_process(COMMAND ${OUT}/needs --help
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
if(NOT rc EQUAL 0 OR NOT out MATCHES "\n  --rom FILE +a ROM image, needed in lle\n")
    string(APPEND failed "\n  --help: exit ${rc}, stderr [${err}]:\n${out}")
endif()

if(failed)
    message(FATAL_ERROR "the options a mode needs:${failed}")
endif()
message("the options a mode needs: refused without --rom, boots with it, --keys optional, --help without it")
