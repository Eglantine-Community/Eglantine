# SPDX-License-Identifier: GPL-3.0-or-later
# The IA-64 (src/isa/ia64): the semantics on sample values, the table against binutils' disassembler, and
# programs against a reference emulator. Run them with ctest -R ia64.
set(ia64_t ${CMAKE_CURRENT_LIST_DIR})
xspe_eval_test(ia64_sem ${XSPE_CORE} ${XSPE_LIB} ${XSPE_IA64} ${ia64_t}/run.lisp ${ia64_t}/sem.lisp)
# the 9500's instructions on the poulson model
xspe_ia64_files(ia64_poulson_l poulson)
xspe_eval_test(ia64_poulson ${XSPE_CORE} ${XSPE_LIB} ${ia64_poulson_l} ${ia64_t}/run.lisp ${ia64_t}/poulson.lisp)
# the options other than the defaults (src/isa/ia64/files.cmake) on the tukwila model
xspe_ia64_options(${CMAKE_CURRENT_BINARY_DIR}/ia64_options.lisp hardware physical)
xspe_ia64_files(ia64_options_l tukwila ${CMAKE_CURRENT_BINARY_DIR}/ia64_options.lisp)
xspe_eval_test(ia64_options ${XSPE_CORE} ${XSPE_LIB} ${ia64_options_l} ${ia64_t}/run.lisp ${ia64_t}/options.lisp)
# gen/opcodes.lisp against a fresh run of its generator: ia64_regen (tools/isagen/sources.cmake)
# programs assembled from qemu/*.s, run in a reference user-mode emulator and in xspe (qemu/qemu.cmake):
# registered only with an IA-64 binutils and a reference, each found in PATH or given as the cache variable
# (-DXSPE_IA64_AS=/path/to/ia64-linux-gnu-as ...). XSPE_IA64_QEMU: qemu-ia64 (bsd-user or linux-user);
# XSPE_IA64_NEPHRITE: nephrite-ia64. Each found one is a test; a missing one is left out. XSPE_IA64_REF_ABI:
# the references' system calls, freebsd or linux (by default the host's).
find_program(XSPE_IA64_AS NAMES ia64-linux-gnu-as ia64-unknown-linux-gnu-as ia64-unknown-freebsd-as
    ia64-freebsd-as)
find_program(XSPE_IA64_LD NAMES ia64-linux-gnu-ld ia64-unknown-linux-gnu-ld ia64-unknown-freebsd-ld
    ia64-freebsd-ld)
find_program(XSPE_IA64_OBJCOPY NAMES ia64-linux-gnu-objcopy ia64-unknown-linux-gnu-objcopy ia64-unknown-freebsd-objcopy
    ia64-freebsd-objcopy)
find_program(XSPE_IA64_OBJDUMP NAMES ia64-linux-gnu-objdump ia64-unknown-linux-gnu-objdump ia64-unknown-freebsd-objdump
    ia64-freebsd-objdump)
find_program(XSPE_IA64_QEMU qemu-ia64)
find_program(XSPE_IA64_NEPHRITE nephrite-ia64)
if(CMAKE_HOST_SYSTEM_NAME STREQUAL "FreeBSD")
    set(ia64_abi freebsd)
else()
    set(ia64_abi linux)
endif()
set(XSPE_IA64_REF_ABI ${ia64_abi} CACHE STRING "the IA-64 references' system calls: freebsd or linux")
set_property(CACHE XSPE_IA64_REF_ABI PROPERTY STRINGS freebsd linux)
set(ia64_bodies rot,call,spec,fp,alu,mm,oof,fpp,fpplim)
if(XSPE_IA64_AS AND XSPE_IA64_LD AND XSPE_IA64_OBJCOPY)
    set(ia64_qemu_lisp ${XSPE_CORE} ${XSPE_LIB} ${XSPE_IA64})
    string(REPLACE ";" "\;" ia64_qemu_lisp "${ia64_qemu_lisp}")
    if(XSPE_IA64_OBJDUMP)
        add_test(NAME ia64_enc
            COMMAND ${CMAKE_COMMAND} -DAS=${XSPE_IA64_AS} -DOBJDUMP=${XSPE_IA64_OBJDUMP} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} -DCTIL_OPTS=@${xspe_ctil_optdir}/ia64_enc.rsp
                "-DLISP=${ia64_qemu_lisp}" -DSRC=${ia64_t} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/ia64_enc -P ${ia64_t}/enc.cmake)
    endif()
    foreach(ref QEMU NEPHRITE)
        if(XSPE_IA64_${ref})
            string(TOLOWER ${ref} r)
            add_test(NAME ia64_${r}
                COMMAND ${CMAKE_COMMAND} -DREF=${XSPE_IA64_${ref}} -DABI=${XSPE_IA64_REF_ABI} -DAS=${XSPE_IA64_AS} -DLD=${XSPE_IA64_LD}
                    -DOBJCOPY=${XSPE_IA64_OBJCOPY} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} -DCTIL_OPTS=@${xspe_ctil_optdir}/ia64_${r}.rsp "-DLISP=${ia64_qemu_lisp}"
                    -DSRC=${ia64_t}/qemu -DOUT=${CMAKE_CURRENT_BINARY_DIR}/ia64_${r} -DBODIES=${ia64_bodies}
                    -P ${ia64_t}/qemu/qemu.cmake)
        else()
            message(STATUS "IA-64: no ${ref} reference (XSPE_IA64_${ref}): its test is left out")
        endif()
    endforeach()
else()
    message(STATUS "IA-64: no ia64 binutils (XSPE_IA64_AS, _LD, _OBJCOPY): the reference tests are left out")
endif()
