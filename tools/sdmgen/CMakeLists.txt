# SPDX-License-Identifier: GPL-3.0-or-later
# sdmgen: the Intel SDM, Volume 2 (pdftotext -layout of the PDF) -> src/isa/x86/gen/*.lisp, and in 32-bit mode src/isa/x86/ia32/gen.
# Built only with -DXSPE_REGEN=ON, where cmake/deps.cmake provides the PDF and pdftotext.
add_executable(sdmgen main.c util.c pages.c code.c forms.c lisp.c enc.c)
target_compile_options(sdmgen PRIVATE -Wall -Wextra)

file(GLOB XSPE_SDM_OVERRIDES CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/sdm/*.sdm)
list(SORT XSPE_SDM_OVERRIDES)
set(XSPE_SDM_OVERRIDES ${XSPE_SDM_OVERRIDES} CACHE INTERNAL "the SDM's override pages")
# 32-bit mode's (src/isa/x86/ia32): after the others, each replaces the override of its page
file(GLOB XSPE_SDM32_OVERRIDES CONFIGURE_DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/sdm32/*.sdm)
list(SORT XSPE_SDM32_OVERRIDES)
set(XSPE_SDM32_OVERRIDES ${XSPE_SDM32_OVERRIDES} CACHE INTERNAL "the SDM's override pages for 32-bit mode")
set(XSPE_SDM_TEXT ${CMAKE_CURRENT_BINARY_DIR}/sdm.txt CACHE INTERNAL "pdftotext of the SDM")
add_custom_command(OUTPUT ${XSPE_SDM_TEXT}
    COMMAND ${XSPE_PDFTOTEXT} -layout ${XSPE_SDM_PDF} ${XSPE_SDM_TEXT}
    DEPENDS ${XSPE_SDM_PDF}
    COMMENT "pdftotext of the Intel SDM, Volume 2")
add_custom_target(sdm_text DEPENDS ${XSPE_SDM_TEXT})

# rewrite the committed files (then review and commit them); the cut pages go to sdm.pages here, for reading
add_custom_target(x86-regen
    COMMAND sdmgen --text ${XSPE_SDM_TEXT} --sha256 ${XSPE_SDM_SHA256} --pages ${CMAKE_CURRENT_BINARY_DIR}/sdm.pages
        -o ${PROJECT_SOURCE_DIR}/src/isa/x86/gen ${XSPE_SDM_OVERRIDES}
    DEPENDS sdmgen ${XSPE_SDM_TEXT}
    COMMENT "Regenerating src/isa/x86/gen from the Intel SDM")

add_custom_target(i386-regen
    COMMAND sdmgen --mode 32 --text ${XSPE_SDM_TEXT} --sha256 ${XSPE_SDM_SHA256}
        -o ${PROJECT_SOURCE_DIR}/src/isa/x86/ia32/gen ${XSPE_SDM_OVERRIDES} ${XSPE_SDM32_OVERRIDES}
    DEPENDS sdmgen ${XSPE_SDM_TEXT}
    COMMENT "Regenerating src/isa/x86/ia32/gen from the Intel SDM (32-bit mode)")
