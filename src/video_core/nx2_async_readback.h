// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <atomic>
#include <chrono>

#include "common/common_types.h"
#include "common/logging.h"

namespace VideoCore::AsyncReadback {

enum class Landing : u8 {
    Reader,
    GpuSideWrite,
    Completed,
    Count,
};

inline constexpr std::array<const char*, static_cast<size_t>(Landing::Count)> landing_names{
    "the reading thread",
    "a GPU-side write over it",
    "a thread that found it run by the host GPU",
};

inline thread_local bool t_reading{};
inline thread_local bool t_finished_reads_only{};

inline u64 Now() {
    return static_cast<u64>(std::chrono::duration_cast<std::chrono::nanoseconds>(
                                std::chrono::steady_clock::now().time_since_epoch())
                                .count());
}

enum class Read : u8 {
    Async,
    InFlight,
    Count,
};

struct Counters {
    std::array<std::atomic<u64>, static_cast<size_t>(Read::Count)> reads{};
    std::array<std::atomic<u64>, static_cast<size_t>(Read::Count)> read_ns{};
    std::atomic<u64> flush_ns{};
    std::atomic<u64> reader_waits{};
    std::atomic<u64> reader_wait_ns{};
    std::atomic<u64> reader_max_wait_ns{};
    std::atomic<u64> gpu_side_waits{};
    std::atomic<u64> gpu_side_wait_ns{};
    std::atomic<u64> clear_landings{};
    std::atomic<u64> clear_waits{};
    std::atomic<u64> clear_wait_ns{};
    std::atomic<u64> window_start{};
};

inline Counters g_counters;

inline void Add(std::atomic<u64>& counter, u64 amount) {
    counter.fetch_add(amount, std::memory_order_relaxed);
}

inline void CountRead(Read kind, u64 ns) {
    Add(g_counters.reads[static_cast<size_t>(kind)], 1);
    Add(g_counters.read_ns[static_cast<size_t>(kind)], ns);
}

inline void CountHostWait(u64 ns) {
    if (!t_reading) {
        Add(g_counters.gpu_side_waits, 1);
        Add(g_counters.gpu_side_wait_ns, ns);
        return;
    }
    Add(g_counters.reader_waits, 1);
    Add(g_counters.reader_wait_ns, ns);
    u64 max = g_counters.reader_max_wait_ns.load(std::memory_order_relaxed);
    while (ns > max && !g_counters.reader_max_wait_ns.compare_exchange_weak(
                           max, ns, std::memory_order_relaxed)) {
    }
}

inline void CountClearLanding(u64 ns) {
    Add(g_counters.clear_landings, 1);
    Add(g_counters.clear_waits, ns != 0 ? 1 : 0);
    Add(g_counters.clear_wait_ns, ns);
}

inline void MaybeReport() {
    auto& c = g_counters;
    const u64 now = Now();
    u64 start = c.window_start.load(std::memory_order_relaxed);
    if (start == 0) {
        c.window_start.compare_exchange_strong(start, now, std::memory_order_relaxed);
        return;
    }
    if (now - start < 10'000'000'000ULL ||
        !c.window_start.compare_exchange_strong(start, now, std::memory_order_relaxed)) {
        return;
    }
    const double window = static_cast<double>(now - start);
    const auto take = [](std::atomic<u64>& counter) {
        return counter.exchange(0, std::memory_order_relaxed);
    };
    const auto per_second = [window](u64 value) {
        return static_cast<double>(value) * 1e9 / window;
    };
    const auto ms_per_second = [window](u64 ns) { return static_cast<double>(ns) * 1e3 / window; };
    std::array<u64, static_cast<size_t>(Read::Count)> reads{};
    std::array<u64, static_cast<size_t>(Read::Count)> read_ns{};
    for (size_t i = 0; i < reads.size(); ++i) {
        reads[i] = take(c.reads[i]);
        read_ns[i] = take(c.read_ns[i]);
    }
    const u64 flush_ns = take(c.flush_ns);
    const u64 reader_waits = take(c.reader_waits);
    const u64 reader_wait_ns = take(c.reader_wait_ns);
    const u64 reader_max_wait_ns = take(c.reader_max_wait_ns);
    const u64 gpu_side_waits = take(c.gpu_side_waits);
    const u64 gpu_side_wait_ns = take(c.gpu_side_wait_ns);
    const u64 clear_landings = take(c.clear_landings);
    const u64 clear_waits = take(c.clear_waits);
    const u64 clear_wait_ns = take(c.clear_wait_ns);
    constexpr auto async = static_cast<size_t>(Read::Async);
    constexpr auto in_flight = static_cast<size_t>(Read::InFlight);
    LOG_INFO(HW_GPU,
             "Async read-back per second: reads {:.0f} async ({:.1f} ms), {:.0f} only waited for a "
             "download on its way ({:.1f} ms) | GPU thread in read flushes {:.1f} ms | readers "
             "waited on their fence {:.0f} times, {:.1f} ms (longest {:.2f} ms) | GPU-side writes "
             "fell back to a host GPU wait {:.0f} times, {:.1f} ms | GPU thread landed read "
             "downloads before writes guest memory doesn't hold {:.0f} times, {:.0f} waited for "
             "the host GPU ({:.1f} ms)",
             per_second(reads[async]), ms_per_second(read_ns[async]),
             per_second(reads[in_flight]), ms_per_second(read_ns[in_flight]),
             ms_per_second(flush_ns), per_second(reader_waits), ms_per_second(reader_wait_ns),
             static_cast<double>(reader_max_wait_ns) / 1e6, per_second(gpu_side_waits),
             ms_per_second(gpu_side_wait_ns), per_second(clear_landings), per_second(clear_waits),
             ms_per_second(clear_wait_ns));
}

}
