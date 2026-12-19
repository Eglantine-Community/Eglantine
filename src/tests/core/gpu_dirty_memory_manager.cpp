// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <functional>
#include <mutex>
#include <thread>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "core/gpu_dirty_memory_manager.h"

namespace {
std::vector<std::pair<PAddr, size_t>> GatherAll(Core::GPUDirtyMemoryManager& manager) {
    std::vector<std::pair<PAddr, size_t>> runs;
    std::function<void(PAddr, size_t)> callback{
        [&runs](PAddr address, size_t size) { runs.emplace_back(address, size); }};
    manager.Gather(callback);
    return runs;
}
}

TEST_CASE("GPUDirtyMemoryManager gathers nothing until a write and every write after one",
          "[core][gpu_dirty_memory]") {
    Core::GPUDirtyMemoryManager manager;
    CHECK(GatherAll(manager).empty());
    CHECK(GatherAll(manager).empty());

    manager.Collect(0x10000, 4);
    auto runs = GatherAll(manager);
    REQUIRE(runs.size() == 1);
    CHECK(runs[0].first == 0x10000);
    CHECK(runs[0].second == 64);
    CHECK(GatherAll(manager).empty());

    manager.Collect(0x20000, 128);
    manager.Collect(0x40040, 8);
    runs = GatherAll(manager);
    REQUIRE(runs.size() == 2);
    CHECK(runs[0] == std::pair<PAddr, size_t>{0x20000, 128});
    CHECK(runs[1] == std::pair<PAddr, size_t>{0x40040, 64});
    CHECK(GatherAll(manager).empty());
}

TEST_CASE("GPUDirtyMemoryManager exposes gather state and accepts inline callbacks",
          "[core][gpu_dirty_memory]") {
    Core::GPUDirtyMemoryManager manager;
    std::vector<std::pair<PAddr, size_t>> runs;
    CHECK_FALSE(manager.InGather());
    manager.Gather([&runs](PAddr address, size_t size) { runs.emplace_back(address, size); });
    CHECK_FALSE(manager.InGather());
    CHECK(runs.empty());

    manager.Collect(0x10000, 4);
    bool during_gather = false;
    manager.Gather([&](PAddr address, size_t size) {
        during_gather = manager.InGather();
        runs.emplace_back(address, size);
    });
    CHECK(during_gather);
    CHECK_FALSE(manager.InGather());
    REQUIRE(runs.size() == 1);
    CHECK(runs[0] == std::pair<PAddr, size_t>{0x10000, 64});
}

TEST_CASE("GPUDirtyMemoryManager keeps pending writes visible while a gather is in flight",
          "[core][gpu_dirty_memory]") {
    Core::GPUDirtyMemoryManager manager;
    manager.Collect(0x10000, 4);
    std::mutex gather_mutex;
    std::condition_variable cv;
    bool entered = false;
    bool release = false;
    std::thread gather([&] {
        manager.Gather([&](PAddr, size_t) {
            {
                std::scoped_lock lock(gather_mutex);
                entered = true;
            }
            cv.notify_all();
            std::unique_lock lock(gather_mutex);
            cv.wait(lock, [&] { return release; });
        });
    });
    {
        std::unique_lock lock(gather_mutex);
        cv.wait(lock, [&] { return entered; });
    }
    CHECK(manager.InGather());

    for (int i = 0; i < 16; ++i) {
        manager.Collect(0x20000 + i * 0x1000, 8);
    }
    std::vector<std::pair<PAddr, size_t>> pending;
    std::atomic<bool> finished{false};
    std::thread reader([&] {
        manager.ForEachPending([&](PAddr address, size_t size) {
            pending.emplace_back(address, size);
        });
        finished.store(true, std::memory_order_release);
    });
    std::this_thread::sleep_for(std::chrono::milliseconds{20});
    CHECK_FALSE(finished.load(std::memory_order_acquire));
    {
        std::scoped_lock lock(gather_mutex);
        release = true;
    }
    cv.notify_all();
    gather.join();
    reader.join();
    CHECK(finished.load(std::memory_order_acquire));
    CHECK_FALSE(manager.InGather());
    CHECK(pending.size() == 16);
    for (size_t i = 0; i < pending.size(); ++i) {
        CHECK(pending[i] == std::pair<PAddr, size_t>{0x20000 + i * 0x1000, 64});
    }
    manager.Gather([](PAddr, size_t) {});
    manager.Collect(0x30000, 4);
    std::vector<std::pair<PAddr, size_t>> again;
    manager.ForEachPending([&](PAddr address, size_t size) { again.emplace_back(address, size); });
    REQUIRE(again.size() == 1);
    CHECK(again[0] == std::pair<PAddr, size_t>{0x30000, 64});
}
