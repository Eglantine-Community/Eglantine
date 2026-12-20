// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <atomic>
#include <chrono>
#include <thread>

#include <catch2/catch_test_macros.hpp>

#include "video_core/nx2.h"

TEST_CASE("Pending wakes end polling and OS waits", "[video_core][nx2_waiters]") {
    using namespace std::chrono_literals;
    namespace Wake = Tegra::Nx2PendingWake;
    Wake::Arm();
    CHECK_FALSE(Wake::Poll(std::chrono::steady_clock::now() + 1ms));
    CHECK_FALSE(Wake::Sleep(1ms));

    Wake::Wake(Wake::push_seq, Wake::ByPush);
    CHECK(Wake::Signaled());
    CHECK(Wake::Poll(std::chrono::steady_clock::now()));
    CHECK(Wake::Sleep(5s));
    Wake::Arm();
    CHECK_FALSE(Wake::Poll(std::chrono::steady_clock::now()));

    for (int i = 0; i < 10; ++i) {
        const bool sleep = i % 2 != 0;
        Wake::Arm();
        std::jthread notifier([i] {
            std::this_thread::sleep_for(1ms);
            if (i % 2 != 0) {
                Wake::Wake(Wake::latch_seq, Wake::ByLatch);
            } else {
                Wake::Wake(Wake::push_seq, Wake::ByPush);
            }
        });
        const auto start = std::chrono::steady_clock::now();
        CHECK((sleep ? Wake::Sleep(5s) : Wake::Poll(start + 5s)));
        CHECK(std::chrono::steady_clock::now() - start < 1s);
        notifier.join();
    }
    Wake::Arm();
}

TEST_CASE("Semaphore waiters see stores to the words they wait on",
          "[video_core][nx2_waiters]") {
    Tegra::Nx2SemaphoreWaiters waiters;
    std::array<u32, 2> words{3, 3};
    const int watched{};
    const int unwatched{};
    waiters.Add(&watched, 0x1000, 5, Tegra::Nx2SemaphoreWaiters::AcquireGequal, false, &words[0]);
    waiters.Add(&unwatched, 0x1004, 5, Tegra::Nx2SemaphoreWaiters::AcquireGequal);
    CHECK_FALSE(waiters.WordStored());

    std::atomic_ref<u32>{words[0]}.store(4);
    CHECK(waiters.WordStored());
    CHECK_FALSE(waiters.WordStored());
    words[1] = 9;
    CHECK_FALSE(waiters.WordStored());
    words[0] = 5;
    CHECK(waiters.WordStored());

    waiters.Add(&watched, 0x1004, 9, Tegra::Nx2SemaphoreWaiters::AcquireGequal, false, &words[1]);
    words[0] = 6;
    CHECK_FALSE(waiters.WordStored());
    waiters.Remove(&watched);
    words[1] = 10;
    CHECK_FALSE(waiters.WordStored());
    waiters.Remove(&unwatched);
}

TEST_CASE("The GPU tick a waiter needs wakes the GPU thread", "[video_core][nx2_waiters]") {
    namespace Wake = Tegra::Nx2PendingWake;
    Wake::Arm();
    Wake::OnGpuTick(~u64{0});
    Wake::Arm();

    Wake::WaitForGpuTick(12);
    Wake::WaitForGpuTick(10);
    Wake::OnGpuTick(9);
    CHECK_FALSE(Wake::Signaled());
    Wake::OnGpuTick(10);
    CHECK(Wake::Signaled());

    Wake::Arm();
    Wake::WaitForGpuTick(12);
    Wake::OnGpuTick(11);
    CHECK_FALSE(Wake::Signaled());
    Wake::OnGpuTick(12);
    CHECK(Wake::Signaled());
    Wake::Arm();
}

TEST_CASE("Latching writes wake the GPU thread", "[video_core][nx2_waiters]") {
    namespace Wake = Tegra::Nx2PendingWake;
    Tegra::Nx2SemaphoreWaiters waiters;
    const int owner{};
    waiters.Add(&owner, 0x1000, 5, Tegra::Nx2SemaphoreWaiters::AcquireGequal);
    Wake::Arm();
    waiters.OnWrite(0x1000, 4);
    waiters.OnWrite(0x2000, 9);
    CHECK_FALSE(Wake::Signaled());
    waiters.OnWrite(0x1000, 5);
    CHECK(waiters.Latched(&owner));
    if (Wake::On()) {
        CHECK(Wake::Signaled());
    } else {
        CHECK_FALSE(Wake::Signaled());
    }
    waiters.Remove(&owner);
    Wake::Arm();
}
