# SPDX-License-Identifier: GPL-3.0-or-later
# gamerun_nds_game: the kit boots a card image (GAME, a local image, never in git) and runs FRAMES frames with no
# presenter. Passes when the run ends with its summary; prints only the run's own lines (no byte of the image).
# -DKIT= -DGAME= -DFRAMES=
cmake_minimum_required(VERSION 3.28)
if(NOT EXISTS "${GAME}")
    message(FATAL_ERROR "no card image at ${GAME}")
endif()
execute_process(COMMAND ${KIT} --no-gpu --deterministic --log 1 --frames ${FRAMES} "${GAME}"
    OUTPUT_VARIABLE out ERROR_VARIABLE out RESULT_VARIABLE rc)
# the summary's semicolons are not a list's
string(REPLACE ";" "," out "${out}")
string(REGEX MATCHALL "\nrun: [^\n]*" lines "\n${out}")
foreach(l ${lines})
    string(STRIP "${l}" l)
    message("${l}")
endforeach()
if(NOT out MATCHES "run: ARM9 instructions [0-9]+")
    message(FATAL_ERROR "gamerun_nds_game: the run did not end with its summary (exit ${rc})")
endif()
