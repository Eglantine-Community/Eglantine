# SPDX-License-Identifier: GPL-3.0-or-later
# Dreamcast (src/sys/dc/README.md): Hitachi SH-4 at 200 MHz (src/isa/sh, model sh4,
# accesses routed through the machine's memory map via XSPE_SH_BUS), 16 MiB Main RAM,
# 8 MiB VRAM, 2 MiB AICA Sound RAM, Holly System Bus & interrupt routing, PowerVR2 (CLX2)
# display registers and framebuffer scan-out (RGB555/RGB565/RGB888/XRGB8888), SH-4 P4
# TMU/SCIF/INTC peripherals, and 1ST_READ.BIN / ELF32 loader. Runs in the SH-4 interpreter.
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "Sega Dreamcast")
set(XSPE_MACHINE_MAKER "Sega")
set(XSPE_MACHINE_KIND home)
set(XSPE_GUESTS sh)
xspe_machine_models(sh sh4 REQUIRE sh4)
set(XSPE_SH_BUS ON)
set(XSPE_MACHINE_MODES hle)
set(XSPE_MACHINE_CPU sh4)
set(XSPE_MACHINE_GPUS vk sw)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/show.lisp ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
# its programs follow the SuperH ELF calling convention (src/core/abi.lisp)
set(XSPE_MACHINE_ABI sh-elf)
