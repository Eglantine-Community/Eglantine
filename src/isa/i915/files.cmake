# SPDX-License-Identifier: GPL-3.0-or-later
# Intel's integrated GPUs (src/isa/i915/README.md): the commands, structs, enums and MMIO registers of genxml and
# the EU's instruction encodings and opcodes, generated from Mesa (gen/, tools/isagen/i915.lisp), their lookups
# (genxml.lisp, defeu.lisp), and the kernel's i915 and xe drivers' interfaces (kmd.lisp)
# and the freebsd-drm host's steps over them (drm.lisp).
# The model (XSPE_I915_MODEL) and its generation (XSPE_I915_GEN) are model.cmake's, which src/files.cmake includes
# first.
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/devinfo.lisp
    ${CMAKE_CURRENT_LIST_DIR}/model/${XSPE_I915_MODEL}.lisp
    ${CMAKE_CURRENT_LIST_DIR}/genxml.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/structs.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/cmds.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/mmio.lisp
    ${CMAKE_CURRENT_LIST_DIR}/defeu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/eu.lisp
    ${CMAKE_CURRENT_LIST_DIR}/kmd.lisp
    ${CMAKE_CURRENT_LIST_DIR}/drm.lisp
    ${CMAKE_CURRENT_LIST_DIR}/wait.lisp
    ${CMAKE_CURRENT_LIST_DIR}/bcheck.lisp)
# the encoder of whole EU instructions: the Pre_Xe encoding as gen 9 reads it (gen 11 has other type numbers),
# on a model of gen 9 (cfl, kbl)
if(XSPE_I915_GEN EQUAL 90)
    list(APPEND XSPE_LISP ${CMAKE_CURRENT_LIST_DIR}/euenc.lisp ${CMAKE_CURRENT_LIST_DIR}/eusem.lisp
        ${CMAKE_CURRENT_LIST_DIR}/euexec.lisp ${CMAKE_CURRENT_LIST_DIR}/gpgpu.lisp)
endif()
