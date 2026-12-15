# SPDX-License-Identifier: GPL-3.0-or-later
# The ROCm host's GPU tests: code objects of our own (the encoder's dwords in src/isa/rdna/elf.lisp's file, for
# the GPU's own processor) run through ROCm's HSA runtime (tests/isel/hsarun.c, on the hsa resolute of RT).
#   cmake -DCC=<cc> -DROCM=<prefix> -DRT=<resolute dir> -DRUNNER=hsarun.c -DOUT=<dir> -DCTIL=<ctil>
#         "-DINPUT=<files>;<test.lisp>" [-DSMOKE=ON] [-DGPURUN=gpurun.c -DVKINC=<dir> -DVKLIB=<lib>] -P rocmgpu.cmake
# ctil runs the test with *ROCMGPU-DIR* (OUT) and *ROCMGPU-ISA* (the processor the agent names, "gfx1031").
# SMOKE: it writes OUT/smoke.co, run against hsarun's formula (rdna_hsa). Else it writes OUT/cases and each case's
# NAME.co, .in, .want (.u0, .u1), and hsarun runs the cases against the interpreter (rdna_sem_gpu,
# isel_sm53rdna_gpu). With GPURUN the same cases' NAME.spv run on the Vulkan device too (gpurun.c), and the two
# hosts' result buffers must be the same bytes: the SPIR-V path and the ROCm path agree with each other, not only
# with the interpreter. Prints "SKIP: why" without ROCm (XSPE_ROCM_DIR), /dev/kfd or a GPU agent.
cmake_minimum_required(VERSION 3.28)
# ctil's options from the test (-DCTIL_OPTS=@<file>, tests/CMakeLists.txt): ctil reads no environment variable
if(CTIL_OPTS)
    list(APPEND CTIL ${CTIL_OPTS})
endif()
if(NOT ROCM)
    message("SKIP: no ROCm runtime: configure with -DXSPE_ROCM_DIR=<a prefix with lib/libhsa-runtime64.so.1 and "
        "include/hsa/hsa.h>")
    return()
endif()
foreach(f lib/libhsa-runtime64.so.1 include/hsa/hsa.h)
    if(NOT EXISTS ${ROCM}/${f})
        message("SKIP: XSPE_ROCM_DIR=${ROCM} has no ${f}")
        return()
    endif()
endforeach()
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})
set(runtime ${ROCM}/lib/libhsa-runtime64.so.1)
execute_process(COMMAND ${CC} -std=c99 -O2 -Wall -Wextra -Werror -I${ROCM}/include -I${RT}/common -I${RT}/hsa
        ${RUNNER} ${RT}/hsa/hsa.c -ldl -o ${OUT}/hsarun
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling hsarun failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/hsarun ${runtime} --isa OUTPUT_VARIABLE isa ERROR_VARIABLE err RESULT_VARIABLE rc)
if(isa MATCHES "SKIP: ")
    message("${isa}")
    return()
endif()
string(STRIP "${isa}" isa)
if(NOT rc EQUAL 0 OR NOT isa MATCHES "^gfx[0-9a-f]+$")
    message(FATAL_ERROR "hsarun --isa gave '${isa}' (${rc}): ${err}")
endif()

file(WRITE ${OUT}/dir.lisp
    "(in-package :cl-user)\n(defvar *rocmgpu-dir* \"${OUT}\")\n(defvar *rocmgpu-isa* \"${isa}\")\n")
list(POP_BACK INPUT test)
execute_process(COMMAND ${CTIL} --eval ${INPUT} ${OUT}/dir.lisp ${test}
    OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
message("${out}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "ctil failed (${rc}): ${err}")
endif()
file(GLOB objects ${OUT}/*.co)
if(NOT objects)
    message(FATAL_ERROR "ctil wrote no code object (${OUT}/*.co)")
endif()
if(SMOKE)
    execute_process(COMMAND ${OUT}/hsarun ${runtime} --smoke ${OUT}/smoke.co OUTPUT_VARIABLE out ERROR_VARIABLE err
        RESULT_VARIABLE rc)
    message("${isa}: ${out}${err}")
    if(NOT rc EQUAL 0)
        message(FATAL_ERROR "the smoke kernel's results differ from its formula (${rc})")
    endif()
    return()
endif()
execute_process(COMMAND ${OUT}/hsarun ${runtime} ${OUT} rocm OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
message("ROCm (${isa}): ${out}${err}")
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the ROCm results and the interpreter's differ (${rc})")
endif()
if(NOT GPURUN)
    return()
endif()
execute_process(COMMAND ${CC} -std=c99 -ffp-contract=off -O2 -Wall -Wextra -Werror -I${VKINC} ${GPURUN} ${VKLIB} -lm
        -o ${OUT}/gpurun
    ERROR_VARIABLE err RESULT_VARIABLE rc)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "compiling gpurun failed: ${err}")
endif()
execute_process(COMMAND ${OUT}/gpurun ${OUT} vk OUTPUT_VARIABLE out ERROR_VARIABLE err RESULT_VARIABLE rc)
message("Vulkan: ${out}${err}")
if(out MATCHES "SKIP: ")
    message("the ROCm results were compared with the interpreter only: no Vulkan device")
    return()
endif()
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "the Vulkan results and the interpreter's differ (${rc})")
endif()
file(STRINGS ${OUT}/cases cases)
set(n 0)
foreach(c ${cases})
    string(REGEX MATCH "^[^ ]+" name "${c}")
    execute_process(COMMAND ${CMAKE_COMMAND} -E compare_files ${OUT}/${name}.rocm ${OUT}/${name}.vk RESULT_VARIABLE d)
    if(NOT d EQUAL 0)
        message(FATAL_ERROR "${name}: the ROCm and the Vulkan result buffers differ (${OUT}/${name}.rocm, .vk)")
    endif()
    math(EXPR n "${n} + 1")
endforeach()
message("${n} cases: the ROCm and the Vulkan result buffers are the same bytes")
