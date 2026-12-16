# SPDX-License-Identifier: GPL-3.0-or-later
# A save state through the kit's whole path (docs/run.md "Save states"): the image's run, then a state saved at
# its start through --control (save FILE) and a run from it with --load-state, which prints what the run did.
# With TWIN (the kit's twin, kit.c by xcc and cbcaot: tests/xcc/kitc.cmake) the same on the twin, then each
# kit's state loaded by the other: the state is the kit's globals by name and size (kit_state), so a twin
# whose globals differ from the kit's, or that saves another table, fails here. The image is JvmTest's class
# (tests/isa/jvm/jvmtest.lisp), made by ctil from INPUT's files; PYTHON writes its bytes.
# cmake -DKIT=<kit> [-DTWIN=<kit>.xcc] -DCTIL=... "-DINPUT=files" -DPYTHON=... -DOUT=dir -P state.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../caches.cmake)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --eval ${ctil_cache_args} ${INPUT} OUTPUT_VARIABLE hex ERROR_VARIABLE err RESULT_VARIABLE rc)
string(STRIP "${hex}" hex)
if(NOT rc EQUAL 0 OR NOT hex MATCHES "^CAFEBABE[0-9A-F]+$")
    message(FATAL_ERROR "ctil --eval did not give JvmTest's class (${rc}):\n${hex}\n${err}")
endif()
execute_process(COMMAND ${PYTHON} -c "import sys; open(sys.argv[1], 'wb').write(bytes.fromhex(sys.argv[2]))"
    ${OUT}/JvmTest.class ${hex} RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "writing ${OUT}/JvmTest.class failed (${rc})")
endif()
set(run --no-gpu --deterministic --log 0)
set(failed "")
# run(VAR KIT ARGS...): KIT ARGS... JvmTest.class in OUT, its stdout and stderr in VAR, a status other than 0
# noted in failed
function(run var kit)
    execute_process(COMMAND ${kit} ${run} ${ARGN} JvmTest.class WORKING_DIRECTORY ${OUT}
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 120)
    if(NOT rc EQUAL 0)
        set(failed "${failed}\n  ${kit} ${ARGN}: exit ${rc}:\n${out}${err}" PARENT_SCOPE)
    endif()
    set(${var} "${out}${err}" PARENT_SCOPE)
endfunction()
# save(KIT FILE): the control mode's save at the run's start, then quit
function(save kit file)
    file(WRITE ${OUT}/save.txt "save ${file}\nquit\n")
    execute_process(COMMAND ${kit} ${run} --control JvmTest.class WORKING_DIRECTORY ${OUT} INPUT_FILE ${OUT}/save.txt
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 120)
    if(NOT EXISTS ${OUT}/${file})
        set(failed "${failed}\n  ${kit} --control, save ${file}: no state written (exit ${rc}):\n${out}${err}"
            PARENT_SCOPE)
    endif()
endfunction()
# same(WHAT GOT): GOT is the plain run's output
function(same what got)
    if(NOT got STREQUAL whole)
        set(failed "${failed}\n  ${what} printed otherwise than the plain run:\n[${got}]\nthe plain run:\n[${whole}]"
            PARENT_SCOPE)
    endif()
endfunction()
run(whole ${KIT})
if(NOT whole MATCHES "^xspe jvm\n45\n")
    message(FATAL_ERROR "the plain run of JvmTest did not print JvmTest's lines:\n${whole}${failed}")
endif()
save(${KIT} kit.state)
run(got ${KIT} --load-state kit.state)
same("the kit from its state" "${got}")
if(TWIN)
    run(got ${TWIN})
    same("the twin" "${got}")
    save(${TWIN} twin.state)
    run(got ${TWIN} --load-state twin.state)
    same("the twin from its state" "${got}")
    run(got ${TWIN} --load-state kit.state)
    same("the twin from the kit's state" "${got}")
    run(got ${KIT} --load-state twin.state)
    same("the kit from the twin's state" "${got}")
endif()
if(failed)
    message(FATAL_ERROR "save states:${failed}")
endif()
