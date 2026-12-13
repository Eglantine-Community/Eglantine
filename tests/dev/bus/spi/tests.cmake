# SPDX-License-Identifier: GPL-3.0-or-later
# Tegra's SPI controller (src/dev/soc/tegra/spi.lisp) and the SPI bus with the
# LSM6DS3H six-axis sensor (src/dev/bus/spi), in a build with them (the nx
# machine's lle mode): Horizon's sequence on SPI4, PIO transfers, the
# sensor's registers.
if(XSPE_TEGRA AND XSPE_SPI)
    xspe_eval_test(dev_spi ${XSPE_CORE} ${XSPE_LIB} ${XSPE_DEV} ${XSPE_I2C} ${XSPE_SPI} ${XSPE_SERIAL} ${XSPE_GPIO} ${XSPE_FB}
        ${XSPE_BLK} ${XSPE_SDCARD} ${XSPE_SDHCI} ${XSPE_TEGRA} ${CMAKE_CURRENT_LIST_DIR}/spi.lisp)
    # the same code lowered to C and run, as the kit has it: a few of the transfers
    xspe_lower_run(lower_dev_spi dev_spi ${XSPE_CORE} ${XSPE_LIB} ${XSPE_DEV} ${XSPE_I2C} ${XSPE_SPI} ${XSPE_SERIAL} ${XSPE_GPIO}
        ${XSPE_FB} ${XSPE_BLK} ${XSPE_SDCARD} ${XSPE_SDHCI} ${XSPE_TEGRA} ${CMAKE_CURRENT_LIST_DIR}/lower.lisp NO_ECL)
endif()
