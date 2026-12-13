# SPDX-License-Identifier: GPL-3.0-or-later
# The std VGA's description (src/dev/video/vga), in every build: the files it
# stands on (src/dev/dev, pci) and its own, a VGA of the test's own with its
# memory and an option ROM of two bytes. dev_vga evaluates
# tests/dev/video/vga/vga.lisp; lower_dev_vga lowers the same file to C and runs it.
set(xspe_vga_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/bus/pci/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/video/vga/files.cmake)
set(xspe_vga_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_vga_saved})
xspe_eval_test(dev_vga ${XSPE_CORE} ${XSPE_LIB} ${xspe_vga_files} ${CMAKE_CURRENT_LIST_DIR}/vga.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
add_test(NAME lower_dev_vga
    COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> -DCTIL_OPTS=@${xspe_ctil_optdir}/lower_dev_vga.rsp -DPREFIX=${XSPE_PREFIX} ${XSPE_CC_ARG}
        -DRT=${PROJECT_SOURCE_DIR}/tools/ctil/resolute -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lower
        "-DINPUT=${XSPE_CORE};${XSPE_LIB};${xspe_vga_files};${CMAKE_CURRENT_LIST_DIR}/vga.lisp"
        -DNAME=dev_vga -DEXPECTED=${XSPE_GOLDEN_DIR}/lower_dev_vga.out ${xspe_golden_args}
        ${xspe_lowcmp_cache} -P ${xspe_tests}/lowcmp.cmake)
set_tests_properties(lower_dev_vga PROPERTIES LABELS golden)
