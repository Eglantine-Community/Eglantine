# SPDX-License-Identifier: GPL-3.0-or-later
# acpi_options (tests.cmake): runopt.lisp, a machine that names (:acpi), lowered and run. --help lists the ACPI
# options; with none the set's headers are this library's; the header options are in every table; a dumped set
# merged over the machine's; a dump that is no tables refused at boot; a bad revision refused by the command line.
# cmake -DCTIL=... -DCC=... -DRT=<resolute dir> -DVKINC=... -DVKLIB=... -DINPUT="files" -DASM=acpiasm -DSRC=dir
#       -DOUT=dir -P runopt.cmake
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
include(${CMAKE_CURRENT_LIST_DIR}/../../prefix.cmake)
file(MAKE_DIRECTORY ${OUT})
execute_process(COMMAND ${CTIL} --emit ${OUT}/runopt.c -R unix,vulkan ${ctil_prefix} ${INPUT}
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil --emit failed: ${err}")
endif()
set(flags -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -Wno-unused-variable -Wno-unused-label -Wno-unused-parameter
    -Wno-unused-function -Wno-unused-but-set-variable ${cc_prefix})
execute_process(COMMAND ${CC} ${flags} -I${RT}/common -I${RT}/unix -I${RT}/vulkan -I${VKINC}
        ${OUT}/runopt.c ${RT}/unix/unix.c ${RT}/unix/media.c ${RT}/unix/oss.c ${RT}/vulkan/vulkan.c ${RT}/vulkan/present.c ${VKLIB} -lm -pthread
        -o ${OUT}/runopt
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling the binary failed: ${err}")
endif()
set(failed "")
function(boot want)
    execute_process(COMMAND ${OUT}/runopt --no-gpu --log 0 --frames 1 ${ARGN} image WORKING_DIRECTORY ${OUT}
        OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
    foreach(w ${want})
        if(NOT out MATCHES "${w}")
            string(APPEND failed "\n  ${ARGN}: no [${w}] in (exit ${rc}, stderr [${err}]):\n${out}")
        endif()
    endforeach()
    set(failed "${failed}" PARENT_SCOPE)
    set(rc ${rc} PARENT_SCOPE)
    set(err "${err}" PARENT_SCOPE)
endfunction()

execute_process(COMMAND ${OUT}/runopt --help OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
foreach(o --acpi-oem-id --acpi-oem-table-id --acpi-oem-revision --acpi-creator-id --acpi-creator-revision
          --acpi-tables --acpi-merge)
    if(NOT out MATCHES "${o} ")
        string(APPEND failed "\n  --help has no ${o}:\n${out}${err}")
    endif()
endforeach()
boot("boot: tables;:oem \"XSPE  \" :oem-table \"XSPEFACP\" :oem-rev #x1 :creator \"XSPE\";7 problems?|: ok, 244 bytes")
boot(":oem \"DELL  \" :oem-table \"CBX3    \" :oem-rev #x1072009 :creator \"AMI \" :creator-rev #x10013;:oem-id \"DELL  \""
     --acpi-oem-id DELL --acpi-oem-table-id CBX3 --acpi-oem-revision 0x1072009 --acpi-creator-id AMI
     --acpi-creator-revision 0x10013)
execute_process(COMMAND ${ASM} ${SRC}/dumpset.lsp OUTPUT_FILE ${OUT}/dump.bin RESULT_VARIABLE rc)
boot("\\(local-apic :processor-uid #x1 :apic-id #x2;\\(xsdt :rev 1 :oem \"BOARD\";\\(memory-affinity;10 tables|\"SSDT\": ok"
     --acpi-merge dump.bin)
if(out MATCHES "problem" AND NOT out MATCHES "0 problems")
    string(APPEND failed "\n  --acpi-merge: problems")
endif()
file(WRITE ${OUT}/bad.bin "this is no table")
boot("boot: the set failed" --acpi-tables bad.bin)
execute_process(COMMAND ${OUT}/runopt --no-gpu --acpi-oem-revision 0x100000000 image
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc TIMEOUT 60)
if(NOT rc EQUAL 2 OR NOT err MATCHES "--acpi-oem-revision")
    string(APPEND failed "\n  a revision past 32 bits: exit ${rc}, stderr [${err}]")
endif()
if(failed)
    message(FATAL_ERROR "acpi_options:${failed}")
endif()
