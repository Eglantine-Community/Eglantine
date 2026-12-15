# SPDX-License-Identifier: GPL-3.0-or-later
# The model's genxml tables against Mesa's pack functions: gen_pack_header.py writes pack.h from the generation's
# genxml file, packjudge.lisp (run by ctil) writes the C program that packs every element and compares.
# cmake -DCTIL=... -DCC=... -DPYTHON=... -DMESA=<Mesa's tree> -DXML=gen125.xml,gen125_rt.xml -DINPUT="files" -DOUT=dir
#   -P packjudge.cmake
# XML: the generation's file and its ray-tracing one where it has one, their headers one after the other (their own
# include guards, no name in both)
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
file(MAKE_DIRECTORY ${OUT})
string(REPLACE "," ";" xmls "${XML}")
set(packs "")
set(unpack 1)
foreach(x ${xmls})
    # no __pycache__ in Mesa's tree. Mesa builds --pack alone (meson.build); --unpack (its OpenCL headers')
    # fails on a file with a field of no name (gen70.xml, gen75.xml's mbo bits): there the pack is judged
    # alone
    execute_process(COMMAND ${CMAKE_COMMAND} -E env PYTHONDONTWRITEBYTECODE=1 ${PYTHON} ${MESA}/src/intel/genxml/gen_pack_header.py ${MESA}/src/intel/genxml/${x}
            --engines=render,blitter,compute,video --pack --unpack
        WORKING_DIRECTORY ${OUT} OUTPUT_VARIABLE one ERROR_VARIABLE err RESULT_VARIABLE rc)
    if(NOT rc EQUAL 0)
        set(unpack 0)
        message(STATUS "gen_pack_header.py --unpack ${x} fails (${rc}): the pack judged alone")
        execute_process(COMMAND ${CMAKE_COMMAND} -E env PYTHONDONTWRITEBYTECODE=1 ${PYTHON} ${MESA}/src/intel/genxml/gen_pack_header.py ${MESA}/src/intel/genxml/${x}
                --engines=render,blitter,compute,video --pack
            WORKING_DIRECTORY ${OUT} OUTPUT_VARIABLE one ERROR_VARIABLE err RESULT_VARIABLE rc)
        if(NOT rc EQUAL 0)
            message(FATAL_ERROR "gen_pack_header.py ${x} failed (${rc}): ${err}")
        endif()
    endif()
    string(APPEND packs "${one}")
endforeach()
# its unpack of a named mbo or mbz field of more than one bit (gen110.xml's 3DSTATE_3D_MODE.Mask) calls an
# unpack function of the type, which there is not, for a struct member there is not: the call left out
string(REGEX REPLACE "[^\n]*_mb[oz]_unpack[^\n]*\n" "" packs "${packs}")
file(WRITE ${OUT}/pack.h "${packs}")
# its C unpack functions (Mesa compiles only the OpenCL ones) take FILE *fp first but call a struct field's
# unpack without it: the calls get the fp they have
file(READ ${OUT}/pack.h pack)
string(REGEX REPLACE "_unpack\\(&cl\\[" "_unpack(fp, &cl[" pack "${pack}")
file(WRITE ${OUT}/pack.h "${pack}")
execute_process(COMMAND ${CTIL} --eval ${INPUT} OUTPUT_FILE ${OUT}/packjudge.c ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
# NDEBUG: the pack's asserts (a nonzero field, a dont_use value) are not what is judged
if(unpack)
    set(unpack_def -DPACKJUDGE_UNPACK)
endif()
# Mesa's u_endian.h takes its <endian.h> branch only when HAVE_ENDIAN_H is defined (Meson defines it);
# its C --unpack also passes &values->Array for array-of-struct group fields (an error by default in Clang 23 / GCC 14+)
if(HAVE_ENDIAN_H)
    set(endian_def -DHAVE_ENDIAN_H)
endif()
execute_process(COMMAND ${CC} -std=gnu11 -O0 -DNDEBUG -Wno-incompatible-pointer-types ${unpack_def} ${endian_def}
        -I${OUT} -I${MESA}/src -I${MESA}/include -I${MESA}/src/intel/genxml -I${MESA}/src/util ${OUT}/packjudge.c -lm -o ${OUT}/packjudge
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the pack checks failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/packjudge OUTPUT_VARIABLE out RESULT_VARIABLE rc)
message(STATUS "${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the tables differ from Mesa's pack functions:\n${out}")
endif()
