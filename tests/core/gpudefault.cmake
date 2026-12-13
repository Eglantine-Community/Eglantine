# SPDX-License-Identifier: GPL-3.0-or-later
# Default XSPE_GPU=auto resolution across platforms, native vs CI/dynamic builds (cmake/gpudefault.cmake).
# cmake -DSRC=<source tree> -DOUT=<scratch dir> -P gpudefault.cmake
cmake_minimum_required(VERSION 3.28)
include(${SRC}/cmake/gpudefault.cmake)
file(REMOVE_RECURSE ${OUT})
file(MAKE_DIRECTORY ${OUT})

# Synthetic PCI sysfs trees
set(sys_amd ${OUT}/sys_amd)
file(MAKE_DIRECTORY ${sys_amd}/0000:03:00.0)
file(WRITE ${sys_amd}/0000:03:00.0/class "0x030000\n")
file(WRITE ${sys_amd}/0000:03:00.0/vendor "0x1002\n")
file(WRITE ${sys_amd}/0000:03:00.0/device "0x73df\n") # NAVI22 -> gfx1031

set(sys_nv ${OUT}/sys_nv)
file(MAKE_DIRECTORY ${sys_nv}/0000:01:00.0)
file(WRITE ${sys_nv}/0000:01:00.0/class "0x030000\n")
file(WRITE ${sys_nv}/0000:01:00.0/vendor "0x10de\n")
file(WRITE ${sys_nv}/0000:01:00.0/device "0x2484\n")

set(sys_empty ${OUT}/sys_empty)
file(MAKE_DIRECTORY ${sys_empty})

set(fake_kgsl ${OUT}/kgsl-3d0)
file(WRITE ${fake_kgsl} "")
set(no_kgsl ${OUT}/no-kgsl-3d0)

set(fbsd_cfl "vgapci0@pci0:0:2:0:\tclass=0x030000 rev=0x00 hdr=0x00 vendor=0x8086 device=0x3e98 subvendor=0x1043 subdevice=0x8694\n")
set(fbsd_nv  "vgapci0@pci0:1:0:0:\tclass=0x030000 rev=0xa1 hdr=0x00 vendor=0x10de device=0x2484 subvendor=0x10de subdevice=0x1462\n")

set(ps3_gpus "vk;mtl;dx12;voodoo;i915;amdgpu;d3dkmt_nv;sw;adreno")
set(ps3_guests "ppc;spu;rsx")
set(ps5_gpus "vk;amdgpu")
set(ps5_guests "x86;rdna;pm4")
set(gc_gpus "vk")
set(gc_guests "ppc;gx")
set(nes_gpus "vk;sw")
set(nes_guests "m6502")

set(failed "")
function(check_case name want plat sys model sysfs kgsl hvk hmtl hdx mgpus guests pciconf)
    xspe_default_gpu(got why "${plat}" "${sys}" "${model}" "${sysfs}" "${kgsl}"
        "${hvk}" "${hmtl}" "${hdx}" "${mgpus}" "${guests}" "${SRC}" "${pciconf}")
    message(STATUS "${name}: ${got} (${why})")
    if(NOT got STREQUAL want)
        set(failed "${failed}\n  ${name}: got ${got}, want ${want} (${why})" PARENT_SCOPE)
    endif()
endfunction()

# Native builds: raw GPUs first, then platform GPU API, then sw
check_case(linux-native-amd       amdgpu unix    Linux   native ${sys_amd}   ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(linux-native-amd-ps5   vk     unix    Linux   native ${sys_amd}   ${no_kgsl}   ON  OFF OFF "${ps5_gpus}" "${ps5_guests}" "")
check_case(linux-native-amd-gc    vk     unix    Linux   native ${sys_amd}   ${no_kgsl}   ON  OFF OFF "${gc_gpus}"  "${gc_guests}"  "")
check_case(linux-native-nv-vk     vk     unix    Linux   native ${sys_nv}    ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(linux-native-novk-sw   sw     unix    Linux   native ${sys_nv}    ${no_kgsl}   OFF OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(linux-native-kgsl      adreno unix    Linux   native ${sys_empty} ${fake_kgsl} ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(fbsd-native-cfl        i915   unix    FreeBSD native ${sys_empty} ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "${fbsd_cfl}")
check_case(fbsd-native-nv-vk      vk     unix    FreeBSD native ${sys_empty} ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "${fbsd_nv}")
check_case(fbsd-native-novk-sw    sw     unix    FreeBSD native ${sys_empty} ${no_kgsl}   OFF OFF OFF "${ps3_gpus}" "${ps3_guests}" "${fbsd_nv}")
check_case(win-native-dx12        dx12   unix    Windows native ${sys_empty} ${no_kgsl}   ON  OFF ON  "${ps3_gpus}" "${ps3_guests}" "")
check_case(win-native-nes-vk      vk     unix    Windows native ${sys_empty} ${no_kgsl}   ON  OFF ON  "${nes_gpus}" "${nes_guests}" "")
check_case(win-native-novk-sw     sw     unix    Windows native ${sys_empty} ${no_kgsl}   OFF OFF OFF "${nes_gpus}" "${nes_guests}" "")
check_case(mac-native-mtl         mtl    unix    Darwin  native ${sys_empty} ${no_kgsl}   ON  ON  OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(mac-native-nes-vk      vk     unix    Darwin  native ${sys_empty} ${no_kgsl}   ON  ON  OFF "${nes_gpus}" "${nes_guests}" "")
check_case(mac-native-novk-sw     sw     unix    Darwin  native ${sys_empty} ${no_kgsl}   OFF OFF OFF "${nes_gpus}" "${nes_guests}" "")
check_case(android-native-kgsl    adreno android Linux   native ${sys_amd}   ${fake_kgsl} ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(android-native-vk      vk     android Linux   native ${sys_amd}   ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(android-native-sw      sw     android Linux   native ${sys_amd}   ${no_kgsl}   OFF OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(dos-native-sw          sw     dos     Linux   native ${sys_amd}   ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")

# CI / dynamic / baseline builds: widest coverage per platform (never single-vendor raw GPU)
check_case(linux-ci-dynamic       vk     unix    Linux   dynamic        ${sys_amd}   ${fake_kgsl} ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(linux-ci-desktop       vk     unix    Linux   vk-1.3-desktop ${sys_amd}   ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(linux-ci-novk-sw       sw     unix    Linux   dynamic        ${sys_amd}   ${no_kgsl}   OFF OFF OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(fbsd-ci-dynamic        vk     unix    FreeBSD dynamic        ${sys_empty} ${no_kgsl}   ON  OFF OFF "${ps3_gpus}" "${ps3_guests}" "${fbsd_cfl}")
check_case(win-ci-dynamic-vk      vk     unix    Windows dynamic        ${sys_empty} ${no_kgsl}   ON  OFF ON  "${ps3_gpus}" "${ps3_guests}" "")
check_case(win-ci-dynamic-dx12    dx12   unix    Windows dynamic        ${sys_empty} ${no_kgsl}   OFF OFF ON  "${ps3_gpus}" "${ps3_guests}" "")
check_case(mac-ci-dynamic-mtl     mtl    unix    Darwin  dynamic        ${sys_empty} ${no_kgsl}   ON  ON  OFF "${ps3_gpus}" "${ps3_guests}" "")
check_case(mac-ci-apple-m1        mtl    unix    Darwin  apple-m1       ${sys_empty} ${no_kgsl}   ON  ON  OFF "${ps3_gpus}" "${ps3_guests}" "")

# PS3 XSPE_MACHINE_AUTO_GPUS restricts XSPE_GPU=auto to hosts with complete RSX 3D lowering
set(ps3_auto_gpus "")
file(STRINGS "${SRC}/src/sys/ps3/machine.cmake" ps3_auto_lines REGEX "^[ \t]*set\\(XSPE_MACHINE_AUTO_GPUS ")
foreach(l IN LISTS ps3_auto_lines)
    if(l MATCHES "set\\(XSPE_MACHINE_AUTO_GPUS[ \t]+([^)]+)\\)")
        separate_arguments(ps3_auto_gpus UNIX_COMMAND "${CMAKE_MATCH_1}")
    endif()
endforeach()
check_case(ps3-auto-linux-amd     vk     unix    Linux   native ${sys_amd}   ${no_kgsl}   ON  OFF OFF "${ps3_auto_gpus}" "${ps3_guests}" "")
check_case(ps3-auto-android-kgsl  vk     android Linux   native ${sys_amd}   ${fake_kgsl} ON  OFF OFF "${ps3_auto_gpus}" "${ps3_guests}" "")
check_case(ps3-auto-fbsd-cfl      vk     unix    FreeBSD native ${sys_empty} ${no_kgsl}   ON  OFF OFF "${ps3_auto_gpus}" "${ps3_guests}" "${fbsd_cfl}")
check_case(ps3-auto-mac-mtl       vk     unix    Darwin  native ${sys_empty} ${no_kgsl}   ON  ON  OFF "${ps3_auto_gpus}" "${ps3_guests}" "")
check_case(ps3-auto-win-dx12      dx12   unix    Windows native ${sys_empty} ${no_kgsl}   ON  OFF ON  "${ps3_auto_gpus}" "${ps3_guests}" "")

if(failed)
    message(FATAL_ERROR "gpudefault:${failed}")
endif()
message(STATUS "cmake_gpu_default: all 32 cases passed")
