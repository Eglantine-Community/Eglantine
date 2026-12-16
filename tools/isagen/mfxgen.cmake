# SPDX-License-Identifier: GPL-3.0-or-later
# mfxgen.cmake: the headers the i915 MFX back end (tools/ctil/resolute/media/medmfx.c) includes, made at build
# time into DIR (never committed): mfmt.h, the media formats' parsers (tools/isagen/mfmt.lisp), and mfxcmd.h, the
# MFX commands of the model's genxml (and the PRM's forms of src/isa/i915/mfx.lisp), the batch check, the kernel's
# structures and the H.264 and JPEG mappings (tools/isagen/mfx.lisp). xspe_mfxgen(DIR TARGET): TARGET a custom
# target that makes both.
include_guard(GLOBAL)
include(${PROJECT_SOURCE_DIR}/src/lib/mediafmt/files.cmake)
function(xspe_mfxgen dir target)
    set(fmt_in ${PROJECT_SOURCE_DIR}/src/core/package.lisp ${PROJECT_SOURCE_DIR}/src/lib/package.lisp ${XSPE_MEDIAFMT}
        ${PROJECT_SOURCE_DIR}/tools/isagen/mfmt.lisp)
    set(i9 ${PROJECT_SOURCE_DIR}/src/isa/i915)
    set(mfx_in ${XSPE_CORE} ${i9}/package.lisp ${i9}/devinfo.lisp ${i9}/model/${XSPE_I915_MODEL}.lisp
        ${i9}/genxml.lisp ${i9}/gen/structs.lisp ${i9}/gen/cmds.lisp ${i9}/kmd.lisp ${i9}/mfx.lisp
        ${PROJECT_SOURCE_DIR}/tools/isagen/mfx.lisp)
    set(outs)
    foreach(pair "mfmt.h|fmt_in|the media formats' parsers" "mfxcmd.h|mfx_in|the MFX back end's tables")
        string(REPLACE "|" ";" pair "${pair}")
        list(GET pair 0 out)
        list(GET pair 1 var)
        list(GET pair 2 what)
        list(JOIN ${var} "|" in_list)
        add_custom_command(OUTPUT ${dir}/${out}
            COMMAND ${CMAKE_COMMAND} -E make_directory ${dir}
            COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> "-DINPUT=${in_list}" -DOUT=${dir}/${out}
                -P ${PROJECT_SOURCE_DIR}/tools/isagen/buildgen.cmake
            DEPENDS ctil ${${var}} ${PROJECT_SOURCE_DIR}/tools/isagen/buildgen.cmake
            COMMENT "tools/isagen: ${what} (${out})" VERBATIM)
        list(APPEND outs ${dir}/${out})
    endforeach()
    add_custom_target(${target} DEPENDS ${outs})
endfunction()
