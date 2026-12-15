# SPDX-License-Identifier: GPL-3.0-or-later
# Build's Metal limits through ctil only (no ECL).
#
#   cmake -DCTIL=... -DPREFIX=... -DCC="cc;flags" -DRT=<resolute dir> -DGEN=<build>/gen -DT=<this dir>
#         -DOUT=<dir> -DLISP="core;mtl files" -DPART=load|fold|device|spec
#         -DSPEC=gen/limits.lisp -DFORMATS=gen/formats.lisp -DMTLDEVICE=cmake/mtldevice.cmake
#         -DEXPECTED=golden/mtl_limits_spec.out [-DACCEPT=ON] -P limits.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../prefix.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../../goldcmp.cmake)
file(MAKE_DIRECTORY "${OUT}")

function(ctil_eval out)
    execute_process(COMMAND ${CTIL} --eval ${ARGN} OUTPUT_VARIABLE o ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "ctil --eval failed (${rc}): ${e}")
    endif()
    set(${out} "${o}" PARENT_SCOPE)
endfunction()

function(require_ok text name)
    message("${text}")
    if(text MATCHES "FAIL" OR NOT text MATCHES "${name} ok")
        message(FATAL_ERROR "${name} failed")
    endif()
endfunction()

if(PART STREQUAL "load")
    ctil_eval(o ${LISP} ${T}/limits.lisp)
    require_ok("${o}" mtl_limits)
elseif(PART STREQUAL "device")
    ctil_eval(o ${LISP} ${T}/limdev.lisp)
    require_ok("${o}" mtl_limits_device)
elseif(PART STREQUAL "fold")
    ctil_eval(want ${LISP} ${T}/limfold.lisp ${T}/limrun.lisp)
    execute_process(COMMAND ${CTIL} --emit ${OUT}/limfold.c ${ctil_prefix} ${LISP} ${T}/limfold.lisp
        ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "ctil --emit failed: ${e}")
    endif()
    # Zero runtime tables or lookups in generated C
    file(READ ${OUT}/limfold.c c)
    foreach(trace mtl_limit mtll_ mtl_spec_requirement mtl_device)
        string(TOLOWER "${c}" lc)
        if(lc MATCHES "${trace}")
            message(FATAL_ERROR "${OUT}/limfold.c mentions '${trace}': a Metal limit is not a constant")
        endif()
    endforeach()
    execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label
            -Wno-unused-parameter -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix}
            -I${RT}/common -I${RT}/unix ${OUT}/limfold.c ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c -lm -pthread -o ${OUT}/limfold
        ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "compiling the generated C failed: ${e}")
    endif()
    execute_process(COMMAND ${OUT}/limfold OUTPUT_VARIABLE got RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0 OR NOT got STREQUAL want)
        message(FATAL_ERROR "the lowered program (${rc}):\n${got}\nctil --eval:\n${want}")
    endif()
    execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -Wall -Wextra -Werror "-DMTLL(x)=${prefix_env}_MTL_##x" -I${GEN}
            ${T}/limitsh.c -o ${OUT}/limitsh ERROR_VARIABLE e RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "compiling limitsh.c against ${GEN}/mtllimits.h failed: ${e}")
    endif()
    execute_process(COMMAND ${OUT}/limitsh OUTPUT_VARIABLE goth RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0 OR NOT goth STREQUAL want)
        message(FATAL_ERROR "mtllimits.h (${rc}):\n${goth}\nctil --eval:\n${want}")
    endif()
    message("${want}")
elseif(PART STREQUAL "spec")
    execute_process(COMMAND ${CMAKE_COMMAND} -DMODE=spec -DSPEC=${SPEC} -DFORMATS=${FORMATS}
            -DFAMILY=apple7 -DPREFIX=${PREFIX} -DOUT=${OUT}/spec -P ${MTLDEVICE} RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "mtldevice.cmake MODE=spec failed")
    endif()
    set(lisp)
    foreach(f ${LISP})
        if(f MATCHES "/mtllimits\\.lisp$")
            set(f ${OUT}/spec/mtllimits.lisp)
        elseif(f MATCHES "/mtlformats\\.lisp$")
            set(f ${OUT}/spec/mtlformats.lisp)
        endif()
        list(APPEND lisp ${f})
    endforeach()
    ctil_eval(o ${lisp} ${T}/limspec.lisp)
    golden_check("${o}" ${EXPECTED})
else()
    message(FATAL_ERROR "PART=${PART}: load, fold, device or spec")
endif()
