# SPDX-License-Identifier: GPL-3.0-or-later
# gamerun_mafia: the game's XISO (ISO, XSPE_TEST_XBOX_ISO) booted, headless and deterministic, for 600 frames,
# the kernel's calls named (--log 1). The log goes to OUT/run.log and its end is shown: how far the game gets
# (instructions, kernel calls, the first stop by its name). Nothing of the game is written to git.
# cmake -DKIT=... -DISO=... -DOUT=... -P game.cmake
cmake_minimum_required(VERSION 3.28)
file(MAKE_DIRECTORY ${OUT}/fs)
execute_process(COMMAND ${KIT} --headless --no-gpu --deterministic --frames 600 --log 1 --fs-root ${OUT}/fs ${ISO}
    OUTPUT_FILE ${OUT}/run.log ERROR_FILE ${OUT}/run.log RESULT_VARIABLE rc)
execute_process(COMMAND tail -n 40 ${OUT}/run.log OUTPUT_VARIABLE tail)
message(STATUS "gamerun_mafia: exit ${rc}; ${OUT}/run.log ends:\n${tail}")
