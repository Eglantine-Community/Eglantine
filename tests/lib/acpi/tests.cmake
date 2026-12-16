# SPDX-License-Identifier: GPL-3.0-or-later
# ACPI tables and AML (src/lib/acpi), evaluated and lowered (both print the same): PkgLength at each size limit of
# [ACPI66] 20.2.4 (the 4-byte one in acpi_pkglen), an SSDT made from a form (its sum 0, read back as a form and as
# ASL, written again the same), and a q35-shaped set whose table-loader script this test runs as firmware does before it checks the image.
# The golden numbers were checked apart: the PkgLength sizes by the limits 63, 4095 and 1048575 (1 opcode byte,
# the size's integer, the content), the SSDT's ASL compiled by iasl 20250807 to the same AML, the set's offsets
# and commands by the tables' lengths and alignments (FACS 64, others 8).
set(acpi_lib ${XSPE_CORE} ${XSPE_LIB} ${XSPE_ACPI} ${CMAKE_CURRENT_LIST_DIR}/tutil.lisp
    ${CMAKE_CURRENT_LIST_DIR}/acpi.lisp)
xspe_eval_test(acpi_lib ${acpi_lib} ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
xspe_lower_run(lower_acpi_lib acpi_lib ${acpi_lib})
# PkgLength's 4-byte limit, on a MiB: lowered only
xspe_lower_run(acpi_pkglen acpi_pkglen ${XSPE_CORE} ${XSPE_LIB} ${XSPE_ACPI} ${CMAKE_CURRENT_LIST_DIR}/tutil.lisp
    ${CMAKE_CURRENT_LIST_DIR}/pkglen.lisp)
# The tools (tools/acpi) on files: the q35-shaped set of q35set.lsp made and checked, its tables printed as forms
# and made again to the same bytes; with iasl (ACPICA), each table disassembled by iasl -d without an error, and
# ASL samples compiled by iasl, printed as ASL by acpidis and compiled again to the same AML, and iasl's templates
# of 13 tables (iasl -T) checked and taken through their forms to the same bytes.
if(TARGET acpiasm)
    find_program(XSPE_IASL iasl)
    add_test(NAME acpi_tools
        COMMAND ${CMAKE_COMMAND} -DDIS=$<TARGET_FILE:acpidis> -DASM=$<TARGET_FILE:acpiasm>
            -DCHK=$<TARGET_FILE:acpichk> -DIASL=${XSPE_IASL} -DSRC=${CMAKE_CURRENT_LIST_DIR}
            -DOUT=${CMAKE_CURRENT_BINARY_DIR}/acpi_tools -P ${CMAKE_CURRENT_LIST_DIR}/tools.cmake)
    set_tests_properties(acpi_tools PROPERTIES SKIP_RETURN_CODE 77)
endif()
# The ACPI options of every machine with ACPI (src/run/machine.lisp's (:acpi), src/lib/acpi/option.lisp) on a test
# machine that names them (runopt.lisp): --help, the header options, a merged dump, refusals
if(TARGET acpiasm AND XSPE_VULKAN_INCLUDE AND XSPE_VULKAN_LIB)
    add_test(NAME acpi_options
        COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> ${xspe_test_caches} -DCTIL_OPTS=@${xspe_ctil_optdir}/acpi_options.rsp -DPREFIX=${XSPE_PREFIX} ${XSPE_CC_ARG}
            -DRT=${PROJECT_SOURCE_DIR}/tools/ctil/resolute -DVKINC=${XSPE_VULKAN_INCLUDE} -DVKLIB=${XSPE_VULKAN_LIB}
            "-DINPUT=${XSPE_CORE};${XSPE_LIB};${XSPE_ACPI};${XSPE_SPIRV};${XSPE_VK};${XSPE_PRESENT};${XSPE_RUN};${CMAKE_CURRENT_LIST_DIR}/runopt.lisp"
            -DASM=$<TARGET_FILE:acpiasm> -DSRC=${CMAKE_CURRENT_LIST_DIR}
            -DOUT=${CMAKE_CURRENT_BINARY_DIR}/acpi_options -P ${CMAKE_CURRENT_LIST_DIR}/runopt.cmake)
    set_tests_properties(acpi_options PROPERTIES TIMEOUT 600)
endif()
