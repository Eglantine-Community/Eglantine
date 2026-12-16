# SPDX-License-Identifier: GPL-3.0-or-later
# XSPE_I915_MODEL: the GPU the build describes (model/<name>.lisp, a core defmodel of role :gpu), one a
# generation from i965 (gen 4) to nvl (Xe3P); cfl (Coffee Lake GT2, gen 9.5, the UHD Graphics 630) by default.
# XSPE_I915_GEN: its generation, the model file's :gen (Mesa's verx10), which decides what the build loads for
# it: on gen 9 (90) the EU's encoder, semantics and guest, the grv back end and the compute rasterizer.
# src/files.cmake includes this before the GPU host's capabilities, which read it.
file(GLOB xspe_i915_models RELATIVE ${CMAKE_CURRENT_LIST_DIR}/model ${CMAKE_CURRENT_LIST_DIR}/model/*.lisp)
list(TRANSFORM xspe_i915_models REPLACE "\\.lisp$" "")
set(XSPE_I915_MODEL cfl CACHE STRING "Intel GPU model: src/isa/i915/model/<model>.lisp")
set_property(CACHE XSPE_I915_MODEL PROPERTY STRINGS ${xspe_i915_models})
if(NOT XSPE_I915_MODEL IN_LIST xspe_i915_models)
    message(FATAL_ERROR "XSPE_I915_MODEL=${XSPE_I915_MODEL}: no such model (${xspe_i915_models})")
endif()
file(STRINGS ${CMAKE_CURRENT_LIST_DIR}/model/${XSPE_I915_MODEL}.lisp xspe_i915_gen REGEX ":gen [0-9]+")
string(REGEX REPLACE ".*:gen ([0-9]+).*" "\\1" XSPE_I915_GEN "${xspe_i915_gen}")
if(NOT XSPE_I915_GEN MATCHES "^[0-9]+$")
    message(FATAL_ERROR "XSPE_I915_MODEL=${XSPE_I915_MODEL}: src/isa/i915/model/${XSPE_I915_MODEL}.lisp gives no "
        ":gen on one line (read \"${xspe_i915_gen}\")")
endif()
