# SPDX-License-Identifier: GPL-3.0-or-later
# xcc in Lisp against the C xcc (tools/xcc/src, README.md "xcc in Lisp"): -E of each tests/xcc/*.c for each
# target of TARGETS, the same output, messages and status of both.
# cmake -DXCC=... -DXCCL=... -DDIR=tests/xcc -DOUT=dir -DTARGETS=a;b -P lispcmp.cmake
file(MAKE_DIRECTORY ${OUT})
file(GLOB files ${DIR}/*.c)
set(bad 0)
set(n 0)
foreach(t ${TARGETS})
    foreach(f ${files})
        get_filename_component(b ${f} NAME_WE)
        execute_process(COMMAND ${XCC} -t ${t} -E ${f} OUTPUT_FILE ${OUT}/c.${t}.${b}.out
            ERROR_FILE ${OUT}/c.${t}.${b}.err RESULT_VARIABLE cs)
        execute_process(COMMAND ${XCCL} -t ${t} -E ${f} OUTPUT_FILE ${OUT}/l.${t}.${b}.out
            ERROR_FILE ${OUT}/l.${t}.${b}.err RESULT_VARIABLE ls)
        file(SHA256 ${OUT}/c.${t}.${b}.out co)
        file(SHA256 ${OUT}/l.${t}.${b}.out lo)
        file(SHA256 ${OUT}/c.${t}.${b}.err ce)
        file(SHA256 ${OUT}/l.${t}.${b}.err le)
        math(EXPR n "${n} + 1")
        if(NOT cs STREQUAL ls OR NOT co STREQUAL lo OR NOT ce STREQUAL le)
            message("differs: -t ${t} -E ${f} (status ${cs} and ${ls}; ${OUT}/c.${t}.${b}.* and l.${t}.${b}.*)")
            math(EXPR bad "${bad} + 1")
        endif()
    endforeach()
endforeach()
if(bad)
    message(FATAL_ERROR "${bad} of ${n} differ")
endif()
message("${n} the same")
