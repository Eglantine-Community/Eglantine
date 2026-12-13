# SPDX-License-Identifier: GPL-3.0-or-later
# An I2C bus and its register-addressed slaves (i2c.lisp), and the parts of
# the Switch's board that derive from the slave (parts.lisp: MAX77620 and
# its RTC, MAX77621, BQ24193, MAX17050, TMP451). On the baseline device
# (src/dev/dev).
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/i2c.lisp
    ${CMAKE_CURRENT_LIST_DIR}/parts.lisp)
