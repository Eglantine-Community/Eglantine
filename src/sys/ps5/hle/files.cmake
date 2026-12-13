# SPDX-License-Identifier: GPL-3.0-or-later
# The PS5's HLE (an HLE area, src/sys/ps5/machine.cmake): the functions of
# its libraries the PS4 does not have (VideoOut's version 2 buffers,
# libSceAgc and its register-default tables, libSceAmpr's file reads, libScePsml,
# libSceAudioOut2, libSceAcm, libSceGameUpdate), after the Orbis HLE the two share (src/os/orbis/hle), then
# the dispatch of every HLE function (the last file). Nothing of the
# machine depends on it; in a build with the hle switch off (XSPE_MODE=lle)
# it is left out.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/videoout.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vout2.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agcregs.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agcdcb.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agcacb.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agcpatch.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agccmd.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agcmisc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/agcdrv.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sdma.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ampr.lisp
    ${CMAKE_CURRENT_LIST_DIR}/kapr.lisp
    ${CMAKE_CURRENT_LIST_DIR}/psml.lisp
    ${CMAKE_CURRENT_LIST_DIR}/aout2.lisp
    ${CMAKE_CURRENT_LIST_DIR}/acm.lisp
    ${CMAKE_CURRENT_LIST_DIR}/tts2.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gameupd.lisp
    ${CMAKE_CURRENT_LIST_DIR}/kalias.lisp
    ${CMAKE_CURRENT_LIST_DIR}/kproc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ksig.lisp
    ${CMAKE_CURRENT_LIST_DIR}/kpthr.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ksync.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ksys.lisp
    ${CMAKE_CURRENT_LIST_DIR}/kmisc.lisp
    ${CMAKE_CURRENT_LIST_DIR}/kps5.lisp
    ${CMAKE_CURRENT_LIST_DIR}/snet5.lisp
    ${CMAKE_CURRENT_LIST_DIR}/ampr2.lisp
    ${CMAKE_CURRENT_LIST_DIR}/fiber5.lisp
    ${CMAKE_CURRENT_LIST_DIR}/vr2.lisp
    ${CMAKE_CURRENT_LIST_DIR}/asan.lisp
    ${CMAKE_CURRENT_LIST_DIR}/stubs.lisp
    ${CMAKE_CURRENT_LIST_DIR}/dispatch.lisp)
