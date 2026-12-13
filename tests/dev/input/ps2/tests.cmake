# SPDX-License-Identifier: GPL-3.0-or-later
# The i8042 and its PS/2 keyboard and mouse (src/dev/input/ps2), in every build: the files it stands on (src/dev/dev)
# and its own, a controller of the test's own. dev_ps2 evaluates tests/dev/input/ps2/ps2.lisp; lower_dev_ps2 lowers
# the same file to C and runs it.
set(xspe_ps2_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/input/ps2/files.cmake)
set(xspe_ps2_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_ps2_saved})
xspe_eval_test(dev_ps2 ${XSPE_CORE} ${XSPE_LIB} ${xspe_ps2_files} ${CMAKE_CURRENT_LIST_DIR}/ps2.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
add_test(NAME lower_dev_ps2
    COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> -DCTIL_OPTS=@${xspe_ctil_optdir}/lower_dev_ps2.rsp -DPREFIX=${XSPE_PREFIX} ${XSPE_CC_ARG}
        -DRT=${PROJECT_SOURCE_DIR}/tools/ctil/resolute -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lower
        "-DINPUT=${XSPE_CORE};${XSPE_LIB};${xspe_ps2_files};${CMAKE_CURRENT_LIST_DIR}/ps2.lisp"
        -DNAME=dev_ps2 -DEXPECTED=${XSPE_GOLDEN_DIR}/lower_dev_ps2.out ${xspe_golden_args}
        ${xspe_lowcmp_cache} -P ${xspe_tests}/lowcmp.cmake)
set_tests_properties(lower_dev_ps2 PROPERTIES LABELS golden)
# the keyboard's input paths (src/dev/input/ps2/feed.lisp, docs/hid.md "Paths"): KBC-HID against the solver's reference,
# the direct table proved by SAT in both identity modes, the direct path run against the reference on raw bytes,
# and the path each input host gets, priced on intel486 (src/isa/x86/ia32/cost/i486.lisp)
xspe_eval_test(dev_ps2_path ${XSPE_CORE} ${XSPE_LIB} ${xspe_ps2_files}
    ${PROJECT_SOURCE_DIR}/src/isel/package.lisp ${PROJECT_SOURCE_DIR}/src/isel/satcore.lisp
    ${PROJECT_SOURCE_DIR}/src/isel/fexact.lisp ${PROJECT_SOURCE_DIR}/src/isel/prove.lisp
    ${CMAKE_CURRENT_LIST_DIR}/i386pkg.lisp ${PROJECT_SOURCE_DIR}/src/isa/x86/ia32/cost/i486.lisp
    ${CMAKE_CURRENT_LIST_DIR}/path.lisp)
