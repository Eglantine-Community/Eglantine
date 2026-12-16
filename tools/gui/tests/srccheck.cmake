# SPDX-License-Identifier: GPL-3.0-or-later
# make check: the GUI's modules/CheckCSourceCompiles.cmake and CMakePushCheckState.cmake, run by the GUI's reader
# with the system's cc, against srccheck.txt (what CMake's modules answer for the same checks).
if(DEFINED ENV{TMPDIR})
    set(CMAKE_BINARY_DIR "$ENV{TMPDIR}/gui-check-srccheck")
else()
    set(CMAKE_BINARY_DIR /tmp/gui-check-srccheck)
endif()
file(MAKE_DIRECTORY ${CMAKE_BINARY_DIR}/gui)
set(CMAKE_C_COMPILER cc)
include(${CMAKE_CURRENT_LIST_DIR}/../modules/CheckCSourceCompiles.cmake)
include(${CMAKE_CURRENT_LIST_DIR}/../modules/CMakePushCheckState.cmake)

check_c_source_compiles("int main(void) { return 0; }" SC_PLAIN)
check_c_source_compiles("int main(void) { return x; }" SC_ERROR)
check_c_source_compiles("int main(void) { return x; }" SC_PLAIN)
message("plain [${SC_PLAIN}] error [${SC_ERROR}] (a cached answer stays)")

set(CMAKE_REQUIRED_DEFINITIONS -DSC_X=7)
set(CMAKE_REQUIRED_FLAGS "-std=c99 -O1")
check_c_source_compiles("#if SC_X != 7 || __STDC_VERSION__ != 199901L
#error no
#endif
int main(void) { return 0; }" SC_DEFS)
set(CMAKE_REQUIRED_LIBRARIES m)
check_c_source_compiles("#include <math.h>
int main(int c, char **v) { (void)v; return (int)cos((double)c); }" SC_LIBM)
message("definitions and flags [${SC_DEFS}] library [${SC_LIBM}]")
check_c_source_compiles("#warning sc-marker
int main(void) { return 0; }" SC_WARN)
check_c_source_compiles("#warning sc-marker
int main(void) { return 0; }" SC_FAILRX FAIL_REGEX "sc-marker")
message("a warning [${SC_WARN}] with a FAIL_REGEX that matches it [${SC_FAILRX}]")

set(CMAKE_REQUIRED_DEFINITIONS -DA)
cmake_push_check_state(RESET)
message("reset [${CMAKE_REQUIRED_DEFINITIONS}] [${CMAKE_REQUIRED_LIBRARIES}]")
set(CMAKE_REQUIRED_DEFINITIONS -DB)
cmake_push_check_state()
set(CMAKE_REQUIRED_DEFINITIONS -DC)
cmake_pop_check_state()
message("pop [${CMAKE_REQUIRED_DEFINITIONS}]")
cmake_pop_check_state()
message("pop [${CMAKE_REQUIRED_DEFINITIONS}] [${CMAKE_REQUIRED_LIBRARIES}] [${CMAKE_REQUIRED_FLAGS}]")
cmake_pop_check_state()
message("pop with nothing pushed [${CMAKE_REQUIRED_DEFINITIONS}]")
