# SPDX-License-Identifier: GPL-3.0-or-later
# Warnings of tools/xcc (tools/xcc/parse.c, main.c; docs/todo/tools.md):
# - clean code produces no warnings under -Wall -Wextra -Wconversion -Werror;
# - unused variables, parameters, functions and set-but-not-used variables
#   trigger their GCC-named warnings and are silenced by -Wno-NAME and -w;
# - constant integer overflow (-Woverflow) and narrowing / precision-losing
#   implicit conversions (-Wconversion);
# - missing return, empty return in non-void, value return in void (-Wreturn-type);
# - -Werror, -Werror=NAME and -Wno-error=NAME;
# - xcc's own C compiles cleanly with -Wall -Wextra -Wno-unused-parameter -Werror.
# cmake -DXCC=... -DSRC=<the source tree> -DGEN=<the build's tools/xcc/gen> -DOUT=<a directory> -P warn.cmake
cmake_minimum_required(VERSION 3.28)
set(t ${SRC}/tests/xcc)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
set(bad)

macro(check_run label expect_rc)
    set(args ${ARGN})
    execute_process(COMMAND ${XCC} ${args} -o ${OUT}/${label}.o
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(expect_rc STREQUAL "0" AND NOT rc EQUAL 0)
        string(APPEND bad "${label}: expected exit 0, got ${rc}:\n${err}\n")
    elseif(expect_rc STREQUAL "NZ" AND rc EQUAL 0)
        string(APPEND bad "${label}: expected non-zero exit, got 0:\n${err}\n")
    endif()
endmacro()

function(expect_sub label text want)
    string(FIND "${text}" "${want}" at)
    if(at EQUAL -1)
        set(bad "${bad}${label}: missing '${want}' in:\n${text}\n" PARENT_SCOPE)
    endif()
endfunction()

function(expect_no_sub label text forbid)
    string(FIND "${text}" "${forbid}" at)
    if(NOT at EQUAL -1)
        set(bad "${bad}${label}: unexpected '${forbid}' in:\n${text}\n" PARENT_SCOPE)
    endif()
endfunction()

# 1. Clean code: zero warnings even under -Wall -Wextra -Wconversion -Werror
check_run(clean 0 -DCASE_CLEAN -Wall -Wextra -Wconversion -Werror -c ${t}/warn.c)
if(err)
    string(APPEND bad "clean: expected empty stderr, got:\n${err}\n")
endif()

# 2. Unused objects: -Wall catches variable, set-but-not-used and static function, NOT parameter
check_run(unused_wall 0 -DCASE_UNUSED -Wall -c ${t}/warn.c)
expect_sub(unused_wall "${err}" "warning: unused variable 'unused_static_var' [-Wunused-variable]")
expect_sub(unused_wall "${err}" "warning: unused variable 'unused_local' [-Wunused-variable]")
expect_sub(unused_wall "${err}" "warning: variable 'only_set' set but not used [-Wunused-but-set-variable]")
expect_sub(unused_wall "${err}" "warning: 'unused_static_fn' defined but not used [-Wunused-function]")
expect_no_sub(unused_wall "${err}" "[-Wunused-parameter]")

# 3. -Wextra adds unused-parameter
check_run(unused_extra 0 -DCASE_UNUSED -Wall -Wextra -c ${t}/warn.c)
expect_sub(unused_extra "${err}" "warning: unused parameter 'unused_p' [-Wunused-parameter]")
expect_no_sub(unused_extra "${err}" "unused parameter 'used_p'")

# 4. -Wno-NAME silences each warning individually
check_run(unused_no 0 -DCASE_UNUSED -Wall -Wextra -Wno-unused-variable -Wno-unused-but-set-variable -Wno-unused-function -Wno-unused-parameter -c ${t}/warn.c)
if(err)
    string(APPEND bad "unused_no: expected empty stderr, got:\n${err}\n")
endif()

# 5. -w inhibits all warnings regardless of order
check_run(unused_w 0 -DCASE_UNUSED -w -Wall -Wextra -Werror -c ${t}/warn.c)
if(err)
    string(APPEND bad "unused_w: expected empty stderr, got:\n${err}\n")
endif()

# 6. Conversions and constant overflow
check_run(conv 0 -DCASE_CONV -Woverflow -Wconversion -c ${t}/warn.c)
expect_sub(conv "${err}" "warning: conversion from 'int' to 'unsigned char' changes value from '300' to '44' [-Woverflow]")
expect_sub(conv "${err}" "warning: conversion from 'int' to 'signed char' changes value from '200' to '-56' [-Wconversion]")
expect_sub(conv "${err}" "warning: conversion from 'long' to 'int' may change value [-Wconversion]")
expect_sub(conv "${err}" "warning: conversion from 'double' to 'int' may change value [-Wconversion]")
expect_sub(conv "${err}" "warning: conversion from 'double' to 'float' may alter value [-Wconversion]")
expect_sub(conv "${err}" "warning: conversion from 'int' to 'float' may change value [-Wconversion]")
expect_sub(conv "${err}" "warning: conversion from 'long' to 'unsigned short' may change value [-Wconversion]")
expect_sub(conv "${err}" "warning: conversion from 'int' to 'short' may change value [-Wconversion]")

# 200 to a signed char is past the signed type only: -Wconversion's, not -Woverflow's, as GCC 16.2.1 has it
check_run(conv_ovf 0 -DCASE_CONV -Woverflow -c ${t}/warn.c)
if(err MATCHES "'200'")
    string(APPEND bad "conv_ovf: -Woverflow warned of 200 to a signed char:\n${err}\n")
endif()

check_run(conv_no 0 -DCASE_CONV -Wconversion -Wno-conversion -Wno-overflow -c ${t}/warn.c)
if(err)
    string(APPEND bad "conv_no: expected empty stderr, got:\n${err}\n")
endif()

# 7. Missing / mismatched returns (-Wreturn-type)
check_run(ret 0 -DCASE_RET -Wreturn-type -c ${t}/warn.c)
expect_sub(ret "${err}" "warning: control reaches end of non-void function [-Wreturn-type]")
expect_sub(ret "${err}" "warning: 'return' with no value, in function returning non-void [-Wreturn-type]")
expect_sub(ret "${err}" "warning: 'return' with a value, in function returning void [-Wreturn-type]")

check_run(ret_no 0 -DCASE_RET -Wno-return-type -c ${t}/warn.c)
if(err)
    string(APPEND bad "ret_no: expected empty stderr, got:\n${err}\n")
endif()

# 8. -Werror, -Werror=NAME and -Wno-error=NAME
check_run(werr_all NZ -DCASE_UNUSED -Wall -Werror -c ${t}/warn.c)
expect_sub(werr_all "${err}" "error: unused variable 'unused_local' [-Werror=unused-variable]")

check_run(werr_partial NZ -DCASE_UNUSED -Wall -Werror -Wno-error=unused-variable -c ${t}/warn.c)
expect_sub(werr_partial "${err}" "warning: unused variable 'unused_local' [-Wunused-variable]")
expect_sub(werr_partial "${err}" "error: 'unused_static_fn' defined but not used [-Werror=unused-function]")

check_run(werr_one NZ -DCASE_CONV -Werror=conversion -c ${t}/warn.c)
expect_sub(werr_one "${err}" "error: conversion from 'long' to 'int' may change value [-Werror=conversion]")

check_run(werr_bad NZ -Werror=no-such-warning -c ${t}/warn.c)
expect_sub(werr_bad "${err}" "xcc: -Werror=no-such-warning is not taken: warnings")

# 9. xcc's own C compiles cleanly with -Wall -Wextra -Wno-unused-parameter -Werror (GEN: the build's tools/xcc/gen,
# cpu.c's cpumodel.h)
file(GLOB xcc_self ${SRC}/tools/xcc/*.c)
list(SORT xcc_self)
foreach(f ${xcc_self})
    get_filename_component(b ${f} NAME_WE)
    execute_process(COMMAND ${XCC} -Wall -Wextra -Wno-unused-parameter -Werror -I ${GEN} -c ${f} -o ${OUT}/self_${b}.o
        ERROR_VARIABLE se RESULT_VARIABLE src)
    if(NOT src EQUAL 0 OR se)
        string(APPEND bad "self ${b}.c gave ${src}:\n${se}\n")
    endif()
endforeach()

if(bad)
    message(FATAL_ERROR "${bad}")
endif()
