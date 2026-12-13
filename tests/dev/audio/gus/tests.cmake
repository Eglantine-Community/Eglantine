# SPDX-License-Identifier: GPL-3.0-or-later
# The Gravis UltraSound (src/dev/audio/gus): DRAM by poke and DMA, a voice to its end and IRQ, the timers (dev_gus).
set(xspe_gus_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/bus/isa/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/audio/gus/files.cmake)
set(xspe_gus_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_gus_saved})
xspe_eval_test(dev_gus ${XSPE_CORE} ${XSPE_LIB} ${xspe_gus_files} ${CMAKE_CURRENT_LIST_DIR}/gus.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
