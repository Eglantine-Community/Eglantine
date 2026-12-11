// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <atomic>
#include <bit>
#include <chrono>
#include <ctime>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <memory>
#include <mutex>
#include <string_view>
#include <thread>

#if defined(_WIN32)
#include <windows.h>
#elif defined(__linux__)
#include <sys/syscall.h>
#include <unistd.h>
#elif defined(__APPLE__)
#include <pthread.h>
#include <unistd.h>
#else
#include <unistd.h>
#endif

#include "common/hitch_trace.h"
#include "common/logging.h"
#include "common/scm_rev.h"

namespace Common::HitchTrace {
namespace {

using namespace std::chrono_literals;

constexpr std::size_t RingSize = 32768;
constexpr std::size_t MaxLanes = 256;
constexpr std::size_t TracedEventTypes = 512;
constexpr char Magic[] = "EDHITCH1";
constexpr u16 UnregisteredEvent = 65527;
constexpr u16 LaneFooter = 65528;
constexpr u16 Cadence = 65529;
constexpr u16 Revision = 65530;
constexpr u16 BuildId = 65531;
constexpr u16 Configuration = 65532;
constexpr u16 Anchor = 65533;
constexpr u16 LaneHeader = 65534;
constexpr u16 Footer = 65535;

struct Record {
    u64 ns;
    u64 ordinal;
    u64 lane;
    u16 event;
    u16 reserved16{};
    u32 reserved32{};
    std::array<u64, 8> payload{};
};

static_assert(sizeof(Record) == 96 && std::endian::native == std::endian::little);
static_assert(std::has_single_bit(RingSize));
static_assert(std::atomic<u64>::is_always_lock_free);

struct Lane {
    explicit Lane(u64 id_, u64 tid_) : id{id_}, tid{tid_}, registration_ns{NowNs()} {}

    const u64 id;
    const u64 tid;
    const u64 registration_ns;
    bool header_written{};
    alignas(64) std::atomic<u64> consumed{};
    alignas(64) std::atomic<u64> published{};
    u64 ordinal{};
    u64 drops{};
    alignas(64) std::array<Record, RingSize> records{};
};

struct Capture {
    explicit Capture(const std::filesystem::path& path)
        : output{path, std::ios::binary | std::ios::out} {}

    std::ofstream output;
    std::mutex registry;
    std::atomic<std::size_t> lane_count{};
    std::array<std::unique_ptr<Lane>, MaxLanes> lanes;
    struct Unregistered {
        std::atomic<u64> count{};
        u64 first_tid{};
        u64 first_ns{};
    };
    std::array<Unregistered, TracedEventTypes> unregistered;
    std::atomic<u64> unregistered_records{};
    std::jthread writer;
};

std::unique_ptr<Capture> capture;
std::atomic<bool> enabled{};
std::atomic<u64> next_identity{1};
thread_local Lane* local_lane;

u64 OsThreadId() {
#if defined(_WIN32)
    return GetCurrentThreadId();
#elif defined(__linux__)
    return static_cast<u64>(syscall(SYS_gettid));
#elif defined(__APPLE__)
    u64 tid{};
    pthread_threadid_np(nullptr, &tid);
    return tid;
#else
    return 0;
#endif
}

u64 ProcessId() {
#ifdef _WIN32
    return GetCurrentProcessId();
#else
    return static_cast<u64>(getpid());
#endif
}

u64 Platform() {
#if defined(_WIN32)
    return 1;
#elif defined(__linux__)
    return 2;
#elif defined(__APPLE__)
    return 3;
#else
    return 0;
#endif
}

void Write(Capture& session, const Record& record) {
    session.output.write(reinterpret_cast<const char*>(&record), sizeof(record));
}

void WriteText(Capture& session, u16 event, std::string_view value) {
    Record record{NowNs(), 0, 0, event};
    std::memcpy(record.payload.data(), value.data(),
                std::min(value.size(), sizeof(record.payload)));
    Write(session, record);
}

void WriteAnchor(Capture& session, u64 end) {
    u64 external{};
    u64 frequency{};
#ifdef _WIN32
    LARGE_INTEGER qpc_frequency{};
    QueryPerformanceFrequency(&qpc_frequency);
    frequency = static_cast<u64>(qpc_frequency.QuadPart);
#endif
    const u64 before = NowNs();
#ifdef _WIN32
    LARGE_INTEGER qpc{};
    QueryPerformanceCounter(&qpc);
    external = static_cast<u64>(qpc.QuadPart);
#elif defined(__linux__)
    timespec clock_value{};
    if (clock_gettime(CLOCK_MONOTONIC, &clock_value) == 0) {
        external = static_cast<u64>(clock_value.tv_sec) * 1'000'000'000 +
                   static_cast<u64>(clock_value.tv_nsec);
        frequency = 1'000'000'000;
    }
#endif
    const u64 after = NowNs();
    const auto utc_ns = std::chrono::duration_cast<std::chrono::nanoseconds>(
                            std::chrono::system_clock::now().time_since_epoch())
                            .count();
    Write(session, {after, 0, 0, Anchor, 0, 0,
                    {end, before, after, external, frequency, static_cast<u64>(utc_ns)}});
}

void Drain(Capture& session) {
    const auto count = session.lane_count.load(std::memory_order_acquire);
    for (std::size_t i = 0; i < count; ++i) {
        Lane& lane = *session.lanes[i];
        if (!lane.header_written) {
            Write(session, {lane.registration_ns, 0, lane.id, LaneHeader, 0, 0, {lane.tid}});
            lane.header_written = true;
        }

        u64 consumed = lane.consumed.load(std::memory_order_relaxed);
        const u64 published = lane.published.load(std::memory_order_acquire);
        while (consumed != published) {
            const auto offset = consumed & (RingSize - 1);
            const auto span = std::min<u64>(published - consumed, RingSize - offset);
            session.output.write(reinterpret_cast<const char*>(&lane.records[offset]),
                                 static_cast<std::streamsize>(span * sizeof(Record)));
            consumed += span;
        }
        lane.consumed.store(consumed, std::memory_order_release);
    }
}

void WriteCapture(Capture& session, std::stop_token stop) {
    while (!stop.stop_requested()) {
        Drain(session);
        std::this_thread::sleep_for(2ms);
    }
    Drain(session);
    const auto count = session.lane_count.load(std::memory_order_acquire);
    for (std::size_t i = 0; i < count; ++i) {
        const Lane& lane = *session.lanes[i];
        Write(session, {NowNs(), 0, lane.id, LaneFooter, 0, 0, {lane.ordinal, lane.drops}});
    }
    for (std::size_t event = 0; event < session.unregistered.size(); ++event) {
        const auto& missing = session.unregistered[event];
        const auto attempts = missing.count.load(std::memory_order_relaxed);
        if (attempts != 0) {
            Write(session, {NowNs(), 0, 0, UnregisteredEvent, 0, 0,
                            {event, attempts, missing.first_tid, missing.first_ns}});
        }
    }
    WriteAnchor(session, 1);
    Write(session, {NowNs(), 0, 0, Footer, 0, 0,
                    {count, session.unregistered_records.load(std::memory_order_relaxed)}});
    session.output.close();
}

void Publish(Lane& lane, u64 ns, u16 event, const std::array<u64, 8>& payload) {
    const u64 ordinal = ++lane.ordinal;
    const u64 published = lane.published.load(std::memory_order_relaxed);
    if (published - lane.consumed.load(std::memory_order_acquire) == RingSize) {
        ++lane.drops;
        return;
    }
    lane.records[published & (RingSize - 1)] = {ns, ordinal, lane.id, event, 0, 0, payload};
    lane.published.store(published + 1, std::memory_order_release);
}

} // namespace

void Initialize() {
#ifdef _WIN32
    const auto* path = _wgetenv(L"EDEN_NX2_HITCH_CHAIN");
#else
    const auto* path = std::getenv("EDEN_NX2_HITCH_CHAIN");
#endif
    if (capture || path == nullptr || *path == 0) {
        return;
    }
    const std::filesystem::path output_path{path};
    if (!output_path.is_absolute()) {
        LOG_WARNING(Core, "EDEN_NX2_HITCH_CHAIN requires an absolute path");
        return;
    }
    auto session = std::make_unique<Capture>(output_path);
    if (!session->output) {
        LOG_WARNING(Core, "Could not open EDEN_NX2_HITCH_CHAIN output");
        return;
    }

    session->output.write(Magic, sizeof(Magic) - 1);
    const auto run_id = std::chrono::duration_cast<std::chrono::nanoseconds>(
        std::chrono::system_clock::now().time_since_epoch());
    Write(*session, {NowNs(), 0, 0, Configuration, 0, 0,
                     {ProcessId(), static_cast<u64>(run_id.count()), Platform(), RingSize,
                      MaxLanes}});
    WriteText(*session, Revision, g_scm_rev);
    WriteText(*session, BuildId, g_build_id);
    WriteAnchor(*session, 0);
    session->writer =
        std::jthread{[ptr = session.get()](std::stop_token stop) { WriteCapture(*ptr, stop); }};
    capture = std::move(session);
    enabled.store(true, std::memory_order_release);
    RegisterLane();
}

void Close() {
    if (!enabled.exchange(false, std::memory_order_acq_rel)) {
        return;
    }
    capture->writer.request_stop();
    capture->writer.join();
    if (!capture->output) {
        LOG_WARNING(Core, "Could not finish EDEN_NX2_HITCH_CHAIN output");
    }
    local_lane = nullptr;
    capture.reset();
}

bool Enabled() {
    return enabled.load(std::memory_order_acquire);
}

void RegisterLane() {
    if (!Enabled() || local_lane) {
        return;
    }
    std::scoped_lock lock{capture->registry};
    const auto count = capture->lane_count.load(std::memory_order_relaxed);
    if (count == MaxLanes) {
        return;
    }
    local_lane = (capture->lanes[count] = std::make_unique<Lane>(count + 1, OsThreadId())).get();
    capture->lane_count.store(count + 1, std::memory_order_release);
}

u64 NowNs() {
    return std::chrono::duration_cast<std::chrono::nanoseconds>(
               std::chrono::steady_clock::now().time_since_epoch())
        .count();
}

u64 NewIdentity() {
    return next_identity.fetch_add(1, std::memory_order_relaxed);
}

void Emit(u16 event, u64 a, u64 b, u64 c, u64 d, u64 e, u64 f, u64 g, u64 h) {
    if (Enabled()) {
        EmitAt(NowNs(), event, a, b, c, d, e, f, g, h);
    }
}

void EmitAt(u64 ns, u16 event, u64 a, u64 b, u64 c, u64 d, u64 e, u64 f, u64 g, u64 h) {
    if (!Enabled()) {
        return;
    }
    if (auto* lane = local_lane) {
        Publish(*lane, ns, event, {a, b, c, d, e, f, g, h});
    } else {
        auto& missing = capture->unregistered[event < TracedEventTypes ? event : 0];
        if (missing.count.fetch_add(1, std::memory_order_relaxed) == 0) {
            missing.first_tid = OsThreadId();
            missing.first_ns = ns;
        }
        capture->unregistered_records.fetch_add(1, std::memory_order_relaxed);
    }
}

void RecordCadence(u64 numerator, u64 denominator) {
    Emit(Cadence, numerator, denominator);
}

} // namespace Common::HitchTrace
