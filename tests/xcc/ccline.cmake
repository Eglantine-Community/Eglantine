# SPDX-License-Identifier: GPL-3.0-or-later
# The cc command line of xcc (tools/xcc/README.md, "The cc command line"):
# - each file by -c to an object, and the objects read as one program give
#   the same words as the files (link_a.c and link_b.c, --bitcode; printf.c
#   and the library, --bitcode; xcc's own C and library, --native --exe, byte
#   for byte);
# - in an object, a built-in header's tokens stay built in (--tree);
# - -E: -std= gives __STDC_VERSION__, -D and -U act in their order;
# - -MD, -MF and -MT: the dependency file, with the header -I found;
# - each flag that xcc does not take yet refused by name, with its reason;
#   -Wall and -Wextra taken, with no warnings (the maintainer's choice); an
#   object of another target or --native, a native object and -o with two
#   files refused (the link: cclink.cmake).
# cmake -DXCC=... -DSRC=<the source tree> -DINC=<tools/xcc/gen of the build> -DOUT=<a directory> -P ccline.cmake
cmake_minimum_required(VERSION 3.28)
set(t ${SRC}/tests/xcc)
set(lib ${SRC}/tools/xcc/libc)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
set(bad)

# NAME FLAGS FILES...: --bitcode (or the --exe image) of the files and of their objects, the same
function(round_trip name flags)
    set(objs)
    set(n 0)
    foreach(f ${ARGN})
        math(EXPR n "${n} + 1")
        get_filename_component(b ${f} NAME_WE)
        set(o ${OUT}/${name}.${n}.${b}.o)
        execute_process(COMMAND ${XCC} ${flags} -c ${f} -o ${o} ERROR_VARIABLE e RESULT_VARIABLE rc)
        if(NOT rc EQUAL 0)
            set(bad "${bad}${name}: -c ${f} gave ${rc}:\n${e}\n" PARENT_SCOPE)
            return()
        endif()
        list(APPEND objs ${o})
    endforeach()
    if(flags MATCHES "--native")
        execute_process(COMMAND ${XCC} ${flags} --exe ${OUT}/${name}.files.img ${ARGN} ERROR_VARIABLE e1 RESULT_VARIABLE r1)
        execute_process(COMMAND ${XCC} ${flags} --exe ${OUT}/${name}.objs.img ${objs} ERROR_VARIABLE e2 RESULT_VARIABLE r2)
        execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/${name}.files.img ${OUT}/${name}.objs.img
            RESULT_VARIABLE same)
        set(o1 "")
        set(o2 "")
    else()
        execute_process(COMMAND ${XCC} ${flags} --bitcode ${ARGN} OUTPUT_VARIABLE o1 ERROR_VARIABLE e1 RESULT_VARIABLE r1)
        execute_process(COMMAND ${XCC} ${flags} --bitcode ${objs} OUTPUT_VARIABLE o2 ERROR_VARIABLE e2 RESULT_VARIABLE r2)
        if(o1 STREQUAL o2)
            set(same 0)
        else()
            set(same 1)
        endif()
    endif()
    if(NOT r1 EQUAL 0 OR NOT r2 EQUAL 0 OR NOT same EQUAL 0)
        set(bad "${bad}${name}: the files gave ${r1}, the objects ${r2}, and their outputs are not the same:\n${e1}${e2}\n"
            PARENT_SCOPE)
    endif()
endfunction()

round_trip(link "" ${t}/link_a.c ${t}/link_b.c)
round_trip(printf "" ${t}/printf.c ${lib}/stdio.c ${lib}/sys.c ${lib}/malloc.c ${lib}/string.c ${lib}/ctype.c
    ${lib}/stdlib.c)
file(GLOB self ${SRC}/tools/xcc/*.c ${lib}/*.c)
list(SORT self)
# INC: cpu.c's cpumodel.h (tools/xcc/CMakeLists.txt)
round_trip(self "--native;-I;${INC}" ${self})

# the built-in <stdint.h>'s typedefs stay out of the tree of the object, as of the file
execute_process(COMMAND ${XCC} -I ${t}/inc --tree ${t}/ccline.c OUTPUT_VARIABLE o1 RESULT_VARIABLE r1)
execute_process(COMMAND ${XCC} -I ${t}/inc -c ${t}/ccline.c -o ${OUT}/ccline.o RESULT_VARIABLE r2)
execute_process(COMMAND ${XCC} --tree ${OUT}/ccline.o OUTPUT_VARIABLE o2 ERROR_VARIABLE e RESULT_VARIABLE r3)
if(NOT r1 EQUAL 0 OR NOT r2 EQUAL 0 OR NOT r3 EQUAL 0 OR NOT o1 STREQUAL o2 OR o2 MATCHES "int8_t")
    string(APPEND bad "--tree of ccline.c (${r1}) and of its object (${r2}, ${r3}) are not the same:\n${o1}--\n${o2}${e}\n")
endif()

# -E: the version of -std=, and -D then -U
foreach(c "-std=c99|199901L" "-std=gnu11|201112L" "-std=c17|201710L" "|202311L")
    string(REPLACE "|" ";" c "${c}")
    list(GET c 0 flag)
    list(GET c 1 want)
    execute_process(COMMAND ${XCC} ${flag} -I ${t}/inc -E ${t}/ccline.c OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0 OR NOT o MATCHES "ccline_version = ${want} ;")
        string(APPEND bad "-E ${flag}: no '${want}' (${rc}):\n${o}${e}\n")
    endif()
endforeach()
execute_process(COMMAND ${XCC} -DCCLINE_A=3 -I ${t}/inc -E ${t}/ccline.c OUTPUT_VARIABLE o RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT o MATCHES "ccline_a = 3 ;" OR NOT o MATCHES "ccline_b = 7 ;")
    string(APPEND bad "-E -DCCLINE_A=3: (${rc})\n${o}\n")
endif()
execute_process(COMMAND ${XCC} -DCCLINE_A=3 -UCCLINE_A -I ${t}/inc -E ${t}/ccline.c OUTPUT_VARIABLE o RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR o MATCHES "ccline_a")
    string(APPEND bad "-E -DCCLINE_A=3 -UCCLINE_A: (${rc})\n${o}\n")
endif()

# -MD: beside -o's file; -MF and -MT
execute_process(COMMAND ${XCC} -I ${t}/inc -c ${t}/ccline.c -o ${OUT}/dep.o -MD RESULT_VARIABLE rc)
file(READ ${OUT}/dep.d d)
if(NOT rc EQUAL 0 OR NOT d STREQUAL "${OUT}/dep.o: ${t}/ccline.c ${t}/inc/ccline.h\n")
    string(APPEND bad "-MD (${rc}) wrote:\n${d}\n")
endif()
execute_process(COMMAND ${XCC} -I ${t}/inc -c ${t}/ccline.c -o ${OUT}/dep.o -MMD -MF ${OUT}/other.d -MT one -MT two
    RESULT_VARIABLE rc)
file(READ ${OUT}/other.d d)
if(NOT rc EQUAL 0 OR NOT d STREQUAL "one two: ${t}/ccline.c ${t}/inc/ccline.h\n")
    string(APPEND bad "-MMD -MF -MT (${rc}) wrote:\n${d}\n")
endif()

# FLAGS|WORDS: refused, by a message with WORDS
foreach(c
        "-Wpedantic|-Wpedantic is not taken: warnings"
        "-Wl,--stack,8388608|-Wl,--stack,8388608 is not taken: an option of the linker"
        "-S|-S is not taken: assembly text"
        "-Ofast|-Ofast is not taken: this level of optimisation"
        "-std=c89|-std=c89 is not taken: this version of C"
        "-MP|-MP is not taken: a phony target"
        "-mfpmath=sse|-mfpmath=sse is not taken: a machine option"
        "-fomit-frame-pointer|-fomit-frame-pointer is not taken: an option of the code"
        "-ftrapv|-ftrapv is not taken: an option of the code"
        "-pie|-pie is not taken: an executable at any address"
        "-shared|-shared is not taken: a shared library"
        "-imacros|-imacros is not taken: a file read before the main file")
    string(REPLACE "|" ";" c "${c}")
    list(GET c 0 flag)
    list(GET c 1 want)
    execute_process(COMMAND ${XCC} ${flag} -c ${t}/ccline.c -o ${OUT}/no.o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(rc EQUAL 0 OR NOT e MATCHES "^xcc: ${want}")
        string(APPEND bad "${flag} gave ${rc}, not '${want}':\n${e}\n")
    endif()
endforeach()
# the flags that change nothing xcc makes are taken; -Wall and -Wextra too, with no warning (docs/todo.md, "xcc")
execute_process(COMMAND ${XCC} -O2 -Os -w -Werror -Wall -Wextra -Wno-unused-variable -ffp-contract=off -std=gnu99
    -fPIC -fpie -fno-strict-aliasing -fno-common -pipe -x c -I ${t}/inc -c ${t}/ccline.c -o ${OUT}/taken.o
    ERROR_VARIABLE e RESULT_VARIABLE rc)
execute_process(COMMAND ${XCC} -std=gnu99 -I ${t}/inc -c ${t}/ccline.c -o ${OUT}/plain.o RESULT_VARIABLE r2)
execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/taken.o ${OUT}/plain.o RESULT_VARIABLE same)
if(NOT rc EQUAL 0 OR e OR NOT r2 EQUAL 0 OR NOT same EQUAL 0)
    string(APPEND bad "the flags that change nothing gave ${rc}, and an object that is not the plain one:\n${e}\n")
endif()
# -g: the object says so, a word of its head, and the link says once that it has no debug information (cclink)
execute_process(COMMAND ${XCC} -g -I ${t}/inc -c ${t}/ccline.c -o ${OUT}/g.o ERROR_VARIABLE e RESULT_VARIABLE rc)
file(STRINGS ${OUT}/g.o h LIMIT_COUNT 1)
if(NOT rc EQUAL 0 OR e OR NOT h STREQUAL "#pragma xcc object 1 x86_64-sysv march=x86-64 g")
    string(APPEND bad "-g gave ${rc}, the head '${h}':\n${e}\n")
endif()
# -include: the file read first, after -D, as #include "FILE" (and in -MD's list); -isystem: a directory of
# headers after -I's; -x c++: refused by name
execute_process(COMMAND ${XCC} -DCCPRE=11 -include ${t}/inc/ccpre.h -isystem ${t}/inc -E ${t}/ccline.c -MD
    -MF ${OUT}/pre.d OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
file(READ ${OUT}/pre.d d)
if(NOT rc EQUAL 0 OR NOT o MATCHES "ccline_a = 11 ;" OR NOT o MATCHES "ccline_b = 7 ;" OR NOT d MATCHES "inc/ccpre.h")
    string(APPEND bad "-include and -isystem gave ${rc}:\n${o}${e}\n${d}\n")
endif()
execute_process(COMMAND ${XCC} -x c++ -c ${t}/ccline.c -o ${OUT}/no.o ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "^xcc: -x c\\+\\+ is not taken: a language by name")
    string(APPEND bad "-x c++ gave ${rc}:\n${e}\n")
endif()

# ARGS|WORDS: refused, by a message with WORDS
file(WRITE ${OUT}/native.o "ELF, not an object of xcc")
foreach(c
        "-t;mipsel-o32;--bitcode;${OUT}/ccline.o|is an object for the target x86_64-sysv, and this run's target is mipsel-o32"
        "--native;--bitcode;${OUT}/ccline.o|is an object of xcc -c without --native, and this run is with it"
        "--bitcode;${OUT}/native.o|native.o is not taken: an object that xcc -c did not write"
        "-c;${OUT}/ccline.o|an object of xcc: there is nothing to compile"
        "-c;${t}/link_a.c;${t}/link_b.c;-o;${OUT}/two.o|with -c and 2 files"
        "-c;${OUT}/f.s|f.s is not taken: assembly")
    string(REPLACE "|" ";" c "${c}")
    list(GET c -1 want)
    list(REMOVE_AT c -1)
    execute_process(COMMAND ${XCC} ${c} ERROR_VARIABLE e RESULT_VARIABLE rc)
    string(FIND "${e}" "${want}" at)
    if(rc EQUAL 0 OR at EQUAL -1)
        string(APPEND bad "xcc ${c} gave ${rc}, not '${want}':\n${e}\n")
    endif()
endforeach()

# #include MACRO ([C99] 6.10.2p4): the macro's "file", as unix.c's #include CTIL_HOSTISA_TABLE; a macro that gives
# no "file" is refused by name
file(WRITE ${OUT}/inc_m.h "int inc_from_macro;\n")
file(WRITE ${OUT}/inc_m.c "#include INC_M\n#define INC_N 3\n")
execute_process(COMMAND ${XCC} "-DINC_M=\"inc_m.h\"" -E ${OUT}/inc_m.c OUTPUT_VARIABLE o ERROR_VARIABLE e
    RESULT_VARIABLE rc)
if(NOT rc EQUAL 0 OR NOT o MATCHES "int inc_from_macro;")
    string(APPEND bad "#include INC_M (${rc}):\n${o}${e}\n")
endif()
file(WRITE ${OUT}/inc_n.c "#define INC_N 3\n#include INC_N\n")
execute_process(COMMAND ${XCC} -E ${OUT}/inc_n.c OUTPUT_QUIET ERROR_VARIABLE e RESULT_VARIABLE rc)
if(rc EQUAL 0 OR NOT e MATCHES "#include INC_N: the macro gives no \"file\"")
    string(APPEND bad "#include INC_N gave ${rc}:\n${e}\n")
endif()

if(bad)
    message(FATAL_ERROR "${bad}")
endif()
