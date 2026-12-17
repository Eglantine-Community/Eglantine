# SPDX-License-Identifier: GPL-3.0-or-later
# The HLE of the Xbox Series X|S's console DLLs (hle.lisp), an area of its
# own (XSPE_MACHINE_HLE_AREAS): the forms, the table of every export
# (../gen/exports.lisp, tools/xgdkgen: each one a stub unless a body
# defines it), the bodies, then the dispatch made from all of them.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/hle.lisp
    ${CMAKE_CURRENT_LIST_DIR}/../gen/exports.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xmem.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xgr.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xtask.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xmemid.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xsys.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xuserx.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xcom.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xsave.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xpack.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xmisc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xsapi.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xwinrt.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xapu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xaud2.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xapush.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xchad.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xginput.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xgxs.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xcurl.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xhttp.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xdstor.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xbink.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xffx.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xbvh.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xareas.lisp
    ${CMAKE_CURRENT_LIST_DIR}/xapi.lisp
    ${CMAKE_CURRENT_LIST_DIR}/dispatch.lisp)
