# SPDX-License-Identifier: GPL-3.0-or-later
# The virtual DLLs (src/sys/win32), in any build:
# - win32_spec_regen: tools/winspec on the Wine tree XSPE_WINE_DIR names would change none of the committed
#   files (XSPE_REGEN, cmake/win32.cmake)
if(XSPE_REGEN AND XSPE_WINSPEC)
    add_test(NAME win32_spec_regen COMMAND ${XSPE_WINSPEC} --check)
endif()
# - win32_decls: ctil reads and expands the area (no kit; the packages it uses, not their files): every DLL's form accepted, the tables' counts
#   (decls.lisp), the declarations in core's hook grammar
set(win32_decls_in ${PROJECT_SOURCE_DIR}/src/core/package.lisp ${PROJECT_SOURCE_DIR}/src/core/abi.lisp
    ${PROJECT_SOURCE_DIR}/src/core/hook.lisp
    ${PROJECT_SOURCE_DIR}/src/lib/package.lisp ${PROJECT_SOURCE_DIR}/src/isa/x86/package.lisp
    ${PROJECT_SOURCE_DIR}/src/sys/x64/package.lisp)
block(SCOPE_FOR VARIABLES PROPAGATE win32_decls_in)
    set(XSPE_LISP)
    include(${PROJECT_SOURCE_DIR}/src/os/win32/files.cmake)
    list(APPEND win32_decls_in ${XSPE_LISP} ${CMAKE_CURRENT_LIST_DIR}/decls.lisp)
endblock()
add_test(NAME win32_decls COMMAND $<TARGET_FILE:ctil> @${xspe_ctil_optdir}/win32_decls.rsp --eval ${xspe_ctil_cache_args} ${win32_decls_in})
set_tests_properties(win32_decls PROPERTIES PASS_REGULAR_EXPRESSION "PASS: 649 DLLs")
