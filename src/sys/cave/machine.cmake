# SPDX-License-Identifier: GPL-3.0-or-later
# CAVE 1st-Generation 68000 arcade board (src/sys/cave/README.md): Motorola 68000
# at 16 MHz (src/isa/m68k, model m68000, XSPE_M68K_BUS), Yamaha YM2413 OPLL 9-ch
# FM (src/dev/audio/ym2413), OKI MSM6295 4-ch ADPCM (src/dev/audio/msm6295), 320x240 3-layer
# scrolling tilemaps + 256 16x16 sprites + 32768-entry RGB555 palette, JAMMA
# inputs, and flat / CAVE multi-ROM bundle loader.
set(XSPE_MACHINE_NAME "CAVE 1st Gen")
set(XSPE_MACHINE_MAKER "CAVE")
set(XSPE_MACHINE_KIND arcade)
set(XSPE_GUESTS m68k)
xspe_machine_models(m68k m68000 REQUIRE m68000)
set(XSPE_M68K_BUS ON)
set(XSPE_MACHINE_BASE dev/audio/ym2413 dev/audio/msm6295)
set(XSPE_MACHINE_MODES hle)
set(XSPE_MACHINE_CPU m68000)
set(XSPE_MACHINE_GPUS vk sw)
set(XSPE_MACHINE_MAIN ${CMAKE_CURRENT_LIST_DIR}/show.lisp ${CMAKE_CURRENT_LIST_DIR}/main.lisp)
set(XSPE_MACHINE_ABI none)
