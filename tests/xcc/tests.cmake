# SPDX-License-Identifier: GPL-3.0-or-later
# tools/xcc (-DXSPE_BUILD_XCC=ON), against golden files: the tree of a program of
# ours, a node a line with each expression's C type; a program it refuses;
# what each target decides (sizes, alignment, char, the types of the
# built-in headers), one file a target; and programs lowered to the C
# bitcode and run, each also built by the C compiler of the build.
if(XSPE_BUILD_XCC AND TARGET xcc)
    set(cc_t ${CMAKE_CURRENT_LIST_DIR})
    function(xspe_cc_test name mode input)
        add_test(NAME ${name}
            COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:xcc> "-DMODE=${mode}" -DINPUT=${cc_t}/${input}
                -DEXPECTED=${PROJECT_SOURCE_DIR}/tests/golden/${name}.out
                -DSRC=${PROJECT_SOURCE_DIR} -DBIN=${PROJECT_BINARY_DIR} -DACCEPT=${XSPE_ACCEPT}
                -P ${PROJECT_SOURCE_DIR}/tests/golden.cmake)
        set_tests_properties(${name} PROPERTIES LABELS golden)
    endfunction()
    xspe_cc_test(xcc_tree --tree tree.c)
    xspe_cc_test(xcc_refuse --tree refuse.c)
    xspe_cc_test(xcc_options "-D WIDTH=3 -DFLAG -I ${cc_t}/inc --tree" options.c)
    # the POSIX declarations of ctil's unix path: each call a name no file defines
    xspe_cc_test(xcc_posix "-k --bitcode" posix.c)
    foreach(target x86_64-sysv aarch64-aapcs mipsel-o32 arm-aapcs i386-sysv)
        string(REPLACE "-" "_" cc_target_id ${target})
        xspe_cc_test(xcc_layout_${cc_target_id} "-t ${target} --tree" layout.c)
    endforeach()
    # the lowering: a small program's words, a word a line; a program it
    # refuses; and lower.c run by the C bitcode's interpreter for each target,
    # from the image xcc writes at build time (the values are those a C
    # compiler gives for the same file)
    xspe_cc_test(xcc_bitcode --bitcode small.c)
    xspe_cc_test(xcc_lower_refuse --bitcode nolower.c)
    # -k: every refusal and every name no file defines, then the count;
    # one file given twice is two that define the same names
    xspe_cc_test(xcc_keep_going "-k --bitcode" nolower.c)
    xspe_cc_test(xcc_undefined "-k --bitcode" undef.c)
    xspe_cc_test(xcc_defined_twice "--bitcode ${cc_t}/undef.c" undef.c)
    set(cc_images)
    foreach(target x86_64-sysv aarch64-aapcs mipsel-o32 arm-aapcs)
        string(REPLACE "-" "_" cc_target_id ${target})
        set(cc_image ${CMAKE_CURRENT_BINARY_DIR}/xcc_run_${cc_target_id}.lisp)
        add_custom_command(OUTPUT ${cc_image}
            COMMAND xcc -t ${target} --lisp -o ${cc_image} ${cc_t}/lower.c
            DEPENDS xcc ${cc_t}/lower.c
            COMMENT "xcc: tests/xcc/lower.c as bitcode for ${target}"
            VERBATIM)
        list(APPEND cc_images ${cc_image})
        xspe_eval_test(xcc_run_${cc_target_id} ${XSPE_CORE} ${XSPE_CBC} ${cc_image} ${cc_t}/lower.lisp)
    endforeach()
    # the same program with each object in the frame (--frame): the lowering
    # without the assignment of registers gives the same answers
    set(cc_image ${CMAKE_CURRENT_BINARY_DIR}/xcc_run_frame.lisp)
    add_custom_command(OUTPUT ${cc_image}
        COMMAND xcc --frame --lisp -o ${cc_image} ${cc_t}/lower.c
        DEPENDS xcc ${cc_t}/lower.c
        COMMENT "xcc: tests/xcc/lower.c as bitcode, objects in the frame"
        VERBATIM)
    list(APPEND cc_images ${cc_image})
    xspe_eval_test(xcc_run_frame ${XSPE_CORE} ${XSPE_CBC} ${cc_image} ${cc_t}/lower.lisp)
    # a program of one or more files, x86_64-sysv, run two ways against one
    # golden file: check(k) in the C bitcode's interpreter (run.lisp), and
    # the same files built by the C compiler of the build with driver.c, on
    # an x86-64 build machine (whose ABI is the target's)
    # a file named libc/F is xcc's C library's tools/xcc/libc/F, lowered with
    # the program; the native build takes the host's C library instead.
    # XCC_ONLY: no native build (the program calls the bitcode's own sys)
    # NO_KIT: no run on the kit of XSPE_MACHINE=cbc (the program stands in for a part of the library)
    # NATIVE_ONLY: only the native build and the ahead-of-time one (the program calls the host by name, which only
    # --native lowers)
    macro(xcc_program name)
        set(cc_srcs)
        set(cc_lib)
        set(cc_native ON)
        set(cc_kit ON)
        set(cc_lowered ON)
        foreach(f ${ARGN})
            if(f STREQUAL "XCC_ONLY")
                set(cc_native OFF)
            elseif(f STREQUAL "NO_KIT")
                set(cc_kit OFF)
            elseif(f STREQUAL "NATIVE_ONLY")
                set(cc_lowered OFF)
            elseif(f MATCHES "^libc/")
                list(APPEND cc_lib ${PROJECT_SOURCE_DIR}/tools/xcc/${f})
            else()
                list(APPEND cc_srcs ${cc_t}/${f})
            endif()
        endforeach()
        if(cc_lowered)
            set(cc_image ${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}.lisp)
            add_custom_command(OUTPUT ${cc_image} ${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}.bin
                COMMAND xcc --lisp -o ${cc_image} --image ${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}.bin
                    ${cc_srcs} ${cc_lib}
                DEPENDS xcc ${cc_srcs} ${cc_lib}
                COMMENT "xcc: tests/xcc ${ARGN} as bitcode"
                VERBATIM)
            list(APPEND cc_images ${cc_image})
            # lowered to C by ctil and run, the words read from their file: the
            # evaluator runs the bitcode at some 20,000 instructions a second,
            # which the library's tests outgrow
            xspe_lower_run(xcc_${name} xcc_${name} ${XSPE_CORE} ${XSPE_CBC}
                ${PROJECT_SOURCE_DIR}/src/lib/package.lisp ${PROJECT_SOURCE_DIR}/src/lib/hosts.lisp
                ${cc_image} ${cc_t}/runfile.lisp NO_ECL)
        endif()
        if(cc_native AND CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64|amd64)$")
            add_executable(xcc_${name}_cc ${cc_t}/driver.c ${cc_srcs})
            target_compile_options(xcc_${name}_cc PRIVATE -w)
            target_link_libraries(xcc_${name}_cc PRIVATE m)
            add_test(NAME xcc_${name}_cc
                COMMAND ${CMAKE_COMMAND} -DPROG=$<TARGET_FILE:xcc_${name}_cc>
                    -DEXPECTED=${XSPE_GOLDEN_DIR}/xcc_${name}.out -P ${cc_t}/native.cmake)
            set_tests_properties(xcc_${name}_cc PROPERTIES LABELS golden)
        endif()
        # in a build of the C bitcode's own machine (XSPE_MACHINE=cbc), a third way: the files with
        # driver.c and the library's start, stdio and system calls as one program (xcc --exe), run by
        # the kit, recompiled
        if(cc_kit AND cc_lowered AND XSPE_MACHINE STREQUAL "cbc" AND TARGET ${XSPE_PREFIX})
            set(cc_kit_lib ${cc_lib})
            foreach(f start.c stdio.c sys.c malloc.c string.c ctype.c stdlib.c)
                list(APPEND cc_kit_lib ${PROJECT_SOURCE_DIR}/tools/xcc/libc/${f})
            endforeach()
            list(REMOVE_DUPLICATES cc_kit_lib)
            set(cc_exe ${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}.exe)
            add_custom_command(OUTPUT ${cc_exe}
                COMMAND xcc --exe ${cc_exe} ${cc_t}/driver.c ${cc_srcs} ${cc_kit_lib}
                DEPENDS xcc ${cc_t}/driver.c ${cc_srcs} ${cc_kit_lib}
                COMMENT "xcc: tests/xcc ${ARGN} with driver.c as a program for the kit"
                VERBATIM)
            list(APPEND cc_images ${cc_exe})
            add_test(NAME xcc_${name}_kit
                COMMAND ${CMAKE_COMMAND} -DKIT=$<TARGET_FILE:${XSPE_PREFIX}> -DIMAGE=${cc_exe}
                    -DEXPECTED=${XSPE_GOLDEN_DIR}/xcc_${name}.out -P ${cc_t}/kit.cmake)
            set_tests_properties(xcc_${name}_kit PROPERTIES LABELS golden TIMEOUT 600)
        endif()
        # ahead of time (tools/cbcaot): the kit's program made with --native, its blocks an object that
        # links with the runtime, run as a binary of its own
        if(cc_kit AND TARGET cbcaot)
            set(cc_aot_lib ${cc_lib})
            foreach(f start.c stdio.c sys.c malloc.c string.c ctype.c stdlib.c)
                list(APPEND cc_aot_lib ${PROJECT_SOURCE_DIR}/tools/xcc/libc/${f})
            endforeach()
            list(REMOVE_DUPLICATES cc_aot_lib)
            set(cc_aot ${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}_aot.exe)
            add_custom_command(OUTPUT ${cc_aot}
                COMMAND xcc --native --exe ${cc_aot} ${cc_t}/driver.c ${cc_srcs} ${cc_aot_lib}
                DEPENDS xcc ${cc_t}/driver.c ${cc_srcs} ${cc_aot_lib}
                COMMENT "xcc: tests/xcc ${ARGN} with driver.c as a native program for cbcaot"
                VERBATIM)
            list(APPEND cc_images ${cc_aot})
            add_test(NAME xcc_${name}_aot
                COMMAND ${CMAKE_COMMAND} -DCBCAOT=$<TARGET_FILE:cbcaot> -DRT=$<TARGET_FILE:cbcaot_rt>
                    -DCC=${CMAKE_C_COMPILER} -DIMAGE=${cc_aot} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}_aot
                    -DEXPECTED=${XSPE_GOLDEN_DIR}/xcc_${name}.out "-DEXEC_REFUSED=${cc_exec_refused_${name}}"
                    -P ${cc_t}/aot.cmake)
            set_tests_properties(xcc_${name}_aot PROPERTIES LABELS golden TIMEOUT 300)
        endif()
    endmacro()
    # an image the host enters through its thunks (tools/cbcaot): aotlib.c with aothost.c, a resolute whose
    # main calls the image's kit_main, as a kit's C would be
    if(TARGET cbcaot)
        add_library(xcc_aot_resolute STATIC ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/unix/unix.c
            ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/unix/media.c ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/unix/oss.c)
        target_compile_definitions(xcc_aot_resolute PRIVATE CTIL_PREFIX=${XSPE_PREFIX}
            "CTIL_ENV_PREFIX=\"${xspe_env_prefix}_\"")
        target_include_directories(xcc_aot_resolute PRIVATE ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/common
            ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/unix ${XSPE_GEN_DIR})
        add_test(NAME xcc_aotlib
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DCBCAOT=$<TARGET_FILE:cbcaot>
                -DLIB=$<TARGET_FILE:cbcaot_lib> -DRESOLUTE=$<TARGET_FILE:xcc_aot_resolute> -DCC=${CMAKE_C_COMPILER}
                -DSRC=${cc_t} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_aotlib -DNM=${CMAKE_NM}
                -DEXPECTED=${XSPE_GOLDEN_DIR}/xcc_aotlib.out -P ${cc_t}/aotlib.cmake)
        set_tests_properties(xcc_aotlib PROPERTIES LABELS golden TIMEOUT 300)
        # the same with a function of seven integer arguments given to the host, whose call is refused by name
        add_test(NAME xcc_aotlib_noway
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DCBCAOT=$<TARGET_FILE:cbcaot>
                -DLIB=$<TARGET_FILE:cbcaot_lib> -DRESOLUTE=$<TARGET_FILE:xcc_aot_resolute> -DCC=${CMAKE_C_COMPILER}
                -DSRC=${cc_t} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_aotlib_noway -DDEFINE=AOT_NO_WAY -DSTATUS=3
                "-DMATCH=pointer to one word 2\ncbcaot: the host called aot_sum7 at 0x[0-9a-f]+, whose signature i:iiiiiii passes the seventh of its 7 integer arguments on the stack, which no way in reads\n$"
                -P ${cc_t}/aotlib.cmake)
        set_tests_properties(xcc_aotlib_noway PROPERTIES LABELS golden TIMEOUT 300)
        # the unix resolute's header built by xcc, its image entered by the resolute's own main: the host's
        # thread-local objects a kit's C reaches, from host threads at once, and a host function that takes
        # and gives structs (resolute.c)
        add_test(NAME xcc_resolute
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DCBCAOT=$<TARGET_FILE:cbcaot>
                -DLIB=$<TARGET_FILE:cbcaot_lib> -DRESOLUTE=$<TARGET_FILE:xcc_aot_resolute> -DCC=${CMAKE_C_COMPILER}
                -DSRC=${cc_t} -DRT=${PROJECT_SOURCE_DIR}/tools/ctil/resolute -DGEN=${XSPE_GEN_DIR}
                -DPREFIX=${XSPE_PREFIX} -DENV=${xspe_env_prefix}_ -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_resolute
                -DEXPECTED=${XSPE_GOLDEN_DIR}/xcc_resolute.out -P ${cc_t}/resolute.cmake)
        set_tests_properties(xcc_resolute PROPERTIES LABELS golden TIMEOUT 300)
        # xcc built by xcc (self.cmake): tools/xcc's C and its library ahead of time, then that xcc on the same
        # files gives the same image, byte for byte (the bootstrap's fixed point)
        file(GLOB cc_self_files ${PROJECT_SOURCE_DIR}/tools/xcc/*.c ${PROJECT_SOURCE_DIR}/tools/xcc/libc/*.c)
        list(SORT cc_self_files)
        # cpu.c's cpumodel.h, which tools/xcc/CMakeLists.txt writes
        list(PREPEND cc_self_files -I ${PROJECT_BINARY_DIR}/tools/xcc/gen)
        add_test(NAME xcc_self
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DCBCAOT=$<TARGET_FILE:cbcaot>
                -DRT=$<TARGET_FILE:cbcaot_rt> -DCC=${CMAKE_C_COMPILER} "-DFILES=${cc_self_files}"
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_self -P ${cc_t}/self.cmake)
        set_tests_properties(xcc_self PROPERTIES TIMEOUT 1500)
        # xcc built by xcc -o (selfexe.cmake): an executable with no system cc, which links a program that runs
        # and makes the build's xcc's image
        file(GLOB cc_selfexe_files ${PROJECT_SOURCE_DIR}/tools/xcc/*.c)
        list(SORT cc_selfexe_files)
        list(PREPEND cc_selfexe_files -I ${PROJECT_BINARY_DIR}/tools/xcc/gen)
        add_test(NAME xcc_selfexe
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DCBCAOT=$<TARGET_FILE:cbcaot>
                -DLIBC=${PROJECT_SOURCE_DIR}/tools/xcc/libc "-DFILES=${cc_selfexe_files}" -DPROG=${cc_t}/process.c
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_selfexe -P ${cc_t}/selfexe.cmake)
        set_tests_properties(xcc_selfexe PROPERTIES TIMEOUT 1500)
        # programs ahead of time alone, with the library (their memory is the host's, past what the
        # bitcode's own machine and its interpreter have): xcc_<name>_aot against golden/xcc_<name>.out, any
        # further arguments given to xcc
        macro(xcc_aot_only name file)
            set(cc_only_files ${cc_t}/${file})
            foreach(f start.c stdio.c sys.c malloc.c string.c ctype.c stdlib.c)
                list(APPEND cc_only_files ${PROJECT_SOURCE_DIR}/tools/xcc/libc/${f})
            endforeach()
            set(cc_only ${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}_aot.exe)
            add_custom_command(OUTPUT ${cc_only}
                COMMAND xcc --native --exe ${cc_only} ${ARGN} ${cc_only_files}
                DEPENDS xcc ${cc_only_files}
                COMMENT "xcc: tests/xcc/${file} as a native program for cbcaot"
                VERBATIM)
            list(APPEND cc_images ${cc_only})
            add_test(NAME xcc_${name}_aot
                COMMAND ${CMAKE_COMMAND} -DCBCAOT=$<TARGET_FILE:cbcaot> -DRT=$<TARGET_FILE:cbcaot_rt>
                    -DCC=${CMAKE_C_COMPILER} -DIMAGE=${cc_only} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_${name}_aot
                    -DEXPECTED=${XSPE_GOLDEN_DIR}/xcc_${name}.out "-DEXEC_REFUSED=${cc_exec_refused_${name}}"
                    -P ${cc_t}/aot.cmake)
            set_tests_properties(xcc_${name}_aot PROPERTIES LABELS golden TIMEOUT 300)
        endmacro()
        # a freed large block's memory goes back to the host (unmap.c reads Linux's /proc)
        if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
            xcc_aot_only(unmap unmap.c)
        endif()
        # middle-sized blocks taken and freed by the million within the addresses map has
        xcc_aot_only(churn churn.c)
        # the allocator's slab table at a small limit
        xcc_aot_only(mallocmax mallocmax.c -DXCC_MALLOC_SLABS=8)
    endif()
    xcc_program(agg agg.c)
    xcc_program(flt flt.c)
    xcc_program(vararg vararg.c libc/string.c)
    xcc_program(statics statics.c)
    # what cbcaot's aotopt (src/rec/aot.lisp) changes in a block, each answer the C compiler's
    xcc_program(aotopt aotopt.c)
    # calls lowered in place (lower.c, "inlining"), each answer a call's; the listing without the call
    xcc_program(inline inline.c)
    add_test(NAME xcc_inline_listing
        COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${cc_t} -P ${cc_t}/inline.cmake)
    # offsets taken by the loads and stores, constants folded, masks as zero-extensions (lower.c, addr_off and
    # gen), each answer the C compiler's; the listing with the folded words
    xcc_program(fold fold.c)
    add_test(NAME xcc_fold_listing
        COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${cc_t} -P ${cc_t}/fold.cmake)
    xcc_program(link link_a.c link_b.c)
    xcc_program(libc libc.c libc/string.c libc/ctype.c libc/stdlib.c)
    # NO_KIT: its own __xcc_pages stands for libc/sys.c's, which the kit's program holds
    xcc_program(malloc malloc.c libc/malloc.c libc/string.c libc/ctype.c libc/stdlib.c NO_KIT)
    xcc_program(sys sys.c libc/sys.c libc/stdio.c libc/malloc.c libc/string.c libc/ctype.c libc/stdlib.c XCC_ONLY)
    xcc_program(printf printf.c libc/stdio.c libc/sys.c libc/malloc.c libc/string.c libc/ctype.c libc/stdlib.c)
    xcc_program(strtod strtod.c libc/strtod.c libc/string.c libc/ctype.c libc/stdlib.c)
    xcc_program(scanf scanf.c libc/scanf.c libc/strtod.c libc/stdio.c libc/sys.c libc/malloc.c libc/string.c
        libc/ctype.c libc/stdlib.c)
    xcc_program(errno errno.c libc/stdio.c libc/sys.c libc/malloc.c libc/string.c libc/ctype.c libc/stdlib.c
        NATIVE_ONLY)
    xcc_program(fork fork.c libc/stdio.c libc/sys.c libc/malloc.c libc/string.c libc/ctype.c libc/stdlib.c NATIVE_ONLY)
    xcc_program(unistd unistd.c libc/sys.c libc/stdio.c libc/malloc.c libc/string.c libc/ctype.c libc/stdlib.c)
    xcc_program(jmp jmp.c)
    # 1 MiB and 8000 bytes nothing initialises: the image file stays under 64 KiB
    xcc_program(bss bss.c)
    # calls of the host with --native: hcall and the host table, a second
    # signature refused by name, no host without --native
    add_test(NAME xcc_hostcall
        COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${PROJECT_SOURCE_DIR} -P ${cc_t}/hostcall.cmake)
    # the cc command line (tools/xcc/README.md, "The cc command line"): -c objects read as one program give the
    # files' words, -E, -std=, -U, -MD, and each flag that xcc does not take yet refused by name
    add_test(NAME xcc_ccline
        COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${PROJECT_SOURCE_DIR}
            -DINC=${PROJECT_BINARY_DIR}/tools/xcc/gen
            -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_ccline -P ${cc_t}/ccline.cmake)
    add_test(NAME xcc_warn
        COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${PROJECT_SOURCE_DIR}
            -DGEN=${PROJECT_BINARY_DIR}/tools/xcc/gen -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_warn -P ${cc_t}/warn.cmake)
    # the link (tools/xcc/README.md, "The link"): a program and xcc's C library to the image cbcaot --exec takes,
    # with cbcstub.sh for that cbcaot (xcc_exec runs the real one)
    if(NOT WIN32)
        add_test(NAME xcc_cclink
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSTUB=${cc_t}/cbcstub.sh -DSRC=${PROJECT_SOURCE_DIR}
                -DAR=${CMAKE_AR} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_cclink -P ${cc_t}/cclink.cmake)
    endif()
    # xcc -o with the real cbcaot (L1): an executable that cbcaot writes, with no linker and no C compiler
    if(TARGET cbcaot)
        add_test(NAME xcc_exec
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${cc_t}/exec.c -DSTART=${cc_t}/start.c
                -DDATAPAGE=${cc_t}/datapage.c -DPOSIX=${cc_t}/process.c
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_exec -P ${cc_t}/exec.cmake)
    endif()
    # the same for AArch64 (cbcaot_a64 and its runtime, XSPE_XCC_A64_CC: N3, N6): the executable and its headers
    # here; with XSPE_XCC_A64_RUN, a command that runs an AArch64 executable with its arguments
    # (tests/xcc/a64run-adb.sh SERIAL, qemu-aarch64), its run, the start's and the data page's (as xcc_exec's)
    set(XSPE_XCC_A64_RUN "" CACHE STRING
        "a command that runs an AArch64 executable of xcc's (tests/xcc/a64run-adb.sh SERIAL, qemu-aarch64): xcc_a64_exec")
    if(TARGET cbcaot_a64_runtime)
        add_test(NAME xcc_a64_exehead
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${cc_t}/exec.c -DXCC_TARGET=aarch64-aapcs
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_a64_exehead -P ${cc_t}/exec.cmake)
        if(XSPE_XCC_A64_RUN)
            separate_arguments(cc_a64_run UNIX_COMMAND "${XSPE_XCC_A64_RUN}")
            add_test(NAME xcc_a64_exec
                COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${cc_t}/exec.c -DSTART=${cc_t}/start.c
                    -DDATAPAGE=${cc_t}/datapage.c -DXCC_TARGET=aarch64-aapcs "-DRUN=${cc_a64_run}"
                    -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_a64_exec
                    -P ${cc_t}/exec.cmake)
            set_tests_properties(xcc_a64_exec PROPERTIES RUN_SERIAL ON)
        endif()
    endif()
    # xcc with no system C compiler (nocc.cmake): a dist's xcc (no XCC_LIBC_DIR, no XCC_CBCAOT) links with the
    # library and cbcaot beside it, and answers cmake/hostcpu.cmake as hostcpu.c does
    if(TARGET cbcaot AND CMAKE_SYSTEM_NAME STREQUAL "Linux")
        file(STRINGS ${PROJECT_SOURCE_DIR}/tools/xcc/CMakeLists.txt cc_nodirs_srcs REGEX "^set\\(xcc_srcs ")
        string(REGEX REPLACE "^set\\(xcc_srcs (.*)\\)$" "\\1" cc_nodirs_srcs "${cc_nodirs_srcs}")
        separate_arguments(cc_nodirs_srcs)
        list(TRANSFORM cc_nodirs_srcs PREPEND ${PROJECT_SOURCE_DIR}/tools/xcc/)
        add_executable(xcc_nodirs ${cc_nodirs_srcs})
        set_target_properties(xcc_nodirs PROPERTIES C_STANDARD 99 C_STANDARD_REQUIRED ON C_EXTENSIONS OFF)
        target_compile_definitions(xcc_nodirs PRIVATE XCC_HOST_LINUX)
        target_include_directories(xcc_nodirs PRIVATE ${PROJECT_BINARY_DIR}/tools/xcc/gen)
        add_test(NAME xcc_nocc
            COMMAND ${CMAKE_COMMAND} -DNODIRS=$<TARGET_FILE:xcc_nodirs> -DCBCAOT=$<TARGET_FILE:cbcaot>
                -DRUNTIME=$<TARGET_FILE:cbcaot_exe> -DCC=${CMAKE_C_COMPILER} -DSRC=${PROJECT_SOURCE_DIR}
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_nocc -P ${cc_t}/nocc.cmake)
        set_tests_properties(xcc_nocc PROPERTIES TIMEOUT 900)
    endif()
    # -march, -mtune, -mcpu, -m32 and -m64 (tools/xcc/README.md, "The CPU of the link"): each level's macros, the
    # queries of cmake/hostcpu.cmake, and the CPU that the link gives cbcaot
    if(NOT WIN32)
        add_test(NAME xcc_march
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSTUB=${cc_t}/cbcstub.sh -DSRC=${PROJECT_SOURCE_DIR}
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_march -P ${cc_t}/march.cmake)
    endif()
    # cmake/xcc.cmake, the compiler module (tools/xcc/README.md, "CMake"): a small project configured with xcc as
    # its C compiler and built by Ninja into xcc's objects
    find_program(xspe_cc_ninja ninja)
    if(xspe_cc_ninja AND NOT WIN32)
        add_test(NAME xcc_cmake
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DSRC=${PROJECT_SOURCE_DIR}
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/xcc_cmake -DNINJA=${xspe_cc_ninja} -P ${cc_t}/cmkxcc.cmake)
    endif()
    add_test(NAME xcc_bss_size
        COMMAND ${CMAKE_COMMAND} -DIMAGE=${CMAKE_CURRENT_BINARY_DIR}/xcc_bss.bin -DMAX=65536 -P ${cc_t}/imagesize.cmake)
    xcc_program(math math.c libc/math.c libc/stdlib.c libc/string.c libc/ctype.c)
    # stage 3 of #214, in a build of the C bitcode's machine: ctil's C and the
    # library built by xcc, run by the kit, lower lower_cbc's files to the C
    # the ctil of the build's C compiler writes, byte for byte
    if(XSPE_MACHINE STREQUAL "cbc" AND TARGET ${XSPE_PREFIX})
        file(GLOB cc_ctil_srcs ${PROJECT_SOURCE_DIR}/tools/btil/src/*.c)
        list(SORT cc_ctil_srcs)
        set(cc_ctil_lib)
        # proc.c and scanf.c: btil's prof.c (--profile) sets its timer with sigaction and reads its samples with sscanf
        foreach(f start.c stdio.c scanf.c sys.c malloc.c string.c ctype.c stdlib.c strtod.c math.c proc.c)
            list(APPEND cc_ctil_lib ${PROJECT_SOURCE_DIR}/tools/xcc/libc/${f})
        endforeach()
        set(cc_ctil_exe ${CMAKE_CURRENT_BINARY_DIR}/xcc_ctil.exe)
        set(cc_lisp_dir ${PROJECT_SOURCE_DIR}/tools/ctil/lisp)
        add_custom_command(OUTPUT ${cc_ctil_exe}
            COMMAND xcc --exe ${cc_ctil_exe} "-DCTIL_PRELUDE=\"${cc_lisp_dir}/prelude.lisp\""
                "-DCTIL_CLSYMS=\"${cc_lisp_dir}/clsyms.lisp\"" ${cc_ctil_srcs} ${cc_ctil_lib}
            DEPENDS xcc ${cc_ctil_srcs} ${cc_ctil_lib}
            WORKING_DIRECTORY ${PROJECT_SOURCE_DIR}/tools/btil/src
            COMMENT "xcc: tools/btil/src with the library, a program for the kit (stage 3)"
            VERBATIM)
        list(APPEND cc_images ${cc_ctil_exe})
        add_test(NAME xcc_stage3
            COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} -DCTIL_OPTS=@${xspe_ctil_optdir}/xcc_stage3.rsp -DKIT=$<TARGET_FILE:${XSPE_PREFIX}>
                -DEXE=${cc_ctil_exe} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/stage3
                "-DINPUT=${XSPE_CORE};${XSPE_CBC};${PROJECT_SOURCE_DIR}/tests/isa/cbc/prog.lisp" -P ${cc_t}/stage3.cmake)
        set_tests_properties(xcc_stage3 PROPERTIES TIMEOUT 1800)
        # an image with a host table: refused by the kit, which calls no host
        add_test(NAME xcc_kithost
            COMMAND ${CMAKE_COMMAND} -DKIT=$<TARGET_FILE:${XSPE_PREFIX}> -DXCC=$<TARGET_FILE:xcc>
                -DSRC=${PROJECT_SOURCE_DIR} -DOUT=${CMAKE_CURRENT_BINARY_DIR} -P ${cc_t}/kithost.cmake)
    endif()
    # xcc builds ctil (#967): the ctil target's own C by xcc -o, with xcc's library and no system cc or linker (L1,
    # B3 to B9), into a binary that lowers this tree's machine to the kit.c the build's ctil wrote, byte for byte.
    # With __unix__: the worker processes and the run cache are the unix path (#967 item 8)
    if(TARGET cbcaot AND TARGET ctil_objs AND kit_c)
        get_target_property(cc_ctil_objs ctil_objs SOURCES)
        get_target_property(cc_ctil_engines ctil_engines3 SOURCES)
        # the engines' include directories (tools/btil/src and the resolutes' common headers) serve every file
        get_target_property(cc_ctil_incs ctil_engines3 INCLUDE_DIRECTORIES)
        set(cc_ctil_aot_srcs)
        foreach(f ${cc_ctil_objs} ${cc_ctil_engines} ${PROJECT_SOURCE_DIR}/tools/btil/src/paths.c)
            if(f MATCHES "\\.c$")
                if(NOT IS_ABSOLUTE ${f})
                    set(f ${PROJECT_SOURCE_DIR}/tools/ctil/${f})
                endif()
                list(APPEND cc_ctil_aot_srcs ${f})
            endif()
        endforeach()
        file(GLOB cc_ctil_aot_lib ${PROJECT_SOURCE_DIR}/tools/xcc/libc/*.c)
        set(cc_ctil_aot_defs "CTIL_PRELUDE=\"${PROJECT_SOURCE_DIR}/tools/ctil/lisp/prelude.lisp\""
            "CTIL_CLSYMS=\"${PROJECT_SOURCE_DIR}/tools/ctil/lisp/clsyms.lisp\"")
        if(NOT CMAKE_BUILD_TYPE STREQUAL "Debug")
            list(APPEND cc_ctil_aot_defs NDEBUG)
        endif()
        # what the build's C compiler defines on a unix host, xcc does not: ctil's worker processes and run cache,
        # and on Linux the workers' end with ctil
        if(UNIX)
            list(APPEND cc_ctil_aot_defs __unix__)
        endif()
        if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
            list(APPEND cc_ctil_aot_defs __linux__)
        endif()
        set(cc_ctil_aot ${CMAKE_CURRENT_BINARY_DIR}/xcc_ctil_aot)
        add_custom_command(OUTPUT ${cc_ctil_aot}
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> "-DDEFS=${cc_ctil_aot_defs}"
                "-DINCS=${cc_ctil_incs}" "-DSRCS=${cc_ctil_aot_srcs}" -DOUT=${cc_ctil_aot} -P ${cc_t}/ctilaot.cmake
            DEPENDS xcc cbcaot ${cc_ctil_aot_srcs} ${cc_ctil_aot_lib} ${cc_t}/ctilaot.cmake
            COMMENT "xcc: ctil's C by xcc -o, with xcc's library and no system cc"
            VERBATIM)
        list(APPEND cc_images ${cc_ctil_aot})
        # a run cache of its own (ctilkit.cmake), none of the build's (-DRUN_CACHE=OFF)
        add_test(NAME xcc_ctil_kit
            COMMAND ${CMAKE_COMMAND} -DCTIL=${cc_ctil_aot} -DRUN_CACHE=OFF -DKITC=${kit_c} -DOUT=${CMAKE_CURRENT_BINARY_DIR}/ctil_kit
                -DSEARCH=${xspe_search_cache} -DWORKERS=${XSPE_CTIL_WORKERS}
                "-DARGS=-R;${xspe_resolutes};--prefix;${XSPE_PREFIX};${kit_lisp};${XSPE_MAIN}"
                -P ${cc_t}/ctilkit.cmake)
        # ctil by xcc is slow yet (#967 item 4): ten times clang's on the ps1 kit, its search cache warm or not
        set_tests_properties(xcc_ctil_kit PROPERTIES TIMEOUT 14400)
        # its workers end with it when it is killed (tools/btil/src/worker.c), as clang's ctil's (core_workkill)
        if(UNIX)
            add_test(NAME xcc_ctil_workkill
                COMMAND sh ${PROJECT_SOURCE_DIR}/tests/core/workkill.sh ${cc_ctil_aot} ${XSPE_CORE}
                    ${PROJECT_SOURCE_DIR}/tests/core/workkill.lisp)
            set_tests_properties(xcc_ctil_workkill PROPERTIES TIMEOUT 120)
        endif()
    endif()
    add_custom_target(xcc_run_images ALL DEPENDS ${cc_images})
    # xcc in Lisp so far (its preprocessor, CPU, command line, parser and lowering): -E of each file for each
    # target, and the command lines of lispopt.txt
    if(TARGET xccl)
        set(cc_lisp_targets "-DTARGETS=x86_64-sysv;aarch64-aapcs;mipsel-o32;arm-aapcs;i386-sysv")
        add_test(NAME xcc_lisp_pp
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DXCCL=$<TARGET_FILE:xccl> -DDIRS=${cc_t}
                -DMODE=-E -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lispcmp "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        # the parser (parse.lisp): the trees, the warnings of tests/xcc and of xcc's own C, the errors
        add_test(NAME xcc_lisp_tree
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DXCCL=$<TARGET_FILE:xccl> -DDIRS=${cc_t}
                -DMODE=--tree -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lisptree "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        add_test(NAME xcc_lisp_warn
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DXCCL=$<TARGET_FILE:xccl>
                "-DDIRS=${cc_t};${PROJECT_SOURCE_DIR}/tools/xcc" "-DMODE=-Wall;-Wextra;-Wconversion;-c"
                -DINC=${PROJECT_BINARY_DIR}/tools/xcc/gen -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lispwarn
                "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        add_test(NAME xcc_lisp_parse
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DXCCL=$<TARGET_FILE:xccl> -DLINES=${cc_t}/lispparse.txt
                "-DMODE=-Wall;-Wextra;-Wconversion;-c" -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lispparse
                "-DTARGETS=x86_64-sysv;mipsel-o32" -P ${cc_t}/lispcmp.cmake)
        add_test(NAME xcc_lisp_opt
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DXCCL=$<TARGET_FILE:xccl>
                -DCASES=${cc_t}/lispopt.txt -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lispopt -P ${cc_t}/lispopt.cmake)
        # the lowering (lower.lisp to lout.lisp): the listing, -k's refusals, --frame, the Lisp, and --native's
        # listing and image of each file and of each line of lisplow.txt, then xcc's own C with its library
        set(cc_lisp_low -DXCC=$<TARGET_FILE:xcc> -DXCCL=$<TARGET_FILE:xccl> -DDIRS=${cc_t} -DLINES=${cc_t}/lisplow.txt)
        add_test(NAME xcc_lisp_lower
            COMMAND ${CMAKE_COMMAND} ${cc_lisp_low} -DMODE=--bitcode -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lisplower
                "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        add_test(NAME xcc_lisp_lowk
            COMMAND ${CMAKE_COMMAND} ${cc_lisp_low} "-DMODE=-k;--bitcode" -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lisplowk
                "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        add_test(NAME xcc_lisp_lowframe
            COMMAND ${CMAKE_COMMAND} ${cc_lisp_low} "-DMODE=--frame;--bitcode"
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lisplowframe "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        add_test(NAME xcc_lisp_lowlisp
            COMMAND ${CMAKE_COMMAND} ${cc_lisp_low} -DMODE=--lisp -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lisplowlisp
                "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        add_test(NAME xcc_lisp_lowexe
            COMMAND ${CMAKE_COMMAND} ${cc_lisp_low} -DMODE=--native -DEXE=1
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lisplowexe "${cc_lisp_targets}" -P ${cc_t}/lispcmp.cmake)
        file(GLOB cc_lisp_self ${PROJECT_SOURCE_DIR}/tools/xcc/*.c)
        list(SORT cc_lisp_self)
        list(PREPEND cc_lisp_self -I ${PROJECT_BINARY_DIR}/tools/xcc/gen)
        set(cc_lisp_self_modes "--native,--bitcode|--native,--exe|--native,--frame,--bitcode|--native,-k,--bitcode")
        add_test(NAME xcc_lisp_self
            COMMAND ${CMAKE_COMMAND} -DXCC=$<TARGET_FILE:xcc> -DXCCL=$<TARGET_FILE:xccl> "-DFILES=${cc_lisp_self}"
                -DLIBC=${PROJECT_SOURCE_DIR}/tools/xcc/libc "-DMODES=${cc_lisp_self_modes}"
                -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lispself -P ${cc_t}/lispself.cmake)
        set_tests_properties(xcc_lisp_pp xcc_lisp_opt xcc_lisp_tree xcc_lisp_warn xcc_lisp_parse xcc_lisp_lower
            xcc_lisp_lowk xcc_lisp_lowframe xcc_lisp_lowlisp xcc_lisp_lowexe xcc_lisp_self PROPERTIES TIMEOUT 900)
    endif()
endif()
include(${CMAKE_CURRENT_LIST_DIR}/kitc.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/kitcc.cmake)
# the EBNF parser generator of xcc's front ends (tools/xcc/ebnf), which needs only ctil: small grammars run in
# the evaluator with what it refuses (xcc_ebnf), and lowered to C and run (lower_ebnf)
set(xcc_ebnf_lisp ${PROJECT_SOURCE_DIR}/src/core/package.lisp ${PROJECT_SOURCE_DIR}/src/core/types.lisp
    ${PROJECT_SOURCE_DIR}/src/core/bits.lisp ${PROJECT_SOURCE_DIR}/src/core/host.lisp
    ${PROJECT_SOURCE_DIR}/src/core/console.lisp ${PROJECT_SOURCE_DIR}/tools/xcc/ebnf/package.lisp
    ${PROJECT_SOURCE_DIR}/tools/xcc/ebnf/read.lisp ${PROJECT_SOURCE_DIR}/tools/xcc/ebnf/first.lisp
    ${PROJECT_SOURCE_DIR}/tools/xcc/ebnf/emit.lisp)
xspe_eval_test(xcc_ebnf ${xcc_ebnf_lisp} ${CMAKE_CURRENT_LIST_DIR}/ebnfgram.lisp ${CMAKE_CURRENT_LIST_DIR}/ebnf.lisp)
xspe_lower_test(ebnf ${xcc_ebnf_lisp} ${CMAKE_CURRENT_LIST_DIR}/ebnfgram.lisp ${CMAKE_CURRENT_LIST_DIR}/ebnflow.lisp)
