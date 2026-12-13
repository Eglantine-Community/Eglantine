# SPDX-License-Identifier: GPL-3.0-or-later
# The Dell Dimension XPS H266 (README.md): a Pentium II 266 on Intel's 440FX PCIset (the 82441FX PMC) and the
# PIIX3, 72-pin EDO SIMMs in two banks, the firmware the user gives (Dell's BIOS). A full system: lle only. The
# CPU's modes are IA-32's (src/isa/x86/ia32: real-address, protected and virtual-8086 mode, paging, SMM) on the
# pentium2 model; interpreted.
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "Dimension XPS H266")
set(XSPE_MACHINE_MAKER "Dell")
set(XSPE_MACHINE_KIND computer)
set(XSPE_GUESTS x86)
# the CPU's accesses go through the machine's map (cpu.lisp) and the system level
set(XSPE_I386_BUS ON)
set(XSPE_I386_SYSTEM ON)
# the CPU model: the Pentium II (Klamath), src/isa/x86/ia32/model/pentium2.lisp
if(NOT DEFINED CACHE{XSPE_I386_MODELS})
    set(XSPE_I386_MODELS pentium2 CACHE STRING
        "i386 CPU models: src/isa/i386/model/<model>.lisp, a list, in load order (the first keeps the names)")
endif()
if(NOT DEFINED CACHE{XSPE_I386_FEATURES})
    set(XSPE_I386_FEATURES "" CACHE STRING "IA-32 optional features of the model (a list: mmx, sep, fxsr, sse)")
endif()
set(XSPE_MACHINE_MODES lle)
# the firmware runs with no IMAGE; a run with one needs --bios too (tests/run/kitopts.cmake)
set(XSPE_MACHINE_IMAGE_OPTIONAL ON)
set(XSPE_MACHINE_IMAGE_ARGS --bios no-such-bios.bin)
set(XSPE_MACHINE_CPU ${XSPE_I386_MODELS})
# the devices of src/dev the board's glue uses (src/sys/xpsh266/files.cmake)
set(XSPE_MACHINE_DEVICE_AREAS dev/dev dev/bus/pci dev/irq/i8259 dev/timer/i8254 dev/timer/rtc dev/irq/lapic dev/storage/blk dev/storage/ata dev/video/vga dev/input/ps2
    dev/bus/isa dev/storage/pflash)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/show.lisp ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
