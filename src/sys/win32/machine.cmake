# SPDX-License-Identifier: GPL-3.0-or-later
# Windows x64 (src/os/win32/README.md): a program is an x86-64 PE32+
# executable that imports Windows' DLLs. Its CPU is x86-64 (src/isa/x86 as
# a guest, interpreted), run by the shared x86-64 area (src/sys/x64,
# XSPE_MACHINE_BASE: the CPU, the PE32+ loader) with this machine's
# parameters (params.lisp). The Windows OS/HLE layer (src/os/win32: the
# virtual DLLs, one file a DLL) comes next, then the process (os/win32/nt:
# the memory map, the DLL manager and its dispatch, the PEB and the TEBs,
# the start), both HLE areas. A DLL found in an override directory
# (--dll-dir) takes the place of the virtual DLL of its name.
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "Windows programs")
set(XSPE_MACHINE_MAKER "Microsoft")
set(XSPE_MACHINE_KIND program)
set(XSPE_GUESTS x86)
set(XSPE_MACHINE_BASE sys/x64)
set(XSPE_X64_PARAMS ${CMAKE_CURRENT_LIST_DIR}/params.lisp)
set(XSPE_MACHINE_MODES hle)
set(XSPE_MACHINE_AREAS os/win32 os/win32/nt)
set(XSPE_MACHINE_HLE_AREAS os/win32 os/win32/nt)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
# the calling convention its programs are compiled to (src/core/abi.lisp): Microsoft x64
set(XSPE_MACHINE_ABI win64)
