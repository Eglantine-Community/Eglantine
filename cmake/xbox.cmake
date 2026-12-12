# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox's kernel exports, made from an nxdk tree and committed (docs/design.md, "Tables of another project"):
#   src/sys/xbox/kernel/gen/exports.lisp   xboxkrnl.exe's exports by ordinal (tools/isagen/xkgen.lisp), from nxdk's
#                                          lib/xboxkrnl/xboxkrnl.exe.def ([NXDK], CC0-1.0)
# A build reads the committed file and needs no nxdk tree. It is made again only on request: with
# -DXSPE_REGEN=ON and -DXSPE_NXDK_DIR=<an nxdk checkout>, the target xbox_krnl_gen rewrites it and the test
# xbox_krnl_regen checks it (tools/isagen/sources.cmake).
set(XSPE_NXDK_DIR "" CACHE PATH "an nxdk checkout: with XSPE_REGEN, the input of src/sys/xbox/kernel/gen/exports.lisp")
set(XSPE_XBOX_EXPORTS_LISP ${PROJECT_SOURCE_DIR}/src/sys/xbox/kernel/gen/exports.lisp)
