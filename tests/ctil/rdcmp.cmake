# SPDX-License-Identifier: GPL-3.0-or-later
# ctil in Lisp (tools/ctil/src) against btil: for each file of FILES, what ctil MODE prints (--read: its
# forms or its read error; --eval: its output and its error) must be what the DRIVER file prints with ctil in
# Lisp, which ctil runs as the C of the engine ctilcore. With ECL, ECL runs the Lisp and must print the same.
# LISTVAR is the driver's variable of the files. START (with --eval) lists the files that ctil loads before
# each file (the prelude, the symbols' file), in the driver's *EV-START*.
# cmake -DCTIL=... [-DCTIL_OPTS=@file] [-DECL=...] [-DMODE=--read] [-DLISTVAR=*rd-files*] "-DENGINE=a.lisp;..."
#       "-DFILES=x.lisp;..." [-DPRELOAD=helpers.lisp] -DDRIVER=read.lisp -DOUT=dir -P rdcmp.cmake
cmake_minimum_required(VERSION 3.28)
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
if(NOT MODE)
    set(MODE --read)
endif()
# ctil's run cache after --eval (tests/caches.cmake); --read takes none
set(mode_args ${MODE})
if(MODE STREQUAL "--eval")
    list(APPEND mode_args ${ctil_cache_args})
endif()
if(NOT LISTVAR)
    set(LISTVAR *rd-files*)
endif()
if(CTIL_OPTS)
    set(opts ${CTIL_OPTS})
endif()
set(btil "")
set(list "(in-package :ctil)\n(setq ${LISTVAR} (list")
# an item of FILES may name several files joined by "+": one run loads them in order
foreach(f ${FILES})
    string(REPLACE "+" ";" fl "${f}")
    execute_process(COMMAND ${CTIL} ${opts} ${mode_args} ${fl} OUTPUT_VARIABLE o ERROR_VARIABLE e)
    xspe_runcache_quiet(e)
    string(APPEND btil "${o}${e}")
    string(APPEND list "\n \"${f}\"")
endforeach()
set(list "${list}))\n")
if(START)
    string(REPLACE "|" ";" START "${START}")
    string(APPEND list "(setq *ev-start* (list")
    foreach(f ${START})
        string(APPEND list " \"${f}\"")
    endforeach()
    string(APPEND list "))\n")
endif()
file(WRITE ${OUT}/rdfiles.lisp "${list}")
# the list is loaded after the package's file (the ENGINE's) and PRELOAD (a driver's helpers), before DRIVER
set(input ${ENGINE} ${PRELOAD} ${OUT}/rdfiles.lisp ${DRIVER})
execute_process(COMMAND ${CTIL} ${opts} --eval ${ctil_cache_args} ${input} OUTPUT_VARIABLE lisp ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --eval failed (${rc}): ${err}")
endif()
if(NOT lisp STREQUAL btil)
    file(WRITE ${OUT}/rdcmp.btil.got "${btil}")
    file(WRITE ${OUT}/rdcmp.lisp.got "${lisp}")
    message(FATAL_ERROR "ctil in Lisp prints otherwise than btil: diff -u ${OUT}/rdcmp.btil.got ${OUT}/rdcmp.lisp.got")
endif()
if(ECL)
    set(args)
    foreach(f ${input})
        list(APPEND args --load ${f})
    endforeach()
    execute_process(COMMAND ${ECL} --norc -q
            --eval "(setq *debugger-hook* (lambda (c h) (declare (ignore h)) (format *error-output* \"~A~%\" c) (ext:quit 1)))"
            ${args} --eval "(ext:quit 0)"
        OUTPUT_VARIABLE ecl ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "ecl failed (${rc}): ${err}")
    endif()
    if(NOT ecl STREQUAL btil)
        file(WRITE ${OUT}/rdcmp.btil.got "${btil}")
        file(WRITE ${OUT}/rdcmp.ecl.got "${ecl}")
        message(FATAL_ERROR "ECL's run of ctil in Lisp prints otherwise than btil: diff -u ${OUT}/rdcmp.btil.got ${OUT}/rdcmp.ecl.got")
    endif()
endif()
message(STATUS "PASS: the same for each file")
