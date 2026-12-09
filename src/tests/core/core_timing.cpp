// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2016 Dolphin Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <bitset>
#include <chrono>
#include <cstdlib>
#include <future>
#include <memory>
#include <optional>
#include <string>
#include <thread>
#include <vector>

#include "common/settings.h"
#include "core/core.h"
#include "core/core_timing.h"

#ifdef _WIN32
#include <windows.h>
#undef CreateEvent
#endif

namespace {
// Numbers are chosen randomly to make sure the correct one is given.
constexpr std::array<u64, 5> calls_order{{2, 0, 1, 4, 3}};
std::array<s64, 5> delays{};
std::bitset<5> callbacks_ran_flags;
u64 expected_callback = 0;

template <unsigned int IDX>
std::optional<std::chrono::nanoseconds> HostCallbackTemplate(s64 time,
                                                             std::chrono::nanoseconds ns_late) {
    static_assert(IDX < callbacks_ran_flags.size(), "IDX out of range");
    callbacks_ran_flags.set(IDX);
    delays[IDX] = ns_late.count();
    ++expected_callback;
    return std::nullopt;
}

struct ScopeInit final {
    ScopeInit() {
        callbacks_ran_flags.reset();
        delays.fill(0);
        expected_callback = 0;
        core_timing.SetMulticore(true);
        core_timing.Initialize([]() {});
    }

    Core::Timing::CoreTiming core_timing;
};

u64 TestTimerSpeed(Core::Timing::CoreTiming& core_timing) {
    const u64 start = core_timing.GetGlobalTimeNs().count();
    volatile u64 placebo = 0;
    for (std::size_t i = 0; i < 1000; i++) {
        placebo = placebo + core_timing.GetGlobalTimeNs().count();
    }
    const u64 end = core_timing.GetGlobalTimeNs().count();
    return end - start;
}

} // Anonymous namespace

TEST_CASE("CoreTiming[BasicOrder]", "[core]") {
    ScopeInit guard;
    auto& core_timing = guard.core_timing;
    std::vector<std::shared_ptr<Core::Timing::EventType>> events{
        Core::Timing::CreateEvent("callbackA", HostCallbackTemplate<0>),
        Core::Timing::CreateEvent("callbackB", HostCallbackTemplate<1>),
        Core::Timing::CreateEvent("callbackC", HostCallbackTemplate<2>),
        Core::Timing::CreateEvent("callbackD", HostCallbackTemplate<3>),
        Core::Timing::CreateEvent("callbackE", HostCallbackTemplate<4>),
    };

    expected_callback = 0;

    core_timing.SyncPause(true);

    const u64 one_micro = 1000U;
    for (std::size_t i = 0; i < events.size(); i++) {
        const u64 order = calls_order[i];
        const auto future_ns = std::chrono::nanoseconds{static_cast<s64>(i * one_micro + 100)};

        core_timing.ScheduleEvent(future_ns, events[order]);
    }
    /// test pause
    REQUIRE(callbacks_ran_flags.none());

    core_timing.Pause(false); // No need to sync

    while (core_timing.HasPendingEvents())
        ;

    REQUIRE(callbacks_ran_flags.all());

    for (std::size_t i = 0; i < delays.size(); i++) {
        const double delay = static_cast<double>(delays[i]);
        const double micro = delay / 1000.0f;
        const double mili = micro / 1000.0f;
        printf("HostTimer Pausing Delay[%zu]: %.3f %.6f\n", i, micro, mili);
    }
}

TEST_CASE("CoreTiming[BasicOrderNoPausing]", "[core]") {
    ScopeInit guard;
    auto& core_timing = guard.core_timing;
    std::vector<std::shared_ptr<Core::Timing::EventType>> events{
        Core::Timing::CreateEvent("callbackA", HostCallbackTemplate<0>),
        Core::Timing::CreateEvent("callbackB", HostCallbackTemplate<1>),
        Core::Timing::CreateEvent("callbackC", HostCallbackTemplate<2>),
        Core::Timing::CreateEvent("callbackD", HostCallbackTemplate<3>),
        Core::Timing::CreateEvent("callbackE", HostCallbackTemplate<4>),
    };

    core_timing.SyncPause(true);
    core_timing.SyncPause(false);

    expected_callback = 0;

    const u64 start = core_timing.GetGlobalTimeNs().count();
    const u64 one_micro = 1000U;

    for (std::size_t i = 0; i < events.size(); i++) {
        const u64 order = calls_order[i];
        const auto future_ns = std::chrono::nanoseconds{static_cast<s64>(i * one_micro + 100)};
        core_timing.ScheduleEvent(future_ns, events[order]);
    }

    const u64 end = core_timing.GetGlobalTimeNs().count();
    const double scheduling_time = static_cast<double>(end - start);
    const double timer_time = static_cast<double>(TestTimerSpeed(core_timing));

    while (core_timing.HasPendingEvents())
        ;

    REQUIRE(callbacks_ran_flags.all());

    for (std::size_t i = 0; i < delays.size(); i++) {
        const double delay = static_cast<double>(delays[i]);
        const double micro = delay / 1000.0f;
        const double mili = micro / 1000.0f;
        printf("HostTimer No Pausing Delay[%zu]: %.3f %.6f\n", i, micro, mili);
    }

    const double micro = scheduling_time / 1000.0f;
    const double mili = micro / 1000.0f;
    printf("HostTimer No Pausing Scheduling Time: %.3f %.6f\n", micro, mili);
    printf("HostTimer No Pausing Timer Time: %.3f %.6f\n", timer_time / 1000.f,
           timer_time / 1000000.f);
}

TEST_CASE("CoreTiming wakes for an earlier deadline inserted while waiting", "[core]") {
    using namespace std::chrono_literals;

    ScopeInit guard;
    auto& timing = guard.core_timing;
    const auto distant = Core::Timing::CreateEvent("distant deadline", [](s64, auto) {
        return std::nullopt;
    });
    timing.SyncPause(false);
    timing.ScheduleEvent(2s, distant);
    std::this_thread::sleep_for(10ms);

    auto completion = std::make_shared<std::promise<std::chrono::nanoseconds>>();
    auto result = completion->get_future();
    const auto earlier = Core::Timing::CreateEvent(
        "earlier deadline", [completion](s64, std::chrono::nanoseconds late) {
            completion->set_value(late);
            return std::nullopt;
        });
    timing.ScheduleEvent(1ms, earlier);
    REQUIRE(result.wait_for(500ms) == std::future_status::ready);
    const auto late = result.get();
    CHECK(late >= 0ns);
    CHECK(late < 500ms);

    timing.UnscheduleEvent(distant);
    timing.SyncPause(true);
    CHECK_FALSE(timing.IsRunning());
}

TEST_CASE("CoreTiming drops a canceled deadline and still fires its successor", "[core]") {
    using namespace std::chrono_literals;
    std::atomic<bool> canceled_ran{false};
    std::promise<void> completion;
    auto result = completion.get_future();
    ScopeInit guard;
    auto& timing = guard.core_timing;
    const auto head = Core::Timing::CreateEvent("canceled deadline", [&](s64, auto) {
        canceled_ran.store(true, std::memory_order_relaxed);
        return std::nullopt;
    });
    const auto successor = Core::Timing::CreateEvent("successor deadline", [&](s64, auto) {
        completion.set_value();
        return std::nullopt;
    });
    timing.SyncPause(false);
    timing.ScheduleEvent(100ms, head);
    timing.ScheduleEvent(120ms, successor);
    std::this_thread::sleep_for(5ms);
    timing.UnscheduleEvent(head);
    REQUIRE(result.wait_for(500ms) == std::future_status::ready);
    CHECK_FALSE(canceled_ran.load(std::memory_order_relaxed));
}

TEST_CASE("CoreTiming keeps the Switch 2 guest counter independent of CPU clock", "[core][guest_counter]") {
    struct RestoreSettings {
        Settings::CpuClock cpu_clock = Settings::values.cpu_clock.GetValue();
        bool sync_core_speed = Settings::values.sync_core_speed.GetValue();
        bool switch2 = Settings::CurrentProgramIsSwitch2();

        ~RestoreSettings() {
            Settings::values.cpu_clock.SetValue(cpu_clock);
            Settings::values.sync_core_speed.SetValue(sync_core_speed);
            Settings::SetCurrentProgramIsSwitch2(switch2);
        }
    } restore_settings;

    Settings::values.sync_core_speed.SetValue(false);
    Core::Timing::CoreTiming timing;
    timing.SetMulticore(false);

    for (const bool switch2 : {true, false}) {
        Settings::SetCurrentProgramIsSwitch2(switch2);
        for (const u64 step : {1'000'000, 123'456}) {
            timing.AddTicks(step);
            Settings::values.cpu_clock.SetValue(Settings::CpuClock::Normal);
            const u64 normal = timing.GetClockTicks();
            REQUIRE(normal > 0);

            Settings::values.cpu_clock.SetValue(Settings::CpuClock::Boost);
            CHECK(timing.GetClockTicks() == (switch2 ? normal : normal * 1734 / 1020));
            Settings::values.cpu_clock.SetValue(Settings::CpuClock::Overclock);
            CHECK(timing.GetClockTicks() == (switch2 ? normal : normal * 2040 / 1020));
        }
    }
}

#ifdef _WIN32
TEST_CASE("CoreTiming Windows callback latency and timer-thread CPU", "[.][host-timing-bench]") {
    using namespace std::chrono_literals;
    using Clock = std::chrono::steady_clock;
    constexpr size_t sample_count = 400;
    const auto thread_cpu = []() -> std::optional<std::chrono::nanoseconds> {
        FILETIME created{}, exited{}, kernel{}, user{};
        if (!GetThreadTimes(GetCurrentThread(), &created, &exited, &kernel, &user)) {
            return std::nullopt;
        }
        const auto ticks = [](const FILETIME& time) {
            return (u64{time.dwHighDateTime} << 32) | time.dwLowDateTime;
        };
        return std::chrono::nanoseconds{100 * static_cast<s64>(ticks(kernel) + ticks(user))};
    };
    for (const auto period : {250us, 1000us, 4000us}) {
        std::vector<s64> samples;
        samples.reserve(sample_count);
        Clock::time_point wall_start;
        std::optional<std::chrono::nanoseconds> cpu_start;
        std::promise<std::array<double, 2>> completion;
        auto result = completion.get_future();
        ScopeInit guard;
        auto& timing = guard.core_timing;
        const auto loop = Core::Timing::CreateEvent(
            "Host timing benchmark", [&](s64, std::chrono::nanoseconds late) {
                if (!cpu_start) {
                    wall_start = Clock::now();
                    cpu_start = thread_cpu().value_or(-1ns);
                } else if (samples.size() < sample_count) {
                    samples.push_back(late.count());
                    if (samples.size() == sample_count) {
                        const auto cpu_finish = thread_cpu().value_or(-1ns);
                        completion.set_value({
                            std::chrono::duration<double, std::milli>(cpu_finish - *cpu_start).count(),
                            std::chrono::duration<double, std::milli>(Clock::now() - wall_start).count(),
                        });
                    }
                }
                return std::nullopt;
            });
        timing.SyncPause(false);
        timing.ScheduleLoopingEvent(period, period, loop);
        REQUIRE(result.wait_for(5s) == std::future_status::ready);
        const auto [cpu_ms, wall_ms] = result.get();
        timing.UnscheduleEvent(loop);
        REQUIRE(cpu_start.has_value());
        REQUIRE(*cpu_start >= 0ns);
        REQUIRE(cpu_ms >= 0);
        std::ranges::sort(samples);
        CHECK(samples.front() >= 0);
        const auto percentile_us = [&](size_t percentile) {
            return static_cast<double>(samples[(samples.size() - 1) * percentile / 100]) / 1000.0;
        };
        printf("HostTiming period_us=%lld wall_ms=%.3f cpu_ms=%.3f late_us_p50=%.3f p95=%.3f p99=%.3f\n",
               static_cast<long long>(period.count()), wall_ms, cpu_ms, percentile_us(50),
               percentile_us(95), percentile_us(99));
    }
}
#endif

TEST_CASE("CoreTiming preserves equal-deadline FIFO across event types", "[core]") {
    using namespace std::chrono_literals;
    ScopeInit guard;
    auto& timing = guard.core_timing;
    timing.SyncPause(true);
    auto sequence = std::make_shared<std::vector<int>>();
    auto complete = std::make_shared<std::promise<std::vector<int>>>();
    auto result = complete->get_future();
    const auto one = Core::Timing::CreateEvent("one", [sequence](s64, auto) {
        sequence->push_back(1);
        return std::nullopt;
    });
    const auto two = Core::Timing::CreateEvent("two", [sequence](s64, auto) {
        sequence->push_back(2);
        return std::nullopt;
    });
    const auto three = Core::Timing::CreateEvent("three", [sequence, complete](s64, auto) {
        sequence->push_back(3);
        complete->set_value(*sequence);
        return std::nullopt;
    });
    const auto deadline = timing.GetGlobalTimeNs() + 50ms;
    timing.ScheduleEvent(deadline, one, true);
    timing.ScheduleLoopingEvent(deadline, 5s, two, true);
    timing.ScheduleEvent(deadline, three, true);
    timing.SyncPause(false);
    REQUIRE(result.wait_for(1s) == std::future_status::ready);
    CHECK(result.get() == std::vector{1, 2, 3});
    timing.UnscheduleEvent(two);
}
