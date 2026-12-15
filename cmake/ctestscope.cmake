# SPDX-License-Identifier: GPL-3.0-or-later
# A ctest run names the tests it runs (docs/tests.md, "Running tests"). The test xspe_ctest_scope
# (tools/ci/ctest-scope.py) sets up the fixture xspe_ctest_scope, and every test of the tree requires it: a ctest run
# with no -R, -L, -I, --tests-from-file or --rerun-failed stops before any test runs. To run every test on purpose,
# name them all: ctest -R .
# xspe_ctest_scope(DIR), once every test is registered (the end of the top CMakeLists.txt).

function(xspe_ctest_scope_require dir)
    get_property(tests DIRECTORY ${dir} PROPERTY TESTS)
    foreach(t ${tests})
        if(NOT t STREQUAL "xspe_ctest_scope")
            set_property(TEST ${t} DIRECTORY ${dir} APPEND PROPERTY FIXTURES_REQUIRED xspe_ctest_scope)
        endif()
    endforeach()
    get_property(subs DIRECTORY ${dir} PROPERTY SUBDIRECTORIES)
    foreach(s ${subs})
        xspe_ctest_scope_require(${s})
    endforeach()
endfunction()

function(xspe_ctest_scope dir)
    find_package(Python3 COMPONENTS Interpreter QUIET)
    if(NOT Python3_Interpreter_FOUND)
        message(STATUS "xspe_ctest_scope: no Python 3 interpreter, so a ctest run that names no tests is not stopped")
        return()
    endif()
    add_test(NAME xspe_ctest_scope COMMAND ${Python3_EXECUTABLE} ${CMAKE_CURRENT_FUNCTION_LIST_DIR}/../tools/ci/ctest-scope.py)
    set_tests_properties(xspe_ctest_scope PROPERTIES FIXTURES_SETUP xspe_ctest_scope)
    xspe_ctest_scope_require(${dir})
endfunction()
