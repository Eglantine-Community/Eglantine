# SPDX-License-Identifier: GPL-3.0-or-later
# Toaplan 1 arcade board (src/sys/toaplan1/README.md): Motorola 68000 at 10 MHz
# (src/isa/m68k, model m68000, XSPE_M68K_BUS), Zilog Z80 sound CPU at 3.5 MHz
# (src/isa/z80), Yamaha YM2151 OPM 8-ch 4-op FM (src/dev/audio/ym2151), 320x240 4-layer
# scrolling 8x8 tilemaps + 128 16x16 sprites + 1024-colour RGB555 palette,
# shared Z80 RAM/latch, JAMMA inputs, and flat / TP1! bundle loader.
set(XSPE_MACHINE_NAME "Toaplan 1")
set(XSPE_MACHINE_MAKER "Toaplan")
set(XSPE_MACHINE_KIND arcade)
set(XSPE_GUESTS m68k z80)
xspe_machine_models(m68k m68000 REQUIRE m68000)
set(XSPE_M68K_BUS ON)
set(XSPE_MACHINE_BASE dev/audio/ym2151)
set(XSPE_MACHINE_MODES hle)
set(XSPE_MACHINE_CPU m68000)
set(XSPE_MACHINE_GPUS vk sw)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/show.lisp ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
set(XSPE_MACHINE_ABI none)
