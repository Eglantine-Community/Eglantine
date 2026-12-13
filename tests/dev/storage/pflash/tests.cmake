# SPDX-License-Identifier: GPL-3.0-or-later
# The CFI flash (src/dev/storage/pflash), in every build: the files it stands on (src/dev/dev)
# and its own, a flash of the test's own. dev_pflash evaluates tests/dev/storage/pflash/pflash.lisp.
set(xspe_pflash_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/storage/pflash/files.cmake)
set(xspe_pflash_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_pflash_saved})
xspe_eval_test(dev_pflash ${XSPE_CORE} ${XSPE_LIB} ${xspe_pflash_files} ${CMAKE_CURRENT_LIST_DIR}/pflash.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
