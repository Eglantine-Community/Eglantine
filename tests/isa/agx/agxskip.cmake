# SPDX-License-Identifier: GPL-3.0-or-later
# A test of the loop through Mesa with no Mesa fork configured: say so, and exit 77 (ctest's skip).
# cmake -DNEED=<cache variable> -P agxskip.cmake
cmake_minimum_required(VERSION 3.28)
message("skipped: ${NEED} is not set; configure it with the Mesa fork (src/isa/agx/README.md, \"The loop through Mesa\")")
cmake_language(EXIT 77)
