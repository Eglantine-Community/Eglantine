# SPDX-License-Identifier: GPL-3.0-or-later
# The PS Vita's tables, made from a ScarletNX tree and committed (docs/design.md, "Tables of another project"):
#   src/sys/vita/gen/nid.lisp   the system functions by NID, their names and arguments
#                               (tools/isagen/vnidgen.lisp), from src/vita/hle/*.hook
# A build reads the committed file and needs no ScarletNX tree. It is made again only on request: with
# -DXSPE_REGEN=ON and -DXSPE_SCARLETNX_DIR=<a ScarletNX checkout> (cmake/horizon.cmake), the target vita_nid_gen
# rewrites it and the test vita_nid_regen checks it (tools/isagen/sources.cmake).
set(XSPE_VITA_NID_LISP ${PROJECT_SOURCE_DIR}/src/sys/vita/gen/nid.lisp)
