# SPDX-License-Identifier: GPL-3.0-or-later
# XCC-C.cmake: the flags of tools/xcc as a C compiler of CMake, which CMakeCInformation.cmake includes for the id XCC
# that cmake/xcc.cmake gives ([CMAKE45]; tools/xcc/README.md, "CMake"). Each is a flag that xcc takes
# (tools/xcc/main.c, "The cc command line").
# what xcc reads (README.md, "The cc command line"): C99 to C23, C23 when no -std= is given. CMake records no feature
# of a compiler without a cmake_record_c_compile_features, so these stay
set(CMAKE_C_STANDARD_COMPUTED_DEFAULT 23)
set(CMAKE_C_STANDARD_DEFAULT 23)
set(CMAKE_C90_COMPILE_FEATURES "")
set(CMAKE_C99_COMPILE_FEATURES c_std_99)
set(CMAKE_C11_COMPILE_FEATURES c_std_11)
set(CMAKE_C17_COMPILE_FEATURES c_std_17)
set(CMAKE_C23_COMPILE_FEATURES c_std_23)
set(CMAKE_C_COMPILE_FEATURES c_std_99 c_std_11 c_std_17 c_std_23)
# A try_compile (the test of the compiler, check_c_compiler_flag) makes a static library, not a program: a program's
# link needs cbcaot --exec (L1), which is not there yet. With L1, this line goes
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
# the dependencies of each object: gcc's form, as CMake gives GNU's ([CMAKE45])
set(CMAKE_DEPFILE_FLAGS_C "-MD -MT <DEP_TARGET> -MF <DEP_FILE>")
set(CMAKE_C_DEPFILE_FORMAT gcc)
set(CMAKE_C_DEPENDS_USE_COMPILER TRUE)
foreach(std 99 11 17 23)
    set(CMAKE_C${std}_STANDARD_COMPILE_OPTION "-std=c${std}")
    set(CMAKE_C${std}_EXTENSION_COMPILE_OPTION "-std=gnu${std}")
endforeach()
set(CMAKE_C_COMPILE_OPTIONS_WARNINGS_AS_ERRORS "-Werror")
# The configurations: xcc writes no debug information yet (C4), so no -g; the levels change nothing xcc makes
string(APPEND CMAKE_C_FLAGS_INIT " ")
string(APPEND CMAKE_C_FLAGS_DEBUG_INIT " -O0")
string(APPEND CMAKE_C_FLAGS_MINSIZEREL_INIT " -Os -DNDEBUG")
string(APPEND CMAKE_C_FLAGS_RELEASE_INIT " -O3 -DNDEBUG")
string(APPEND CMAKE_C_FLAGS_RELWITHDEBINFO_INIT " -O2 -DNDEBUG")
# the preprocessor alone, for a target's .i (cmake --build ... -t file.i)
set(CMAKE_C_CREATE_PREPROCESSED_SOURCE "<CMAKE_C_COMPILER> <DEFINES> <INCLUDES> <FLAGS> -E <SOURCE> -o <PREPROCESSED_SOURCE>")
