# SPDX-License-Identifier: GPL-3.0-or-later
# An SPI bus of four chip selects and its register-addressed slaves
# (spi.lisp), and the parts of the Switch's board that derive from the slave
# (parts.lisp: the LSM6DS3H six-axis sensor). On the baseline device
# (src/dev/dev).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/spi.lisp
    ${CMAKE_CURRENT_LIST_DIR}/parts.lisp)
