# SPDX-License-Identifier: GPL-3.0-or-later
# The block medium (src/dev/storage/blk): where its writes go. dev_blk evaluates blk.lisp over the reference
# store of src/lib/hosts.lisp; lower_dev_blk lowers it and runs it over real files in its folder. Both print
# the same.
set(xspe_blk_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/storage/blk/files.cmake)
set(xspe_blk_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_blk_saved})
set(dev_blk ${XSPE_CORE} ${XSPE_LIB} ${xspe_blk_files} ${CMAKE_CURRENT_LIST_DIR}/blk.lisp)
xspe_eval_test(dev_blk ${dev_blk} ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
xspe_lower_run(lower_dev_blk dev_blk ${dev_blk})
