# SPDX-License-Identifier: GPL-3.0-or-later
# The Varvara computer (src/sys/varvara), in a build of it (XSPE_MACHINE=varvara). Each
# test's ROM is assembled at test time by src/isa/uxn/asm.lisp (rom.lisp, a fixture), then
# run by the kit, its output, errors and exit status checked by run.cmake:
#  - varvara_hello: Console/write and error, the debug ports, System/debug's stacks, the
#    exit status of System/state #85 (5);
#  - varvara_echo_args, varvara_echo_in: the console's events, from arguments (types 2, 3
#    and 4, after type 1 at boot) and from --input (type 1, then the end, type 4);
#  - varvara_files: a file written, appended to, read back, stat'ed, its directory listed,
#    the file deleted, a missing file read (in a fresh folder of the build);
#  - varvara_draw: the palette, a resize, fills, pixels, 1- and 2-bit sprites with auto,
#    flips, blends and a negative position, the screen's vector to the halt; the frame's
#    hash, the picture checked by eye against a trace by hand of [UXN11]'s rules.
# From XSPE_UXN_CACHE (tests/isa/uxn/fetch.sh, [UXN11]'s tests, not in git), where there:
# varvara_u_opctest, _console, _system, _datetime (with --deterministic: 2026-01-01),
# _file and the frame hashes of _screen, _screen.auto, _screen.pixel and _screen.bounds
# (each picture checked by eye: its program says what it should look like).
if(XSPE_MACHINE STREQUAL "varvara" AND TARGET ${XSPE_PREFIX})
    set(vv_t ${CMAKE_CURRENT_LIST_DIR})
    set(vv_b ${CMAKE_CURRENT_BINARY_DIR}/varvara)
    set(vv_kit $<TARGET_FILE:${XSPE_PREFIX}> --no-gpu --deterministic --log 0)

    # varvara_rom(NAME TAL): the fixture varvara_rom_NAME assembles TAL to vv_b/NAME.rom
    function(varvara_rom name tal)
        add_test(NAME varvara_rom_${name}
            COMMAND $<TARGET_FILE:ctil> --set tal=${tal} --set rom=${vv_b}/${name}.rom
                --eval ${XSPE_CORE} ${XSPE_UXN} ${vv_t}/rom.lisp)
        set_tests_properties(varvara_rom_${name} PROPERTIES FIXTURES_SETUP varvara_rom_${name})
    endfunction()
    # varvara_run(TEST ROM ARGS...): the kit on vv_b/ROM.rom checked against vv_t/TEST.out
    function(varvara_run test rom)
        string(REPLACE ";" "|" args "${vv_kit};${vv_b}/${rom}.rom;${ARGN}")
        add_test(NAME varvara_${test}
            COMMAND ${CMAKE_COMMAND} "-DKIT=${args}" -DNAME=${test} -DDIR=${vv_t}
                -DWORK=${vv_b}/work_${test} -P ${vv_t}/run.cmake)
        set_tests_properties(varvara_${test} PROPERTIES FIXTURES_REQUIRED varvara_rom_${rom} TIMEOUT 60)
    endfunction()

    file(MAKE_DIRECTORY ${vv_b})
    foreach(t hello echo files draw)
        varvara_rom(${t} ${vv_t}/${t}.tal)
    endforeach()
    varvara_run(hello hello)
    varvara_run(echo_args echo -- ab c)
    varvara_run(echo_in echo --input ${vv_t}/echo_in.txt)
    varvara_run(files files)
    varvara_run(draw draw --frame-hash 3)

    if(EXISTS ${XSPE_UXN_CACHE}/opctest.tal)
        foreach(t opctest console system datetime file screen screen.auto screen.pixel screen.bounds)
            if(EXISTS ${XSPE_UXN_CACHE}/${t}.tal)
                varvara_rom(u_${t} ${XSPE_UXN_CACHE}/${t}.tal)
            endif()
        endforeach()
        file(WRITE ${vv_b}/u_console_in.txt "ghi")
        varvara_run(u_opctest u_opctest)
        varvara_run(u_console u_console --input ${vv_b}/u_console_in.txt -- abc def)
        varvara_run(u_system u_system)
        varvara_run(u_datetime u_datetime)
        varvara_run(u_file u_file)
        foreach(t screen screen.auto screen.pixel screen.bounds)
            varvara_run(u_${t} u_${t} --frames 1 --frame-hash 1)
        endforeach()
    endif()
endif()
