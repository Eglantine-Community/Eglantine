# SPDX-License-Identifier: GPL-3.0-or-later
# A game run of the Vita (docs/tests.md, "Game runs"): the binary runs the
# game's folder with ARGS and its output must match PASS (a regular
# expression), else the run fails. The output is printed either way.
# -DKIT= -DGAME= "-DARGS=..." "-DPASS=..."
cmake_minimum_required(VERSION 3.28)
string(REPLACE " " ";" ARGS "${ARGS}")
execute_process(COMMAND ${KIT} ${ARGS} ${GAME} OUTPUT_VARIABLE out ERROR_VARIABLE out RESULT_VARIABLE rc)
message("${out}")
if(NOT out MATCHES "${PASS}")
    message(FATAL_ERROR "the run of ${GAME} (exit ${rc}) does not match: ${PASS}")
endif()
message("the run of ${GAME} matches")
