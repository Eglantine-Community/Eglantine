# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox machine (src/sys/xbox), in a build of it (XSPE_MACHINE=xbox):
#   xbox_kernel       the binary boots a disc image that mkxbe.c writes (an XISO with an XBE of our own) and
#                     its program calls the kernel: memory, files on D: and on the hard disk, a thread, an
#                     event, a section loaded, the run's end (kernel.cmake). No console's or game's file.
#   xbox_krnl_regen   with XSPE_REGEN and XSPE_NXDK_DIR (tools/isagen/sources.cmake): xkgen.lisp makes
#                     gen/exports.lisp again from nxdk, and it must equal the committed file
#   gamerun_mafia     a target, not a test: the game run of XSPE_TEST_XBOX_ISO, an XISO the user has
#                     (game.cmake); nothing of the game is in git
if(XSPE_MACHINE STREQUAL "xbox" AND TARGET ${XSPE_PREFIX})
    add_test(NAME xbox_kernel
        COMMAND ${CMAKE_COMMAND} -DCC=${CMAKE_C_COMPILER} -DKIT=$<TARGET_FILE:${XSPE_PREFIX}>
            -DSRC=${CMAKE_CURRENT_LIST_DIR} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xbox_kernel
            -P ${CMAKE_CURRENT_LIST_DIR}/kernel.cmake)
    set_tests_properties(xbox_kernel PROPERTIES TIMEOUT 120)

    include(${PROJECT_SOURCE_DIR}/tests/input.cmake)
    xspe_test_input(XSPE_TEST_XBOX_ISO FILEPATH "an Xbox game's XISO image that gamerun_mafia boots" gamerun_mafia)
    if(XSPE_TEST_XBOX_ISO_GIVEN)
        add_custom_target(gamerun_mafia
            COMMAND ${CMAKE_COMMAND} -DKIT=$<TARGET_FILE:${XSPE_PREFIX}> "-DISO=${XSPE_TEST_XBOX_ISO}"
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/gamerun_mafia -P ${CMAKE_CURRENT_LIST_DIR}/game.cmake
            DEPENDS ${XSPE_PREFIX} USES_TERMINAL VERBATIM)
    endif()
endif()
