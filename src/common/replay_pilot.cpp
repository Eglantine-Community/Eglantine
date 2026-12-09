// SPDX-License-Identifier: GPL-3.0-or-later

#include "common/replay_pilot.h"

#include <array>
#include <atomic>
#include <cinttypes>
#include <cstdio>
#include <cstdlib>
#include <map>
#include <mutex>
#include <string_view>
#include <utility>
#include <vector>

#include "common/frame_stats.h"

namespace Common::ReplayPilot {
namespace {

const char* CapturePath() {
    static const char* const path = std::getenv("EDEN_NX2_NVN_REPLAY_PILOT");
    return path && *path && std::string_view{path} != "0" ? path : nullptr;
}

constexpr std::array EventNames{
    "enqueued",          "record_begin",       "record_terminal", "queue_accepted",
    "terminal_submitted", "terminal_failed",   "gpu_observed",    "guest_visible",
};
constexpr std::array MetricNames{
    "texture_stock_scan", "texture_writer_scan", "texture_writer_eligible", "mirror_collect",
    "mirror_dirty_runs",  "mirror_demand_runs", "mirror_unused_rearms",
    "mirror_prefetch_groups", "mirror_prefetch_owners", "mirror_prefetch_skipped",
    "mirror_prefetch_collect", "mirror_prefetch_record",
};
static_assert(MetricNames.size() == static_cast<size_t>(Metric::Count));

constexpr u64 RowLimit = 1'000'000;
constexpr size_t PendingLimit = 8192;
constexpr u64 MetricWindowPresents = 60;

struct Totals {
    u64 elapsed_ns{};
    u64 count{};
    u64 items{};
};

struct MetricCounters {
    std::atomic<u64> elapsed_ns{};
    std::atomic<u64> count{};
    std::atomic<u64> items{};
};

std::array<MetricCounters, MetricNames.size()> metrics;

u64 ThreadId() {
    static std::atomic<u64> next{1};
    thread_local const u64 thread = next.fetch_add(1, std::memory_order_relaxed);
    return thread;
}

struct Row {
    const char* event;
    Clock::time_point time;
    u64 context;
    u64 present;
    u64 sequence;
    u64 thread;
    u64 argument;
    Totals totals;
    u32 queue;
};

struct Capture {
    Capture() {
        pending.reserve(PendingLimit + 1);
        writing.reserve(PendingLimit + 1);
        file = std::fopen(CapturePath(), "w");
        if (file) {
            std::fputs("steady_us,event,context,present,sequence,thread,argument,elapsed_ns,count,"
                       "items,queue\n",
                       file);
        }
    }

    ~Capture() {
        if (file) {
            Flush();
            std::fclose(file);
        }
    }

    // Call under mutex. Timestamps can precede capture, for example when a guest wait is logged
    // after it ends. Readers join by context and sequence rather than CSV row order.
    void Push(const char* event, Clock::time_point now, u64 context, u64 present, u64 sequence = 0,
              u64 argument = 0, Totals totals = {}, u32 queue = NoQueue) {
        if (!file || rows > RowLimit) {
            return;
        }
        if (pending.size() == PendingLimit) {
            ++dropped;
            return;
        }
        if (rows++ == RowLimit) {
            event = "row_limit";
        }
        pending.push_back({event, now, context, present, sequence, ThreadId(), argument, totals, queue});
    }

    // Replay and completion only buffer records. The guest present thread serializes them
    // after releasing mutex so a flush does not delay a GPU submit or a guest wake.
    void Flush() {
        const std::scoped_lock flush_lock{flush_mutex};
        {
            const std::scoped_lock lock{mutex};
            pending.swap(writing);
            if (const u64 lost = std::exchange(dropped, 0); lost != 0) {
                writing.push_back({"events_dropped", Clock::now(), 0, FrameStats::PresentCount(),
                                   0, ThreadId(), lost, {}, NoQueue});
            }
        }
        for (const Row& row : writing) {
            Write(row);
        }
        writing.clear();
        std::fflush(file);
    }

    void Write(const Row& row) {
        const auto us =
            std::chrono::duration_cast<std::chrono::microseconds>(row.time.time_since_epoch())
                .count();
        std::fprintf(file,
                     "%" PRId64 ",%s,%" PRIu64 ",%" PRIu64 ",%" PRIu64 ",%" PRIu64 ",%" PRIu64
                     ",%" PRIu64 ",%" PRIu64 ",%" PRIu64 ",%" PRIu32 "\n",
                     static_cast<s64>(us), row.event, row.context, row.present, row.sequence,
                     row.thread, row.argument, row.totals.elapsed_ns, row.totals.count,
                     row.totals.items, row.queue);
    }

    std::mutex mutex;
    std::mutex flush_mutex;
    std::FILE* file{};
    std::vector<Row> pending;
    std::vector<Row> writing;
    u64 rows{};
    u64 dropped{};
    u64 next_context{1};
    u64 next_wait{1};
    u64 last_metric_present{};
    std::map<const void*, u64> contexts;
    std::array<Totals, MetricNames.size()> previous{};
};

Capture& GetCapture() {
    static Capture capture;
    return capture;
}

} // namespace

namespace Detail {
const bool enabled = CapturePath() != nullptr;
} // namespace Detail

u64 RegisterContext(const void* sink) noexcept {
    if (!Enabled()) {
        return 0;
    }
    try {
        auto& capture = GetCapture();
        const std::scoped_lock lock{capture.mutex};
        return capture.contexts.insert_or_assign(sink, capture.next_context++).first->second;
    } catch (...) {
        return 0;
    }
}

u64 FindContext(const void* sink) noexcept {
    if (!Enabled()) {
        return 0;
    }
    try {
        auto& capture = GetCapture();
        const std::scoped_lock lock{capture.mutex};
        const auto it = capture.contexts.find(sink);
        return it != capture.contexts.end() ? it->second : 0;
    } catch (...) {
        return 0;
    }
}

void UnregisterContext(const void* sink) noexcept {
    if (!Enabled()) {
        return;
    }
    try {
        auto& capture = GetCapture();
        const std::scoped_lock lock{capture.mutex};
        capture.contexts.erase(sink);
    } catch (...) {
    }
}

void RecordEvent(Event event, u64 context, u64 sequence, u64 argument,
                 Clock::time_point now, u32 queue) noexcept {
    if (!Enabled()) {
        return;
    }
    try {
        auto& capture = GetCapture();
        const std::scoped_lock lock{capture.mutex};
        capture.Push(EventNames[static_cast<size_t>(event)], now, context, FrameStats::PresentCount(),
                     sequence, argument, {}, queue);
    } catch (...) {
    }
}

void RecordGuestWait(u64 context, u64 sequence, Clock::time_point begin, Clock::time_point end,
                     bool signaled) noexcept {
    if (!Enabled()) {
        return;
    }
    try {
        auto& capture = GetCapture();
        const std::scoped_lock lock{capture.mutex};
        const u64 present = FrameStats::PresentCount();
        const u64 wait = capture.next_wait++;
        capture.Push("guest_wait_begin", begin, context, present, sequence, wait);
        capture.Push(signaled ? "guest_wait_end" : "guest_wait_timeout", end, context, present,
                     sequence, wait);
    } catch (...) {
    }
}

void OnPresent(u64 context, Clock::time_point now) noexcept {
    if (!Enabled()) {
        return;
    }
    try {
        auto& capture = GetCapture();
        {
            const std::scoped_lock lock{capture.mutex};
            const u64 present = FrameStats::PresentCount();
            capture.Push("present", now, context, present);
            if (!capture.file || present <= capture.last_metric_present ||
                present - capture.last_metric_present < MetricWindowPresents) {
                return;
            }
            for (size_t i = 0; i < metrics.size(); ++i) {
                const auto& counter = metrics[i];
                const Totals next{counter.elapsed_ns.load(std::memory_order_relaxed),
                                  counter.count.load(std::memory_order_relaxed),
                                  counter.items.load(std::memory_order_relaxed)};
                auto& prev = capture.previous[i];
                const Totals delta{next.elapsed_ns - prev.elapsed_ns, next.count - prev.count,
                                   next.items - prev.items};
                if (delta.count || delta.items || delta.elapsed_ns) {
                    capture.Push(MetricNames[i], now, 0, present, 0,
                                 capture.last_metric_present, delta);
                }
                prev = next;
            }
            capture.last_metric_present = present;
        }
        capture.Flush();
    } catch (...) {
    }
}

void RecordMetric(Metric metric, u64 elapsed_ns, u64 items) noexcept {
    auto& counter = metrics[static_cast<size_t>(metric)];
    counter.elapsed_ns.fetch_add(elapsed_ns, std::memory_order_relaxed);
    counter.count.fetch_add(1, std::memory_order_relaxed);
    counter.items.fetch_add(items, std::memory_order_relaxed);
}

} // namespace Common::ReplayPilot
