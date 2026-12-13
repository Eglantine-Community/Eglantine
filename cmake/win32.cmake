# SPDX-License-Identifier: GPL-3.0-or-later
# The Windows DLLs' exports (src/os/win32/dll: one file a DLL), stubs made from a Wine tree's spec files and
# committed (docs/design.md, "Tables of another project"); facts only, names, ordinals, argument kinds and
# forwards (docs/refs.md [WINESRC]). The files are patched, not overwritten: the forms written by hand in them
# are kept (tools/winspec/winspec.py). Made again only on request: with -DXSPE_REGEN=ON and
# -DXSPE_WINE_DIR=<a Wine checkout>, the target win32_spec_gen patches them and the test win32_spec_regen
# (tests/os/win32/tests.cmake) checks that a run would change nothing.
set(XSPE_WINE_DIR "" CACHE PATH "a Wine checkout: with XSPE_REGEN, the input of src/os/win32/dll")
set(XSPE_WIN32_DLL_DIR ${PROJECT_SOURCE_DIR}/src/os/win32/dll)
if(XSPE_REGEN AND XSPE_WINE_DIR)
    find_package(Python3 COMPONENTS Interpreter REQUIRED)
    if(NOT EXISTS ${XSPE_WINE_DIR}/dlls/kernel32/kernel32.spec)
        message(FATAL_ERROR "XSPE_WINE_DIR=${XSPE_WINE_DIR}: no dlls/kernel32/kernel32.spec")
    endif()
    set(XSPE_WINSPEC ${Python3_EXECUTABLE} -I ${PROJECT_SOURCE_DIR}/tools/winspec/winspec.py
        --wine ${XSPE_WINE_DIR} --out ${XSPE_WIN32_DLL_DIR} CACHE INTERNAL "")
    add_custom_target(win32_spec_gen
        COMMAND ${XSPE_WINSPEC}
        COMMENT "winspec: src/os/win32/dll patched from Wine's spec files"
        VERBATIM)
else()
    unset(XSPE_WINSPEC CACHE)
endif()
