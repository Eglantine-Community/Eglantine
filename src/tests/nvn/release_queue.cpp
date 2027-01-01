// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <future>
#include <memory>
#include <thread>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "video_core/renderer_vulkan/nvn/nvn_release_queue.h"

using Vulkan::Nvn::ReleaseQueue;

TEST_CASE("A slow release does not hold up the thread that hands it over", "[nvn][release-queue]") {
    std::promise<void> open;
    std::shared_future<void> gate = open.get_future().share();
    std::vector<int> order;
    std::thread::id thread;
    {
        ReleaseQueue queue;
        CHECK(queue.Pending() == 0);
        std::vector<ReleaseQueue::Item> items;
        items.push_back({std::shared_ptr<void>{&order, [&, gate](void*) {
                                                   gate.wait();
                                                   thread = std::this_thread::get_id();
                                                   order.push_back(1);
                                               }}});
        items.push_back({std::shared_ptr<void>{&order, [&](void*) { order.push_back(2); }}});
        queue.Push(items);
        items.clear();
        CHECK(queue.Pending() == 2);
        open.set_value();
        queue.Drain();
        CHECK(queue.Pending() == 0);
        CHECK(order == std::vector<int>{1, 2});
    }
    CHECK(thread != std::this_thread::get_id());
}

TEST_CASE("Only last references leave the thread that finished a submission",
          "[nvn][release-queue]") {
    const auto shared = std::make_shared<int>(3);
    auto twice = std::make_shared<int>(5);
    std::vector<std::shared_ptr<int>> references{shared, std::make_shared<int>(4), nullptr, twice,
                                                 twice};
    twice.reset();
    std::vector<ReleaseQueue::Item> items;
    ReleaseQueue::TakeLast(references, items, [](const int& value) { return u64(value); });
    CHECK(references.empty());
    CHECK(shared.use_count() == 1);
    REQUIRE(items.size() == 2);
    CHECK(items[0].bytes == 4);
    CHECK(items[1].bytes == 5);
}

TEST_CASE("The release queue leaves objects above its byte limit with the caller",
          "[nvn][release-queue]") {
    std::promise<void> open;
    std::shared_future<void> gate = open.get_future().share();
    const auto item = [&](u64 bytes) {
        return ReleaseQueue::Item{std::shared_ptr<void>{&open, [gate](void*) { gate.wait(); }},
                                  bytes};
    };
    ReleaseQueue queue{100};
    std::vector<ReleaseQueue::Item> items;
    items.push_back(item(60));
    items.push_back(item(60));
    items.push_back(item(40));
    queue.Push(items);
    CHECK(queue.Pending() == 2);
    CHECK_FALSE(items[0].object);
    CHECK(items[1].object);
    CHECK_FALSE(items[2].object);
    std::vector<ReleaseQueue::Item> more;
    more.push_back(item(1));
    more.push_back(item(0));
    queue.Push(more);
    CHECK(more[0].object);
    CHECK_FALSE(more[1].object);
    CHECK(queue.Pending() == 3);
    open.set_value();
    queue.Drain();
    CHECK(queue.Pending() == 0);
    queue.Push(more);
    CHECK_FALSE(more[0].object);
}
