# SPDX-License-Identifier: GPL-3.0-or-later
# cmake_push_check_state([RESET]), cmake_pop_check_state() and cmake_reset_check_state() for tools/gui, which has
# no CMake modules of its own: cmake/switch.cmake includes CMake's CMakePushCheckState, and the GUI's reader of the
# CMake language finds this one first (tools/gui/README.md). As CMake's: macros that keep the variables of the
# checks (CMAKE_REQUIRED_FLAGS, _DEFINITIONS, _INCLUDES, _LINK_OPTIONS, _LIBRARIES, _QUIET and
# CMAKE_EXTRA_INCLUDE_FILES) on a stack in the caller's scope; RESET empties them after the push.
macro(cmake_reset_check_state)
    set(CMAKE_EXTRA_INCLUDE_FILES)
    set(CMAKE_REQUIRED_INCLUDES)
    set(CMAKE_REQUIRED_DEFINITIONS)
    set(CMAKE_REQUIRED_LINK_OPTIONS)
    set(CMAKE_REQUIRED_LIBRARIES)
    set(CMAKE_REQUIRED_FLAGS)
    set(CMAKE_REQUIRED_QUIET)
endmacro()

macro(cmake_push_check_state)
    if(NOT DEFINED _CMAKE_PUSH_CHECK_STATE_COUNTER)
        set(_CMAKE_PUSH_CHECK_STATE_COUNTER 0)
    endif()
    math(EXPR _CMAKE_PUSH_CHECK_STATE_COUNTER "${_CMAKE_PUSH_CHECK_STATE_COUNTER}+1")
    foreach(_cmake_cs_v CMAKE_EXTRA_INCLUDE_FILES CMAKE_REQUIRED_INCLUDES CMAKE_REQUIRED_DEFINITIONS
            CMAKE_REQUIRED_LINK_OPTIONS CMAKE_REQUIRED_LIBRARIES CMAKE_REQUIRED_FLAGS CMAKE_REQUIRED_QUIET)
        set(_${_cmake_cs_v}_SAVE_${_CMAKE_PUSH_CHECK_STATE_COUNTER} "${${_cmake_cs_v}}")
    endforeach()
    if("${ARGV0}" STREQUAL "RESET")
        cmake_reset_check_state()
    endif()
endmacro()

macro(cmake_pop_check_state)
    if(_CMAKE_PUSH_CHECK_STATE_COUNTER GREATER 0)
        foreach(_cmake_cs_v CMAKE_EXTRA_INCLUDE_FILES CMAKE_REQUIRED_INCLUDES CMAKE_REQUIRED_DEFINITIONS
                CMAKE_REQUIRED_LINK_OPTIONS CMAKE_REQUIRED_LIBRARIES CMAKE_REQUIRED_FLAGS CMAKE_REQUIRED_QUIET)
            set(${_cmake_cs_v} "${_${_cmake_cs_v}_SAVE_${_CMAKE_PUSH_CHECK_STATE_COUNTER}}")
        endforeach()
        math(EXPR _CMAKE_PUSH_CHECK_STATE_COUNTER "${_CMAKE_PUSH_CHECK_STATE_COUNTER}-1")
    endif()
endmacro()
