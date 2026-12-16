# SPDX-License-Identifier: GPL-3.0-or-later
# Lower a description with ctil --emit -R dos, make it a program for the loader XSPE.COM
# (tools/dosload/dosprog.cmake), run it in 86Box under FreeDOS (tools/dosload/dos86.py), and compare
# what it wrote to port 0xE9 (its console) with the golden file EXPECTED (-DACCEPT=ON writes it;
# tests/goldcmp.cmake). The loader's report lines ("xspe-dos: ...") and 86Box's exit line are not
# compared; the exit status must be STATUS (default 0).
# cmake -DCTIL=... -DCC=... -DLLD=... -DLIBDIR=... -DRT=<resolute dir> -DLOADER=XSPE.COM
#       -DDOS86=dos86.py -DPYTHON=... -DBOX=86Box -DROMS=<86Box roms> -DFREEDOS=<FD14-LiteUSB.zip>
#       -DCACHE=<disk folder> -DOUT=<dir> -DNAME=... -DINPUT="a;b" -DEXPECTED=<golden>
#       [-DARGS="a;b"] [-DDATA="file;..."] [-DENVS="NAME=V;..."] [-DSTATUS=n] [-DTIMEOUT=s] [-DVOODOO=ON] [-DSOUND=card] [-DREGIONS=mask]
#       [-DAUDIO=pcm|sb|gus|opl2|opl3|speaker|none] [-DKEYS_AFTER=text -DKEYS=code,...] [-DINPUT_HOST=dos|none]
#       [-DCFLAGS="-Dx;..."] [-DGFX=card] [-DSHOT_AFTER=text -DCHECK="command;..."]
#       -P doscmp.cmake
# (AUDIO: the program's XSPE_AUDIO_HOST, its resolute's audio files: tools/dosload/dosprog.cmake dos_audio; VOODOO=ON: the machine has a Voodoo2; SOUND: 86Box's sound card, muted; REGIONS: guest memory as 256 MiB
# regions, CTIL_MEM_REGIONS, in place of the 1 GiB window; KEYS_AFTER and KEYS: keys typed once the console
# has the text, dos86.py --keys-after; INPUT_HOST none: the program built with CTIL_INPUT_NONE; CFLAGS: the program's
# own defines (CTIL_DOS_VBE, a machine's screens); GFX: 86Box's video card, dos86.py --gfx; SHOT_AFTER: the display
# written to <OUT>/<NAME>.run/shot.png once the console has the text; CHECK: a command run after the golden
# comparison, with that PNG and the console as its last two arguments, which must end with 0)
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/caches.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/prefix.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/goldcmp.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../tools/dosload/dosprog.cmake)
file(MAKE_DIRECTORY ${OUT})
if(NOT STATUS)
    set(STATUS 0)
endif()
if(NOT TIMEOUT)
    set(TIMEOUT 900)
endif()
execute_process(COMMAND ${CTIL} --emit ${OUT}/${NAME}.c ${ctil_cache_args} -R dos ${ctil_prefix} ${INPUT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
if(REGIONS)
    set(dos_mem -DCTIL_MEM_REGIONS=${REGIONS})
else()
    set(dos_mem -DCTIL_MEM_WINDOW=0x40000000u)
endif()
set(DOS_AUDIO "${AUDIO}")
if(INPUT_HOST STREQUAL "none")
    list(APPEND dos_mem -DCTIL_INPUT_NONE)
endif()
list(APPEND dos_mem ${CFLAGS})
dos_program(${OUT}/${NAME}.elf ${CC} ${LLD} ${RT} ${LIBDIR} ${cc_prefix} ${dos_mem}
    -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label -Wno-unused-parameter -Wno-unused-function
    -Wno-unused-but-set-variable -- ${OUT}/${NAME}.c)
set(run_args)
foreach(d ${DATA})
    list(APPEND run_args --data ${d})
endforeach()
if(VOODOO)
    list(APPEND run_args --voodoo)
endif()
if(SOUND)
    list(APPEND run_args --sound ${SOUND})
endif()
foreach(e ${ENVS})
    list(APPEND run_args --env ${e})
endforeach()
if(KEYS_AFTER)
    list(APPEND run_args --keys-after ${KEYS_AFTER} --keys ${KEYS})
endif()
if(GFX)
    list(APPEND run_args --gfx ${GFX})
endif()
if(SHOT_AFTER)
    file(REMOVE ${OUT}/${NAME}.run/shot.png)
    list(APPEND run_args --shot-after ${SHOT_AFTER} --shot ${OUT}/${NAME}.run/shot.png)
endif()
execute_process(COMMAND ${CMAKE_COMMAND} -E env XSPE_86BOX=${BOX} XSPE_86BOX_ROMS=${ROMS} FREEDOS_ZIP=${FREEDOS}
        XSPE_DOS_CACHE=${CACHE}
        ${PYTHON} ${DOS86} --out ${OUT}/${NAME}.run --loader ${LOADER} --prog ${OUT}/${NAME}.elf
        --timeout ${TIMEOUT} ${run_args} -- ${ARGS}
    OUTPUT_VARIABLE run_out ERROR_VARIABLE run_err RESULT_VARIABLE rc)
if(NOT EXISTS ${OUT}/${NAME}.run/con.txt)
    message(FATAL_ERROR "86Box left no console (${rc}): ${run_out}${run_err}")
endif()
file(READ ${OUT}/${NAME}.run/con.txt con)
string(REPLACE "\r" "" con "${con}")
string(REGEX REPLACE "(^|\n)xspe-dos: [^\n]*" "" con "${con}")
string(REGEX REPLACE "\n*\\[86Box: exit [0-9]+ at port 0xEA\\]\n*$" "\n" con "${con}")
string(REGEX REPLACE "^\n+" "" con "${con}")
string(REGEX REPLACE "\n\n+$" "\n" con "${con}")
if(NOT rc EQUAL STATUS)
    message(FATAL_ERROR "the DOS program ended with ${rc}, not ${STATUS} (124: the time ran out):\n${con}\n${run_out}${run_err}")
endif()
# a bench's times ("bench: ..." lines) are said, not compared
string(REGEX MATCHALL "(^|\n)bench: [^\n]*" bench_lines "${con}")
if(bench_lines)
    string(REPLACE ";" "" bench_lines "${bench_lines}")
    message("${bench_lines}")
    string(REGEX REPLACE "(^|\n)bench: [^\n]*" "" con "${con}")
endif()
golden_check("${con}" "${EXPECTED}")
if(CHECK)
    execute_process(COMMAND ${CHECK} ${OUT}/${NAME}.run/shot.png ${OUT}/${NAME}.run/con.txt
        OUTPUT_VARIABLE check_out ERROR_VARIABLE check_err RESULT_VARIABLE rc)
    message("${check_out}${check_err}")
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "the check ${CHECK} failed (${rc})")
    endif()
endif()
