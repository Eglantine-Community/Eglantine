// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <atomic>
#include <deque>
#include <mutex>
#include <thread>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "video_core/query_cache/bank_base.h"
#include "video_core/query_cache/query_stream.h"

namespace {

class TestStreamer : public VideoCommon::SimpleStreamer<VideoCommon::HostQueryBase> {
public:
    TestStreamer() : SimpleStreamer{0} {}

    using SimpleStreamer::Free;
    using SimpleStreamer::FreeMany;

    size_t WriteCounter(VAddr, bool, u32, std::optional<u32>) override {
        return BuildQuery();
    }

    size_t Build() {
        return BuildQuery();
    }

    void BuildBatch(std::span<size_t> ids) {
        BuildQueryBatch(ids);
    }

    size_t Slots() const {
        return slot_queries.size();
    }
};

}

TEST_CASE("Query banks count references taken and dropped", "[video_core][query_cache]") {
    VideoCommon::BankBase bank{4};
    bank.AddReference(3);
    bank.CloseReference(2);
    CHECK(bank.References() == 1);
    bank.Close();
    CHECK_FALSE(bank.IsDead());
    bank.CloseReference();
    CHECK(bank.IsDead());
}

TEST_CASE("Freed query ids are reused oldest first, a batch at a time",
          "[video_core][query_cache]") {
    TestStreamer streamer;
    for (size_t id = 0; id < 4; ++id) {
        REQUIRE(streamer.Build() == id);
    }
    const std::vector<size_t> freed{2, 1};
    streamer.FreeMany(freed);
    CHECK(streamer.Build() == 2);
    streamer.Free(0);
    CHECK(streamer.Build() == 1);
    CHECK(streamer.Build() == 0);
    CHECK(streamer.Build() == 4);
    CHECK(streamer.Slots() == 5);
}

TEST_CASE("Batched query builds reuse freed ids and keep building new slots",
          "[video_core][query_cache]") {
    TestStreamer streamer;
    for (size_t id = 0; id < 6; ++id) {
        REQUIRE(streamer.Build() == id);
    }
    const std::vector<size_t> freed{4, 2, 0};
    streamer.FreeMany(freed);
    std::array<size_t, 5> ids{};
    streamer.BuildBatch(ids);
    CHECK(ids == std::array<size_t, 5>{4, 2, 0, 6, 7});
    CHECK(streamer.Slots() == 8);
    streamer.FreeMany(std::vector<size_t>{7, 6, 4, 2});
    CHECK(streamer.Build() == 7);
    std::array<size_t, 4> more{};
    streamer.BuildBatch(more);
    CHECK(more == std::array<size_t, 4>{6, 4, 2, 8});
    CHECK(streamer.Slots() == 9);
}

TEST_CASE("Query ids stay unique when the building thread changes", "[video_core][query_cache]") {
    TestStreamer streamer;
    std::mutex handoff;
    std::deque<size_t> built;
    std::vector<char> live;
    std::atomic<bool> reused_live{};
    std::atomic<bool> building{true};
    std::thread fencing([&] {
        std::vector<size_t> batch;
        while (true) {
            const bool last = !building.load();
            {
                std::scoped_lock lock{handoff};
                batch.assign(built.begin(), built.end());
                built.clear();
                for (const size_t id : batch) {
                    live[id] = 0;
                }
            }
            streamer.FreeMany(batch);
            if (last) {
                return;
            }
            std::this_thread::yield();
        }
    });
    const auto build = [&] {
        for (size_t i = 0; i < 20000; ++i) {
            const size_t id = streamer.Build();
            std::scoped_lock lock{handoff};
            if (id >= live.size()) {
                live.resize(id + 1);
            }
            if (live[id]) {
                reused_live = true;
            }
            live[id] = 1;
            built.push_back(id);
        }
    };
    std::thread{build}.join();
    build();
    std::thread{build}.join();
    building = false;
    fencing.join();
    CHECK_FALSE(reused_live);
}
