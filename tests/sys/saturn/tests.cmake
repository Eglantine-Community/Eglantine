# SPDX-License-Identifier: GPL-3.0-or-later
# The Saturn machine (src/sys/saturn), in a build of it (XSPE_MACHINE=saturn):
# - saturn_dev: dual SH-2 mirrors, SH7604 DIVU/FRT, SMPC SSHON/INTBACK, SCU DMA & VDP1/VDP2;
# - saturn_low / lower_saturn_low: assembled SH-2 program uses DIVU, SCU DMA into VDP1 VRAM,
#   VDP2 back screen + VDP1 polygons and SCU VBlank-in IRQs;
# - saturn_kit_bin / saturn_kit_elf: runs generated .bin and big-endian SH-2 ELF32 through kit.saturn.sh2.hle.
if(XSPE_MACHINE STREQUAL "saturn")
    set(sat_t ${CMAKE_CURRENT_LIST_DIR})
    set(sat_lisp ${XSPE_CORE} ${XSPE_BUILD_LISP} ${XSPE_LIB} ${XSPE_SH_MACHINE} ${XSPE_SYS_SATURN})
    xspe_eval_test(saturn_dev ${sat_lisp} ${sat_t}/dev.lisp)
    xspe_eval_test(saturn_low ${sat_lisp} ${sat_t}/low.lisp ${sat_t}/run.lisp)
    xspe_lower_test(saturn_low ${sat_lisp} ${sat_t}/low.lisp)
endif()
if(XSPE_MACHINE STREQUAL "saturn" AND TARGET ${XSPE_PREFIX} AND XSPE_KIT_RUNS)
    find_package(Python3 COMPONENTS Interpreter QUIET)
    if(Python3_Interpreter_FOUND)
        set(sat_out ${CMAKE_CURRENT_BINARY_DIR}/saturn)
        add_test(NAME saturn_mkimg
            COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_LIST_DIR}/mksaturn.py
                ${sat_out}/test.bin ${sat_out}/test.elf)
        set_tests_properties(saturn_mkimg PROPERTIES FIXTURES_SETUP saturn_mkimg)
        add_test(NAME saturn_kit_bin
            COMMAND $<TARGET_FILE:${XSPE_PREFIX}> --headless --no-gpu --deterministic --frames 2
                --frame-hash 1 --peek 0x06020000 ${sat_out}/test.bin)
        set_tests_properties(saturn_kit_bin PROPERTIES FIXTURES_REQUIRED saturn_mkimg
            PASS_REGULAR_EXPRESSION "size 320x224.*peek 06020000 00000004\npeek 06020004 0000000E\npeek 06020008 00000002\npeek 0602000C 600D600D")
        add_test(NAME saturn_kit_elf
            COMMAND $<TARGET_FILE:${XSPE_PREFIX}> --headless --no-gpu --deterministic --frames 2
                --frame-hash 1 --peek 0x06020000 ${sat_out}/test.elf)
        set_tests_properties(saturn_kit_elf PROPERTIES FIXTURES_REQUIRED saturn_mkimg
            PASS_REGULAR_EXPRESSION "size 320x224.*peek 06020000 00000004\npeek 06020004 0000000E\npeek 06020008 00000002\npeek 0602000C 600D600D")
    endif()
endif()
