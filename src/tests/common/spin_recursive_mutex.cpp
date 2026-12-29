// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <atomic>
#include <chrono>
#include <cstdint>
#include <thread>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/spin_recursive_mutex.h"

TEST_CASE("SpinRecursiveMutex is cache-line aligned and recursive", "[common]") {
    STATIC_REQUIRE(alignof(Common::SpinRecursiveMutex) >= 64);
    Common::SpinRecursiveMutex mutex;
    mutex.lock();
    REQUIRE(mutex.try_lock());
    mutex.unlock();
    mutex.unlock();
    mutex.lock();
    bool other_acquired = true;
    std::thread other([&] {
        other_acquired = mutex.try_lock();
        if (other_acquired) {
            mutex.unlock();
        }
    });
    other.join();
    REQUIRE_FALSE(other_acquired);
    mutex.lock();
    mutex.unlock();
    mutex.unlock();
    REQUIRE(mutex.try_lock());
    mutex.unlock();
}

TEST_CASE("SpinRecursiveMutex wakes all sleeping waiters", "[common]") {
    constexpr int ThreadCount = 8;
    for (int round = 0; round < 8; ++round) {
        Common::SpinRecursiveMutex mutex;
        std::atomic<int> acquired{0};
        mutex.lock();
        std::vector<std::thread> threads;
        threads.reserve(ThreadCount);
        for (int i = 0; i < ThreadCount; ++i) {
            threads.emplace_back([&] {
                mutex.lock();
                acquired.fetch_add(1, std::memory_order_relaxed);
                mutex.unlock();
            });
        }
        std::this_thread::sleep_for(std::chrono::milliseconds(5));
        REQUIRE(acquired.load(std::memory_order_relaxed) == 0);
        mutex.unlock();
        for (auto& thread : threads) {
            thread.join();
        }
        REQUIRE(acquired.load(std::memory_order_relaxed) == ThreadCount);
    }
}

TEST_CASE("SpinRecursiveMutex preserves mutual exclusion under contention", "[common]") {
    constexpr int ThreadCount = 8;
    constexpr int Iterations = 10000;
    Common::SpinRecursiveMutex mutex;
    std::atomic<std::uint64_t> total{0};
    std::vector<std::thread> threads;
    threads.reserve(ThreadCount);
    for (int i = 0; i < ThreadCount; ++i) {
        threads.emplace_back([&] {
            for (int iteration = 0; iteration < Iterations; ++iteration) {
                mutex.lock();
                const std::uint64_t value = total.load(std::memory_order_relaxed);
                if ((iteration & 63) == 0) {
                    mutex.lock();
                    total.store(value + 1, std::memory_order_relaxed);
                    mutex.unlock();
                } else {
                    total.store(value + 1, std::memory_order_relaxed);
                }
                mutex.unlock();
            }
        });
    }
    for (auto& thread : threads) {
        thread.join();
    }
    REQUIRE(total.load(std::memory_order_relaxed) ==
            static_cast<std::uint64_t>(ThreadCount) * Iterations);
}
