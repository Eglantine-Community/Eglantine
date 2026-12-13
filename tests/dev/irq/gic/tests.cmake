# SPDX-License-Identifier: GPL-3.0-or-later
# The GICv2 (src/dev/irq/gic), in a build whose machine has one (the nx
# machine's lle mode): a GIC of its own, no CPU.
if(XSPE_GIC)
    xspe_eval_test(dev_gic ${XSPE_CORE} ${XSPE_LIB} ${XSPE_DEV} ${XSPE_GIC} ${CMAKE_CURRENT_LIST_DIR}/gic.lisp)
endif()
