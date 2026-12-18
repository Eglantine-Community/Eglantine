# SPDX-License-Identifier: GPL-3.0-or-later
# XSPE_DX12_MODEL: the Direct3D 12 feature level model (model/<name>.lisp,
# a core defmodel): fl12_0, fl12_1, or fl12_2.
file(GLOB xspe_dx12_models RELATIVE ${CMAKE_CURRENT_LIST_DIR}/model ${CMAKE_CURRENT_LIST_DIR}/model/*.lisp)
list(TRANSFORM xspe_dx12_models REPLACE "\\.lisp$" "")
set(XSPE_DX12_MODEL "fl12_0" CACHE STRING "Direct3D 12 feature level model: src/isa/dx12/model/<model>.lisp")
set_property(CACHE XSPE_DX12_MODEL PROPERTY STRINGS ${xspe_dx12_models})
if(NOT XSPE_DX12_MODEL IN_LIST xspe_dx12_models)
    message(FATAL_ERROR "XSPE_DX12_MODEL=${XSPE_DX12_MODEL}: no such model (valid: ${xspe_dx12_models})")
endif()

# The texture surface layout (surf.lisp) reads isa.rdna's std-tile-offset. A build with RDNA loads the package and the tile
# file in its rdna area, which comes before dx12 (src/sys/xsx/machine.cmake lists rdna first); a build without RDNA loads
# them here, so the package exists. Not both: a test that loads both ISAs loads tile.lisp twice (see the round-4 report).
if(NOT ("rdna" IN_LIST XSPE_GUESTS OR "rdna" IN_LIST XSPE_GPU_ISAS))
    list(APPEND XSPE_LISP ${CMAKE_CURRENT_LIST_DIR}/../rdna/package.lisp ${CMAKE_CURRENT_LIST_DIR}/../rdna/tile.lisp)
endif()
list(APPEND XSPE_LISP
    ${CMAKE_CURRENT_LIST_DIR}/package.lisp
    ${CMAKE_CURRENT_LIST_DIR}/model/${XSPE_DX12_MODEL}.lisp
    ${CMAKE_CURRENT_LIST_DIR}/registry.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/enums.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/types.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/structs.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/cmds.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/limits.lisp
    ${CMAKE_CURRENT_LIST_DIR}/gen/formats.lisp
    ${CMAKE_CURRENT_LIST_DIR}/layout.lisp
    ${CMAKE_CURRENT_LIST_DIR}/format.lisp
    ${CMAKE_CURRENT_LIST_DIR}/surf.lisp
    ${CMAKE_CURRENT_LIST_DIR}/arena.lisp
    ${CMAKE_CURRENT_LIST_DIR}/defdx12.lisp
    ${CMAKE_CURRENT_LIST_DIR}/pipe.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sem.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sem-cmdlist.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sem-device.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sem-objects.lisp
    ${CMAKE_CURRENT_LIST_DIR}/cost.lisp
    ${CMAKE_CURRENT_LIST_DIR}/host.lisp
    ${CMAKE_CURRENT_LIST_DIR}/emit.lisp
    ${CMAKE_CURRENT_LIST_DIR}/sampler.lisp)
# Direct3D 12 as a guest (the Xbox Series X and S, a Windows API layer): its programs are DXIL, so a machine that
# names dx12 in XSPE_GUESTS gets dxil before it (cmake/guests.cmake), and each GPU host its pairs dxil<host> and
# dx12<host> (src/isel: grv's grvop and grvspv, and dx12vk on Vulkan; dxilrdna and dx12rdna on amdgpu)
set(XSPE_GUEST_PROGRAMS_dx12 dxil)
