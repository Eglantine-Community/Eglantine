// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#ifndef __OPENORBIS__

#include <atomic>
#include <chrono>
#include <string>
#include <string_view>
#include <thread>

#include <catch2/catch_test_macros.hpp>

#ifdef _WIN32
#include <windows.h>
#else
#include <unistd.h>
#endif

#include "common/log_shm.h"

namespace {

std::string NextSharedLogName(const char* label) {
    static std::atomic<unsigned> counter{0};
    const unsigned id = counter.fetch_add(1, std::memory_order_relaxed);
#ifdef _WIN32
    return std::string{"Local\\EglantineLogTest_"} + std::to_string(GetCurrentProcessId()) + "_" +
           label + "_" + std::to_string(id);
#else
    return std::string{"/eglantine_log_test_"} + std::to_string(getpid()) + "_" +
           std::to_string(id);
#endif
}

bool AppendText(Common::Log::SharedLogWriter& writer, std::string_view text) {
    auto stored = text;
    auto args = fmt::make_format_args(stored);
    return writer.WriteLine(fmt::string_view{"{}", 2}, args);
}

}

TEST_CASE("Shared log ring is readable through a second mapping", "[common][log_shm]") {
    Common::Log::SharedLogWriter writer;
    REQUIRE(writer.Create(NextSharedLogName("basic")));
    REQUIRE(writer.IsShared());

    Common::Log::SharedLogReader reader;
    REQUIRE(reader.Open(writer.Name()));
    CHECK(reader.NewestSequence() == 0);
    CHECK(reader.Read(0).empty());

    REQUIRE(AppendText(writer, "first line\n"));
    REQUIRE(AppendText(writer, "second line\n"));
    REQUIRE(AppendText(writer, "third line\n"));
    CHECK(writer.NewestSequence() == 3);
    CHECK(reader.NewestSequence() == 3);

    const auto all = reader.Read(0);
    REQUIRE(all.size() == 3);
    CHECK(all[0].sequence == 1);
    CHECK(all[0].text == "first line");
    CHECK(all[1].sequence == 2);
    CHECK(all[1].text == "second line");
    CHECK(all[2].sequence == 3);
    CHECK(all[2].text == "third line");

    const auto after = reader.Read(1);
    REQUIRE(after.size() == 2);
    CHECK(after[0].sequence == 2);
    CHECK(after[1].sequence == 3);
}

TEST_CASE("Shared log ring splits long lines across chunks", "[common][log_shm]") {
    Common::Log::SharedLogWriter writer;
    REQUIRE(writer.Create(NextSharedLogName("chunks")));
    Common::Log::SharedLogReader reader;
    REQUIRE(reader.Open(writer.Name()));

    std::string long_line(10000, 'x');
    for (std::size_t i = 0; i < long_line.size(); ++i) {
        long_line[i] = static_cast<char>('a' + (i % 26));
    }
    long_line.push_back('\n');
    REQUIRE(AppendText(writer, long_line));

    const auto lines = reader.Read(0);
    REQUIRE(lines.size() == 1);
    CHECK(lines[0].sequence == 1);
    CHECK(lines[0].text.size() == 10000);
    CHECK(lines[0].text == std::string_view{long_line}.substr(0, 10000));
}

TEST_CASE("Shared log ring wraps over old records", "[common][log_shm]") {
    Common::Log::SharedLogWriter writer;
    REQUIRE(writer.Create(NextSharedLogName("wrap")));
    Common::Log::SharedLogReader reader;
    REQUIRE(reader.Open(writer.Name()));

    const u64 total = Common::Log::SharedLogSlotCount + 17;
    for (u64 i = 1; i <= total; ++i) {
        REQUIRE(AppendText(writer, "line " + std::to_string(i) + "\n"));
    }
    CHECK(reader.NewestSequence() == total);

    const auto lines = reader.Read(0);
    REQUIRE(lines.size() == Common::Log::SharedLogSlotCount);
    CHECK(lines.front().sequence == total - Common::Log::SharedLogSlotCount + 1);
    CHECK(lines.back().sequence == total);
    CHECK(lines.front().text == "line " + std::to_string(lines.front().sequence));
    CHECK(lines.back().text == "line " + std::to_string(total));
}

TEST_CASE("Shared log ring reassembles a wrapped multi-chunk line", "[common][log_shm]") {
    Common::Log::SharedLogWriter writer;
    REQUIRE(writer.Create(NextSharedLogName("wrapped_chunks")));
    Common::Log::SharedLogReader reader;
    REQUIRE(reader.Open(writer.Name()));

    for (u32 i = 1; i < Common::Log::SharedLogSlotCount; ++i) {
        REQUIRE(AppendText(writer, "filler " + std::to_string(i) + "\n"));
    }
    std::string long_line(5000, 'q');
    long_line.push_back('\n');
    REQUIRE(AppendText(writer, long_line));
    CHECK(reader.NewestSequence() == Common::Log::SharedLogSlotCount);

    const auto lines = reader.Read(0);
    REQUIRE(lines.size() == Common::Log::SharedLogSlotCount - 1);
    CHECK(lines.back().sequence == Common::Log::SharedLogSlotCount);
    CHECK(lines.back().text.size() == 5000);
    CHECK(lines.back().text == std::string_view{long_line}.substr(0, 5000));
}

TEST_CASE("Shared log ring applies backpressure until the consumer releases slots",
          "[common][log_shm]") {
    Common::Log::SharedLogWriter writer;
    REQUIRE(writer.Create(NextSharedLogName("space")));
    Common::Log::SharedLogReader reader;
    REQUIRE(reader.Open(writer.Name()));

    writer.SetConsumerActive(true);
    const u32 writable_before_blocking =
        Common::Log::SharedLogSlotCount - Common::Log::SharedLogMaxChunksPerLine + 1;
    for (u32 i = 0; i < writable_before_blocking; ++i) {
        REQUIRE(AppendText(writer, "buffered\n"));
    }

    std::atomic<bool> entered{false};
    std::atomic<bool> finished{false};
    std::thread blocked{[&] {
        entered.store(true, std::memory_order_release);
        AppendText(writer, "after release\n");
        finished.store(true, std::memory_order_release);
    }};
    while (!entered.load(std::memory_order_acquire)) {
        std::this_thread::yield();
    }
    std::this_thread::sleep_for(std::chrono::milliseconds{50});
    CHECK(!finished.load(std::memory_order_acquire));

    Common::Log::SharedLogBatch batch;
    REQUIRE(writer.BeginBatch(0, batch));
    CHECK(batch.lines.size() == writable_before_blocking);
    writer.ReleaseThrough(batch.slot_end);
    blocked.join();
    CHECK(finished.load(std::memory_order_acquire));

    const auto lines = reader.Read(0);
    REQUIRE(lines.size() == writable_before_blocking + 1);
    CHECK(lines.back().sequence == writable_before_blocking + 1);
    CHECK(lines.back().text == "after release");
}

#endif
