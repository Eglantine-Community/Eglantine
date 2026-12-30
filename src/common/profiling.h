// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#define EGLANTINE_PROFILE_JOIN_INNER(a, b) a##b
#define EGLANTINE_PROFILE_JOIN(a, b) EGLANTINE_PROFILE_JOIN_INNER(a, b)

#ifdef EGLANTINE_CRASH_PROFILE
#include "common/crash_record.h"
#define EGLANTINE_CRASH_SCOPE(name)                                                                \
    ::Common::CrashRecord::ProfileScope EGLANTINE_PROFILE_JOIN(eglantine_crash_scope_,             \
                                                               __COUNTER__) {                      \
        name                                                                                       \
    }
#define EGLANTINE_CRASH_SCOPE_IF(name, condition)                                                  \
    ::Common::CrashRecord::ProfileScope EGLANTINE_PROFILE_JOIN(eglantine_crash_scope_,             \
                                                               __COUNTER__) {                      \
        name, condition                                                                            \
    }
#define EGLANTINE_PROFILE_CRASH_FRAME(name) ::Common::CrashRecord::ProfileFrame(name)
#define EGLANTINE_PROFILE_CRASH_VALUE(name, value)                                                 \
    ::Common::CrashRecord::ProfileCounter(name, value)
#else
#define EGLANTINE_CRASH_SCOPE(name)
#define EGLANTINE_CRASH_SCOPE_IF(name, condition)
#define EGLANTINE_PROFILE_CRASH_FRAME(name)
#define EGLANTINE_PROFILE_CRASH_VALUE(name, value)
#endif

#ifdef EGLANTINE_TRACY
#include <tracy/Tracy.hpp>
#define EGLANTINE_PROFILE_SCOPE(name)                                                              \
    ZoneScopedN(name);                                                                             \
    EGLANTINE_CRASH_SCOPE(name)
#define EGLANTINE_PROFILE_WAIT(name)                                                               \
    ZoneScopedNC(name, 0xff6347);                                                                  \
    EGLANTINE_CRASH_SCOPE(name)
#define EGLANTINE_PROFILE_WAIT_IF_IMPL(name, condition, id)                                        \
    const bool EGLANTINE_PROFILE_JOIN(eglantine_wait_active_, id) = condition;                     \
    ZoneNamedNC(___tracy_scoped_zone, name, 0xff6347,                                              \
                EGLANTINE_PROFILE_JOIN(eglantine_wait_active_, id));                               \
    EGLANTINE_CRASH_SCOPE_IF(name, EGLANTINE_PROFILE_JOIN(eglantine_wait_active_, id))
#define EGLANTINE_PROFILE_WAIT_IF(name, condition)                                                 \
    EGLANTINE_PROFILE_WAIT_IF_IMPL(name, condition, __COUNTER__)
#define EGLANTINE_PROFILE_TAG(value) ZoneValue(value)
#define EGLANTINE_PROFILE_FRAME(name) FrameMarkNamed(name)
#define EGLANTINE_PROFILE_THREAD(name) tracy::SetThreadName(name)
#define EGLANTINE_PROFILE_VALUE(name, value)                                                       \
    do {                                                                                           \
        const auto eglantine_profile_value = value;                                                \
        TracyPlot(name, eglantine_profile_value);                                                  \
        EGLANTINE_PROFILE_CRASH_VALUE(name, static_cast<double>(eglantine_profile_value));         \
    } while (false)
#else
#define EGLANTINE_PROFILE_SCOPE(name) EGLANTINE_CRASH_SCOPE(name)
#define EGLANTINE_PROFILE_WAIT(name) EGLANTINE_CRASH_SCOPE(name)
#define EGLANTINE_PROFILE_WAIT_IF(name, condition) EGLANTINE_CRASH_SCOPE_IF(name, condition)
#define EGLANTINE_PROFILE_TAG(value)
#define EGLANTINE_PROFILE_FRAME(name)
#define EGLANTINE_PROFILE_THREAD(name)
#ifdef EGLANTINE_CRASH_PROFILE
#define EGLANTINE_PROFILE_VALUE(name, value)                                                       \
    ::Common::CrashRecord::ProfileCounter(name, static_cast<double>(value))
#else
#define EGLANTINE_PROFILE_VALUE(name, value)
#endif
#endif
