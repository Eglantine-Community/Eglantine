# SPDX-License-Identifier: GPL-3.0-or-later
# The Xbox Series X|S machine's files that its HLE area (src/os/xbox/hle) calls: the D3D12 frame hooks, by GPU host.
# This area loads before the HLE, whose xd3gfx.lisp calls them, and after the presenter.
if(XSPE_GPU_HAS_VK)
    list(APPEND XSPE_LISP ${CMAKE_CURRENT_LIST_DIR}/gpupresent.lisp)
else()
    list(APPEND XSPE_LISP ${CMAKE_CURRENT_LIST_DIR}/gpunone.lisp)
endif()
