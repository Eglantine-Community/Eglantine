// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <atomic>
#include <chrono>
#include <thread>

#include <catch2/catch_test_macros.hpp>

#include "video_core/nx2.h"

using Tegra::Nx2SemaphoreWaiters;

TEST_CASE("Semaphore waiters latch on matching writes and keep the latch",
          "[video_core][nx2_waiters]") {
    Nx2SemaphoreWaiters waiters;
    const int equal{};
    const int gequal{};
    const int mask{};
    const int prelatched{};
    REQUIRE_FALSE(waiters.Latched(&equal));
    REQUIRE(waiters.Add(&equal, 0x1000, 5, Nx2SemaphoreWaiters::AcquireEqual));
    REQUIRE(waiters.Add(&gequal, 0x1000, 5, Nx2SemaphoreWaiters::AcquireGequal));
    REQUIRE(waiters.Add(&mask, 0x2000, 0x4, Nx2SemaphoreWaiters::AcquireMask));
    REQUIRE(waiters.Add(&prelatched, 0x3000, 1, Nx2SemaphoreWaiters::AcquireEqual, true));
    REQUIRE(waiters.Latched(&prelatched));

    waiters.OnWrite(0x1000, 4);
    waiters.OnWrite(0x2000, 0x3);
    waiters.OnWrite(0x3000, 0);
    REQUIRE_FALSE(waiters.Latched(&equal));
    REQUIRE_FALSE(waiters.Latched(&gequal));
    REQUIRE_FALSE(waiters.Latched(&mask));
    REQUIRE(waiters.Latched(&prelatched));

    waiters.OnWrite(0x1000, 6);
    REQUIRE_FALSE(waiters.Latched(&equal));
    REQUIRE(waiters.Latched(&gequal));
    waiters.OnWrite(0x1000, 5);
    REQUIRE(waiters.Latched(&equal));

    waiters.OnWrite(0x1000, 0);
    REQUIRE(waiters.Latched(&equal));

    waiters.OnWrite(0x2000, 0x6);
    REQUIRE(waiters.Latched(&mask));

    REQUIRE(waiters.Add(&equal, 0x1004, 7, Nx2SemaphoreWaiters::AcquireEqual));
    REQUIRE_FALSE(waiters.Latched(&equal));
    waiters.OnWrite(0x1000, 7);
    REQUIRE_FALSE(waiters.Latched(&equal));
    waiters.OnWrite(0x1004, 7);
    REQUIRE(waiters.Latched(&equal));

    waiters.Remove(&gequal);
    REQUIRE_FALSE(waiters.Latched(&gequal));
    waiters.Remove(&equal);
    waiters.Remove(&prelatched);
    waiters.Remove(&mask);
    waiters.Remove(&mask);
    REQUIRE_FALSE(waiters.Latched(&equal));
    REQUIRE_FALSE(waiters.Latched(&mask));
}

TEST_CASE("Semaphore waiters bound the table and reuse freed slots",
          "[video_core][nx2_waiters]") {
    Nx2SemaphoreWaiters waiters;
    std::array<int, Nx2SemaphoreWaiters::MaxWaiters + 1> owners{};
    for (size_t i = 0; i < Nx2SemaphoreWaiters::MaxWaiters; ++i) {
        REQUIRE(waiters.Add(&owners[i], 0x1000 + i * 4, 1,
                            Nx2SemaphoreWaiters::AcquireGequal));
    }
    const int* const extra = &owners.back();
    REQUIRE_FALSE(waiters.Add(extra, 0x8000, 1, Nx2SemaphoreWaiters::AcquireGequal));
    waiters.OnWrite(0x8000, 1);
    REQUIRE_FALSE(waiters.Latched(extra));

    REQUIRE(waiters.Add(&owners[3], 0x9000, 2, Nx2SemaphoreWaiters::AcquireGequal));
    waiters.OnWrite(0x100c, 1);
    REQUIRE_FALSE(waiters.Latched(&owners[3]));
    waiters.OnWrite(0x9000, 2);
    REQUIRE(waiters.Latched(&owners[3]));

    waiters.Remove(&owners[5]);
    REQUIRE(waiters.Add(extra, 0x8000, 1, Nx2SemaphoreWaiters::AcquireGequal));
    waiters.OnWrite(0x8000, 1);
    REQUIRE(waiters.Latched(extra));
    REQUIRE_FALSE(waiters.Latched(&owners[5]));

    for (int& owner : owners) {
        waiters.Remove(&owner);
    }
    waiters.Remove(extra);
    const int* const remaining[]{&owners[0], &owners[2], &owners[3], extra};
    for (const int* owner : remaining) {
        REQUIRE_FALSE(waiters.Latched(owner));
    }
}

TEST_CASE("Semaphore waiter latches publish the preceding semaphore word",
          "[video_core][nx2_waiters]") {
    Nx2SemaphoreWaiters waiters;
    constexpr u32 rounds = 1000;
    std::array<u32, 4> words{};
    std::atomic<u32> round{};
    std::jthread writer([&] {
        for (u32 value = 1; value <= rounds; ++value) {
            while (round.load(std::memory_order_acquire) < value) {
                std::this_thread::yield();
            }
            for (u32 word = 0; word < words.size(); ++word) {
                words[word] = value;
                waiters.OnWrite(0x1000 + word * 4, value);
            }
        }
    });
    std::array<int, 4> owners{};
    for (u32 value = 1; value <= rounds; ++value) {
        for (u32 word = 0; word < words.size(); ++word) {
            REQUIRE(waiters.Add(&owners[word], 0x1000 + word * 4, value,
                                Nx2SemaphoreWaiters::AcquireGequal));
        }
        round.store(value, std::memory_order_release);
        for (u32 word = 0; word < words.size(); ++word) {
            while (!waiters.Latched(&owners[word])) {
                std::this_thread::yield();
            }
            REQUIRE(words[word] == value);
            waiters.Remove(&owners[word]);
        }
    }
}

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
