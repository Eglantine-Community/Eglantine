# SPDX-License-Identifier: GPL-3.0-or-later
# The SUBLEQ machine (src/sys/subleq), in a build of it (XSPE_MACHINE=subleq): the binary
# runs number files, without a presenter, on the virtual clock alone.
#  - subleq_cat: cat.num (here: "x x; (-1) x; Z x (-1); x (-1); Z Z 0"), its input a
#    file of bytes made at configure time, then without input (it halts at once);
#  - subleq_mul: mul.num, 7 * 50000000 by the product loop ("a Z; Z b; Z Z; one n end;
#    Z Z loop", subleq-assemble's cells), done by the idiom (src/isa/subleq/idiom.lisp):
#    5 * 50000000 - 1 instructions for the loop, 1 for the halt, as the plain run;
#  - subleq_fault: a jump past the memory, an address error with its pc and address;
#  - subleq_hw3, subleq_si: [MZSQ]'s hello world, alone and under Clive Gifford's
#    self-interpreter ("sqrun si hw3": SUBLEQ on SUBLEQ), from XSPE_SUBLEQ_CACHE
#    (tests/sys/subleq/fetch.sh fetches them; not in git, no licence is given). Their
#    output is the string of hw3's last cells, 72 101 108 ... 10: "Hello, World!".
if(XSPE_MACHINE STREQUAL "subleq" AND TARGET ${XSPE_PREFIX})
    set(sq_kit $<TARGET_FILE:${XSPE_PREFIX}> --no-gpu --deterministic --log 1)
    set(sq_t ${CMAKE_CURRENT_LIST_DIR})
    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/subleq_in.txt "abc\nxyz")
    add_test(NAME subleq_cat COMMAND ${sq_kit} --input ${CMAKE_CURRENT_BINARY_DIR}/subleq_in.txt ${sq_t}/cat.num)
    set_tests_properties(subleq_cat PROPERTIES
        PASS_REGULAR_EXPRESSION "cells loaded\nabc\nxyzrun: the program ended\nrun: instructions 38\n")
    add_test(NAME subleq_cat_eof COMMAND ${sq_kit} ${sq_t}/cat.num)
    set_tests_properties(subleq_cat_eof PROPERTIES
        PASS_REGULAR_EXPRESSION "cells loaded\nrun: the program ended\nrun: instructions 3\n")
    # numbers past the signed 64-bit range load, mod 2^64 then to the word
    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/subleq_big.num "3 3 -1 18446744073709551615 -9223372036854775808\n")
    add_test(NAME subleq_bignum COMMAND ${sq_kit} ${CMAKE_CURRENT_BINARY_DIR}/subleq_big.num)
    set_tests_properties(subleq_bignum PROPERTIES
        PASS_REGULAR_EXPRESSION "5 cells loaded\nrun: the program ended\nrun: instructions 1\n")
    add_test(NAME subleq_mul COMMAND ${sq_kit} ${sq_t}/mul.num)
    set_tests_properties(subleq_mul PROPERTIES
        PASS_REGULAR_EXPRESSION "run: the program ended\nrun: instructions 250000000\n")
    file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/subleq_bad.num "0 0 3 0 0 99999999\n")
    add_test(NAME subleq_fault COMMAND ${sq_kit} ${CMAKE_CURRENT_BINARY_DIR}/subleq_bad.num)
    set_tests_properties(subleq_fault PROPERTIES
        PASS_REGULAR_EXPRESSION "address error at pc 99999999: address 99999999 is outside")

    set(XSPE_SUBLEQ_CACHE "$ENV{HOME}/.cache/subleq" CACHE PATH
        "the folder of [MZSQ]'s programs (tests/sys/subleq/fetch.sh), for subleq_hw3 and subleq_si")
    if(EXISTS ${XSPE_SUBLEQ_CACHE}/mz_hw3 AND EXISTS ${XSPE_SUBLEQ_CACHE}/mz_si)
        add_test(NAME subleq_hw3 COMMAND ${sq_kit} ${XSPE_SUBLEQ_CACHE}/mz_hw3)
        add_test(NAME subleq_si COMMAND ${sq_kit} ${XSPE_SUBLEQ_CACHE}/mz_si -- ${XSPE_SUBLEQ_CACHE}/mz_hw3)
        add_test(NAME subleq_si_plain COMMAND ${sq_kit} --no-idioms ${XSPE_SUBLEQ_CACHE}/mz_si -- ${XSPE_SUBLEQ_CACHE}/mz_hw3)
        set_tests_properties(subleq_hw3 subleq_si subleq_si_plain PROPERTIES
            PASS_REGULAR_EXPRESSION "cells loaded\nHello, World!\nrun: the program ended\n")
    endif()
endif()

# C on SUBLEQ (src/isel/aot.lisp + src/isel/sq.lisp), where the machine's model is sq64 and xcc is built:
# tests/isel/sq/hello.c (arithmetic, compares, shifts, bitwise, products, quotients, calls
# through a table, a system call) and sqvm.c (a SUBLEQ interpreter in C running
# [ESO-SUBLEQ]'s hello: SUBLEQ on SUBLEQ) and edge.c (the operations at their edges:
# -2^63, compares across the sign, divisors past 2^63), each lowered by xcc to the bitcode and by
# aot.lisp + sq.lisp to cells at build time, run by the machine and compared with the native build's
# output (cc_sq_<name>); subleq_cbcsq_stats: the lowering's counts of hello.c.
list(GET XSPE_SUBLEQ_MODELS 0 sq_model)
if(XSPE_MACHINE STREQUAL "subleq" AND sq_model STREQUAL "sq64" AND TARGET ${XSPE_PREFIX}
        AND XSPE_BUILD_XCC AND TARGET xcc)
    set(sq_c ${PROJECT_SOURCE_DIR}/tests/isel/sq)
    set(sq_lisp ${XSPE_CORE} ${XSPE_SUBLEQ} ${XSPE_CBC} ${XSPE_ISEL_CORE}
        ${PROJECT_SOURCE_DIR}/src/isel/aot.lisp ${PROJECT_SOURCE_DIR}/src/isel/sq.lisp)
    foreach(prog_arg hello:10 sqvm:100000 edge:0)
        string(REPLACE ":" ";" pa ${prog_arg})
        list(GET pa 0 prog)
        list(GET pa 1 arg)
        set(img ${CMAKE_CURRENT_BINARY_DIR}/sq_${prog}.lisp)
        set(argf ${CMAKE_CURRENT_BINARY_DIR}/sq_${prog}_arg.lisp)
        set(num ${CMAKE_CURRENT_BINARY_DIR}/sq_${prog}.num)
        file(WRITE ${argf} "(in-package :isel)\n(defparameter *sq-arg* ${arg})\n")
        add_custom_command(OUTPUT ${img}
            COMMAND xcc --lisp -o ${img} ${sq_c}/${prog}.c
            DEPENDS xcc ${sq_c}/${prog}.c
            COMMENT "xcc: tests/isel/sq/${prog}.c as bitcode" VERBATIM)
        add_custom_command(OUTPUT ${num}
            COMMAND ctil --eval ${sq_lisp} ${img} ${argf} ${sq_c}/gen.lisp > ${num}
            DEPENDS ctil ${sq_lisp} ${img} ${argf} ${sq_c}/gen.lisp
            COMMENT "cbcsq: tests/isel/sq/${prog}.c as SUBLEQ cells")
        add_custom_target(sq_${prog}_num ALL DEPENDS ${num})
        add_executable(sq_${prog}_native ${sq_c}/${prog}.c)
        target_compile_definitions(sq_${prog}_native PRIVATE ARG=${arg})
        add_test(NAME cc_sq_${prog}
            COMMAND ${CMAKE_COMMAND} -DKIT=$<TARGET_FILE:${XSPE_PREFIX}> -DNUM=${num}
                -DNATIVE=$<TARGET_FILE:sq_${prog}_native> -P ${sq_c}/same.cmake)
    endforeach()
    xspe_eval_test(subleq_cbcsq_stats ${sq_lisp} ${CMAKE_CURRENT_BINARY_DIR}/sq_hello.lisp ${sq_c}/stats.lisp)
endif()
