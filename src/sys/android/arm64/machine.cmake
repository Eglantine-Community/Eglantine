# SPDX-License-Identifier: GPL-3.0-or-later
# Android arm64 target (src/sys/android/arm64/README.md): AArch64 EL0 (src/isa/a64,
# model el0) composed with the ISA-parametric Android OS/HLE layer (src/os/android).
# the machine's short name, its maker and its kind, for the front ends (docs/machines.md, "The names")
set(XSPE_MACHINE_NAME "Android arm64")
set(XSPE_MACHINE_KIND phone)
set(XSPE_GUESTS a64)
if(NOT DEFINED CACHE{XSPE_A64_MODEL})
    set(XSPE_A64_MODEL el0 CACHE STRING "AArch64 CPU model: src/isa/a64/model/<model>.lisp")
endif()
set(XSPE_MACHINE_OS android)
set(XSPE_MACHINE_MODES hle)
set(XSPE_MACHINE_CPU ${XSPE_A64_MODEL})
set(XSPE_MACHINE_GPUS vk sw)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/show.lisp ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
set(XSPE_MACHINE_ABI aapcs64)
