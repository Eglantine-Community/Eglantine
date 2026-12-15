# SPDX-License-Identifier: GPL-3.0-or-later
# cmake_ctr_fontgen: tools/isagen/ctrfont.lisp, as cmake/ctr.cmake runs it (tools/isagen/buildgen.cmake), writes the
# bytes of a header's array, a NUL and a byte above 127 among them, and stops on a count other than the array's.
#   cmake -DSRC=<source tree> -DBIN=<scratch folder> -DCTIL=<ctil> -P tests/ctrfgen.cmake
cmake_minimum_required(VERSION 3.28)
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
file(REMOVE_RECURSE ${BIN})
file(MAKE_DIRECTORY ${BIN})
set(in ${SRC}/tools/isagen/core/package.lisp ${SRC}/tools/isagen/core/text.lisp ${SRC}/tools/isagen/core/scan.lisp
    ${SRC}/tools/isagen/ctrfont.lisp)
list(JOIN in "|" in)
function(run header out rc_var)
    file(WRITE ${BIN}/${header}.h "${ARGN}")
    execute_process(COMMAND ${CMAKE_COMMAND} "-DCTIL=${CTIL}" "-DINPUT=${in}" "-DSETS=in=${BIN}/${header}.h"
        -DOUT=${BIN}/${out} -P ${SRC}/tools/isagen/buildgen.cmake RESULT_VARIABLE rc ERROR_VARIABLE err)
    set(${rc_var} ${rc} PARENT_SCOPE)
endfunction()
run(good good.bin rc "unsigned char SHARED_FONT_DATA[] = {\n  0x28, 0x00, 0xff\n};\nunsigned int SHARED_FONT_DATA_len = 3;\n")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctrfont.lisp failed on a good header (${rc})")
endif()
file(READ ${BIN}/good.bin hex HEX)
if(NOT hex STREQUAL "2800ff")
    message(FATAL_ERROR "ctrfont.lisp wrote ${hex}, not 2800ff")
endif()
run(bad bad.bin rc "unsigned char SHARED_FONT_DATA[] = { 0x28, 0x00 };\nunsigned int SHARED_FONT_DATA_len = 3;\n")
if(rc EQUAL 0)
    message(FATAL_ERROR "ctrfont.lisp accepted 2 bytes for a count of 3")
endif()
message("PASS")
