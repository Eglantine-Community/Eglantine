# SPDX-License-Identifier: GPL-3.0-or-later
# The kit's frame wait (tools/ctil/resolute/unix/framewait.h, docs/hostisa.md "Wait hosts") in each wait host this
# host builds (XSPE_WAIT_HOST's rows, each available or not as configure found it), with a table of its own
# (tests/hostisa/framekit.h): deadline waits never early, a watched fd's wake, and on io_uring an fd not open left out
# and the refusal said under a seccomp filter (tests/hostisa/framewait.c).
if(NOT WIN32 AND XSPE_PLATFORM STREQUAL "unix")
    if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
        set(hostisa_waits io_uring epoll poll select)
    elseif(CMAKE_SYSTEM_NAME MATCHES "^(FreeBSD|DragonFly|NetBSD|OpenBSD|Darwin)$")
        set(hostisa_waits kevent poll select)
    else()
        set(hostisa_waits poll select)
    endif()
    foreach(wh ${hostisa_waits})
        if(NOT DEFINED XSPE_HOST_AVAIL_XSPE_WAIT_HOST_${wh} OR XSPE_HOST_AVAIL_XSPE_WAIT_HOST_${wh})
            string(TOUPPER ${wh} wh_u)
            add_executable(hostisa_framewait_${wh} ${CMAKE_CURRENT_LIST_DIR}/framewait.c)
            target_compile_definitions(hostisa_framewait_${wh} PRIVATE CTIL_WAIT_${wh_u}
                "CTIL_HOSTISA_TABLE=\"framekit.h\"")
            target_include_directories(hostisa_framewait_${wh} PRIVATE ${CMAKE_CURRENT_LIST_DIR}
                ${PROJECT_SOURCE_DIR}/tools/ctil/resolute/unix)
            target_link_libraries(hostisa_framewait_${wh} PRIVATE Threads::Threads)
            add_test(NAME hostisa_framewait_${wh} COMMAND hostisa_framewait_${wh})
            set_tests_properties(hostisa_framewait_${wh} PROPERTIES TIMEOUT 60)
        endif()
    endforeach()
endif()
