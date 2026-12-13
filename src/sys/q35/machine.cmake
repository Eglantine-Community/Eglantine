# SPDX-License-Identifier: GPL-3.0-or-later
# A generic PC as QEMU's q35 machine type models it (README.md): the Q35 MCH and ICH9, one x86-64 CPU, the
# firmware the user gives (SeaBIOS). A full system: lle only. The CPU's legacy and compatibility modes are
# IA-32's (src/isa/x86/ia32), its 64-bit mode x86-64's (src/isa/x86), on one system level
# (src/isa/x86/ia32: sys.lisp, paging.lisp, long.lisp: real-address, protected and IA-32e mode, paging,
# interrupts); interpreted.
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "PC (Q35)")
set(XSPE_MACHINE_KIND computer)
set(XSPE_GUESTS x86)
# the CPU's accesses go through the machine's map (cpu.lisp: paging, then RAM, the BIOS, MMIO) and the system level
set(XSPE_I386_BUS ON)
set(XSPE_I386_SYSTEM ON)
set(XSPE_X86_BUS ON)
set(XSPE_X86_SYSTEM ON)
# the CPU model: QEMU's qemu64, an x86-64 processor (src/isa/x86/ia32/model/qemu64.lisp), unless the user's
# -DXSPE_I386_MODELS or -DXSPE_I386_FEATURES says otherwise (i686 with mmx fxsr sse: a P6 family one)
if(NOT DEFINED CACHE{XSPE_I386_MODELS})
    set(XSPE_I386_MODELS qemu64 CACHE STRING
        "i386 CPU models: src/isa/i386/model/<model>.lisp, a list, in load order (the first keeps the names)")
endif()
if(NOT DEFINED CACHE{XSPE_I386_FEATURES})
    set(XSPE_I386_FEATURES "" CACHE STRING "IA-32 optional features of the model (a list: mmx, sep, fxsr, sse)")
endif()
set(XSPE_MACHINE_MODES lle)
# the firmware runs with no IMAGE (main.lisp's MACHINE-IMAGE-OPTIONAL-P); a run with one needs --bios too
# (tests/run/kitopts.cmake)
set(XSPE_MACHINE_IMAGE_OPTIONAL ON)
set(XSPE_MACHINE_IMAGE_ARGS --bios no-such-bios.bin)
set(XSPE_MACHINE_CPU ${XSPE_I386_MODELS})
# the devices of src/dev the board's glue uses (src/sys/q35/files.cmake)
set(XSPE_MACHINE_DEVICE_AREAS dev/dev dev/bus/pci dev/irq/i8259 dev/timer/i8254 dev/timer/rtc dev/io/uart dev/misc/fwcfg dev/irq/ioapic dev/irq/lapic
    dev/timer/hpet dev/timer/acpipm dev/storage/blk dev/storage/ata dev/storage/ahci dev/video/vga dev/input/ps2 dev/bus/isa dev/audio/opl dev/audio/sb16 dev/audio/gus dev/storage/pflash)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/show.lisp ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
