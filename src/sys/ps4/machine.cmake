# SPDX-License-Identifier: GPL-3.0-or-later
# The PlayStation 4: the APU's Jaguar cores (x86-64, src/isa/x86 as a
# guest), its GCN GPU (Liverpool, gfx7: src/isa/gcn); the Orbis OS's loader
# and CPU shared with the PS5 (src/os/orbis), the PS4's own parts
# (src/sys/ps4). The binary interprets the CPU (no x86 -> x86 pair yet) and
# never jumps into guest code (src/sys/ps4/README.md).
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "PlayStation 4")
set(XSPE_MACHINE_MAKER "Sony")
set(XSPE_MACHINE_KIND home)
set(XSPE_GUESTS x86 gcn pm4)
# the Orbis family's shared area, before the machine's own files; its
# build-time parameters for this machine (SELF version, address layout)
set(XSPE_MACHINE_OS orbis)
set(XSPE_ORBIS_PARAMS ${CMAKE_CURRENT_LIST_DIR}/params.lisp)
# the Orbis HLE and the PS4's (the OS's libraries by NID), in areas of their
# own: nothing of the loader, the CPU, the memory map or the GPU depends on
# them (they call its hooks). They are HLE areas (docs/design.md, "Build
# switches"): in the build with the hle switch on (XSPE_MODE=hle, the
# default). XSPE_MODE=lle leaves them out: the machine loads and runs raw,
# every import unresolved, until there is a kernel and firmware to run.
set(XSPE_MACHINE_MODES hle lle)
set(XSPE_MACHINE_AREAS os/orbis/hle sys/ps4/hle)
set(XSPE_MACHINE_HLE_AREAS os/orbis/hle sys/ps4/hle)
# the binary only: the entry
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
# the calling convention its programs are compiled to (src/core/abi.lisp: the HLE's arguments, the stack's facts)
set(XSPE_MACHINE_ABI sysv-x86-64)
