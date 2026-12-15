# SPDX-License-Identifier: GPL-3.0-or-later
# The control mode (control.lisp, with the unix and vulkan resolutes, no GPU used): an answer after the guest's
# console text left without a newline starts on a line of its own; a close of the window (the tests' hand,
# KIT_PAD_LIVE's "close") while the mode waits for a command ends the run with a line that says so, the command
# already waiting left unread; one during a run answers that run at the frame it came, then ends the run the same way.
# cmake -DCTIL=... -DCC=... -DRT=<resolute dir> -DVKINC=... -DVKLIB=... -DINPUT="files" -DOUT=dir -P control.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../prefix.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/control.c -R unix,vulkan ${ctil_prefix} ${INPUT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
set(flags -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label -Wno-unused-parameter
    -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix})
execute_process(COMMAND ${CC} ${flags} -I${RT}/common -I${RT}/unix -I${RT}/vulkan -I${VKINC}
        ${OUT}/control.c ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c ${RT}/vulkan/vulkan.c ${RT}/vulkan/present.c ${VKLIB} -lm -pthread -o ${OUT}/control
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the binary failed: ${err}")
endif()
set(failed "")
# run the binary with COMMANDS on stdin and LIVE as the hand -> its stdout and exit status in out and rc
function(control commands live)
    file(WRITE ${OUT}/commands.txt "${commands}")
    file(WRITE ${OUT}/live.pad "${live}")
    execute_process(COMMAND ${CMAKE_COMMAND} -E env KIT_PAD_LIVE=${OUT}/live.pad
            ${OUT}/control --no-gpu --deterministic --control image
        INPUT_FILE ${OUT}/commands.txt OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE r TIMEOUT 60)
    set(out "${o}" PARENT_SCOPE)
    set(rc "${r}" PARENT_SCOPE)
    message("commands \"${commands}\", hand \"${live}\": exit ${r}\n${o}${e}")
endfunction()
# the answer after "tty:" on a line of its own, and the next one too
control("run 5\nstatus\nquit\n" "")
if(NOT rc EQUAL 0 OR NOT out MATCHES "tty:\nok frame 5\nok\n")
    string(APPEND failed "\n  the answer after a partial line (exit ${rc}):\n${out}")
endif()
# a close while it waits: the run ends at frame 5, the second run never read
control("run 5\nrun 5\nquit\n" "5 close\n")
if(NOT rc EQUAL 0 OR NOT out MATCHES "\nok frame 5\nrun: the window was asked to close while the control mode waited for a command: the run ends at frame 5\nrun: summary at frame 5\n"
   OR out MATCHES "ok frame 10")
    string(APPEND failed "\n  a close while waiting (exit ${rc}):\n${out}")
endif()
# a close during a run: that run answered at the frame it came, then the run ends
control("run 10\nrun 5\nquit\n" "2 close\n")
if(NOT rc EQUAL 0 OR NOT out MATCHES "\nok frame 3\nrun: the window was asked to close while the control mode waited for a command: the run ends at frame 3\n"
   OR out MATCHES "ok frame (8|10)")
    string(APPEND failed "\n  a close during a run (exit ${rc}):\n${out}")
endif()
if(failed)
    message(FATAL_ERROR "the control mode:${failed}")
endif()
message("the control mode: its answers on lines of their own, a close while waiting and during a run end the run")
