# SPDX-License-Identifier: GPL-3.0-or-later
# The AHCI HBA's description (src/dev/storage/ahci), in every build: no machine maps one
# yet, so the tests take the files it stands on (src/dev/dev, pci, blk, ata)
# and its own, an HBA of the test's own and its memory. dev_ahci evaluates
# tests/dev/storage/ahci/ahci.lisp with its images as reference host files;
# lower_dev_ahci lowers the same file to C and runs it on the images written
# below, which its two arguments name: the same output but the eval test's
# exit line.
set(xspe_ahci_saved ${XSPE_LISP})
set(XSPE_LISP)
include(${PROJECT_SOURCE_DIR}/src/dev/dev/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/bus/pci/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/storage/blk/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/storage/ata/files.cmake)
include(${PROJECT_SOURCE_DIR}/src/dev/storage/ahci/files.cmake)
set(xspe_ahci_files ${XSPE_LISP})
set(XSPE_LISP ${xspe_ahci_saved})
xspe_eval_test(dev_ahci ${XSPE_CORE} ${XSPE_LIB} ${xspe_ahci_files} ${CMAKE_CURRENT_LIST_DIR}/ahci.lisp
    ${CMAKE_CURRENT_LIST_DIR}/run.lisp)
# the images: A-Z, a-z, 0-9 again and again (the test's PAT), a disk of 64 KiB and an ISO of 21480 bytes
set(xspe_ahci_dir ${CMAKE_CURRENT_BINARY_DIR}/dev_ahci)
string(REPEAT "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789" 1058 xspe_ahci_text)
string(SUBSTRING "${xspe_ahci_text}" 0 65536 xspe_ahci_disk)
string(SUBSTRING "${xspe_ahci_text}" 0 21480 xspe_ahci_iso)
file(WRITE ${xspe_ahci_dir}/disk.img "${xspe_ahci_disk}")
file(WRITE ${xspe_ahci_dir}/dvd.iso "${xspe_ahci_iso}")
add_test(NAME lower_dev_ahci
    COMMAND ${CMAKE_COMMAND} -DCTIL=$<TARGET_FILE:ctil> -DCTIL_OPTS=@${xspe_ctil_optdir}/lower_dev_ahci.rsp -DPREFIX=${XSPE_PREFIX} ${XSPE_CC_ARG}
        -DRT=${PROJECT_SOURCE_DIR}/tools/ctil/resolute -DOUT=${CMAKE_CURRENT_BINARY_DIR}/lower
        "-DINPUT=${XSPE_CORE};${XSPE_LIB};${xspe_ahci_files};${CMAKE_CURRENT_LIST_DIR}/ahci.lisp"
        "-DARGS=${xspe_ahci_dir}/disk.img;${xspe_ahci_dir}/dvd.iso"
        -DNAME=dev_ahci -DEXPECTED=${XSPE_GOLDEN_DIR}/lower_dev_ahci.out ${xspe_golden_args}
        ${xspe_lowcmp_cache} -P ${xspe_tests}/lowcmp.cmake)
set_tests_properties(lower_dev_ahci PROPERTIES LABELS golden)
