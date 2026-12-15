# SPDX-License-Identifier: GPL-3.0-or-later
# vita_vpk_out: the binary on a VPK it refuses must say PASS (a regular expression) and leave no folder NONE in the
# memory card FS, emptied first. -DKIT= -DVPK= -DFS= -DNONE= "-DPASS=..."
cmake_minimum_required(VERSION 3.28)
file(REMOVE_RECURSE ${FS})
file(MAKE_DIRECTORY ${FS})
execute_process(COMMAND ${KIT} --headless --no-gpu --deterministic --insns 1M --fs-root ${FS} ${VPK}
    OUTPUT_VARIABLE out ERROR_VARIABLE out RESULT_VARIABLE rc)
message("${out}")
if(NOT out MATCHES "${PASS}")
    message(FATAL_ERROR "the run of ${VPK} (exit ${rc}) does not say: ${PASS}")
endif()
if(EXISTS ${NONE})
    message(FATAL_ERROR "${NONE} was made: the refused VPK wrote a member")
endif()
message("${VPK} refused, ${NONE} not made")
