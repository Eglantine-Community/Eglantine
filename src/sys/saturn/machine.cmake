# SPDX-License-Identifier: GPL-3.0-or-later
# Saturn (src/sys/saturn/README.md): dual Hitachi SH-2 (SH7604) at 28.6 MHz (src/isa/sh, model sh2,
# big-endian, accesses routed through the machine's memory map via XSPE_SH_BUS), SH7604 DIVU/FRT
# on-chip peripherals, 2 MiB Work RAM (WRAM-L + WRAM-H), SCU DMA/interrupts/timers, SMPC
# (SSHON/SSHOFF/INTBACK), VDP1 command processor & framebuffer, VDP2 CRAM/NBG0/back-screen
# compositor, and raw binary / IP.BIN / ELF32 loader.
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "Sega Saturn")
set(XSPE_MACHINE_MAKER "Sega")
set(XSPE_MACHINE_KIND home)
set(XSPE_GUESTS sh)
xspe_machine_models(sh sh2 REQUIRE sh2)
set(XSPE_SH_BUS ON)
set(XSPE_MACHINE_MODES hle)
set(XSPE_MACHINE_CPU sh2)
set(XSPE_MACHINE_GPUS vk sw)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/show.lisp ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
set(XSPE_MACHINE_ABI sh-elf)
