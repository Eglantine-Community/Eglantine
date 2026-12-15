# SPDX-License-Identifier: GPL-3.0-or-later
# gamerun_n64_gfx: in a build with the check switch (n64-gfx-check), the
# kit runs a cartridge (ROM, a local image, never in git) FRAMES fields;
# each graphics task runs on the RSP and then in HLE from the same state
# (src/sys/n64/gfx/check.lisp), and the two are compared: the RDP words,
# DMEM, the vector registers, the SP and DP registers, the DMAs' writes to
# RDRAM. Passes when tasks were compared and none differs; prints only the
# run's own lines (no byte of the image).
# -DKIT= -DROM= -DFRAMES=
cmake_minimum_required(VERSION 3.28)
if(NOT EXISTS "${ROM}")
    message(FATAL_ERROR "no ROM image at ${ROM}")
endif()
execute_process(COMMAND ${KIT} --no-gpu --deterministic --no-audio --log 1 --frames ${FRAMES} "${ROM}"
    OUTPUT_VARIABLE out ERROR_VARIABLE out RESULT_VARIABLE rc)
# a run line has ";" in it, a list separator to CMake
string(REPLACE ";" "," out "${out}")
string(REGEX MATCHALL "(run|gfx|gfx check|n64 gfx[^:]*): [^\n]*" lines "${out}")
foreach(l ${lines})
    message("${l}")
endforeach()
if(NOT out MATCHES "gfx check: tasks the same ([0-9]+), different ([0-9]+)")
    message(FATAL_ERROR "gamerun_n64_gfx: the run did not end with the check's summary (exit ${rc})")
endif()
set(same ${CMAKE_MATCH_1})
set(diff ${CMAKE_MATCH_2})
if(same EQUAL 0)
    message(FATAL_ERROR "gamerun_n64_gfx: no graphics task in HLE to compare")
endif()
if(NOT diff EQUAL 0)
    message(FATAL_ERROR "gamerun_n64_gfx: ${diff} tasks differ from the RSP's")
endif()
