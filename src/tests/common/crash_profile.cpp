// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <chrono>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <iterator>
#include <string>

#include <catch2/catch_test_macros.hpp>

#include "common/crash_record.h"
#include "common/profiling.h"
#include "tests/temp_path.h"

#ifdef EGLANTINE_CRASH_PROFILE
TEST_CASE("Crash profiling preserves nested scopes and frame boundaries", "[crash-profile]") {
    Tests::TempDir directory{"crash-profile"};
#ifdef _WIN32
    REQUIRE(_putenv_s("EGLANTINE_CRASH_PROFILE", "1") == 0);
#else
    REQUIRE(setenv("EGLANTINE_CRASH_PROFILE", "1", 1) == 0);
#endif
    Common::CrashRecord::Enable(directory.Path());
    const auto path = Common::CrashRecord::CurrentPath();
    EGLANTINE_PROFILE_CRASH_FRAME("test frame");
    EGLANTINE_PROFILE_VALUE("GPU duration ms", 2.5);
    {
        EGLANTINE_PROFILE_SCOPE("outer zone");
        {
            EGLANTINE_PROFILE_WAIT("inner zone");
        }
    }
    Common::CrashRecord::Write({.kind = Common::CrashRecord::Kind::LaunchFailed,
                                .code = "unknown",
                                .where = "crash_profile.cpp"});
    Common::CrashRecord::Disable();
#ifdef _WIN32
    REQUIRE(_putenv_s("EGLANTINE_CRASH_PROFILE", "") == 0);
#else
    REQUIRE(unsetenv("EGLANTINE_CRASH_PROFILE") == 0);
#endif
    std::ifstream file{path, std::ios::binary};
    REQUIRE(file.good());
    const std::string text{std::istreambuf_iterator<char>{file}, std::istreambuf_iterator<char>{}};
    CHECK(text.find(" frame test frame\n") != std::string::npos);
    CHECK(text.find(" value 2.5 GPU duration ms\n") != std::string::npos);
    const auto outer_begin = text.find(" begin outer zone\n");
    const auto inner_begin = text.find(" begin inner zone\n");
    const auto inner_end = text.find(" end inner zone\n");
    const auto outer_end = text.find(" end outer zone\n");
    REQUIRE(outer_begin != std::string::npos);
    REQUIRE(inner_begin != std::string::npos);
    REQUIRE(inner_end != std::string::npos);
    REQUIRE(outer_end != std::string::npos);
    CHECK(outer_begin < inner_begin);
    CHECK(inner_begin < inner_end);
    CHECK(inner_end < outer_end);
}

TEST_CASE("Crash profiling scope overhead", "[.crash-profile-bench]") {
    constexpr int repetitions = 1'000'000;
    const auto measure = [] {
        const auto start = std::chrono::steady_clock::now();
        for (int index = 0; index < repetitions; ++index) {
            Common::CrashRecord::ProfileScope scope{"microbenchmark zone"};
        }
        return std::chrono::duration<double, std::nano>(std::chrono::steady_clock::now() - start)
                   .count() /
               repetitions;
    };
    Common::CrashRecord::Disable();
    const double inactive_ns = measure();
    Tests::TempDir directory{"crash-profile-bench"};
#ifdef _WIN32
    REQUIRE(_putenv_s("EGLANTINE_CRASH_PROFILE", "1") == 0);
#else
    REQUIRE(setenv("EGLANTINE_CRASH_PROFILE", "1", 1) == 0);
#endif
    Common::CrashRecord::Enable(directory.Path());
    const double active_ns = measure();
    Common::CrashRecord::Disable();
#ifdef _WIN32
    REQUIRE(_putenv_s("EGLANTINE_CRASH_PROFILE", "") == 0);
#else
    REQUIRE(unsetenv("EGLANTINE_CRASH_PROFILE") == 0);
#endif
    std::cout << "Crash profile scope inactive ns=" << inactive_ns << " active ns=" << active_ns
              << " delta ns=" << active_ns - inactive_ns << '\n';
    CHECK(inactive_ns > 0);
    CHECK(active_ns > 0);
}
#endif
