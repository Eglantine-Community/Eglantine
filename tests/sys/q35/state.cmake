# SPDX-License-Identifier: GPL-3.0-or-later
# A save state of the Q35 machine, loaded in the same run (--control): SeaBIOS with no disc runs 30 frames, the
# state saved, 30 more, the state loaded, 30 more. The loaded machine must run on from its frame 30: the
# instructions at the end equal those at frame 60 before the load. (The frame clock in the state: without it
# the loaded machine waited until the run's own frame 60, and no instruction ran.)
# cmake -DKIT=<kit> -DBIOS=<bios-256k.bin> -DOUT=dir -P state.cmake
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
file(WRITE ${OUT}/cmds "run 30\nsave q.st\nrun 30\nstatus\nload q.st\nrun 30\nstatus\nquit\n")
execute_process(COMMAND ${KIT} --headless --no-gpu --deterministic --control --bios ${BIOS}
    INPUT_FILE ${OUT}/cmds WORKING_DIRECTORY ${OUT}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 240)
string(REGEX MATCHALL "ok frame [0-9]+ insns [0-9]+" st "${out}${err}")
list(LENGTH st n)
if(NOT n EQUAL 2)
    message(FATAL_ERROR "two status lines wanted, got ${n} (exit ${rc}):\n${out}\n${err}")
endif()
list(GET st 0 before)
list(GET st 1 after)
string(REGEX REPLACE ".* insns " "" i0 "${before}")
string(REGEX REPLACE ".* insns " "" i1 "${after}")
if(NOT i0 EQUAL i1 OR i0 EQUAL 0)
    message(FATAL_ERROR "the loaded state ran on wrong: [${before}] before the load, [${after}] after it")
endif()
message(STATUS "q35 state: ${before}; after the load: ${after}")
