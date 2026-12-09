// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <atomic>
#include <chrono>
#include <cstddef>
#include <filesystem>
#include <fstream>

#include "common/common_types.h"
#include "common/polyfill_thread.h"

namespace Vulkan {

class PresentTimingCapture {
public:
    using Clock = std::chrono::steady_clock;

    struct Status {
        u64 presents{};
        u64 dropped{};
        u64 over_50{};
        u64 real_over_50{};
        bool write_failed{};
    };

    explicit PresentTimingCapture(const std::filesystem::path& path);
    ~PresentTimingCapture();
    [[nodiscard]] bool IsOpen() const noexcept;

    /// One producer at a time, on the thread that owns the swapchain.
    void Record(Clock::time_point time, bool generated, u64 nvn_seq) noexcept;
    /// Call after the producer has stopped. Flushes the remaining records and closes the file.
    Status Finish();

private:
    struct Sample {
        s64 steady_ns;
        s64 interval_ns;
        s64 real_interval_ns;
        u64 sequence;
        u64 dropped;
        u64 over_50;
        u64 real_over_50;
        u64 nvn_seq;
        bool generated;
    };

    void WriteLoop(std::stop_token stop);
    void Drain();

    static constexpr size_t CAPACITY = 4096;
    std::array<Sample, CAPACITY> samples;
    alignas(64) std::atomic_size_t write_index{};
    alignas(64) std::atomic_size_t read_index{};
    std::atomic<u64> dropped{};
    u64 sequence{};
    u64 real_count{};
    u64 over_50{};
    u64 real_over_50{};
    Clock::time_point last{};
    Clock::time_point last_real{};
    std::ofstream file;
    // Join before destroying the state it accesses.
    std::jthread writer;
};

} // namespace Vulkan
