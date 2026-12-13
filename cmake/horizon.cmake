# SPDX-License-Identifier: GPL-3.0-or-later
# Horizon's table made from a ScarletNX tree and committed (docs/design.md, "Tables of another project"):
#   src/os/horizon/gen/svc.lisp          the SVC table (tools/isagen/svcgen.lisp) from src/nx/hle/svc/hos.svc
# A build reads the committed files and needs no ScarletNX tree. They are made again only on request: with
# -DXSPE_REGEN=ON and -DXSPE_SCARLETNX_DIR=<a ScarletNX checkout>, the target horizon_svc_gen
# rewrites it and the test horizon_svc_regen checks it (tools/isagen/sources.cmake) (docs/refs.md [SCARLETNX] names the commit it was last made
# from). The IPC interfaces and the nn hooks are not made: they are declared in Lisp (src/os/horizon/ipc/README.md
# and src/os/horizon/nn/README.md, "Declarations").
set(XSPE_SCARLETNX_DIR "" CACHE PATH "a ScarletNX checkout: with XSPE_REGEN, the input of the tables made from it")
set(XSPE_SVC_LISP ${PROJECT_SOURCE_DIR}/src/os/horizon/gen/svc.lisp)
if(XSPE_REGEN AND XSPE_SCARLETNX_DIR)
    set(XSPE_HOS_SVC ${XSPE_SCARLETNX_DIR}/src/nx/hle/svc/hos.svc)
    if(NOT EXISTS ${XSPE_HOS_SVC})
        message(FATAL_ERROR "XSPE_SCARLETNX_DIR=${XSPE_SCARLETNX_DIR}: no src/nx/hle/svc/hos.svc")
    endif()
endif()
