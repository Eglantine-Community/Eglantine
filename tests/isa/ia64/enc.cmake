# SPDX-License-Identifier: GPL-3.0-or-later
# The table against binutils' disassembler: one word per encoding of src/isa/ia64/gen/opcodes.lisp, its fields
# random (encgen.lisp), assembled as data by gas and read back by objdump -D; objdump must name each the
# encoding's mnemonic or one of its other spellings (encchk.lisp).
# -DAS= -DOBJDUMP= -DCTIL= "-DLISP=core;lib;ia64 files" -DSRC= -DOUT=
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../caches.cmake)
string(REPLACE "\\;" ";" LISP "${LISP}")
file(MAKE_DIRECTORY ${OUT})
function(run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "${ARGN}: ${rc}\n${out}${err}")
    endif()
endfunction()
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${LISP} ${SRC}/encgen.lisp ${SRC}/encasm.lisp
    OUTPUT_FILE ${OUT}/samples.s RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "encasm.lisp: ${rc}")
endif()
run(${AS} -o ${OUT}/samples.o ${OUT}/samples.s)
execute_process(COMMAND ${OBJDUMP} -D -j .data ${OUT}/samples.o OUTPUT_FILE ${OUT}/samples.dump RESULT_VARIABLE rc)
file(WRITE ${OUT}/paths.lisp "(in-package :isa.ia64)\n(defparameter *enc-dump* \"${OUT}/samples.dump\")\n")
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${LISP} ${SRC}/encgen.lisp ${OUT}/paths.lisp ${SRC}/encchk.lisp
    OUTPUT_VARIABLE got ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT got MATCHES "as objdump reads them, 0 not")
    message(FATAL_ERROR "the table and objdump differ:\n${got}${err}")
endif()
message("${got}")
