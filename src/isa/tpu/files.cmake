# SPDX-License-Identifier: GPL-3.0-or-later
# Google's TPU v1 (src/isa/tpu/README.md, package ISA.TPU): the semantics of its five key instructions,
# the model tpu-v1 with the sizes of [TPU-V1]. The encoding and the host role are refused.
set(xspe_tpu_d ${CMAKE_CURRENT_LIST_DIR})
set(XSPE_TPU ${xspe_tpu_d}/package.lisp ${xspe_tpu_d}/state.lisp ${xspe_tpu_d}/sem.lisp)
list(APPEND XSPE_LISP ${XSPE_TPU})
