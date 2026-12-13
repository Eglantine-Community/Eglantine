# SPDX-License-Identifier: GPL-3.0-or-later
# The H4 Bluetooth controller (src/dev/net/bt) with the BCM4356A3's identity,
# behind Tegra's UART (src/dev/soc/tegra/uart.lisp) on a serial line
# (src/dev/io/serial), in a build with them (the nx machine's lle mode): the
# HCI exchange Horizon's bluetooth sysmodule starts with, the patch, the
# vendor commands, the inquiry, the loss of step and the reset line.
if(XSPE_TEGRA AND XSPE_BT)
    xspe_eval_test(dev_bt ${XSPE_CORE} ${XSPE_LIB} ${XSPE_DEV} ${XSPE_I2C} ${XSPE_SPI} ${XSPE_SERIAL} ${XSPE_BT}
        ${XSPE_GPIO} ${XSPE_FB} ${XSPE_BLK} ${XSPE_SDCARD} ${XSPE_SDHCI} ${XSPE_TEGRA} ${CMAKE_CURRENT_LIST_DIR}/bt.lisp)
    # the same code lowered to C and run, as the kit has it: Horizon's first commands
    xspe_lower_run(lower_dev_bt dev_bt ${XSPE_CORE} ${XSPE_LIB} ${XSPE_DEV} ${XSPE_I2C} ${XSPE_SPI} ${XSPE_SERIAL}
        ${XSPE_BT} ${XSPE_GPIO} ${XSPE_FB} ${XSPE_BLK} ${XSPE_SDCARD} ${XSPE_SDHCI} ${XSPE_TEGRA}
        ${CMAKE_CURRENT_LIST_DIR}/lower.lisp NO_ECL)
endif()
