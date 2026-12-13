# SPDX-License-Identifier: GPL-3.0-or-later
# The ISA bus (src/dev/bus/isa) in every build: the 8237 pair programmed by its ports (dev_isa_dma).
set(xspe_isa_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/bus/isa/files.cmake)
set(xspe_isa_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_isa_saved})
xspe_eval_test(dev_isa_dma ${XSPE_CORE} ${XSPE_LIB} ${xspe_isa_files} ${CMAKE_CURRENT_LIST_DIR}/dma.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
