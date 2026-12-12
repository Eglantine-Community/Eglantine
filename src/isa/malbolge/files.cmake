# SPDX-License-Identifier: GPL-3.0-or-later
# Malbolge and Malbolge Unshackled (src/isa/malbolge/README.md, package ISA.MALBOLGE): one
# description, instantiated for each model of XSPE_MALBOLGE_MODELS (model/<name>.lisp), both by
# default.
xspe_isa_models(malbolge ${CMAKE_CURRENT_LIST_DIR} classic unshack)
# xspe_malbolge_files(<var> <models>): the files of a description of MODELS in load order
function(xspe_malbolge_files var models)
    set(d ${CMAKE_CURRENT_FUNCTION_LIST_DIR})
    xspe_isa_model_files(model_files malbolge ${d} "${models}")
    set(${var} ${d}/package.lisp ${d}/model.lisp ${model_files} ${d}/table.lisp ${d}/trit.lisp
        ${d}/state.lisp ${d}/sem.lisp ${d}/exec.lisp ${d}/asm.lisp PARENT_SCOPE)
endfunction()
xspe_malbolge_files(xspe_malbolge_l "${XSPE_MALBOLGE_MODELS}")
list(APPEND XSPE_LISP ${xspe_malbolge_l})
