# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox Series X|S (src/sys/xsx/README.md): a Gen9 (GDK) title is an
# x86-64 PE32+ executable that imports the console's DLLs. Its CPU is
# x86-64 (src/isa/x86 as a guest, interpreted), run by the shared x86-64
# area (src/sys/x64, loaded by src/os/xbox with this machine's parameters:
# the Windows x64 ABI, the thunks' range). The Xbox family's memory map and
# the start of a title are src/os/xbox's (XSPE_MACHINE_OS), with this
# machine's profile. The console DLLs' functions are an HLE area of their
# own (src/os/xbox/hle): nothing of the loader or the CPU depends on it. D3D12 is the dx12 ISA's model
# xs12 (src/isa/dx12/model/xs12.lisp, the feature level 12_2 and the console's D3D12X extensions), with
# DXIL programs on native RDNA2 (dxilrdna, dx12rdna).
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "Xbox Series X|S")
set(XSPE_MACHINE_MAKER "Microsoft")
set(XSPE_MACHINE_KIND home)
set(XSPE_GUESTS x86 rdna dx12)   # rdna before dx12: dx12's surf.lisp reads isa.rdna's tile offset (src/isa/dx12/files.cmake)
set(XSPE_MACHINE_OS xbox)
set(XSPE_X64_PARAMS ${CMAKE_CURRENT_LIST_DIR}/params.lisp)
set(XSPE_XBOX_PROFILE ${CMAKE_CURRENT_LIST_DIR}/profile.lisp)
# the Direct3D 12 model (src/isa/dx12/files.cmake reads it from the cache): the Xbox's, unless -D names another
if(NOT DEFINED CACHE{XSPE_DX12_MODEL})
    set(XSPE_DX12_MODEL xs12 CACHE STRING "Direct3D 12 model: src/isa/dx12/model/<model>.lisp")
endif()
set(XSPE_MACHINE_MODES hle)
set(XSPE_MACHINE_AREAS os/xbox/hle)
set(XSPE_MACHINE_HLE_AREAS os/xbox/hle)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
# the calling convention its programs are compiled to (src/core/abi.lisp): Microsoft x64
set(XSPE_MACHINE_ABI win64)
