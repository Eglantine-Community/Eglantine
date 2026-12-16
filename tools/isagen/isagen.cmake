# SPDX-License-Identifier: GPL-3.0-or-later
# isagen.cmake: the generators of the committed gen files, one Lisp file each, run by ctil --eval
# (tools/isagen/README.md). Included by the top CMakeLists.txt in every build.
#
# xspe_isagen(NAME SOURCE file.lisp OUT committed-file [TARGET group] SETTINGS name=value...
#             [PDFTEXT name=manual.pdf...])
#   the target NAME-regen rewrites OUT (review it, then commit it); TARGET, a target of several runs (one
#   generator's files), runs it too;
#   the test NAME_regen (xspe_isagen_tests) writes it into the build and requires it identical to OUT;
#   with -DXSPE_ECL_ORACLE=ON the test NAME_regen_ecl requires ECL to write it identical too;
#   PDFTEXT: a manual as pdftotext -layout gives it (run.cmake makes it), the setting NAME its text.
# The settings go to <build>/isagen/sets/NAME.txt, one name=value a line, and not on a command line: a value can
# be longer than one argument may be (Linux: 128 KiB), such as a list of a tree's files.
set(XSPE_ISAGEN_DIR ${CMAKE_CURRENT_LIST_DIR})
set(XSPE_ISAGEN_CORE ${XSPE_ISAGEN_DIR}/core/package.lisp ${XSPE_ISAGEN_DIR}/core/text.lisp
    ${XSPE_ISAGEN_DIR}/core/scan.lisp)

function(xspe_isagen name)
    cmake_parse_arguments(PARSE_ARGV 1 ig "" "SOURCE;OUT;TARGET" "SETTINGS;PDFTEXT")
    if(NOT ig_SOURCE OR NOT ig_OUT)
        message(FATAL_ERROR "xspe_isagen(${name}) needs SOURCE and OUT")
    endif()
    set(input ${XSPE_ISAGEN_CORE} ${XSPE_ISAGEN_DIR}/${ig_SOURCE})
    string(REPLACE ";" "|" input "${input}")
    set(sets ${CMAKE_BINARY_DIR}/isagen/sets/${name}.txt)
    string(REPLACE ";" "\n" lines "${ig_SETTINGS}")
    if(lines)
        string(APPEND lines "\n")
    endif()
    set(old "")
    if(EXISTS ${sets})
        file(READ ${sets} old)
    endif()
    if(NOT old STREQUAL "${lines}")
        file(WRITE ${sets} "${lines}")
    endif()
    string(REPLACE ";" "|" pdfs "${ig_PDFTEXT}")
    set(pdf_args)
    if(ig_PDFTEXT)
        find_program(XSPE_PDFTOTEXT pdftotext REQUIRED)
        set(pdf_args -DPDFTOTEXT=${XSPE_PDFTOTEXT} "-DPDFTEXT=${pdfs}" -DTEXTDIR=${CMAKE_BINARY_DIR}/isagen/text)
    endif()
    add_custom_target(${name}-regen
        COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> "-DINPUT=${input}" -DSETFILE=${sets} ${pdf_args}
            -DOUT=${ig_OUT} -P ${XSPE_ISAGEN_DIR}/run.cmake
        DEPENDS ctil
        COMMENT "isagen ${ig_SOURCE}: rewriting ${ig_OUT}"
        VERBATIM)
    if(ig_TARGET)
        if(NOT TARGET ${ig_TARGET})
            add_custom_target(${ig_TARGET})
        endif()
        add_dependencies(${ig_TARGET} ${name}-regen)
    endif()
    set_property(GLOBAL APPEND PROPERTY xspe_isagen_runs "${name}#${input}#${sets}#${ig_OUT}#${pdfs}")
endfunction()

# the tests of every xspe_isagen (tests/CMakeLists.txt calls it, where the tests and XSPE_ECL are)
function(xspe_isagen_tests)
    get_property(runs GLOBAL PROPERTY xspe_isagen_runs)
    foreach(r ${runs})
        string(REPLACE "#" ";" r "${r}")
        list(GET r 0 name)
        list(GET r 1 input)
        list(GET r 2 sets)
        list(GET r 3 out)
        list(LENGTH r n)
        set(pdf_args)
        if(n GREATER 4)
            list(GET r 4 pdfs)
            set(pdf_args -DPDFTOTEXT=${XSPE_PDFTOTEXT} "-DPDFTEXT=${pdfs}" -DTEXTDIR=${CMAKE_BINARY_DIR}/isagen/text)
        endif()
        set(got ${CMAKE_BINARY_DIR}/isagen/${name})
        add_test(NAME ${name}_regen
            COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} "-DINPUT=${input}" -DSETFILE=${sets} ${pdf_args}
                -DOUT=${got} -DREF=${out} -P ${XSPE_ISAGEN_DIR}/run.cmake)
        set_tests_properties(${name}_regen PROPERTIES LABELS regen)
        if(XSPE_ECL_ORACLE)
            add_test(NAME ${name}_regen_ecl
                COMMAND ${CMAKE_COMMAND} -DECL=${XSPE_ECL} "-DINPUT=${input}" -DSETFILE=${sets} ${pdf_args}
                    -DOUT=${got}.ecl -DREF=${out} -P ${XSPE_ISAGEN_DIR}/run.cmake)
            set_tests_properties(${name}_regen_ecl PROPERTIES LABELS "regen;oracle")
        endif()
    endforeach()
endfunction()
