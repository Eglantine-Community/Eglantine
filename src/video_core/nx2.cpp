// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <ctime>
#include <unistd.h>
#endif

#ifdef __linux__
#include <cstdio>
#include <dirent.h>
#include <dlfcn.h>
#include <execinfo.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#endif

#include <algorithm>
#include <array>
#include <atomic>
#include <bit>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <filesystem>
#include <fstream>
#include <map>
#include <mutex>
#include <numeric>
#include <optional>
#include <sstream>
#include <string>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include <fmt/format.h>

#include "common/fs/path_util.h"
#include "common/log_ring.h"
#include "common/logging.h"
#include "common/settings.h"
#include "common/switches.h"
#include "common/thread.h"
#include "core/hle/nvn/hle_running.h"
#include "shader_recompiler/shader_info.h"
#include "video_core/memory_manager.h"
#include "video_core/nx2.h"
#include "video_core/texture_cache/image_base.h"

namespace VideoCommon::Nx2Knob {

bool g_nan_safe_min_max_start{};

namespace {
const Common::Switch::Latch g_nan_safe_min_max_start_latch{[] {
    g_nan_safe_min_max_start = [] {
        const char* const value = Common::Switch::Get("EDEN_NX2_NAN_SAFE_MIN_MAX");
        return value == nullptr || value[0] != '0';
    }();
}};
}

}

namespace VideoCommon::Nx2Perf {

bool g_perf_enabled{};
bool g_perf_verify{};

namespace {

constexpr u64 all_opts = ~u64{0} >> (64 - static_cast<unsigned>(Opt::Count));

const Common::Switch::Latch g_perf_enabled_latch{[] {
    g_perf_enabled = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_PERF_OPT");
        return value == nullptr || value[0] != '0';
    }();
}};

const Common::Switch::Latch g_perf_verify_latch{[] {
    g_perf_verify = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_PERF_VERIFY");
        return value != nullptr && value[0] == '1';
    }();
}};

}

u64 ParseOffMask(bool safe, std::string_view on, std::string_view off) {
    u64 mask = safe ? DefaultOffMask() : u64{0};
    while (!on.empty()) {
        const size_t comma = on.find(',');
        const std::string_view name = on.substr(0, comma);
        for (size_t i = 0; i < opt_names.size(); ++i) {
            if (name == opt_names[i]) {
                mask &= ~Bit(static_cast<Opt>(i));
            }
        }
        on = comma == std::string_view::npos ? std::string_view{} : on.substr(comma + 1);
    }
    while (!off.empty()) {
        const size_t comma = off.find(',');
        const std::string_view name = off.substr(0, comma);
        bool known = false;
        for (size_t i = 0; i < opt_names.size(); ++i) {
            if (name == opt_names[i]) {
                mask |= Bit(static_cast<Opt>(i));
                known = true;
            }
        }
        if (!known && !name.empty()) {
            LOG_WARNING(HW_GPU, "Nx2Perf: unknown name {} in EDEN_NX2_PERF_OFF", name);
        }
        off = comma == std::string_view::npos ? std::string_view{} : off.substr(comma + 1);
    }
    return mask;
}

namespace detail {

std::atomic<u64> live_off_mask{~u64{0}};

u64 InitOffMask() {
    [[maybe_unused]] static const bool initialized = [] {
        const char* on_list = Common::Switch::Get("EDEN_NX2_PERF_ON");
        const char* off_list = Common::Switch::Get("EDEN_NX2_PERF_OFF");
        const u64 mask = ParseOffMask(Common::Switch::Get("EDEN_NX2_PERF_SAFE") != nullptr,
                                      on_list ? on_list : "", off_list ? off_list : "");
        std::string state;
        for (size_t i = 0; i < opt_names.size(); ++i) {
            state += fmt::format(" {}={}", opt_names[i], Enabled() && !IsOff(mask, i) ? "on" : "off");
        }
        LOG_INFO(HW_GPU, "Nx2Perf:{}", state);
        live_off_mask.store(Enabled() ? mask : all_opts, std::memory_order_relaxed);
        return true;
    }();
    return live_off_mask.load(std::memory_order_relaxed);
}

}

}

namespace VideoCommon::Nx2GpuLatency {

std::atomic<u64> g_guest_waits{0};
std::atomic<bool> g_steady{false};

namespace {
constexpr size_t Window = 60;
struct Pacing {
    std::chrono::steady_clock::time_point last, on_since;
    std::array<double, Window> intervals{};
    size_t count = 0;
    u32 since_off = 0, need = 60, drops = 0;
};
std::mutex g_pacing_mutex;
Pacing g_pacing;
}

std::chrono::microseconds Latency() {
    static const std::chrono::microseconds latency{[] {
        const char* const value = Common::Switch::Get("EDEN_NX2_GPU_LATENCY_US");
        return value != nullptr ? std::strtol(value, nullptr, 10) : 3000L;
    }()};
    return latency;
}

void Reset() {
    std::scoped_lock lock{g_pacing_mutex};
    g_pacing = {};
    g_steady.store(false, std::memory_order_relaxed);
}

void NotePresent() {
    using Clock = std::chrono::steady_clock;
    std::scoped_lock lock{g_pacing_mutex};
    auto& [last, on_since, intervals, count, since_off, need, drops] = g_pacing;
    const auto now = Clock::now();
    intervals[count++ % Window] = std::chrono::duration<double, std::milli>(now - last).count();
    last = now;
    ++since_off;
    if (count < Window) {
        return;
    }
    std::array<double, Window> sorted = intervals;
    std::nth_element(sorted.begin(), sorted.begin() + Window / 2, sorted.end());
    const double median = sorted[Window / 2];
    const auto in_band = std::count_if(intervals.begin(), intervals.end(),
                                       [median](double v) { return std::abs(v - median) <= 4.0; });
    constexpr double Vblank = 16.683;
    const bool slow_cap =
        std::abs(median - 2 * Vblank) <= 1.5 || std::abs(median - 3 * Vblank) <= 1.5;
    const bool on = g_steady.load(std::memory_order_relaxed);
    if (!on && slow_cap && in_band >= 54 && since_off >= need) {
        g_steady.store(true, std::memory_order_relaxed);
        on_since = now;
        if (drops < 32) {
            LOG_INFO(HW_GPU, "nx2 gpu latency: on ({} of {} frames near {:.1f} ms)", in_band,
                     Window, median);
        }
    } else if (on && (in_band < 45 || !slow_cap)) {
        g_steady.store(false, std::memory_order_relaxed);
        since_off = 0;
        const bool stall = std::any_of(intervals.begin(), intervals.end(),
                                       [](double v) { return v > 100.0; });
        if (!stall) {
            need = (std::min)(need * 2, 1920u);
        }
        if (++drops <= 32) {
            LOG_INFO(HW_GPU, "nx2 gpu latency: off ({} of {} frames near {:.1f} ms{}), next try "
                             "after {} frames",
                     in_band, Window, median, stall ? ", loading" : "", need);
        }
    } else if (on && need > 60 && now - on_since > std::chrono::seconds{30}) {
        need /= 2;
        on_since = now;
    }
}

}

namespace VideoCommon::Nx2JobStats {

std::array<Slot, static_cast<size_t>(Kind::Count)> entries;
std::array<std::atomic<u64>, static_cast<size_t>(CondReason::Count)> cond_reasons;

namespace {
std::atomic<s64> next_report_ns{};
}

bool Enabled() {
    static const bool enabled = Common::Switch::Get("EDEN_NX2_GPU_JOB_STATS") != nullptr;
    return enabled;
}

void Note(Kind kind, std::chrono::nanoseconds elapsed) {
    auto& slot = entries[static_cast<size_t>(kind)];
    const u64 ns = static_cast<u64>(elapsed.count());
    slot.count.fetch_add(1, std::memory_order_relaxed);
    slot.total_ns.fetch_add(ns, std::memory_order_relaxed);
    u64 seen = slot.max_ns.load(std::memory_order_relaxed);
    while (ns > seen && !slot.max_ns.compare_exchange_weak(seen, ns, std::memory_order_relaxed)) {
    }
    constexpr s64 interval = 5'000'000'000;
    const s64 now = std::chrono::duration_cast<std::chrono::nanoseconds>(
                        std::chrono::steady_clock::now().time_since_epoch())
                        .count();
    s64 due = next_report_ns.load(std::memory_order_relaxed);
    if (now < due || !next_report_ns.compare_exchange_strong(due, now + interval)) {
        return;
    }
    std::string line;
    for (size_t i = 0; i < entries.size(); ++i) {
        const u64 n = entries[i].count.exchange(0, std::memory_order_relaxed);
        const u64 total = entries[i].total_ns.exchange(0, std::memory_order_relaxed);
        const u64 max = entries[i].max_ns.exchange(0, std::memory_order_relaxed);
        line += fmt::format("{}{}: {} calls, avg {:.2f} ms, max {:.2f} ms", i ? "; " : "", names[i],
                            n, n ? 1e-6 * static_cast<double>(total) / static_cast<double>(n) : 0.0,
                            1e-6 * static_cast<double>(max));
    }
    if (due != 0) {
        LOG_INFO(HW_GPU, "nx2:gpu jobs, last 5 s: {}", line);
    }
}

bool CondStatsEnabled() {
    static const bool enabled = Common::Switch::Get("EDEN_NX2_COND_STATS") != nullptr;
    return enabled;
}

}

namespace VideoCommon::Nx2Hazard {

bool g_hazard_enabled{};
bool g_hazard_verbose{};
std::atomic<u64> g_back_epoch{0};

namespace {

const Common::Switch::Latch g_hazard_enabled_latch{[] {
    g_hazard_enabled = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_HAZARD");
        return value != nullptr && (value[0] == '1' || value[0] == '2');
    }();
}};

const Common::Switch::Latch g_hazard_verbose_latch{[] {
    g_hazard_verbose = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_HAZARD");
        return value != nullptr && value[0] == '2';
    }();
}};

constexpr u64 TableBits = 22;
constexpr u64 EpochBits = 24;
constexpr u64 EpochMask = (u64{1} << EpochBits) - 1;
constexpr u64 MaxUnits = 1024;

std::atomic<u64>* Table() {
    static std::atomic<u64>* const table = static_cast<std::atomic<u64>*>(
        std::calloc(size_t{1} << TableBits, sizeof(std::atomic<u64>)));
    return table;
}

struct Counters {
    std::atomic<u64> checks[static_cast<size_t>(Site::Count)]{};
    std::atomic<u64> hazards[static_cast<size_t>(Site::Count)]{};
    std::atomic<u64> bytes[static_cast<size_t>(Site::Count)]{};
    std::atomic<u64> read_bytes[static_cast<size_t>(Site::Count)]{};
};

Counters g_counters;

u64 NewestWrite(DAddr addr, u64 size, u64& newest_unit) {
    std::atomic<u64>* const table = Table();
    const u64 first = addr >> 6;
    const u64 last = (addr + (size == 0 ? 1 : size) - 1) >> 6;
    u64 newest = 0;
    for (u64 unit = first; unit <= last && unit - first < MaxUnits; ++unit) {
        const u64 entry = table[unit & ((u64{1} << TableBits) - 1)].load(std::memory_order_relaxed);
        if ((entry >> EpochBits) == unit && (entry & EpochMask) > newest) {
            newest = entry & EpochMask;
            newest_unit = unit;
        }
    }
    return newest;
}

}

namespace Detail {

void NoteGuestWriteImpl(DAddr addr, u64 size) {
    std::atomic<u64>* const table = Table();
    const u64 epoch = CurrentEpoch() & EpochMask;
    const u64 first = addr >> 6;
    const u64 last = (addr + (size == 0 ? 1 : size) - 1) >> 6;
    for (u64 unit = first; unit <= last && unit - first < 4096; ++unit) {
        table[unit & ((u64{1} << TableBits) - 1)].store((unit << EpochBits) | epoch,
                                                        std::memory_order_relaxed);
    }
}

void CheckReadImpl(Site site, DAddr addr, u64 size) {
    const size_t index = static_cast<size_t>(site);
    g_counters.checks[index].fetch_add(1, std::memory_order_relaxed);
    g_counters.read_bytes[index].fetch_add(size, std::memory_order_relaxed);
    u64 unit = 0;
    const u64 written = NewestWrite(addr, size, unit);
    const u64 list = g_back_epoch.load(std::memory_order_relaxed) & EpochMask;
    if (written <= list) {
        return;
    }
    g_counters.bytes[index].fetch_add(size, std::memory_order_relaxed);
    const u64 count = g_counters.hazards[index].fetch_add(1, std::memory_order_relaxed) + 1;
    if (count <= 24 || count % 2000 == 0 || Verbose()) {
        LOG_INFO(HW_GPU,
                 "nx2 hazard: {} reads [{:#x}, +{:#x}) for a list of epoch {}, but the guest wrote "
                 "{:#x} in epoch {} (#{}, {} checks)",
                 SiteNames[index], addr, size, list, unit << 6, written, count,
                 g_counters.checks[index].load(std::memory_order_relaxed));
    }
}

void CountReadImpl(Site site, u64 size) {
    const size_t index = static_cast<size_t>(site);
    g_counters.checks[index].fetch_add(1, std::memory_order_relaxed);
    g_counters.read_bytes[index].fetch_add(size, std::memory_order_relaxed);
}

void NoteGpuModifiedWriteImpl(Site site, DAddr addr, u64 size) {
    const size_t index = static_cast<size_t>(site);
    g_counters.checks[index].fetch_add(1, std::memory_order_relaxed);
    g_counters.bytes[index].fetch_add(size, std::memory_order_relaxed);
    const u64 count = g_counters.hazards[index].fetch_add(1, std::memory_order_relaxed) + 1;
    if (count <= 48 || count % 2000 == 0 || Verbose()) {
        u64 unit = 0;
        const u64 written = NewestWrite(addr, size, unit);
        LOG_INFO(HW_GPU,
                 "nx2 hazard: {} [{:#x}, +{:#x}), guest write epoch {}, back list epoch {} (#{})",
                 SiteNames[index], addr, size, written,
                 g_back_epoch.load(std::memory_order_relaxed), count);
    }
}

void LogSummaryImpl() {
    for (size_t i = 0; i < static_cast<size_t>(Site::Count); ++i) {
        const u64 checks = g_counters.checks[i].load(std::memory_order_relaxed);
        if (checks != 0) {
            LOG_INFO(HW_GPU,
                     "nx2 hazard total at present {}: {}: {} events, {} hazards ({} KiB), "
                     "{} MiB read",
                     CurrentEpoch(), SiteNames[i], checks,
                     g_counters.hazards[i].load(std::memory_order_relaxed),
                     g_counters.bytes[i].load(std::memory_order_relaxed) >> 10,
                     g_counters.read_bytes[i].load(std::memory_order_relaxed) >> 20);
        }
    }
}

}

}

namespace VideoCommon::Nx2Sampler {

#ifdef __linux__
namespace {

class SamplerImpl {
public:
    static SamplerImpl& Get() {
        static SamplerImpl instance;
        return instance;
    }

    void Start() {
        void* warm[4];
        backtrace(warm, 4);
        struct sigaction action{};
        action.sa_sigaction = &Handler;
        action.sa_flags = SA_SIGINFO | SA_RESTART;
        sigemptyset(&action.sa_mask);
        sigaction(SIGPROF, &action, nullptr);
        ring.resize(RingSize);
        thread = std::thread([this] { Run(); });
        thread.detach();
        LOG_INFO(HW_GPU, "nx2 sampler: sampling the GPU front and back threads at 500 Hz");
    }

private:
    static constexpr int Depth = 12;
    static constexpr size_t RingSize = size_t{1} << 17;

    struct Sample {
        std::array<void*, Depth> pc;
        s32 depth;
        s32 who;
    };

    static void Handler(int, siginfo_t*, void*) {
        SamplerImpl& self = Get();
        const s32 who = self.who_of_tid.load(std::memory_order_relaxed);
        (void)who;
        void* frames[Depth + 2];
        const int n = backtrace(frames, Depth + 2);
        const size_t slot = self.head.fetch_add(1, std::memory_order_relaxed) % RingSize;
        Sample& sample = self.ring[slot];
        sample.depth = n > 2 ? n - 2 : 0;
        for (int i = 0; i < sample.depth; ++i) {
            sample.pc[i] = frames[i + 2];
        }
        sample.who = static_cast<s32>(syscall(SYS_gettid));
    }

    static std::string Where(void* pc) {
        Dl_info info{};
        if (dladdr(pc, &info) == 0 || info.dli_fbase == nullptr) {
            return "??";
        }
        const char* slash = info.dli_fname != nullptr ? std::strrchr(info.dli_fname, '/') : nullptr;
        const char* module = slash != nullptr ? slash + 1 : (info.dli_fname != nullptr ? info.dli_fname : "?");
        char text[160];
        if (info.dli_sname != nullptr && std::strstr(module, "eden") == nullptr &&
            std::strstr(module, "eglantine") == nullptr) {
            std::snprintf(text, sizeof(text), "%s:%s", module, info.dli_sname);
        } else {
            std::snprintf(text, sizeof(text), "%s+%#lx", module,
                          static_cast<unsigned long>(reinterpret_cast<char*>(pc) -
                                                     static_cast<char*>(info.dli_fbase)));
        }
        return text;
    }

    std::vector<std::pair<s32, std::string>> Targets() const {
        std::vector<std::pair<s32, std::string>> found;
        const pid_t pid = getpid();
        char path[96];
        std::snprintf(path, sizeof(path), "/proc/%d/task", pid);
        FILE* list = popen(("ls " + std::string(path)).c_str(), "r");
        if (list == nullptr) {
            return found;
        }
        char line[64];
        while (std::fgets(line, sizeof(line), list) != nullptr) {
            const int tid = std::atoi(line);
            std::snprintf(path, sizeof(path), "/proc/%d/task/%d/comm", pid, tid);
            if (FILE* comm = std::fopen(path, "r")) {
                char name[32]{};
                if (std::fgets(name, sizeof(name), comm) != nullptr) {
                    name[std::strcspn(name, "\n")] = 0;
                    if (std::strcmp(name, "GPU") == 0 || std::strcmp(name, "GPUBack") == 0) {
                        found.emplace_back(tid, name);
                    }
                }
                std::fclose(comm);
            }
        }
        pclose(list);
        return found;
    }

    void Run() {
        prctl(PR_SET_NAME, "nx2sampler", 0, 0, 0);
        using clock = std::chrono::steady_clock;
        std::vector<std::pair<s32, std::string>> targets;
        std::map<s32, std::string> names;
        auto next_scan = clock::now();
        auto next_report = clock::now() + std::chrono::seconds(20);
        size_t consumed = 0;
        std::map<std::string, u64> leaf[2];
        std::map<std::string, u64> chain[2];
        u64 total[2]{};
        while (true) {
            std::this_thread::sleep_for(std::chrono::milliseconds(2));
            if (clock::now() >= next_scan) {
                targets = Targets();
                for (const auto& [tid, name] : targets) {
                    names[tid] = name;
                }
                next_scan = clock::now() + std::chrono::seconds(2);
            }
            for (const auto& [tid, name] : targets) {
                syscall(SYS_tgkill, getpid(), tid, SIGPROF);
            }
            if (clock::now() < next_report) {
                continue;
            }
            next_report = clock::now() + std::chrono::seconds(20);
            const size_t produced = this->head.load(std::memory_order_relaxed);
            for (; consumed < produced; ++consumed) {
                const Sample& sample = ring[consumed % RingSize];
                if (sample.depth == 0 || produced - consumed > RingSize) {
                    continue;
                }
                const auto it = names.find(sample.who);
                const int side = it != names.end() && it->second == "GPUBack" ? 1 : 0;
                ++total[side];
                ++leaf[side][Where(sample.pc[0])];
                std::string text;
                for (int i = 0; i < std::min<int>(sample.depth, Depth); ++i) {
                    text += (i != 0 ? " < " : "") + Where(sample.pc[i]);
                }
                ++chain[side][text];
            }
            for (int side = 0; side < 2; ++side) {
                std::vector<std::pair<u64, std::string>> top;
                for (const auto& [where, count] : leaf[side]) {
                    top.emplace_back(count, where);
                }
                std::sort(top.rbegin(), top.rend());
                LOG_INFO(HW_GPU, "nx2 sampler {} thread: {} samples in the last 20 s",
                         side ? "back" : "front", total[side]);
                for (size_t i = 0; i < std::min<size_t>(top.size(), 25); ++i) {
                    LOG_INFO(HW_GPU, "nx2 sampler {} leaf {:5.1f}% {}", side ? "back" : "front",
                             100.0 * static_cast<double>(top[i].first) /
                                 static_cast<double>(std::max<u64>(total[side], 1)),
                             top[i].second);
                }
                std::vector<std::pair<u64, std::string>> chains;
                for (const auto& [where, count] : chain[side]) {
                    chains.emplace_back(count, where);
                }
                std::sort(chains.rbegin(), chains.rend());
                for (size_t i = 0; i < std::min<size_t>(chains.size(), 3000); ++i) {
                    LOG_INFO(HW_GPU, "nx2 sampler {} chain {} of {}: {}", side ? "back" : "front",
                             chains[i].first, total[side], chains[i].second);
                }
            }
            for (int side = 0; side < 2; ++side) {
                leaf[side].clear();
                chain[side].clear();
                total[side] = 0;
            }
        }
    }

    std::vector<Sample> ring;
    std::atomic<size_t> head{0};
    std::atomic<s32> who_of_tid{0};
    std::thread thread;
};

}

void Sampler::MaybeStart() {
    static const bool enabled = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_SAMPLER");
        return value != nullptr && value[0] == '1';
    }();
    static std::once_flag once;
    if (enabled) {
        std::call_once(once, [] { SamplerImpl::Get().Start(); });
    }
}
#else
void Sampler::MaybeStart() {}
#endif

}

namespace VideoCommon::Nx2ComputeWrites {
namespace {

constexpr size_t HeaderWords = 5;
constexpr size_t SlotWords = 2;
constexpr size_t SchemaWords =
    HeaderWords + MaxWrittenSsbos * SlotWords + MaxWrittenImages * SlotWords;

struct Slot {
    std::atomic<u32> seq{0};
    std::array<std::atomic<u64>, SchemaWords> words{};
};

struct Table {
    std::atomic<u64> generation{1};
    std::array<std::array<Slot, TableWays>, TableSets> sets;
};

Table& GetTable() {
    static Table table;
    return table;
}

size_t SetIndex(u64 address_space, u64 code_addr, u64 map_serial) noexcept {
    u64 h = (code_addr ^ (map_serial * 0x9E3779B97F4A7C15ULL) ^
             (address_space * 0xBF58476D1CE4E5B9ULL)) *
            0xD6E8FEB86659FD93ULL;
    h ^= h >> 32;
    return static_cast<size_t>(h & (TableSets - 1));
}

void Encode(const Schema& schema, std::array<u64, SchemaWords>& out) noexcept {
    out.fill(0);
    out[0] = schema.address_space;
    out[1] = schema.code_addr;
    out[2] = schema.map_serial;
    out[3] = schema.generation;
    out[4] = (static_cast<u64>(schema.placeable) ? 1 : 0) | (u64{schema.count} << 8) |
             (u64{schema.image_count} << 16);
    for (size_t i = 0; i < schema.count && i < MaxWrittenSsbos; ++i) {
        const WrittenSsboSlot& slot = schema.ssbos[i];
        out[HeaderWords + i * SlotWords] = u64{slot.cbuf_index} | (u64{slot.cbuf_offset} << 32);
        out[HeaderWords + i * SlotWords + 1] = u64{slot.indirect_offset};
    }
    const size_t image_base = HeaderWords + MaxWrittenSsbos * SlotWords;
    for (size_t i = 0; i < schema.image_count && i < MaxWrittenImages; ++i) {
        const WrittenImageSlot& slot = schema.images[i];
        out[image_base + i * SlotWords] = u64{slot.cbuf_index} | (u64{slot.cbuf_offset} << 32);
        out[image_base + i * SlotWords + 1] = u64{slot.size_shift};
    }
}

Schema Decode(const std::array<u64, SchemaWords>& in) noexcept {
    Schema schema{};
    schema.address_space = in[0];
    schema.code_addr = in[1];
    schema.map_serial = in[2];
    schema.generation = in[3];
    schema.placeable = (in[4] & 1) != 0;
    schema.count = static_cast<u8>((in[4] >> 8) & 0xff);
    schema.image_count = static_cast<u8>((in[4] >> 16) & 0xff);
    if (schema.count > MaxWrittenSsbos) {
        schema.count = MaxWrittenSsbos;
    }
    if (schema.image_count > MaxWrittenImages) {
        schema.image_count = MaxWrittenImages;
    }
    for (size_t i = 0; i < schema.count; ++i) {
        const u64 first = in[HeaderWords + i * SlotWords];
        schema.ssbos[i].cbuf_index = static_cast<u32>(first & 0xffffffffULL);
        schema.ssbos[i].cbuf_offset = static_cast<u32>(first >> 32);
        schema.ssbos[i].indirect_offset = static_cast<u32>(in[HeaderWords + i * SlotWords + 1]);
    }
    const size_t image_base = HeaderWords + MaxWrittenSsbos * SlotWords;
    for (size_t i = 0; i < schema.image_count; ++i) {
        const u64 first = in[image_base + i * SlotWords];
        schema.images[i].cbuf_index = static_cast<u32>(first & 0xffffffffULL);
        schema.images[i].cbuf_offset = static_cast<u32>(first >> 32);
        schema.images[i].size_shift = static_cast<u32>(in[image_base + i * SlotWords + 1]);
    }
    return schema;
}

}

u64 Generation() noexcept {
    return GetTable().generation.load(std::memory_order_acquire);
}

void InvalidateAll() noexcept {
    GetTable().generation.fetch_add(1, std::memory_order_release);
}

void Publish(u64 address_space, u64 code_addr, u64 map_serial, const Shader::Info& info,
             bool null_slots_empty, bool mapping_sized) noexcept {
    Schema schema{};
    schema.address_space = address_space;
    schema.code_addr = code_addr;
    schema.map_serial = map_serial;
    schema.generation = Generation();
    bool ok = null_slots_empty && !mapping_sized && !info.stores_global_memory &&
              !info.stores_raw_global_memory && info.global_atomics == 0 &&
              !info.raw_global_table_ssbo && !info.is_task && !info.is_mesh;
    if (ok) {
        for (const auto& desc : info.storage_buffers_descriptors) {
            if (!desc.is_written && !desc.is_atomic_target) {
                continue;
            }
            if (desc.count != 1 || desc.cbuf_index >= 8 || schema.count >= MaxWrittenSsbos ||
                desc.cbuf_index == Shader::RAW_GLOBAL_TABLE_CBUF) {
                ok = false;
                break;
            }
            schema.ssbos[schema.count++] = WrittenSsboSlot{
                .cbuf_index = desc.cbuf_index,
                .cbuf_offset = desc.cbuf_offset,
                .indirect_offset = desc.indirect_offset,
            };
        }
    }
    if (ok) {
        const auto add_image = [&](const auto& desc) {
            if (!desc.is_written) {
                return;
            }
            if (desc.count != 1 || desc.cbuf_index >= 8 || desc.handle_program != ~0U ||
                schema.image_count >= MaxWrittenImages) {
                ok = false;
                return;
            }
            schema.images[schema.image_count++] = WrittenImageSlot{
                .cbuf_index = desc.cbuf_index,
                .cbuf_offset = desc.cbuf_offset,
                .size_shift = desc.size_shift,
            };
        };
        for (const auto& desc : info.image_descriptors) {
            add_image(desc);
            if (!ok) {
                break;
            }
        }
        for (const auto& desc : info.image_buffer_descriptors) {
            if (!ok) {
                break;
            }
            add_image(desc);
        }
    }
    schema.placeable = ok;
    auto& set = GetTable().sets[SetIndex(address_space, code_addr, map_serial)];
    std::array<u64, SchemaWords> encoded{};
    Encode(schema, encoded);
    size_t target = 0;
    for (size_t w = 0; w < TableWays; ++w) {
        Slot& cur = set[w];
        const u32 seq = cur.seq.load(std::memory_order_acquire);
        if ((seq & 1U) == 0) {
            std::array<u64, SchemaWords> existing{};
            for (size_t i = 0; i < SchemaWords; ++i) {
                existing[i] = cur.words[i].load(std::memory_order_relaxed);
            }
            if (existing[0] == schema.address_space && existing[1] == schema.code_addr &&
                existing[2] == schema.map_serial && existing[3] == schema.generation &&
                existing[4] == encoded[4]) {
                bool same = true;
                for (size_t i = HeaderWords; i < SchemaWords && same; ++i) {
                    same = existing[i] == encoded[i];
                }
                if (same) {
                    std::atomic_thread_fence(std::memory_order_release);
                    return;
                }
            }
        }
        target = (w + 1) % TableWays;
    }
    Slot& slot = set[target];
    const u32 seq = slot.seq.fetch_add(1, std::memory_order_acq_rel);
    if ((seq & 1U) != 0) {
        slot.seq.fetch_add(1, std::memory_order_release);
        return;
    }
    for (size_t i = 0; i < SchemaWords; ++i) {
        slot.words[i].store(encoded[i], std::memory_order_relaxed);
    }
    slot.seq.fetch_add(1, std::memory_order_release);
}

bool Lookup(u64 address_space, u64 code_addr, u64 map_serial, Schema& out) noexcept {
    const u64 generation = Generation();
    const auto& set = GetTable().sets[SetIndex(address_space, code_addr, map_serial)];
    for (size_t w = 0; w < TableWays; ++w) {
        const Slot& slot = set[w];
        for (int attempt = 0; attempt < 4; ++attempt) {
            const u32 seq0 = slot.seq.load(std::memory_order_acquire);
            if ((seq0 & 1U) != 0) {
                continue;
            }
            std::array<u64, SchemaWords> words{};
            for (size_t i = 0; i < SchemaWords; ++i) {
                words[i] = slot.words[i].load(std::memory_order_relaxed);
            }
            std::atomic_thread_fence(std::memory_order_acquire);
            if (slot.seq.load(std::memory_order_relaxed) != seq0) {
                continue;
            }
            if (words[0] == address_space && words[1] == code_addr && words[2] == map_serial &&
                words[3] == generation) {
                out = Decode(words);
                return true;
            }
            break;
        }
    }
    return false;
}

}

namespace VideoCommon::Nx2DrawStats {

bool g_bind_stats_enabled{};
bool g_bind_stats_hash{};
std::array<Probe, static_cast<size_t>(Site::Count)> g_probes{};
std::atomic<u64> g_draws{0};

namespace {
const Common::Switch::Latch g_bind_stats_enabled_latch{[] {
    g_bind_stats_enabled = Common::Switch::Get("EDEN_NX2_BIND_STATS") != nullptr;
}};

const Common::Switch::Latch g_bind_stats_hash_latch{[] {
    g_bind_stats_hash = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_BIND_STATS");
        return value != nullptr && value[0] == 'h';
    }();
}};
}

bool SameAsLast(u64 key, u64 value) {
    struct Entry {
        u64 key;
        u64 value;
    };
    static thread_local std::array<Entry, 8192> table{};
    Entry& entry = table[(key ^ (key >> 13) ^ (key >> 29)) % table.size()];
    const bool same = entry.key == key && entry.value == value;
    entry = Entry{key, value};
    return same;
}

namespace Detail {

void OnDrawImpl() {
    static const auto first_time = std::chrono::steady_clock::now();
    static const u64 first_ticks = Ticks();
    const u64 draws = g_draws.fetch_add(1, std::memory_order_relaxed) + 1;
    if (draws % 20000 != 0) {
        return;
    }
    const double elapsed_ns = static_cast<double>(
        std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now() -
                                                             first_time)
            .count());
    const double ticks_per_ns = static_cast<double>(Ticks() - first_ticks) / elapsed_ns;
    std::string text;
    for (size_t i = 0; i < g_probes.size(); ++i) {
        Probe& probe = g_probes[i];
        const u64 calls = probe.calls.exchange(0);
        const u64 hits = probe.hits.exchange(0);
        const u64 ticks = probe.ticks.exchange(0);
        if (calls == 0) {
            continue;
        }
        text += fmt::format("\n  {:<26} {:6.2f}/draw  hit {:5.1f}%  {:6.0f} ns/call  {:6.2f} us/draw",
                            SiteNames[i], static_cast<double>(calls) / 20000.0,
                            100.0 * static_cast<double>(hits) / static_cast<double>(calls),
                            static_cast<double>(ticks) / static_cast<double>(calls) / ticks_per_ns,
                            static_cast<double>(ticks) / ticks_per_ns / 1000.0 / 20000.0);
    }
    LOG_INFO(HW_GPU, "nx2 draw probes (20000 draws):{}", text);
}

}

}

namespace VideoCommon::Nx2FastDraw {

std::atomic<bool> g_enabled{true};
bool g_env_enabled{};
std::atomic<bool> g_dynamic_vertex_input{false};
std::atomic<u32> g_dynamic_state_features{0};
bool g_verify_enabled{};
std::atomic<u64> g_serial{1};
std::atomic<u32> g_last_break{};
Delta g_delta;

namespace {
const Common::Switch::Latch g_env_enabled_latch{[] {
    g_env_enabled = [] {
        const char* const value = Common::Switch::Get("EDEN_NX2_FAST_DRAW");
        return value == nullptr || value[0] != '0';
    }();
}};

const Common::Switch::Latch g_verify_enabled_latch{[] {
    g_verify_enabled = [] {
        const char* const value = Common::Switch::Get("EDEN_NX2_FAST_DRAW_VERIFY");
        return value != nullptr && value[0] == '1';
    }();
}};
}

void DeviceSpans::Update(const Tegra::MemoryManager& memory_, GPUVAddr address_, u64 size_) {
    const u64 serial = memory_.GetMapSerial();
    if (memory == &memory_ && address == address_ && size == size_ && map_serial == serial) {
        return;
    }
    memory = &memory_;
    address = address_;
    size = size_;
    map_serial = serial;
    spans.clear();
    for (const auto& [device, bytes] : memory_.GetSubmappedDeviceRange(address_, size_)) {
        spans.emplace_back(device, device + bytes);
    }
    std::ranges::sort(spans);
    size_t merged = 0;
    for (const auto& span : spans) {
        if (merged != 0 && span.first <= spans[merged - 1].second) {
            spans[merged - 1].second = (std::max)(spans[merged - 1].second, span.second);
        } else {
            spans[merged++] = span;
        }
    }
    spans.resize(merged);
}

bool DeviceSpans::Intersects(DAddr begin, DAddr end) const {
    const auto span = std::ranges::upper_bound(spans, begin, {}, &std::pair<DAddr, DAddr>::second);
    return span != spans.end() && span->first < end;
}

}

namespace VideoCommon::ResourceTrace {
std::atomic<bool> enabled{};
std::atomic<bool> sampling{};

namespace {
std::mutex mutex;
Journal journal;
Journal critical_journal{2U << 20, 4096};
std::unordered_map<u64, std::array<u64, 3>> repeat_epochs;
u64 suppressed_repeats{};
std::map<std::pair<u64, u64>, u64> producer_epochs;
std::atomic<u64> identity{};
std::atomic<u64> frame{};
u64 sequence{};
u64 session{};
u32 draws{};
bool baseline_pending{};
bool baseline_saved{};
std::filesystem::path directory;
std::vector<std::pair<DAddr, u64>> buffers;

void Append(std::string_view kind, const std::string& fields, bool critical = false) {
    auto event =
        fmt::format(R"({{"seq":{},"frame":{},"kind":"{}"{}{}}})", ++sequence,
                    frame.load(std::memory_order_relaxed), kind, fields.empty() ? "" : ",", fields);
    if (critical)
        critical_journal.Push(event);
    journal.Push(std::move(event));
}

void Save(const char* name, const Journal* source = nullptr) {
    const auto& history = source ? *source : journal;
    std::ofstream out{directory / name, std::ios::trunc};
    out << fmt::format(
               R"({{"kind":"trace","version":1,"session":{},"frame":{},"dropped":{},"events":{},"bytes":{},"suppressed_repeats":{}}})",
               session, frame.load(), history.Dropped(), history.Size(), history.Bytes(),
               suppressed_repeats)
        << '\n';
    history.Write(out);
    out.close();
    if (out.fail()) {
        LOG_ERROR(Render_Vulkan, "Terrain trace: cannot write {}", (directory / name).string());
    } else {
        LOG_INFO(Render_Vulkan, "Terrain trace: saved {} ({} events, {} dropped)",
                 (directory / name).string(), history.Size(), history.Dropped());
    }
}

void SaveHistory() {
    std::error_code error;
    const auto previous = directory / "previous-history.jsonl";
    std::filesystem::remove(previous, error);
    error.clear();
    if (std::filesystem::exists(directory / "history.jsonl", error)) {
        std::filesystem::rename(directory / "history.jsonl", previous, error);
    }
    Save("history.jsonl");
    Save("critical-events.jsonl", &critical_journal);
}
}

u64 NewIdentity() {
    return identity.fetch_add(1, std::memory_order_relaxed) + 1;
}

void TickFrame() {
    static const char* const env = Common::Switch::Get("EDEN_NX2_TERRAIN_TRACE");
    const bool requested =
        (env && env[0] != '\0') || Settings::GetDebugKnobAt(Nx2Knob::TerrainTrace);
    std::scoped_lock lock{mutex};
    if (!requested) {
        if (enabled.exchange(false)) {
            sampling = false;
            Append("disabled", "");
            SaveHistory();
        }
        return;
    }
    if (!enabled.load()) {
        directory = env && env[0] != '\0'
                        ? std::filesystem::path{env}
                        : Common::FS::GetEdenPath(Common::FS::EdenPath::LogDir) / "terrain-trace";
        std::error_code error;
        std::filesystem::create_directories(directory, error);
        if (error) {
            LOG_ERROR(Render_Vulkan, "Terrain trace: cannot create {}: {}", directory.string(),
                      error.message());
            return;
        }
        journal = Journal{};
        critical_journal = Journal{2U << 20, 4096};
        repeat_epochs.clear();
        producer_epochs.clear();
        suppressed_repeats = 0;
        sequence = 0;
        frame = 0;
        session = std::chrono::system_clock::now().time_since_epoch().count();
        draws = 0;
        buffers.clear();
        baseline_saved = baseline_pending = false;
        enabled = true;
        Append("enabled", R"("path":"emulated-gpu","sample_every_frames":60,"draw_limit":128)");
        LOG_INFO(Render_Vulkan, "Terrain resource trace enabled in {}", directory.string());
    }
    if (baseline_pending && !baseline_saved) {
        Save("baseline.jsonl");
        baseline_saved = true;
        baseline_pending = false;
    }
    std::error_code error;
    const auto clean = directory / "clean.trigger";
    if (std::filesystem::exists(clean, error)) {
        Append("checkpoint", R"("state":"clean")");
        Save("clean.jsonl");
        std::filesystem::remove(clean, error);
    }
    const auto trigger = directory / "dump.trigger";
    if (std::filesystem::exists(trigger, error)) {
        Append("checkpoint", "");
        SaveHistory();
        std::filesystem::remove(trigger, error);
    }
    ++frame;
    draws = 0;
    sampling = (frame.load() % 60 == 1) || !baseline_saved;
}

void Stop() {
    std::scoped_lock lock{mutex};
    sampling = false;
    if (enabled.exchange(false)) {
        Append("stopped", "");
        SaveHistory();
    }
}

bool BeginDraw(std::span<const u64> native_keys) {
    if (!Sampling() || !HasTerrainProgram(native_keys)) {
        return false;
    }
    if (draws++ >= 128) {
        if (draws == 129)
            Note("draw_limit", R"("limit":128)");
        return false;
    }
    baseline_pending = true;
    return true;
}

void Note(std::string_view kind, std::string fields, bool critical) {
    if (!Enabled())
        return;
    std::scoped_lock lock{mutex};
    if (Enabled())
        Append(kind, fields, critical);
}

void NoteProducer(std::string_view kind, std::string fields, u64 object, u64 program) {
    if (!Enabled())
        return;
    std::scoped_lock lock{mutex};
    if (producer_epochs.size() >= 4096)
        producer_epochs.clear();
    auto& previous = producer_epochs[{object, program}];
    const auto epoch = frame.load(std::memory_order_relaxed) / 60 + 1;
    if (previous == epoch) {
        ++suppressed_repeats;
        return;
    }
    previous = epoch;
    Append(kind, fields, true);
}

void Image(std::string_view event, const ImageBase& image, u32 slot, u64 related) {
    if (!Enabled())
        return;
    const auto& info = image.info;
    if (image.trace_identity == 0 && !((info.size.width == 260 && info.size.height == 260) ||
                                       (info.size.width == 1365 && info.size.height == 1365)))
        return;
    if (!image.trace_identity)
        image.trace_identity = NewIdentity();
    const bool normal = info.format == VideoCore::Surface::PixelFormat::R8G8_UNORM;
    const bool critical =
        normal && (event == "register" || event == "delete" || event == "upload-begin" ||
                   event == "device-unmap" || event == "gpu-unmap" || event == "gc-download" ||
                   event == "download" || event == "download-complete" || event == "read-trap-arm" ||
                   (event == "cpu-write" && True(image.flags & ImageFlagBits::GpuModified) &&
                    False(image.flags & ImageFlagBits::CpuModified)) ||
                   (event == "gpu-write" && image.first_written_frame == 0));
    const int repeat = event == "gpu-write"      ? 0
                       : event == "alias-source" ? 1
                       : event == "alias-copy"   ? 2
                                                 : -1;
    if (repeat >= 0) {
        std::scoped_lock lock{mutex};
        if (repeat_epochs.size() >= 4096)
            repeat_epochs.clear();
        auto& previous = repeat_epochs[image.trace_identity][repeat];
        const auto epoch = frame.load(std::memory_order_relaxed) / 60 + 1;
        if (previous == epoch) {
            ++suppressed_repeats;
            return;
        }
        previous = epoch;
    }
    Note(
        "image",
        fmt::format(
            R"("event":"{}","id":{},"slot":{},"related":{},"channel":{},"gpu":"{:#x}","device":"{:#x}","size":{},"format":{},"width":{},"height":{},"levels":{},"layers":{},"flags":{},"modified":{},"cpu_modified":{},"aliases":{},"overlaps":{})",
            event, image.trace_identity, slot, related, image.channel, image.gpu_addr,
            image.cpu_addr, image.guest_size_bytes, static_cast<u32>(info.format), info.size.width,
            info.size.height, info.resources.levels, info.resources.layers,
            static_cast<u32>(image.flags), image.modification_tick, image.cpu_modification_tick,
            image.aliased_images.size(), image.overlapping_images.size()),
        critical);
}

void WatchBuffer(DAddr address, u64 size) {
    std::scoped_lock lock{mutex};
    const auto range = std::pair{address, size};
    if (std::ranges::find(buffers, range) == buffers.end()) {
        if (buffers.size() == 256)
            buffers.erase(buffers.begin());
        buffers.push_back(range);
    }
}

bool WatchesBuffer(DAddr address, u64 size) {
    if (!Enabled())
        return false;
    std::scoped_lock lock{mutex};
    return std::ranges::any_of(buffers, [&](auto range) {
        return address < range.first + range.second && range.first < address + size;
    });
}
}

namespace VideoCommon::Nx2Timeline {

Stamps g_stamps;

bool Enabled() {
    static const bool enabled = [] {
        const char* value = Common::Switch::Get("EDEN_NX2_TIMELINE");
        return value != nullptr && value[0] == '1';
    }();
    return enabled;
}

u64 ThreadCpuNow() {
#ifdef _WIN32
    FILETIME creation, exit, kernel, user;
    if (!GetThreadTimes(GetCurrentThread(), &creation, &exit, &kernel, &user)) {
        return 0;
    }
    const auto ticks = [](const FILETIME& time) {
        return (u64{time.dwHighDateTime} << 32) | time.dwLowDateTime;
    };
    return (ticks(kernel) + ticks(user)) * 100;
#else
    timespec ts{};
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &ts);
    return static_cast<u64>(ts.tv_sec) * 1'000'000'000ULL + static_cast<u64>(ts.tv_nsec);
#endif
}

}

namespace VideoCommon::Nx2Profile {

const char* g_profile_env{};
std::atomic<bool> g_enabled{false};
std::atomic<u64> g_window_ns{10'000'000'000ULL};
std::atomic<u32> g_generation{0};
std::atomic<bool> g_publish{false};
std::atomic<u64> g_fencing_lock_ns{};
std::atomic<u64> g_fencing_written_bytes{};
std::atomic<u64> g_fencing_pops{};

namespace {
const Common::Switch::Latch g_profile_env_latch{[] {
    g_profile_env = Common::Switch::Get("EDEN_NX2_GPU_PROFILE");
}};
const Common::Switch::Latch g_enabled_latch{[] {
    g_enabled.store(g_profile_env != nullptr);
}};
}

bool FastPathsDisabled() {
    static const bool disabled = [] {
        if (g_profile_env == nullptr) {
            return false;
        }
        const std::string_view value{g_profile_env};
        return value == "1" || value == "full";
    }();
    return disabled;
}

std::mutex& SnapshotMutex() {
    static std::mutex mutex;
    return mutex;
}

std::map<std::string, Snapshot>& Snapshots() {
    static std::map<std::string, Snapshot> snapshots;
    return snapshots;
}

std::mutex& PublishedMutex() {
    static std::mutex mutex;
    return mutex;
}

std::deque<PublishedTotals>& PublishedThreads() {
    static std::deque<PublishedTotals> threads;
    return threads;
}

std::unordered_set<u64>& DmaReadPages() {
    static std::unordered_set<u64> pages;
    return pages;
}

void Publish(const char* thread_name, u64 now) {
    static thread_local u64 last_publish{};
    static thread_local PublishedTotals* published{};
    if (now - last_publish < 500'000) {
        return;
    }
    last_publish = now;
    if (published == nullptr) {
        std::scoped_lock lock{PublishedMutex()};
        auto& threads = PublishedThreads();
        const auto it = std::find_if(threads.begin(), threads.end(),
                                     [&](const PublishedTotals& t) { return t.thread == thread_name; });
        published = it != threads.end() ? &*it : &threads.emplace_back(thread_name);
    }
    for (size_t i = 0; i < t_totals.exclusive_ns.size(); ++i) {
        published->exclusive_ns[i].store(t_totals.exclusive_ns[i], std::memory_order_relaxed);
        published->count[i].store(t_totals.count[i], std::memory_order_relaxed);
    }
    for (size_t i = 0; i < t_totals.counters.size(); ++i) {
        published->counters[i].store(t_totals.counters[i], std::memory_order_relaxed);
    }
}

void AddSameExecutable(u32 method) {
    if (!Enabled()) {
        return;
    }
    auto& slots = t_data.same_executable;
    ++t_data.counters[static_cast<size_t>(Counter::SameExecutableWrites)];
    size_t least = 0;
    for (size_t i = 0; i < slots.size(); ++i) {
        if (slots[i].second != 0 && slots[i].first == method) {
            ++slots[i].second;
            return;
        }
        if (slots[i].second < slots[least].second) {
            least = i;
        }
    }
    slots[least].first = method;
    ++slots[least].second;
}

namespace Detail {

void ReportImpl(const char* thread_name) {
    auto& data = t_data;
    const u64 now = Now();
    if (g_publish.load(std::memory_order_relaxed)) {
        t_publish_name = thread_name;
        Publish(thread_name, now);
    }
    const u32 generation = g_generation.load(std::memory_order_relaxed);
    if (data.window_start == 0 || data.generation != generation) {
        data = {};
        data.window_start = now;
        data.generation = generation;
        return;
    }
    const u64 window = now - data.window_start;
    if (window < g_window_ns.load(std::memory_order_relaxed)) {
        return;
    }
    const double window_d = static_cast<double>(window);
    u64 zoned{};
    for (size_t i = 1; i < data.exclusive_ns.size(); ++i) {
        zoned += data.exclusive_ns[i];
    }
    data.exclusive_ns[0] = window > zoned ? window - zoned : 0;
    std::string line;
    for (size_t i = 0; i < data.exclusive_ns.size(); ++i) {
        if (data.exclusive_ns[i] == 0 && data.count[i] == 0) {
            continue;
        }
        const double ms = static_cast<double>(data.exclusive_ns[i]) * 1000.0 / window_d;
        const double calls = static_cast<double>(data.count[i]) * 1e9 / window_d;
        line += fmt::format(" | {} {:.1f} ms ({:.0f}/s)", zone_names[i], ms, calls);
    }
    line += fmt::format(" | buffer downloads {:.0f} KiB in {:.0f} copies ({:.0f} KiB on pages "
                        "MME DMA reads) | MME DMA reads {:.0f} KiB",
                        static_cast<double>(data.counters[0]) * 1e9 / 1024.0 / window_d,
                        static_cast<double>(data.counters[1]) * 1e9 / window_d,
                        static_cast<double>(data.counters[3]) * 1e9 / 1024.0 / window_d,
                        static_cast<double>(data.counters[2]) * 1e9 / 1024.0 / window_d);
    line += fmt::format(" | 3D register writes {:.0f} ({:.0f} same value)",
                        static_cast<double>(data.counters[4]) * 1e9 / window_d,
                        static_cast<double>(data.counters[5]) * 1e9 / window_d);
    line += fmt::format(" | acquires {:.0f} ({:.0f} waited)",
                        static_cast<double>(data.counters[6]) * 1e9 / window_d,
                        static_cast<double>(data.counters[7]) * 1e9 / window_d);
    const auto per_second = [&](Counter counter) {
        return static_cast<double>(data.counters[static_cast<size_t>(counter)]) * 1e9 / window_d;
    };
    line += fmt::format(" | acquire polls {:.0f} ({:.0f} met)", per_second(Counter::AcquirePolls),
                        per_second(Counter::AcquirePollsMet));
    if (data.counters[static_cast<size_t>(Counter::PendingWaits)] != 0) {
        line += fmt::format(" | pending_wake sleeps {:.0f} (ended by push {:.0f}, latch {:.0f}, "
                            "timeout {:.0f})",
                            per_second(Counter::PendingWaits),
                            per_second(Counter::PendingWakePush),
                            per_second(Counter::PendingWakeLatch),
                            per_second(Counter::PendingWakeTimeout));
    }
    line += fmt::format(" | MME DMA reads without a drain {:.0f} (waited for: unknown writes "
                        "{:.0f}, GPU work {:.0f}, writes to the words {:.0f})",
                        static_cast<double>(data.counters[8]) * 1e9 / window_d,
                        static_cast<double>(data.counters[9]) * 1e9 / window_d,
                        static_cast<double>(data.counters[10]) * 1e9 / window_d,
                        static_cast<double>(data.counters[11]) * 1e9 / window_d);
    if (data.counters[static_cast<size_t>(Counter::DirectWrites)] != 0 ||
        data.counters[static_cast<size_t>(Counter::MacroWrites)] != 0) {
        line += fmt::format(" | front 3D writes: direct {:.0f}, from macros {:.0f}",
                            per_second(Counter::DirectWrites), per_second(Counter::MacroWrites));
    }
    if (data.counters[static_cast<size_t>(Counter::IndirectRecords)] != 0 ||
        data.counters[static_cast<size_t>(Counter::IndirectRecordsUnordered)] != 0) {
        line += fmt::format(" | indirect records {:.0f} ({:.0f} after unordered stores)",
                            per_second(Counter::IndirectRecords),
                            per_second(Counter::IndirectRecordsUnordered));
    }
    if (data.counters[static_cast<size_t>(Counter::DrawBeginCoalesced)] != 0) {
        line += fmt::format(" | draw.begin coalesced {:.0f}",
                            per_second(Counter::DrawBeginCoalesced));
    }
    if (data.counters[static_cast<size_t>(Counter::SameExecutableWrites)] != 0) {
        auto slots = data.same_executable;
        std::sort(slots.begin(), slots.end(),
                  [](const auto& a, const auto& b) { return a.second > b.second; });
        line += fmt::format(" | same-value executable writes sent {:.0f}, top:",
                            per_second(Counter::SameExecutableWrites));
        for (const auto& [method, count] : slots) {
            if (count != 0) {
                line += fmt::format(" {:#x} {:.0f},", method,
                                    static_cast<double>(count) * 1e9 / window_d);
            }
        }
        line.pop_back();
    }
    const auto per_second_kib = [&](size_t counter) {
        return static_cast<double>(data.counters[counter]) * 1e9 / 1024.0 / window_d;
    };
    line += fmt::format(" | downloads by preflush stamp age (KiB): <60f {:.0f}, <120f {:.0f}, "
                        "<600f {:.0f}, <3600f {:.0f}, older {:.0f}, none {:.0f}",
                        per_second_kib(static_cast<size_t>(Counter::DownloadAge60)),
                        per_second_kib(static_cast<size_t>(Counter::DownloadAge120)),
                        per_second_kib(static_cast<size_t>(Counter::DownloadAge600)),
                        per_second_kib(static_cast<size_t>(Counter::DownloadAge3600)),
                        per_second_kib(static_cast<size_t>(Counter::DownloadAgeOlder)),
                        per_second_kib(static_cast<size_t>(Counter::DownloadAgeNone)));
    if (data.count[static_cast<size_t>(Zone::Fence)] != 0) {
        const u64 lock_ns = g_fencing_lock_ns.exchange(0, std::memory_order_relaxed);
        const u64 written = g_fencing_written_bytes.exchange(0, std::memory_order_relaxed);
        const u64 pops = g_fencing_pops.exchange(0, std::memory_order_relaxed);
        line += fmt::format(" | fencing thread: buffer cache held {:.1f} ms for {:.0f} pops, "
                            "{:.0f} KiB written back",
                            static_cast<double>(lock_ns) * 1000.0 / window_d,
                            static_cast<double>(pops) * 1e9 / window_d,
                            static_cast<double>(written) * 1e9 / 1024.0 / window_d);
    }
    if (data.counters[static_cast<size_t>(Counter::BankRechecksSkippedByFrame)] != 0 ||
        data.counters[static_cast<size_t>(Counter::BankLateChanges)] != 0) {
        line += fmt::format(" | bank rechecks skipped by frame {:.0f}, bank late changes {:.0f}",
                            per_second(Counter::BankRechecksSkippedByFrame),
                            per_second(Counter::BankLateChanges));
    }
    if (data.counters[static_cast<size_t>(Counter::BindMemoHits)] != 0 ||
        data.counters[static_cast<size_t>(Counter::BindMemoMisses)] != 0) {
        line += fmt::format(" | bind memo {:.0f} hits, {:.0f} misses",
                            per_second(Counter::BindMemoHits),
                            per_second(Counter::BindMemoMisses));
    }
    if (data.counters[static_cast<size_t>(Counter::SampledMemoHits)] != 0 ||
        data.counters[static_cast<size_t>(Counter::SampledMemoMisses)] != 0) {
        line += fmt::format(" | sampled memo {:.0f} hits, {:.0f} misses (not remembered {:.0f}, "
                            "meta {:.0f}, table {:.0f}, invalidated {:.0f}, view {:.0f}, cbuf {:.0f}, "
                            "handle {:.0f}, tic {:.0f}, tsc {:.0f}, image {:.0f})",
                            per_second(Counter::SampledMemoHits),
                            per_second(Counter::SampledMemoMisses),
                            per_second(Counter::SampledFailNotRemembered),
                            per_second(Counter::SampledFailMeta),
                            per_second(Counter::SampledFailTable),
                            per_second(Counter::SampledFailInvalidated),
                            per_second(Counter::SampledFailView),
                            per_second(Counter::SampledFailCbuf),
                            per_second(Counter::SampledFailHandle),
                            per_second(Counter::SampledFailTic),
                            per_second(Counter::SampledFailTsc),
                            per_second(Counter::SampledFailImage));
    }
    line += fmt::format(" | MME DMA reads past proven draws {:.0f} ({:.0f} drained: proof changed)",
                        per_second(Counter::DmaReadsWriterSet),
                        per_second(Counter::DmaReadsWriterSetFallback));
    line += fmt::format(" | MME DMA overlay reads {:.0f} without a wait, {:.0f} after one ({:.0f} "
                        "drained: proof changed) | writes to the words waits: other write {:.0f}, "
                        "constant buffer words lost {:.0f}, constant buffer write older {:.0f}",
                        per_second(Counter::DmaReadsOverlayNoWait),
                        per_second(Counter::DmaReadsOverlayWaited),
                        per_second(Counter::DmaReadsOverlayFallback),
                        per_second(Counter::DmaReadsWaitWriteOther),
                        per_second(Counter::DmaReadsWaitWriteCbLost),
                        per_second(Counter::DmaReadsWaitWriteCbOlder));
    std::string flushes;
    for (size_t i = 0; i < data.flushes.size(); ++i) {
        if (data.flushes[i] != 0) {
            flushes += fmt::format(" {} {:.0f},", flush_origin_names[i],
                                   static_cast<double>(data.flushes[i]) * 1e9 / window_d);
        }
    }
    if (!flushes.empty()) {
        flushes.pop_back();
        line += " | submits by origin:" + flushes;
    }
    if (data.list_copy_done_count != 0) {
        line += fmt::format(" | list copy: {:.0f} us from submit to done ({:.0f}/s)",
                            static_cast<double>(data.list_copy_done_ns) / 1000.0 /
                                static_cast<double>(data.list_copy_done_count),
                            static_cast<double>(data.list_copy_done_count) * 1e9 / window_d);
    }
    std::string drains;
    for (size_t i = 0; i < data.drain_count.size(); ++i) {
        if (data.drain_count[i] != 0) {
            drains += fmt::format(" {} {:.1f} ms ({:.0f}/s),", drain_site_names[i],
                                  static_cast<double>(data.drain_ns[i]) * 1000.0 / window_d,
                                  static_cast<double>(data.drain_count[i]) * 1e9 / window_d);
        }
    }
    if (!drains.empty()) {
        drains.pop_back();
        line += " | waits for the back by site:" + drains;
    }
    LOG_INFO(HW_GPU, "{} per second:{}", thread_name, line);
    {
        static constexpr std::array counter_names{
            "download_bytes",  "download_copies",   "mme_dma_read_bytes",
            "download_bytes_on_dma_pages", "method_writes", "same_value_writes",
            "acquire_checks",  "acquire_waits",     "dma_reads_early"};
        const double per_s = 1e9 / window_d;
        Snapshot snap{.thread = thread_name, .when_ns = now, .window_ns = window};
        for (size_t i = 0; i < data.exclusive_ns.size(); ++i) {
            if (data.exclusive_ns[i] != 0 || data.count[i] != 0) {
                snap.zones.push_back({zone_names[i],
                                      static_cast<double>(data.exclusive_ns[i]) * 1000.0 / window_d,
                                      static_cast<double>(data.count[i]) * per_s});
            }
        }
        for (size_t i = 0; i < counter_names.size(); ++i) {
            snap.counters.emplace_back(counter_names[i],
                                       static_cast<double>(data.counters[i]) * per_s);
        }
        for (const auto& [name, counter] : {
                 std::pair{"direct_writes", Counter::DirectWrites},
                 std::pair{"macro_writes", Counter::MacroWrites},
                 std::pair{"same_executable_writes", Counter::SameExecutableWrites},
                 std::pair{"cb_words", Counter::CbWords},
                 std::pair{"dropped_same_first", Counter::DroppedSameFirst},
             }) {
            snap.counters.emplace_back(
                name, static_cast<double>(data.counters[static_cast<size_t>(counter)]) * per_s);
        }
        std::scoped_lock lock{SnapshotMutex()};
        Snapshots()[thread_name] = std::move(snap);
    }
    std::array<u32, std::tuple_size_v<decltype(data.macros)>> order;
    std::iota(order.begin(), order.end(), 0U);
    std::partial_sort(order.begin(), order.begin() + 12, order.end(), [&data](u32 a, u32 b) {
        return data.macros[a].calls > data.macros[b].calls;
    });
    std::string macros;
    for (size_t i = 0; i < 12 && data.macros[order[i]].calls != 0; ++i) {
        const MacroCounts& counts = data.macros[order[i]];
        const double calls = static_cast<double>(counts.calls);
        macros += fmt::format("\n  macro {:#04x}: {:>9.0f} calls/s, {:5.2f} writes/call ({:5.2f} same "
                              "value), {:5.2f} ring words/call, {:7.0f} DMA reads/s",
                              order[i], calls * 1e9 / window_d,
                              static_cast<double>(counts.writes) / calls,
                              static_cast<double>(counts.same_value) / calls,
                              static_cast<double>(counts.ring_words) / calls,
                              static_cast<double>(counts.dma_reads) * 1e9 / window_d);
    }
    if (!macros.empty()) {
        LOG_INFO(HW_GPU, "{} macros per second (top 12 by calls):{}", thread_name, macros);
    }
    data = {};
    data.window_start = now;
    data.generation = generation;
}

}

}

namespace VideoCommon::Nx2Spikes {

namespace Detail {
std::atomic<int> g_counting{};
}

namespace {

namespace Profile = Nx2Profile;

constexpr size_t MedianFrames = 120;
constexpr size_t MinFramesForMedian = 30;
constexpr size_t RecentSpikes = 32;
constexpr size_t WorstSpikes = 8;
constexpr size_t LogLinesPerSpike = 30;
constexpr size_t ZonesPerThread = 8;
constexpr size_t HostThreadsPerSpike = 16;
constexpr size_t RingLines = 20000;

constexpr size_t NumZones = static_cast<size_t>(Profile::Zone::Count);
constexpr size_t NumCounters = std::tuple_size_v<decltype(Profile::Totals::counters)>;
constexpr size_t NumEvents = static_cast<size_t>(Event::Count);

constexpr std::array<const char*, NumCounters> counter_names{
    "download_bytes",  "download_copies", "mme_dma_read_bytes", "download_bytes_on_dma_pages",
    "method_writes",   "same_value_writes", "acquire_checks",   "acquire_waits",
    "dma_reads_drained", "dma_reads_skipped"};
constexpr std::array<const char*, NumEvents> event_names{
    "driver pipeline builds",
    "driver compiles (over 10 ms)",
    "pipelines built on the GPU thread",
    "draws skipped for translation",
    "CPU writes to GPU-cached pages",
    "CPU writes reaching the GPU caches",
    "CPU write waits for a GPU cache lock",
    "page protection changes",
    "read traps hit",
    "SVCs",
    "SVC sleep/yield",
    "SVC WaitSynchronization",
    "SVC mutex/condvar",
    "SVC address arbiter",
    "SVC IPC"};
constexpr std::array<const char*, NumEvents> event_units{
    nullptr, nullptr, nullptr, nullptr, "bytes", "bytes", nullptr, "pages", nullptr, nullptr,
    nullptr, nullptr, nullptr, nullptr, nullptr};
constexpr size_t GuestThreadsPerSpike = 8;

double Ms(Clock::duration d) {
    return std::chrono::duration<double, std::milli>(d).count();
}

std::atomic<bool> g_enabled{};

struct alignas(64) Shard {
    std::array<std::atomic<u64>, NumEvents> count{};
    std::array<std::atomic<u64>, NumEvents> ns{};
    std::array<std::atomic<u64>, NumEvents> amount{};
};
constexpr size_t NumShards = 16;
std::array<Shard, NumShards> g_shards{};

Shard& ThisThreadShard() {
    static std::atomic<u32> next{};
    thread_local const u32 index = next.fetch_add(1, std::memory_order_relaxed) % NumShards;
    return g_shards[index];
}

struct Polled {
    std::atomic<u64 (*)()> count{};
    std::atomic<u64 (*)()> ns{};
};
std::array<Polled, NumEvents> g_polled{};

struct EventTotals {
    std::array<u64, NumEvents> count{};
    std::array<u64, NumEvents> ns{};
    std::array<u64, NumEvents> amount{};
};

EventTotals ReadEvents() {
    EventTotals totals;
    for (const Shard& shard : g_shards) {
        for (size_t i = 0; i < NumEvents; ++i) {
            totals.count[i] += shard.count[i].load(std::memory_order_relaxed);
            totals.ns[i] += shard.ns[i].load(std::memory_order_relaxed);
            totals.amount[i] += shard.amount[i].load(std::memory_order_relaxed);
        }
    }
    for (size_t i = 0; i < NumEvents; ++i) {
        if (const auto count = g_polled[i].count.load(std::memory_order_relaxed)) {
            totals.count[i] += count();
        }
        if (const auto ns = g_polled[i].ns.load(std::memory_order_relaxed)) {
            totals.ns[i] += ns();
        }
    }
    return totals;
}

std::vector<EventTimes> EventDifference(const EventTotals& before, const EventTotals& after) {
    std::vector<EventTimes> result;
    for (size_t i = 0; i < NumEvents; ++i) {
        const u64 count = after.count[i] - before.count[i];
        if (count != 0) {
            result.push_back({event_names[i], count,
                              static_cast<double>(after.ns[i] - before.ns[i]) / 1e6,
                              after.amount[i] - before.amount[i], event_units[i]});
        }
    }
    return result;
}

std::mutex g_guest_mutex;
GuestThreadSource g_guest_source{};

struct GuestSnapshot {
    bool valid{};
    Clock::time_point when;
    u64 clock{};
    std::vector<GuestThreadTicks> threads;
};

GuestSnapshot TakeGuestSnapshot() {
    GuestSnapshot snap;
    std::scoped_lock lock{g_guest_mutex};
    if (g_guest_source.read == nullptr) {
        return snap;
    }
    snap.when = Clock::now();
    snap.valid = g_guest_source.read(g_guest_source.user, snap.threads, snap.clock);
    return snap;
}

std::vector<GuestThreadTimes> GuestDifference(const GuestSnapshot& before,
                                              const GuestSnapshot& after, size_t limit) {
    std::vector<GuestThreadTimes> result;
    if (!before.valid || !after.valid || after.clock <= before.clock || after.when <= before.when) {
        return result;
    }
    const double ms_per_tick =
        Ms(after.when - before.when) / static_cast<double>(after.clock - before.clock);
    std::vector<std::pair<u64, const GuestThreadTicks*>> busy;
    for (const GuestThreadTicks& now : after.threads) {
        const auto it = std::find_if(before.threads.begin(), before.threads.end(),
                                     [&](const GuestThreadTicks& t) { return t.id == now.id; });
        const u64 old = it != before.threads.end() ? it->ticks : 0;
        if (now.ticks > old) {
            busy.emplace_back(now.ticks - old, &now);
        }
    }
    std::sort(busy.begin(), busy.end(), [](const auto& a, const auto& b) { return a.first > b.first; });
    if (busy.size() > limit) {
        busy.resize(limit);
    }
    std::scoped_lock lock{g_guest_mutex};
    for (const auto& [ticks, thread] : busy) {
        const double ms = static_cast<double>(ticks) * ms_per_tick;
        if (ms < 0.05) {
            continue;
        }
        std::string name = g_guest_source.name != nullptr
                               ? g_guest_source.name(g_guest_source.user, thread->id)
                               : std::string{};
        result.push_back({thread->id, std::move(name), thread->core, ms});
    }
    return result;
}

struct GpuSnapshot {
    std::string thread;
    std::array<u64, NumZones> ns{};
    std::array<u64, NumZones> count{};
    std::array<u64, NumCounters> counters{};
};

std::vector<GpuSnapshot> TakeGpuSnapshot() {
    std::vector<GpuSnapshot> result;
    std::scoped_lock lock{Profile::PublishedMutex()};
    for (const auto& published : Profile::PublishedThreads()) {
        GpuSnapshot& snap = result.emplace_back();
        snap.thread = published.thread;
        for (size_t i = 0; i < NumZones; ++i) {
            snap.ns[i] = published.exclusive_ns[i].load(std::memory_order_relaxed);
            snap.count[i] = published.count[i].load(std::memory_order_relaxed);
        }
        for (size_t i = 0; i < NumCounters; ++i) {
            snap.counters[i] = published.counters[i].load(std::memory_order_relaxed);
        }
    }
    return result;
}

std::vector<GpuThreadTimes> GpuDifference(const std::vector<GpuSnapshot>& before,
                                          const std::vector<GpuSnapshot>& after,
                                          Clock::duration frame) {
    std::vector<GpuThreadTimes> result;
    for (const GpuSnapshot& now : after) {
        const auto it = std::find_if(before.begin(), before.end(),
                                     [&](const GpuSnapshot& s) { return s.thread == now.thread; });
        if (it == before.end()) {
            continue;
        }
        GpuThreadTimes& times = result.emplace_back();
        times.thread = now.thread;
        u64 zoned{};
        for (size_t i = 1; i < NumZones; ++i) {
            const u64 ns = now.ns[i] - it->ns[i];
            const u64 calls = now.count[i] - it->count[i];
            zoned += ns;
            if (ns >= 100'000 || (calls != 0 && ns != 0)) {
                times.zones.push_back({Profile::zone_names[i], static_cast<double>(ns) / 1e6, calls});
            }
        }
        const u64 frame_ns = static_cast<u64>(std::chrono::nanoseconds{frame}.count());
        if (frame_ns > zoned) {
            times.zones.push_back({"other (no zone)", static_cast<double>(frame_ns - zoned) / 1e6, 0});
        }
        std::sort(times.zones.begin(), times.zones.end(),
                  [](const ZoneTime& a, const ZoneTime& b) { return a.ms > b.ms; });
        if (times.zones.size() > ZonesPerThread) {
            times.zones.resize(ZonesPerThread);
        }
        for (size_t i = 0; i < NumCounters; ++i) {
            if (const u64 value = now.counters[i] - it->counters[i]; value != 0) {
                times.counters.emplace_back(counter_names[i], value);
            }
        }
    }
    return result;
}

struct TaskTimes {
    int tid{};
    u64 run_ns{};
    u64 wait_ns{};
};

struct HostSample {
    Clock::time_point when;
    std::vector<TaskTimes> tasks;
    u64 minor_faults{};
    u64 major_faults{};
    u64 read_bytes{};
};

#ifdef __linux__
std::optional<std::string> ReadSmallFile(const char* path) {
    const int fd = ::open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        return std::nullopt;
    }
    std::array<char, 1024> buffer;
    const ssize_t size = ::read(fd, buffer.data(), buffer.size() - 1);
    ::close(fd);
    if (size <= 0) {
        return std::nullopt;
    }
    return std::string(buffer.data(), static_cast<size_t>(size));
}

HostSample TakeHostSample() {
    HostSample sample;
    sample.when = Clock::now();
    if (DIR* const dir = ::opendir("/proc/self/task")) {
        while (const dirent* const entry = ::readdir(dir)) {
            const int tid = std::atoi(entry->d_name);
            if (tid <= 0) {
                continue;
            }
            char path[64];
            std::snprintf(path, sizeof(path), "/proc/self/task/%d/schedstat", tid);
            const auto text = ReadSmallFile(path);
            unsigned long long run = 0;
            unsigned long long wait = 0;
            if (text && std::sscanf(text->c_str(), "%llu %llu", &run, &wait) == 2) {
                sample.tasks.push_back({tid, run, wait});
            }
        }
        ::closedir(dir);
    }
    if (const auto stat = ReadSmallFile("/proc/self/stat")) {
        if (const size_t close = stat->rfind(')'); close != std::string::npos) {
            unsigned long long minflt = 0;
            unsigned long long majflt = 0;
            if (std::sscanf(stat->c_str() + close + 2, "%*c %*d %*d %*d %*d %*d %*u %llu %*u %llu",
                            &minflt, &majflt) == 2) {
                sample.minor_faults = minflt;
                sample.major_faults = majflt;
            }
        }
    }
    if (const auto io = ReadSmallFile("/proc/self/io")) {
        if (const size_t at = io->find("read_bytes:"); at != std::string::npos) {
            sample.read_bytes = std::strtoull(io->c_str() + at + 11, nullptr, 10);
        }
    }
    return sample;
}

std::string ThreadName(int tid) {
    char path[64];
    std::snprintf(path, sizeof(path), "/proc/self/task/%d/comm", tid);
    std::string name = ReadSmallFile(path).value_or("?");
    while (!name.empty() && (name.back() == '\n' || name.back() == '\r')) {
        name.pop_back();
    }
    return name;
}
#endif

struct PendingSpike {
    Spike spike;
    Clock::time_point start;
    Clock::time_point end;
};

struct State {
    std::mutex mutex;
    double min_ms{50.0};
    double ratio{2.0};
    Clock::time_point started;
    bool has_last{};
    Clock::time_point last_entered;
    Clock::time_point last_paced;
    Clock::duration last_fence{};
    Clock::duration last_composite{};
    Clock::duration last_pace{};
    std::deque<double> frames;
    double median_ms{};
    u64 presents{};
    std::vector<GpuSnapshot> last_gpu;
    EventTotals last_events;
    GuestSnapshot last_guest;
    u64 last_log_sequence{};
    std::vector<PendingSpike> pending;
    std::deque<Spike> recent;
    std::vector<Spike> worst;
    u64 spikes{};
    Clock::time_point log_window;
    u32 logged_in_window{};
    bool turned_profiler_on{};
    bool turned_ring_on{};
};

State& GetState() {
    static State state;
    return state;
}

struct Sampler {
    std::mutex mutex;
    std::deque<HostSample> samples;
    std::unordered_map<int, std::string> names;
    std::jthread thread;
};

Sampler& GetSampler() {
    static Sampler sampler;
    return sampler;
}

#ifdef __linux__
std::vector<HostThreadTimes> HostDifference(const HostSample& before, const HostSample& after,
                                            std::unordered_map<int, std::string>& names,
                                            size_t limit) {
    std::vector<HostThreadTimes> host;
    for (const TaskTimes& task : after.tasks) {
        const auto it = std::find_if(before.tasks.begin(), before.tasks.end(),
                                     [&](const TaskTimes& t) { return t.tid == task.tid; });
        const u64 run = task.run_ns - (it != before.tasks.end() ? it->run_ns : 0);
        const u64 wait = task.wait_ns - (it != before.tasks.end() ? it->wait_ns : 0);
        if (run < 500'000 && wait < 500'000) {
            continue;
        }
        auto [name, inserted] = names.try_emplace(task.tid);
        if (inserted) {
            name->second = ThreadName(task.tid);
        }
        host.push_back({name->second, task.tid, static_cast<double>(run) / 1e6,
                        static_cast<double>(wait) / 1e6});
    }
    std::sort(host.begin(), host.end(),
              [](const HostThreadTimes& a, const HostThreadTimes& b) { return a.cpu_ms > b.cpu_ms; });
    if (host.size() > limit) {
        const double long_wait = 5.0 * (std::max)(1.0, Ms(after.when - before.when) / 100.0);
        std::stable_partition(host.begin() + limit, host.end(),
                              [&](const HostThreadTimes& t) { return t.run_queue_ms >= long_wait; });
        const auto waited_end =
            std::find_if(host.begin() + limit, host.end(),
                         [&](const HostThreadTimes& t) { return t.run_queue_ms < long_wait; });
        host.erase(waited_end, host.end());
    }
    return host;
}
#endif

void FillHost(Spike& spike, Clock::time_point start, Clock::time_point end) {
#ifdef __linux__
    auto& sampler = GetSampler();
    std::scoped_lock lock{sampler.mutex};
    const HostSample* before = nullptr;
    const HostSample* after = nullptr;
    for (const HostSample& sample : sampler.samples) {
        if (sample.when <= start) {
            before = &sample;
        } else if (sample.when >= end && after == nullptr) {
            after = &sample;
        }
    }
    if (before == nullptr || after == nullptr) {
        return;
    }
    spike.host_sampled = true;
    spike.host_span_ms = Ms(after->when - before->when);
    spike.minor_faults = after->minor_faults - before->minor_faults;
    spike.major_faults = after->major_faults - before->major_faults;
    spike.read_kib = (after->read_bytes - before->read_bytes) / 1024;
    spike.host = HostDifference(*before, *after, sampler.names, HostThreadsPerSpike);
#else
    static_cast<void>(spike);
    static_cast<void>(start);
    static_cast<void>(end);
#endif
}

void Finish(State& state, Spike spike) {
    const auto now = Clock::now();
    if (now - state.log_window > std::chrono::seconds{1}) {
        state.log_window = now;
        state.logged_in_window = 0;
    }
    if (++state.logged_in_window <= 4) {
        LOG_INFO(HW_GPU, "{}", Summary(spike));
    }
    state.recent.push_front(spike);
    if (state.recent.size() > RecentSpikes) {
        state.recent.pop_back();
    }
    state.worst.push_back(std::move(spike));
    std::sort(state.worst.begin(), state.worst.end(),
              [](const Spike& a, const Spike& b) { return a.frame_ms > b.frame_ms; });
    if (state.worst.size() > WorstSpikes) {
        state.worst.resize(WorstSpikes);
    }
}

void FinishPending(State& state, std::optional<Clock::time_point> covered, bool all) {
    auto& pending = state.pending;
    for (auto it = pending.begin(); it != pending.end();) {
        const bool ready = covered && *covered >= it->end;
        if (!ready && !all) {
            ++it;
            continue;
        }
        if (ready) {
            FillHost(it->spike, it->start, it->end);
        }
        Finish(state, std::move(it->spike));
        it = pending.erase(it);
    }
}

#ifdef __linux__
void SamplerLoop(std::stop_token stop) {
    Common::SetCurrentThreadName("Nx2SpikeSampler");
    auto& sampler = GetSampler();
    while (!stop.stop_requested()) {
        HostSample sample = TakeHostSample();
        const auto when = sample.when;
        {
            std::scoped_lock lock{sampler.mutex};
            sampler.samples.push_back(std::move(sample));
            while (!sampler.samples.empty() &&
                   when - sampler.samples.front().when > std::chrono::seconds{6}) {
                sampler.samples.pop_front();
            }
        }
        {
            auto& state = GetState();
            std::scoped_lock lock{state.mutex};
            FinishPending(state, when, false);
        }
        std::this_thread::sleep_for(std::chrono::milliseconds{20});
    }
}
#endif

void StartFromEnvironment() {
    static std::once_flag once;
    std::call_once(once, [] {
        const char* const value = Common::Switch::Get("EDEN_NX2_SPIKES");
        if (value == nullptr || value[0] == '\0' || value[0] == '0') {
            return;
        }
        const double ms = std::atof(value);
        if (ms > 1.0) {
            auto& state = GetState();
            std::scoped_lock lock{state.mutex};
            state.min_ms = ms;
        }
        if (const char* const ratio = Common::Switch::Get("EDEN_NX2_SPIKES_RATIO"); ratio != nullptr) {
            const double value_ratio = std::atof(ratio);
            if (value_ratio > 0.0) {
                auto& state = GetState();
                std::scoped_lock lock{state.mutex};
                state.ratio = value_ratio;
            }
        }
        SetEnabled(true);
    });
}

}

bool Enabled() {
    return g_enabled.load(std::memory_order_relaxed);
}

void SetEnabled(bool enabled) {
    auto& state = GetState();
    std::unique_lock lock{state.mutex};
    if (enabled == g_enabled.load(std::memory_order_relaxed)) {
        return;
    }
    if (enabled) {
        state.started = Clock::now();
        state.has_last = false;
        state.frames.clear();
        state.turned_profiler_on = !Profile::Enabled();
        if (state.turned_profiler_on) {
            Profile::SetEnabled(true);
        }
        Profile::g_publish.store(true, std::memory_order_relaxed);
        Detail::g_counting.fetch_add(1, std::memory_order_relaxed);
        state.turned_ring_on = Common::Log::RingCapacity() == 0;
        if (state.turned_ring_on) {
            Common::Log::SetRingCapacity(RingLines);
        }
        g_enabled.store(true, std::memory_order_relaxed);
#ifdef __linux__
        GetSampler().thread = std::jthread(SamplerLoop);
#endif
        LOG_INFO(HW_GPU, "Frame spike recorder on: frames over {:.0f} ms and {:.1f}x the median",
                 state.min_ms, state.ratio);
        return;
    }
    g_enabled.store(false, std::memory_order_relaxed);
    Detail::g_counting.fetch_sub(1, std::memory_order_relaxed);
    FinishPending(state, std::nullopt, true);
    lock.unlock();
    GetSampler().thread = {};
    lock.lock();
    Profile::g_publish.store(false, std::memory_order_relaxed);
    if (state.turned_profiler_on) {
        Profile::SetEnabled(false);
    }
    if (state.turned_ring_on) {
        Common::Log::SetRingCapacity(0);
    }
    LOG_INFO(HW_GPU, "Frame spike recorder off: {} spikes in {} presents", state.spikes,
             state.presents);
}

void Configure(double min_ms, double ratio) {
    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    state.min_ms = min_ms;
    state.ratio = ratio;
}

void Note(Event event, Clock::duration time, u64 amount) {
    if (!Counting()) {
        return;
    }
    const auto index = static_cast<size_t>(event);
    Shard& shard = ThisThreadShard();
    shard.count[index].fetch_add(1, std::memory_order_relaxed);
    if (time != Clock::duration{}) {
        shard.ns[index].fetch_add(static_cast<u64>(std::chrono::nanoseconds{time}.count()),
                                  std::memory_order_relaxed);
    }
    if (amount != 0) {
        shard.amount[index].fetch_add(amount, std::memory_order_relaxed);
    }
}

void SetPolled(Event event, u64 (*count)(), u64 (*ns)()) {
    const auto index = static_cast<size_t>(event);
    g_polled[index].count.store(count, std::memory_order_relaxed);
    g_polled[index].ns.store(ns, std::memory_order_relaxed);
}

void SetGuestThreadSource(GuestThreadSource source) {
    std::scoped_lock lock{g_guest_mutex};
    g_guest_source = source;
}

void OnPresent(Clock::time_point entered, Clock::time_point waited, Clock::time_point composited,
               Clock::time_point paced) {
    StartFromEnvironment();
    if (!Enabled()) {
        return;
    }
    auto gpu = TakeGpuSnapshot();
    const EventTotals events = ReadEvents();
    GuestSnapshot guest = TakeGuestSnapshot();
    const u64 log_sequence = Common::Log::RingNewestSequence();

    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    ++state.presents;
    if (state.has_last) {
        const auto frame = entered - state.last_entered;
        const double frame_ms = Ms(frame);
        const bool spike = state.frames.size() >= MinFramesForMedian &&
                           frame_ms >= state.min_ms && frame_ms >= state.ratio * state.median_ms;
        if (spike) {
            PendingSpike pending;
            Spike& s = pending.spike;
            s.number = ++state.spikes;
            s.present = state.presents;
            s.at_s = std::chrono::duration<double>(entered - state.started).count();
            s.frame_ms = frame_ms;
            s.median_ms = state.median_ms;
            s.game_ms = Ms(entered - state.last_paced);
            s.fence_ms = Ms(state.last_fence);
            s.composite_ms = Ms(state.last_composite);
            s.pace_ms = Ms(state.last_pace);
            s.gpu = GpuDifference(state.last_gpu, gpu, frame);
            s.events = EventDifference(state.last_events, events);
            s.guest = GuestDifference(state.last_guest, guest, GuestThreadsPerSpike);
            if (log_sequence > state.last_log_sequence) {
                const auto lines = Common::Log::ReadRing(state.last_log_sequence);
                const size_t first = lines.size() > LogLinesPerSpike ? lines.size() - LogLinesPerSpike : 0;
                for (size_t i = first; i < lines.size() && lines[i].sequence <= log_sequence; ++i) {
                    s.log.push_back(lines[i].text);
                }
            }
            pending.start = state.last_entered;
            pending.end = entered;
            state.pending.push_back(std::move(pending));
        }
        state.frames.push_back(frame_ms);
        if (state.frames.size() > MedianFrames) {
            state.frames.pop_front();
        }
        std::vector<double> sorted(state.frames.begin(), state.frames.end());
        std::nth_element(sorted.begin(), sorted.begin() + sorted.size() / 2, sorted.end());
        state.median_ms = sorted[sorted.size() / 2];
    }
#ifndef __linux__
    FinishPending(state, std::nullopt, true);
#else
    for (const auto& pending : state.pending) {
        if (entered - pending.end > std::chrono::seconds{1}) {
            FinishPending(state, std::nullopt, true);
            break;
        }
    }
#endif
    state.has_last = true;
    state.last_entered = entered;
    state.last_paced = paced;
    state.last_fence = waited - entered;
    state.last_composite = composited - waited;
    state.last_pace = paced - composited;
    state.last_gpu = std::move(gpu);
    state.last_events = events;
    state.last_guest = std::move(guest);
    state.last_log_sequence = log_sequence;
}

Report Read(size_t limit) {
    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    Report report{
        .enabled = Enabled(),
        .min_ms = state.min_ms,
        .ratio = state.ratio,
        .presents = state.presents,
        .median_ms = state.median_ms,
        .spikes = state.spikes,
    };
    for (size_t i = 0; i < state.recent.size() && i < limit; ++i) {
        report.recent.push_back(state.recent[i]);
    }
    report.worst = state.worst;
    return report;
}

void Clear() {
    auto& state = GetState();
    std::scoped_lock lock{state.mutex};
    state.recent.clear();
    state.worst.clear();
    state.spikes = 0;
}

std::string Summary(const Spike& s) {
    std::string line = fmt::format(
        "Frame spike #{} at present {} ({:.1f} s): {:.1f} ms (median {:.1f}): game {:.1f}, GPU "
        "fence wait {:.1f}, composite {:.1f}, vblank pacing {:.1f}",
        s.number, s.present, s.at_s, s.frame_ms, s.median_ms, s.game_ms, s.fence_ms,
        s.composite_ms, s.pace_ms);
    for (const GpuThreadTimes& thread : s.gpu) {
        line += fmt::format(" | {}:", thread.thread);
        for (size_t i = 0; i < thread.zones.size() && i < 4; ++i) {
            line += fmt::format(" {} {:.1f}", thread.zones[i].zone, thread.zones[i].ms);
        }
    }
    if (s.host_sampled) {
        line += fmt::format(" | host CPU over {:.0f} ms:", s.host_span_ms);
        for (size_t i = 0; i < s.host.size() && i < 6; ++i) {
            line += fmt::format(" {} {:.1f}", s.host[i].name, s.host[i].cpu_ms);
            if (s.host[i].run_queue_ms >= 1.0) {
                line += fmt::format(" (waited for a CPU {:.1f})", s.host[i].run_queue_ms);
            }
        }
        line += fmt::format(" | page faults {} minor {} major, read {} KiB", s.minor_faults,
                            s.major_faults, s.read_kib);
    }
    if (!s.guest.empty()) {
        line += " | guest threads:";
        for (size_t i = 0; i < s.guest.size() && i < 4; ++i) {
            line += fmt::format(" {} ({}) {:.1f}", s.guest[i].name, s.guest[i].id, s.guest[i].cpu_ms);
        }
    }
    for (const EventTimes& event : s.events) {
        line += fmt::format(" | {} {} ({:.1f} ms", event.count, event.event, event.ms);
        if (event.unit != nullptr) {
            line += fmt::format(", {} {}", event.amount, event.unit);
        }
        line += ")";
    }
    return line;
}

struct Window::Impl {
    Clock::time_point started;
    EventTotals events;
    GuestSnapshot guest;
    bool finished{};
#ifdef __linux__
    HostSample host;
#endif
};

Window::Window() : impl{std::make_unique<Impl>()} {
    Detail::g_counting.fetch_add(1, std::memory_order_relaxed);
    impl->started = Clock::now();
    impl->events = ReadEvents();
    impl->guest = TakeGuestSnapshot();
#ifdef __linux__
    impl->host = TakeHostSample();
#endif
}

Window::~Window() {
    if (!impl->finished) {
        Detail::g_counting.fetch_sub(1, std::memory_order_relaxed);
    }
}

WindowReport Window::Finish(size_t max_threads) {
    WindowReport report;
    const EventTotals events = ReadEvents();
    const GuestSnapshot guest = TakeGuestSnapshot();
    report.seconds = std::chrono::duration<double>(Clock::now() - impl->started).count();
    report.events = EventDifference(impl->events, events);
    report.guest = GuestDifference(impl->guest, guest, max_threads);
#ifdef __linux__
    const HostSample host = TakeHostSample();
    std::unordered_map<int, std::string> names;
    report.host_sampled = true;
    report.host = HostDifference(impl->host, host, names, max_threads);
    report.minor_faults = host.minor_faults - impl->host.minor_faults;
    report.major_faults = host.major_faults - impl->host.major_faults;
    report.read_kib = (host.read_bytes - impl->host.read_bytes) / 1024;
#endif
    if (!impl->finished) {
        impl->finished = true;
        Detail::g_counting.fetch_sub(1, std::memory_order_relaxed);
    }
    return report;
}

}

namespace VideoCommon::Nx2Diag {

const char* Env(const char* name) {
    const char* value = Common::Switch::Find(name);
    return value && *value ? value : nullptr;
}

bool CountersEnabled() {
    static const bool enabled = Env("EDEN_NX2_DIAG") != nullptr;
    return enabled;
}

const std::filesystem::path& DrawListDir() {
    static const std::filesystem::path dir = [] {
        const char* value = Env("EDEN_NX2_DIAG_DIR");
        return value ? std::filesystem::path{value} : std::filesystem::path{};
    }();
    return dir;
}

const std::filesystem::path& AblateFile() {
    static const std::filesystem::path file = [] {
        if (const char* value = Env("EDEN_NX2_ABLATE_FILE")) {
            return std::filesystem::path{value};
        }
        return DrawListDir().empty() ? std::filesystem::path{} : DrawListDir() / "ablate.txt";
    }();
    return file;
}

bool SamplesEnabled() {
    static const bool enabled = Env("EDEN_NX2_DIAG_SAMPLES") != nullptr;
    return enabled;
}

bool DrawIntakeEnabled() {
    static const bool enabled = Env("EDEN_NX2_DIAG_DRAW_INTAKE") != nullptr;
    return enabled;
}

std::string Hex16(u64 value) {
    char text[17];
    std::snprintf(text, sizeof(text), "%016llx", static_cast<unsigned long long>(value));
    return text;
}

std::string& LabStatus() {
    static std::string status;
    return status;
}

bool StartLab() {
    const char* mode = Env("EDEN_NX2_LAB");
    if (!mode) {
        return false;
    }
    std::string& status = LabStatus();
    if (DrawListDir().empty()) {
        status = "EDEN_NX2_LAB needs EDEN_NX2_DIAG_DIR";
    } else {
#ifdef _WIN32
        status = "EDEN_NX2_LAB is not supported on Windows, run tools/nx2/shader_lab.py yourself";
#else
        const auto script = std::filesystem::path{
            Env("EDEN_NX2_LAB_SCRIPT") ? Env("EDEN_NX2_LAB_SCRIPT") : "tools/nx2/shader_lab.py"};
        if (!std::filesystem::exists(script)) {
            status = "shader lab script " + script.string() +
                     " not found (run from the repository or set EDEN_NX2_LAB_SCRIPT)";
        } else {
            const auto quote = [](const std::string& text) {
                std::string quoted{'\''};
                for (const char c : text) {
                    quoted += c == '\'' ? std::string{"'\\''"} : std::string{c};
                }
                return quoted + '\'';
            };
            std::filesystem::create_directories(DrawListDir());
            std::error_code ignored;
            std::filesystem::remove(DrawListDir() / "lab-url.txt", ignored);
            std::string command =
                std::string{Env("EDEN_NX2_LAB_PYTHON") ? Env("EDEN_NX2_LAB_PYTHON") : "python3"} +
                " -I " + quote(script.string()) + " --diag-dir " + quote(DrawListDir().string()) +
                " --parent-pid " + std::to_string(getpid());
            if (const char* dumps = Env("EDEN_NX2_SHADER_DUMP")) {
                command += " --dump-dir " + quote(dumps);
            }
            if (const char* frames = Env("EDEN_NX2_FRAME_CAPTURE")) {
                command += " --frames " + quote(frames);
            }
            if (std::string_view{mode} == "open") {
                command += " --open";
            }
            command += " >" + quote((DrawListDir() / "lab.log").string()) + " 2>&1 &";
            const int result = std::system(command.c_str());
            status = std::string{"shader lab "} + (result == 0 ? "launched" : "failed to launch") +
                     " (address in " + (DrawListDir() / "lab-url.txt").string() + ", log in " +
                     (DrawListDir() / "lab.log").string() + ")";
        }
#endif
    }
    std::fprintf(stderr, "diag: %s\n", status.c_str());
    return true;
}

namespace {
[[maybe_unused]] const bool g_lab_autostart = StartLab();
}

Diagnostics& Diagnostics::Get() {
    static Diagnostics instance;
    return instance;
}

Diagnostics& Diagnostics::Shadow() {
    static Diagnostics instance{Quiet{}};
    return instance;
}

Diagnostics::Diagnostics() {
    if (!LabStatus().empty()) {
        LOG_INFO(HW_GPU, "diag: {}", LabStatus());
    }
}

void Diagnostics::Note(bool dispatch, u64 vs, u64 ps, std::string_view outcome, u64 instances,
                       u64 vertices, std::string_view detail) {
    std::scoped_lock lock{mutex};
    NoteLocked(dispatch, vs, ps, outcome, 1, instances, vertices, detail);
    if (lite_used.load(std::memory_order_relaxed) &&
        std::chrono::steady_clock::now() - last_summary >= std::chrono::seconds{1}) {
        FoldOwnLocked();
    }
    SummaryLocked();
}

void Diagnostics::Touch(char kind, u64 address, std::string_view outcome, u64 instances,
                        u64 vertices, u32 width, u32 height) {
    std::scoped_lock lock{mutex};
    TouchLocked(kind, address, KeyOf(address), outcome, 1, instances, vertices, width, height,
                frame, nullptr);
}

void Diagnostics::RegisterProgram(u64 address, u64 key, u64 hash) {
    std::scoped_lock lock{mutex};
    const auto [it, inserted] = program_keys.try_emplace(address, key);
    if (inserted || it->second != key) {
        it->second = key;
        generation.fetch_add(1, std::memory_order_relaxed);
    }
    program_hashes[address] = hash;
}

void Diagnostics::SetTitle(u64 program_id) {
    std::scoped_lock lock{mutex};
    title = program_id;
}

LiteAnswer Diagnostics::Resolve(u64 vs, u64 ps, bool poll) {
    std::scoped_lock lock{mutex};
    if (poll) {
        Poll();
    }
    LiteAnswer answer{.vs = vs, .ps = ps, .generation = Generation(), .vkey = KeyOf(vs),
                      .pkey = KeyOf(ps)};
    answer.ablated_v =
        ablated.contains({'v', vs}) || (answer.vkey != 0 && ablated_keys.contains(answer.vkey));
    answer.ablated_p =
        ablated.contains({'p', ps}) || (answer.pkey != 0 && ablated_keys.contains(answer.pkey));
    const bool dir = !DrawListDir().empty();
    answer.inspect_v = dir && answer.vkey != 0 && inspected.contains(answer.vkey);
    answer.inspect_p = dir && answer.pkey != 0 && inspected.contains(answer.pkey);
    return answer;
}

const LiteAnswer& Diagnostics::LiteLookupMiss(LiteTable& table, LiteAnswer& entry, u64 vs, u64 ps) {
    if (table.used != 0 &&
        std::chrono::steady_clock::now() - table.last_fold >= std::chrono::milliseconds{16}) {
        FoldLite(table);
    }
    entry = Resolve(vs, ps, true);
    return entry;
}

void Diagnostics::LiteAdd(LiteTable& table, const LiteAnswer& answer, const char* outcome,
                          u64 instances, u64 vertices, u32 width, u32 height) {
    if (answer.generation != table.generation) {
        if (table.used != 0) {
            FoldLite(table);
        }
        table.generation = answer.generation;
    }
    u32 index = LiteHash(answer.vs, answer.ps, outcome) & (LiteTable::Size - 1);
    LitePending* slot = &table.pending[index];
    while (slot->outcome != nullptr &&
           (slot->outcome != outcome || slot->vs != answer.vs || slot->ps != answer.ps)) {
        index = (index + 1) & (LiteTable::Size - 1);
        slot = &table.pending[index];
    }
    if (slot->outcome == nullptr) {
        *slot = {.vs = answer.vs, .ps = answer.ps, .outcome = outcome, .vkey = answer.vkey,
                 .pkey = answer.pkey};
        table.used_index[table.used++] = static_cast<u16>(index);
    }
    ++slot->n;
    slot->instances += instances;
    slot->vertices += vertices;
    slot->last_seq = ++table.seq;
    slot->last_frame = CurrentFrame();
    slot->width = width;
    slot->height = height;
    if (table.used >= LiteTable::FoldAt) {
        FoldLite(table);
    } else if (++table.adds_since_check >= 1024) {
        table.adds_since_check = 0;
        if (std::chrono::steady_clock::now() - table.last_fold >= std::chrono::milliseconds{16}) {
            FoldLite(table);
        }
    }
}

void Diagnostics::FoldLite(LiteTable& table) {
    std::scoped_lock lock{mutex};
    FoldLocked(table, force_counters || CountersEnabled());
}

void Diagnostics::ShadowDraw(u64 frame_value, const LiteAnswer& answer, const char* outcome,
                             u64 instances, u64 vertices, u32 width, u32 height, bool counters) {
    std::scoped_lock lock{mutex};
    TouchLocked('v', answer.vs, answer.vkey, outcome, 1, instances, vertices, width, height,
                frame_value, nullptr);
    TouchLocked('p', answer.ps, answer.pkey, outcome, 1, instances, vertices, width, height,
                frame_value, nullptr);
    if (counters) {
        NoteLocked(false, answer.vs, answer.ps, outcome, 1, instances, vertices, {});
    }
}

u64 Diagnostics::DrawDifferences(Diagnostics& other, u32& lines) {
    std::scoped_lock lock{mutex, other.mutex};
    u64 differences = 0;
    const auto report = [&](std::string_view what, char kind, u64 id) {
        ++differences;
        if (lines > 0) {
            --lines;
            LOG_ERROR(HW_GPU, "Nx2Perf diag_draw_lite: {} differs for {} {:#x}", what, kind, id);
        }
    };
    const auto programs_of = [](Diagnostics& diag) {
        std::vector<std::pair<std::pair<char, u64>, const Program*>> list;
        for (const auto& [id, program] : diag.programs) {
            if (id.first == 'v' || id.first == 'p') {
                list.emplace_back(id, &program);
            }
        }
        return list;
    };
    const auto mine = programs_of(*this);
    const auto theirs = programs_of(other);
    if (mine.size() != theirs.size()) {
        report("program count", '-', mine.size() > theirs.size() ? mine.size() - theirs.size()
                                                                 : theirs.size() - mine.size());
    }
    for (size_t i = 0; i < (std::min)(mine.size(), theirs.size()); ++i) {
        const auto& [id, a] = mine[i];
        const auto& b = theirs[i].second;
        if (id != theirs[i].first) {
            report("program set", id.first, id.second);
            continue;
        }
        if (a->draws != b->draws || a->instances != b->instances || a->vertices != b->vertices ||
            a->outcomes != b->outcomes) {
            report("program counts", id.first, id.second);
        }
        if (a->address != b->address || a->key != b->key || a->last_frame != b->last_frame ||
            a->width != b->width || a->height != b->height) {
            report("program last draw", id.first, id.second);
        }
    }
    const auto counts_of = [](Diagnostics& diag) {
        std::vector<std::pair<const std::tuple<bool, u64, u64, std::string>*, const Count*>> list;
        for (const auto& [key, count] : diag.counts) {
            if (!std::get<0>(key)) {
                list.emplace_back(&key, &count);
            }
        }
        return list;
    };
    const auto my_counts = counts_of(*this);
    const auto their_counts = counts_of(other);
    if (my_counts.size() != their_counts.size()) {
        report("draw count set", '-', my_counts.size());
    }
    for (size_t i = 0; i < (std::min)(my_counts.size(), their_counts.size()); ++i) {
        const auto& [key, a] = my_counts[i];
        const auto& [their_key, b] = their_counts[i];
        if (*key != *their_key || a->n != b->n || a->instances != b->instances ||
            a->vertices != b->vertices) {
            report("draw count", 'd', std::get<1>(*key));
        }
    }
    return differences;
}

u64 Diagnostics::ProgramKey(u64 address) {
    std::scoped_lock lock{mutex};
    return KeyOf(address);
}

void Diagnostics::DrawIntake(std::string row) {
    std::scoped_lock lock{mutex};
    if (capturing) {
        if (intake_rows.size() == 8192) {
            ++intake_dropped;
            return;
        }
        intake_rows.push_back(fmt::format("{}\t{}", seq++, row));
    }
}

void Diagnostics::Row(const std::string& row, int query, u64 vs, u64 ps) {
    std::scoped_lock lock{mutex};
    if (capturing) {
        rows.push_back({row, query, vs, ps});
    }
}

int Diagnostics::NextQuery() {
    std::scoped_lock lock{mutex};
    return capturing && query_count < MaxProbeQueries ? static_cast<int>(query_count++) : -1;
}

u32 Diagnostics::QueryCount() {
    std::scoped_lock lock{mutex};
    return query_count;
}

void Diagnostics::SetSamples(std::vector<u64> values) {
    std::scoped_lock lock{mutex};
    samples = std::move(values);
}

void Diagnostics::TickFrame() {
    const auto& dir = DrawListDir();
    if (dir.empty()) {
        if (lite_used.load(std::memory_order_relaxed)) {
            std::scoped_lock lock{mutex};
            FoldOwnLocked();
        }
        return;
    }
    std::scoped_lock lock{mutex};
    FoldOwnLocked();
    ++frame;
    frame_now.store(frame, std::memory_order_relaxed);
    const auto now = std::chrono::steady_clock::now();
    if (now - last_export >= std::chrono::seconds{1}) {
        Export(dir, std::chrono::duration<double>(now - last_export).count());
        last_export = now;
    }
    if (capturing) {
        capturing = false;
        const auto suffix = std::to_string(next_capture++) + ".tsv";
        const auto path = dir / ("draw-list-" + suffix);
        if (std::ofstream out{path}) {
            out << "seq\tkind\tvs\tps\toutcome\tvertices\tinstances\ttopology\trt0\twidth\theight\t"
                   "format\tzeta\tblend\tcolor_mask\textra\tvs_key\tps_key\tsamples\n";
            for (auto& [id, program] : programs) {
                program.probe = {};
            }
            for (const auto& entry : rows) {
                const bool known = entry.query >= 0 && static_cast<size_t>(entry.query) < samples.size();
                out << entry.text << '\t' << (known ? std::to_string(samples[entry.query]) : "-") << '\n';
                if (known) {
                    for (const auto& [kind, address] : {std::pair{'v', entry.vs}, std::pair{'p', entry.ps}}) {
                        const u64 key = KeyOf(address);
                        if (const auto it = programs.find({kind, key ? key : address}); it != programs.end()) {
                            ++it->second.probe.draws;
                            it->second.probe.zero += samples[entry.query] == 0;
                            it->second.probe.samples += samples[entry.query];
                        }
                    }
                }
            }
            LOG_INFO(HW_GPU, "diag: wrote {} ({} rows, {} probed)", path.string(), rows.size(),
                     samples.size());
        } else {
            LOG_ERROR(HW_GPU, "diag: cannot write {}", path.string());
        }
        rows.clear();
        if (DrawIntakeEnabled()) {
            const auto intake_path = dir / ("draw-intake-" + suffix);
            if (std::ofstream out{intake_path}) {
                out << "seq\tkind\tvs\tmesh\tps\tresult\trt0\tzeta\tdepth_write\t"
                       "render_override\trender_mode\tpredicate\tindex_address\tvertex_address\t"
                       "first\tcount\tbase_vertex\tbase_instance\tinstances\tindirect_address\t"
                       "indirect_count_address\tmax_draws\n";
                for (const auto& entry : intake_rows) {
                    out << entry << '\n';
                }
                out << "# dropped " << intake_dropped << '\n';
            } else {
                LOG_ERROR(HW_GPU, "diag: cannot write {}", intake_path.string());
            }
            intake_rows.clear();
            intake_dropped = 0;
        }
        samples.clear();
        query_count = 0;
        generation.fetch_add(1, std::memory_order_relaxed);
        return;
    }
    std::error_code error;
    if (std::filesystem::remove(dir / "draw-list", error)) {
        capturing = true;
        generation.fetch_add(1, std::memory_order_relaxed);
        screenshot_request = next_capture;
        seq = 0;
        rows.clear();
        samples.clear();
        query_count = 0;
    }
}

std::optional<u32> Diagnostics::TakeScreenshotRequest() {
    std::scoped_lock lock{mutex};
    return std::exchange(screenshot_request, std::nullopt);
}

u32 Diagnostics::NextSeq() {
    std::scoped_lock lock{mutex};
    return seq++;
}

bool Diagnostics::Ablated(char kind, u64 address) {
    std::scoped_lock lock{mutex};
    Poll();
    const u64 key = KeyOf(address);
    return ablated.contains({kind, address}) || (key != 0 && ablated_keys.contains(key));
}

bool Diagnostics::Inspecting(u64 key) {
    if (key == 0 || DrawListDir().empty()) {
        return false;
    }
    std::scoped_lock lock{mutex};
    Poll();
    return inspected.contains(key);
}

void Diagnostics::Observe(u64 key, u32 slot, const std::vector<u32>& words) {
    std::scoped_lock lock{mutex};
    auto& watch = watches[{key, slot}];
    if (watch.last_frame == frame && !watch.first.empty()) {
        for (size_t i = 0; i < words.size() && i < watch.first.size(); ++i) {
            if (words[i] != watch.first[i]) {
                watch.per_draw.insert(static_cast<u32>(i));
            }
        }
        return;
    }
    if (!watch.first.empty()) {
        for (size_t i = 0; i < words.size() && i < watch.first.size(); ++i) {
            if (words[i] != watch.first[i]) {
                ++watch.changes[static_cast<u32>(i)];
            }
        }
        ++watch.frames_compared;
    }
    watch.first = words;
    watch.last_frame = frame;
}

u64 Diagnostics::KeyOf(u64 address) const {
    const auto it = program_keys.find(address);
    return it == program_keys.end() ? 0 : it->second;
}

u64 Diagnostics::HashOf(u64 address) const {
    const auto it = program_hashes.find(address);
    return it == program_hashes.end() ? 0 : it->second;
}

bool Diagnostics::Changed(const std::filesystem::path& path, std::filesystem::file_time_type& stamp) {
    std::error_code error;
    const auto now = std::filesystem::last_write_time(path, error);
    if (error) {
        const bool had = stamp != std::filesystem::file_time_type{};
        stamp = {};
        return had;
    }
    if (now == stamp) {
        return false;
    }
    stamp = now;
    return true;
}

void Diagnostics::Poll() {
    const auto now = std::chrono::steady_clock::now();
    if (now - last_poll < std::chrono::milliseconds{250}) {
        return;
    }
    last_poll = now;
    if (!AblateFile().empty() && Changed(AblateFile(), ablate_stamp)) {
        ablated.clear();
        ablated_keys.clear();
        std::ifstream in{AblateFile()};
        std::string line;
        while (std::getline(in, line)) {
            line = line.substr(0, line.find('#'));
            std::istringstream words{line};
            std::string kind, address;
            if (!(words >> kind >> address)) {
                continue;
            }
            const u64 value = std::strtoull(address.c_str(), nullptr, 16);
            if (kind == "key") {
                ablated_keys.insert(value);
            } else if (kind == "vs" || kind == "ps" || kind == "cs") {
                ablated.emplace(kind == "vs" ? 'v' : kind == "ps" ? 'p' : 'c', value);
            }
        }
        LOG_INFO(HW_GPU, "diag: ablating {} program(s) from {}", ablated.size() + ablated_keys.size(),
                 AblateFile().string());
        generation.fetch_add(1, std::memory_order_relaxed);
    }
    if (const auto path = DrawListDir() / "inspect.txt";
        !DrawListDir().empty() && Changed(path, inspect_stamp)) {
        inspected.clear();
        watches.clear();
        std::ifstream in{path};
        std::string line;
        while (std::getline(in, line)) {
            line = line.substr(0, line.find('#'));
            if (const u64 value = std::strtoull(line.c_str(), nullptr, 16); value != 0) {
                inspected.insert(value);
            }
        }
        LOG_INFO(HW_GPU, "diag: inspecting {} program(s)", inspected.size());
        generation.fetch_add(1, std::memory_order_relaxed);
    }
}

void Diagnostics::NoteLocked(bool dispatch, u64 vs, u64 ps, std::string_view outcome, u64 n,
                             u64 instances, u64 vertices, std::string_view detail) {
    const bool good = outcome == "drawn" || outcome == "ok";
    auto& count = counts[{dispatch, vs, ps, std::string{outcome}}];
    const u64 before = count.n;
    count.n += n;
    count.instances += instances;
    count.vertices += vertices;
    if (count.detail.empty()) {
        count.detail = detail;
    }
    window[{dispatch, std::string{outcome}}] += n;
    if (good || quiet) {
        return;
    }
    for (u64 reached = std::bit_ceil(before + 1); reached != 0 && reached <= count.n; reached <<= 1) {
        if (dispatch) {
            LOG_WARNING(HW_GPU, "diag: dispatch cs={:#x} {} x{}{}{}", vs, outcome, reached,
                        count.detail.empty() ? "" : ": ", count.detail);
        } else {
            LOG_WARNING(HW_GPU, "diag: draw vs={:#x} ps={:#x} {} x{}", vs, ps, outcome, reached);
        }
    }
}

void Diagnostics::SummaryLocked() {
    const auto now = std::chrono::steady_clock::now();
    if (now - last_summary < std::chrono::seconds{1}) {
        return;
    }
    last_summary = now;
    if (quiet) {
        window.clear();
        return;
    }
    std::ostringstream text;
    for (const auto& [key, n] : window) {
        text << ' ' << (key.first ? "cs:" : "draw:") << key.second << '=' << n;
    }
    window.clear();
    LOG_INFO(HW_GPU, "diag 1s:{}", text.str());
}

void Diagnostics::TouchLocked(char kind, u64 address, u64 key, std::string_view outcome, u64 n,
                              u64 instances, u64 vertices, u32 width, u32 height, u64 last_frame,
                              const u64* lite_seq) {
    auto& program = programs[{kind, key ? key : address}];
    program.draws += n;
    program.instances += instances;
    program.vertices += vertices;
    program.outcomes[std::string{outcome}] += n;
    if (lite_seq != nullptr) {
        if (*lite_seq < program.lite_seq) {
            return;
        }
        program.lite_seq = *lite_seq;
    }
    program.address = address;
    program.key = key;
    program.last_frame = last_frame;
    program.width = width;
    program.height = height;
}

void Diagnostics::FoldLocked(LiteTable& table, bool counters) {
    Poll();
    for (u32 i = 0; i < table.used; ++i) {
        LitePending& slot = table.pending[table.used_index[i]];
        TouchLocked('v', slot.vs, slot.vkey, slot.outcome, slot.n, slot.instances, slot.vertices,
                    slot.width, slot.height, slot.last_frame, &slot.last_seq);
        TouchLocked('p', slot.ps, slot.pkey, slot.outcome, slot.n, slot.instances, slot.vertices,
                    slot.width, slot.height, slot.last_frame, &slot.last_seq);
        if (counters) {
            NoteLocked(false, slot.vs, slot.ps, slot.outcome, slot.n, slot.instances, slot.vertices,
                       {});
        }
        slot = {};
    }
    table.used = 0;
    table.adds_since_check = 0;
    table.last_fold = std::chrono::steady_clock::now();
    if (counters) {
        SummaryLocked();
    }
}

void Diagnostics::FoldOwnLocked() {
    if (!lite_used.load(std::memory_order_relaxed) || this != &Get()) {
        return;
    }
    if (const auto& table = ThreadLite(); table && table->used != 0) {
        FoldLocked(*table, force_counters || CountersEnabled());
    }
}

void Diagnostics::Export(const std::filesystem::path& dir, double seconds) {
    Poll();
    std::ostringstream out;
    char title_text[17] = "";
    if (title != 0) {
        std::snprintf(title_text, sizeof(title_text), "%016llX",
                      static_cast<unsigned long long>(title));
    }
    out << "{\"frame\":" << frame << ",\"title\":\"" << title_text << "\",\"programs\":[";
    bool first = true;
    for (auto& [id, program] : programs) {
        program.draws_per_second =
            seconds > 0 ? static_cast<double>(program.draws - program.exported_draws) / seconds : 0;
        program.exported_draws = program.draws;
        const u64 hash = HashOf(program.address);
        out << (first ? "" : ",") << "{\"kind\":\"" << id.first << "\",\"key\":\""
            << Hex16(program.key) << "\",\"hash\":\"" << (hash != 0 ? Hex16(hash) : std::string{})
            << "\",\"addr\":\"" << std::hex << program.address << std::dec
            << "\",\"draws\":" << program.draws
            << ",\"per_s\":" << static_cast<u64>(program.draws_per_second)
            << ",\"instances\":" << program.instances << ",\"vertices\":" << program.vertices
            << ",\"last_frame\":" << program.last_frame << ",\"rt\":\"" << program.width << 'x'
            << program.height << "\",\"outcomes\":{";
        bool first_outcome = true;
        for (const auto& [name, n] : program.outcomes) {
            out << (first_outcome ? "" : ",") << '"' << name << "\":" << n;
            first_outcome = false;
        }
        out << '}';
        if (program.probe.draws > 0) {
            out << ",\"probe\":{\"draws\":" << program.probe.draws << ",\"zero\":"
                << program.probe.zero << ",\"samples\":" << program.probe.samples << '}';
        }
        out << '}';
        first = false;
    }
    out << "],\"ablated\":[";
    first = true;
    for (const u64 key : ablated_keys) {
        out << (first ? "" : ",") << '"' << Hex16(key) << '"';
        first = false;
    }
    out << "],\"inspect\":[";
    first = true;
    for (const u64 key : inspected) {
        out << (first ? "" : ",") << "{\"key\":\"" << Hex16(key) << "\",\"slots\":[";
        bool first_slot = true;
        for (const auto& [id, watch] : watches) {
            if (id.first != key) {
                continue;
            }
            out << (first_slot ? "" : ",") << "{\"slot\":" << id.second << ",\"words\":"
                << watch.first.size() << ",\"frames\":" << watch.frames_compared
                << ",\"changing\":[";
            first_slot = false;
            size_t listed = 0;
            for (const auto& [index, n] : watch.changes) {
                if (listed++ >= 96) {
                    break;
                }
                out << (listed > 1 ? "," : "") << "{\"off\":" << index * 4 << ",\"changes\":" << n
                    << ",\"value\":" << watch.first[index] << '}';
            }
            out << "],\"per_draw\":[";
            listed = 0;
            for (const u32 index : watch.per_draw) {
                if (listed++ >= 96) {
                    break;
                }
                out << (listed > 1 ? "," : "") << index * 4;
            }
            out << "]}";
        }
        out << "]}";
        first = false;
    }
    out << "]}\n";
    const auto temporary = dir / "diag-state.json.tmp";
    if (std::ofstream file{temporary, std::ios::trunc}) {
        file << out.str();
    }
    std::error_code error;
    std::filesystem::rename(temporary, dir / "diag-state.json", error);
}

bool Active() {
    static const bool active =
        CountersEnabled() || !DrawListDir().empty() || !AblateFile().empty();
    return active;
}

bool Ablates() {
    return !AblateFile().empty();
}

}

namespace VideoCore::Nx2Debug {
namespace {

struct State {
    std::mutex mutex;
    std::condition_variable changed;
    u64 next_ticket{1};
    std::deque<CaptureRequest> captures;
    std::unordered_map<u64, Consumer> active_captures;
    std::unordered_map<u64, CaptureResult> finished;
    std::deque<GpuReadRequest> gpu_reads;
    std::unordered_map<u64, Consumer> active_reads;
    std::unordered_map<u64, GpuReadResult> gpu_read_results;
    std::deque<AstcFusionRequest> astc_fusion;
    std::array<u32, 2> registered{};
    ConsumerResolver resolver{};
    std::vector<u64> rejected;
    u64 reject_generation{};
    u64 applied_generation{};
    bool reject_pending{};
    bool unrejected{};
    bool open{};
    u32 sessions{};
};

State state;
std::atomic<bool> pending{};
std::atomic<bool> any_rejected{};
std::atomic<u64> unreject_epoch{};

size_t Index(Consumer consumer) {
    return consumer == Consumer::Nvn ? 1 : 0;
}

const char* ConsumerName(Consumer consumer) {
    return consumer == Consumer::Nvn ? "NVN (VTX-HLE)" : "emulated GPU";
}

void UpdatePending() {
    pending.store(!state.captures.empty() || !state.gpu_reads.empty() || state.reject_pending ||
                      !state.astc_fusion.empty(),
                  std::memory_order_relaxed);
}

std::optional<Consumer> RouteLocked() {
    const Consumer preferred =
        state.resolver ? state.resolver()
                       : Core::NvnHle::HleRunning() ? Consumer::Nvn : Consumer::EmulatedGpu;
    if (state.registered[Index(preferred)] != 0) {
        return preferred;
    }
    const Consumer other = preferred == Consumer::Nvn ? Consumer::EmulatedGpu : Consumer::Nvn;
    if (state.registered[Index(other)] != 0) {
        return other;
    }
    return std::nullopt;
}

std::string SubmitErrorLocked() {
    if (!state.open) {
        return "the debug session is closed";
    }
    if (!RouteLocked()) {
        return "no Vulkan renderer is running to service the request";
    }
    return {};
}

void ClearRequestsLocked() {
    state.captures.clear();
    state.active_captures.clear();
    state.finished.clear();
    state.gpu_reads.clear();
    state.active_reads.clear();
    state.gpu_read_results.clear();
    state.astc_fusion.clear();
    state.reject_pending = false;
    state.unrejected = false;
}

}

void BeginSession() {
    std::scoped_lock lock{state.mutex};
    if (state.sessions++ == 0) {
        ClearRequestsLocked();
        state.rejected.clear();
        state.applied_generation = state.reject_generation;
    }
    state.open = true;
    any_rejected.store(!state.rejected.empty(), std::memory_order_relaxed);
    UpdatePending();
}

void EndSession() {
    {
        std::scoped_lock lock{state.mutex};
        if (state.sessions == 0) {
            return;
        }
        if (--state.sessions != 0) {
            return;
        }
        state.open = false;
        ClearRequestsLocked();
        UpdatePending();
    }
    state.changed.notify_all();
}

void SetConsumerResolver(ConsumerResolver resolver) {
    std::scoped_lock lock{state.mutex};
    state.resolver = resolver;
}

void RegisterConsumer(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    ++state.registered[Index(consumer)];
}

void UnregisterConsumer(Consumer consumer) {
    {
        std::scoped_lock lock{state.mutex};
        u32& count = state.registered[Index(consumer)];
        if (count != 0) {
            --count;
        }
        if (count != 0) {
            return;
        }
        const std::string error = std::string{"the "} + ConsumerName(consumer) +
                                  " renderer stopped before the request finished";
        for (auto it = state.active_captures.begin(); it != state.active_captures.end();) {
            if (it->second == consumer) {
                state.finished.insert_or_assign(it->first,
                                                CaptureResult{.error = error, .consumer = consumer});
                it = state.active_captures.erase(it);
            } else {
                ++it;
            }
        }
        for (auto it = state.active_reads.begin(); it != state.active_reads.end();) {
            if (it->second == consumer) {
                GpuReadResult result{};
                result.error = error;
                result.consumer = consumer;
                state.gpu_read_results.insert_or_assign(it->first, std::move(result));
                it = state.active_reads.erase(it);
            } else {
                ++it;
            }
        }
    }
    state.changed.notify_all();
}

std::optional<Consumer> RoutedConsumer() {
    std::scoped_lock lock{state.mutex};
    return RouteLocked();
}

bool ConsumerRegistered(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    return state.registered[Index(consumer)] != 0;
}

bool HasRequests() noexcept {
    return pending.load(std::memory_order_relaxed);
}

std::future<AstcFusionResult> RequestAstcFusion(std::optional<bool> enable) {
    std::scoped_lock lock{state.mutex};
    AstcFusionRequest request{enable, {}};
    auto result = request.result.get_future();
    if (state.open) {
        state.astc_fusion.push_back(std::move(request));
        UpdatePending();
    }
    return result;
}

std::optional<AstcFusionRequest> TakeAstcFusion() {
    std::scoped_lock lock{state.mutex};
    if (state.astc_fusion.empty()) {
        return std::nullopt;
    }
    auto request = std::move(state.astc_fusion.front());
    state.astc_fusion.pop_front();
    UpdatePending();
    return request;
}

Submission RequestCapture(CaptureRequest request) {
    std::scoped_lock lock{state.mutex};
    if (std::string error = SubmitErrorLocked(); !error.empty()) {
        return {.error = std::move(error)};
    }
    if (!state.captures.empty() || !state.active_captures.empty()) {
        return {.error = "another capture is in progress"};
    }
    request.ticket = state.next_ticket++;
    const u64 ticket = request.ticket;
    state.captures.push_back(std::move(request));
    UpdatePending();
    return {.ticket = ticket};
}

void CancelCapture(u64 ticket) {
    std::scoped_lock lock{state.mutex};
    std::erase_if(state.captures,
                  [ticket](const CaptureRequest& request) { return request.ticket == ticket; });
    state.active_captures.erase(ticket);
    state.finished.erase(ticket);
    UpdatePending();
}

std::optional<CaptureResult> WaitCapture(u64 ticket, std::chrono::milliseconds timeout) {
    std::unique_lock lock{state.mutex};
    state.changed.wait_for(lock, timeout,
                           [ticket] { return !state.open || state.finished.contains(ticket); });
    const auto it = state.finished.find(ticket);
    if (!state.open || it == state.finished.end()) {
        return std::nullopt;
    }
    CaptureResult result = std::move(it->second);
    state.finished.erase(it);
    return result;
}

std::optional<CaptureRequest> TakeCapture(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    if (!state.open || state.captures.empty() || RouteLocked() != consumer) {
        return std::nullopt;
    }
    CaptureRequest request = std::move(state.captures.front());
    state.captures.pop_front();
    state.active_captures.insert_or_assign(request.ticket, consumer);
    UpdatePending();
    return request;
}

bool CaptureLive(u64 ticket) {
    std::scoped_lock lock{state.mutex};
    return state.open && state.active_captures.contains(ticket);
}

void FinishCapture(u64 ticket, CaptureResult result) {
    {
        std::scoped_lock lock{state.mutex};
        const auto it = state.active_captures.find(ticket);
        if (!state.open || it == state.active_captures.end()) {
            return;
        }
        result.consumer = it->second;
        state.active_captures.erase(it);
        state.finished.insert_or_assign(ticket, std::move(result));
    }
    state.changed.notify_all();
}

Submission RequestGpuRead(GpuReadRequest request) {
    std::scoped_lock lock{state.mutex};
    if (std::string error = SubmitErrorLocked(); !error.empty()) {
        return {.error = std::move(error)};
    }
    request.ticket = state.next_ticket++;
    state.gpu_reads.push_back(request);
    UpdatePending();
    return {.ticket = request.ticket};
}

void CancelGpuRead(u64 ticket) {
    std::scoped_lock lock{state.mutex};
    std::erase_if(state.gpu_reads,
                  [ticket](const GpuReadRequest& request) { return request.ticket == ticket; });
    state.active_reads.erase(ticket);
    state.gpu_read_results.erase(ticket);
    UpdatePending();
}

std::optional<GpuReadResult> WaitGpuRead(u64 ticket, std::chrono::milliseconds timeout) {
    std::unique_lock lock{state.mutex};
    state.changed.wait_for(lock, timeout, [ticket] {
        return !state.open || state.gpu_read_results.contains(ticket);
    });
    const auto it = state.gpu_read_results.find(ticket);
    if (!state.open || it == state.gpu_read_results.end()) {
        return std::nullopt;
    }
    GpuReadResult result = std::move(it->second);
    state.gpu_read_results.erase(it);
    return result;
}

std::optional<GpuReadRequest> TakeGpuRead(Consumer consumer) {
    std::scoped_lock lock{state.mutex};
    if (!state.open || state.gpu_reads.empty() || RouteLocked() != consumer) {
        return std::nullopt;
    }
    const GpuReadRequest request = state.gpu_reads.front();
    state.gpu_reads.pop_front();
    state.active_reads.insert_or_assign(request.ticket, consumer);
    UpdatePending();
    return request;
}

void FinishGpuRead(u64 ticket, GpuReadResult result) {
    {
        std::scoped_lock lock{state.mutex};
        const auto it = state.active_reads.find(ticket);
        if (!state.open || it == state.active_reads.end()) {
            return;
        }
        result.consumer = it->second;
        state.active_reads.erase(it);
        state.gpu_read_results.insert_or_assign(ticket, std::move(result));
    }
    state.changed.notify_all();
}

u64 SetRejected(std::span<const u64> hashes, bool rejected) {
    std::scoped_lock lock{state.mutex};
    bool changed = false;
    for (const u64 hash : hashes) {
        const auto it = std::ranges::find(state.rejected, hash);
        if (rejected && it == state.rejected.end()) {
            state.rejected.push_back(hash);
            changed = true;
        } else if (!rejected && it != state.rejected.end()) {
            state.rejected.erase(it);
            state.unrejected = true;
            changed = true;
        }
    }
    any_rejected.store(!state.rejected.empty(), std::memory_order_relaxed);
    if (changed) {
        ++state.reject_generation;
        state.reject_pending = true;
        UpdatePending();
    }
    return state.reject_generation;
}

std::vector<u64> RejectedHashes() {
    std::scoped_lock lock{state.mutex};
    return state.rejected;
}

bool IsRejected(u64 hash) {
    if (!any_rejected.load(std::memory_order_relaxed)) {
        return false;
    }
    std::scoped_lock lock{state.mutex};
    return std::ranges::find(state.rejected, hash) != state.rejected.end();
}

bool AnyRejected() noexcept {
    return any_rejected.load(std::memory_order_relaxed);
}

std::optional<RejectChange> TakeRejectChange() {
    std::scoped_lock lock{state.mutex};
    if (!state.reject_pending) {
        return std::nullopt;
    }
    const RejectChange change{.generation = state.reject_generation,
                              .unrejected = state.unrejected};
    state.reject_pending = false;
    state.unrejected = false;
    UpdatePending();
    return change;
}

void NoteRejectApplied(u64 generation) {
    {
        std::scoped_lock lock{state.mutex};
        state.applied_generation = (std::max)(state.applied_generation, generation);
    }
    state.changed.notify_all();
}

void NoteUnrejectApplied() {
    unreject_epoch.fetch_add(1, std::memory_order_release);
}

u64 UnrejectEpoch() noexcept {
    return unreject_epoch.load(std::memory_order_acquire);
}

bool WaitRejectApplied(u64 generation, std::chrono::milliseconds timeout) {
    std::unique_lock lock{state.mutex};
    return state.changed.wait_for(lock, timeout, [generation] {
        return !state.open || state.applied_generation >= generation;
    }) && state.applied_generation >= generation;
}

}

namespace Tegra {

std::atomic<bool> g_nx2_ampere{false};
std::atomic<bool> g_nx2_compute_mapping_sized{false};
std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenPageBits)) / 64> g_nx2_gpu_written_pages{};
std::atomic<u64> g_nx2_gpu_written_generation{1};
std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenRegionBits)) / 64>
    g_nx2_gpu_written_regions{};
std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenPageBits)) / 64> g_nx2_command_list_pages{};
std::atomic<bool> g_nx2_has_command_list_pages{false};
std::array<std::atomic<u64>, Nx2WriterShaderBits / 64> g_nx2_graphics_writer_shaders{};
std::atomic<bool> g_nx2_has_graphics_writer_shaders{false};
std::atomic<u64> g_nx2_code_epoch{1};
std::array<std::atomic<u64>, (u64{1} << (36 - Nx2WrittenPageBits)) / 64> g_nx2_proven_code_pages{};
std::atomic<bool> g_nx2_has_proven_code{false};
std::array<std::atomic<u32>, Nx2AsyncReportSlots> g_nx2_async_reports_issued{};
std::array<std::atomic<u32>, Nx2AsyncReportSlots> g_nx2_async_reports_completed{};
std::array<std::atomic<u64>, Nx2MaxSemaphoreRegions> g_nx2_semaphore_regions{};
std::array<std::array<std::atomic<u64>, 0x1000 / 4 / 64>, Nx2MaxSemaphoreRegions>
    g_nx2_semaphore_direct{};
std::recursive_mutex g_nx2_sparse_backing_mutex;
Nx2SparseBackingHandler g_nx2_sparse_backing;
std::atomic<u64> g_nx2_sparse_low{~u64{0}};
std::atomic<u64> g_nx2_sparse_high{0};
std::mutex g_nx2_sparse_state_mutex;
std::map<u64, Nx2SparseRegionState> g_nx2_sparse_state;

void Nx2MarkGpuWritten(u64 device_address, u64 size) {
    if (size == 0) {
        return;
    }
    bool added = false;
    {
        const u64 last_region =
            std::min<u64>((device_address + size - 1) >> Nx2WrittenRegionBits,
                          g_nx2_gpu_written_regions.size() * 64 - 1);
        for (u64 region = device_address >> Nx2WrittenRegionBits; region <= last_region; ++region) {
            auto& word = g_nx2_gpu_written_regions[region / 64];
            const u64 bit = u64{1} << (region % 64);
            if ((word.load(std::memory_order_relaxed) & bit) == 0) {
                if ((word.fetch_or(bit, std::memory_order_relaxed) & bit) == 0) {
                    added = true;
                }
            }
        }
    }
    const u64 last = std::min<u64>((device_address + size - 1) >> Nx2WrittenPageBits,
                                   g_nx2_gpu_written_pages.size() * 64 - 1);
    for (u64 page = device_address >> Nx2WrittenPageBits; page <= last;) {
        const u64 first_bit = page % 64;
        const u64 bits = std::min<u64>(64 - first_bit, last - page + 1);
        const u64 mask = (bits == 64 ? ~u64{0} : (u64{1} << bits) - 1) << first_bit;
        auto& word = g_nx2_gpu_written_pages[page / 64];
        if ((word.load(std::memory_order_relaxed) & mask) != mask) {
            if ((word.fetch_or(mask, std::memory_order_relaxed) & mask) != mask) {
                added = true;
            }
        }
        page += bits;
    }
    if (added) {
        g_nx2_gpu_written_generation.fetch_add(1, std::memory_order_release);
    }
}

void Nx2MarkProvenCode(u64 device_address, u64 size) {
    if (size == 0) {
        return;
    }
    const u64 last = std::min<u64>((device_address + size - 1) >> Nx2WrittenPageBits,
                                   g_nx2_proven_code_pages.size() * 64 - 1);
    for (u64 page = device_address >> Nx2WrittenPageBits; page <= last; ++page) {
        auto& word = g_nx2_proven_code_pages[page / 64];
        const u64 bit = u64{1} << (page % 64);
        if ((word.load(std::memory_order_relaxed) & bit) == 0) {
            word.fetch_or(bit, std::memory_order_release);
        }
    }
    g_nx2_has_proven_code.store(true, std::memory_order_release);
}

Nx2NonWriterSet& Nx2NonWriters() {
    static Nx2NonWriterSet set;
    return set;
}

bool Nx2IsNonWriterDraw(const Nx2DrawPrograms& programs, u64 epoch) {
    auto& set = Nx2NonWriters();
    std::scoped_lock lock{set.mutex};
    const auto it = set.proofs.find(programs);
    return it != set.proofs.end() && it->second == epoch;
}

void Nx2InsertNonWriterDraw(const Nx2DrawPrograms& programs, u64 epoch) {
    auto& set = Nx2NonWriters();
    {
        std::scoped_lock lock{set.mutex};
        set.proofs.insert_or_assign(programs, epoch);
    }
    set.version.fetch_add(1, std::memory_order_release);
}

void Nx2ClearGpuWrittenPages() {
    for (auto& word : g_nx2_gpu_written_pages) {
        word.store(0, std::memory_order_relaxed);
    }
    for (auto& word : g_nx2_command_list_pages) {
        word.store(0, std::memory_order_relaxed);
    }
    g_nx2_has_command_list_pages.store(false, std::memory_order_relaxed);
    g_nx2_gpu_written_generation.fetch_add(1, std::memory_order_release);
    for (auto& word : g_nx2_graphics_writer_shaders) {
        word.store(0, std::memory_order_relaxed);
    }
    g_nx2_has_graphics_writer_shaders.store(false, std::memory_order_relaxed);
    Nx2BumpCodeEpoch();
    {
        auto& set = Nx2NonWriters();
        std::scoped_lock lock{set.mutex};
        set.proofs.clear();
    }
}

void Nx2ClearAsyncReports() {
    for (auto& count : g_nx2_async_reports_issued) {
        count.store(0, std::memory_order_relaxed);
    }
    for (auto& count : g_nx2_async_reports_completed) {
        count.store(0, std::memory_order_relaxed);
    }
}

void Nx2ClearSemaphoreDirect(size_t region) {
    for (auto& bits : g_nx2_semaphore_direct[region]) {
        bits.store(0, std::memory_order_relaxed);
    }
}

void Nx2AddSemaphoreRegion(u64 start) {
    for (auto& region : g_nx2_semaphore_regions) {
        if (region.load() == start) {
            return;
        }
    }
    for (size_t i = 0; i < g_nx2_semaphore_regions.size(); ++i) {
        if (g_nx2_semaphore_regions[i].load() != 0) {
            continue;
        }
        Nx2ClearSemaphoreDirect(i);
        u64 expected = 0;
        if (g_nx2_semaphore_regions[i].compare_exchange_strong(expected, start)) {
            return;
        }
    }
}

void Nx2SnapshotSemaphores(std::vector<u64>& starts, std::vector<u64>& direct) {
    starts.clear();
    direct.clear();
    for (size_t i = 0; i < g_nx2_semaphore_regions.size(); ++i) {
        starts.push_back(g_nx2_semaphore_regions[i].load());
        for (const auto& bits : g_nx2_semaphore_direct[i]) {
            direct.push_back(bits.load(std::memory_order_relaxed));
        }
    }
}

bool Nx2RestoreSemaphores(const std::vector<u64>& starts, const std::vector<u64>& direct) {
    constexpr size_t words = std::tuple_size_v<decltype(g_nx2_semaphore_direct)::value_type>;
    if (starts.size() != g_nx2_semaphore_regions.size() || direct.size() != starts.size() * words) {
        return false;
    }
    for (size_t i = 0; i < starts.size(); ++i) {
        for (size_t w = 0; w < words; ++w) {
            g_nx2_semaphore_direct[i][w].store(direct[i * words + w], std::memory_order_relaxed);
        }
        g_nx2_semaphore_regions[i].store(starts[i]);
    }
    return true;
}

void Nx2RemoveSemaphoreRegion(u64 start) {
    for (auto& region : g_nx2_semaphore_regions) {
        u64 expected = start;
        region.compare_exchange_strong(expected, 0);
    }
}

void Nx2ClearSemaphoreRegions() {
    for (size_t i = 0; i < g_nx2_semaphore_regions.size(); ++i) {
        g_nx2_semaphore_regions[i].store(0);
        Nx2ClearSemaphoreDirect(i);
    }
}

bool Nx2NoteSemaphoreRelease(u64 address, u64 size) {
    for (size_t i = 0; i < g_nx2_semaphore_regions.size(); ++i) {
        const u64 start = g_nx2_semaphore_regions[i].load(std::memory_order_relaxed);
        if (start == 0 || address + size <= start || address >= start + 0x1000) {
            continue;
        }
        const u64 first = (std::max)(address, start) - start;
        const u64 end = (std::min)(address + size, start + 0x1000) - start;
        bool marked = false;
        for (u64 word = first / 4; word < (end + 3) / 4; ++word) {
            const u64 bit = u64{1} << (word % 64);
            auto& bits = g_nx2_semaphore_direct[i][word / 64];
            if ((bits.load(std::memory_order_relaxed) & bit) == 0) {
                marked |= (bits.fetch_or(bit, std::memory_order_relaxed) & bit) == 0;
            }
        }
        return marked;
    }
    return false;
}

void Nx2SetSparseBacking(Nx2SparseBackingHandler handler) {
    std::scoped_lock lk{g_nx2_sparse_backing_mutex};
    g_nx2_sparse_backing = std::move(handler);
    g_nx2_sparse_low.store(~u64{0});
    g_nx2_sparse_high.store(0);
}

void Nx2AddSparseSpan(u64 gpu_address, u64 size) {
    u64 low = g_nx2_sparse_low.load();
    while (gpu_address < low && !g_nx2_sparse_low.compare_exchange_weak(low, gpu_address)) {
    }
    u64 high = g_nx2_sparse_high.load();
    while (gpu_address + size > high &&
           !g_nx2_sparse_high.compare_exchange_weak(high, gpu_address + size)) {
    }
}

void Nx2SparseRegionCreated(u64 gpu_address, u64 size, u64 block_size) {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    g_nx2_sparse_state[gpu_address] = {
        size, block_size, std::vector<bool>((size + block_size - 1) / block_size), {}};
}

void Nx2SparseRegionTiled(u64 gpu_address, u64 size, u64 block_size) {
    Nx2AddSparseSpan(gpu_address, size);
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    if (!g_nx2_sparse_state.contains(gpu_address)) {
        g_nx2_sparse_state[gpu_address] = {
            size, block_size, std::vector<bool>((size + block_size - 1) / block_size), {}};
    }
}

void Nx2SparseRegionDestroyed(u64 gpu_address) {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    g_nx2_sparse_state.erase(gpu_address);
}

Nx2SparseSnapshot Nx2SnapshotSparse() {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    return {g_nx2_sparse_low.load(), g_nx2_sparse_high.load(), g_nx2_sparse_state};
}

void Nx2RestoreSparse(Nx2SparseSnapshot snapshot) {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    g_nx2_sparse_low.store(snapshot.low);
    g_nx2_sparse_high.store(snapshot.high);
    g_nx2_sparse_state = std::move(snapshot.regions);
}

void Nx2ClearSparseRegions() {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    g_nx2_sparse_state.clear();
}

void Nx2SparseBlockWritten(u64 region_address, u64 block) {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    if (const auto it = g_nx2_sparse_state.find(region_address); it != g_nx2_sparse_state.end()) {
        it->second.written[block] = true;
    }
}

bool Nx2SparseBlockIsWritten(u64 region_address, u64 block) {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    const auto it = g_nx2_sparse_state.find(region_address);
    return it == g_nx2_sparse_state.end() || block >= it->second.written.size() ||
           it->second.written[block];
}

void Nx2SparseTilesMapped(u64 region_address, u64 offset, u64 size, bool mapped) {
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    const auto it = g_nx2_sparse_state.find(region_address);
    if (it == g_nx2_sparse_state.end() || size == 0) {
        return;
    }
    auto& region = it->second;
    if (region.mapped.empty()) {
        region.mapped.resize((region.size + Nx2SparseTileSize - 1) / Nx2SparseTileSize);
    }
    const u64 last = (std::min)((offset + size - 1) / Nx2SparseTileSize, u64{region.mapped.size() - 1});
    for (u64 tile = offset / Nx2SparseTileSize; tile <= last; ++tile) {
        region.mapped[tile] = mapped;
    }
}

std::vector<std::pair<u64, u64>> Nx2SparseDataRanges(u64 gpu_address, u64 size) {
    std::vector<std::pair<u64, u64>> ranges;
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    auto it = g_nx2_sparse_state.upper_bound(gpu_address);
    if (it == g_nx2_sparse_state.begin()) {
        return ranges;
    }
    --it;
    const auto& [start, region] = *it;
    if (size == 0 || gpu_address + size > start + region.size) {
        return ranges;
    }
    const bool by_tile = !region.mapped.empty();
    const u64 unit = by_tile ? Nx2SparseTileSize : region.block_size;
    const std::vector<bool>& present = by_tile ? region.mapped : region.written;
    const u64 begin = gpu_address - start;
    const u64 end = begin + size;
    for (u64 index = begin / unit; index * unit < end && index < present.size(); ++index) {
        if (!present[index]) {
            continue;
        }
        const u64 run_begin = (std::max)(index * unit, begin) - begin;
        const u64 run_end = (std::min)((index + 1) * unit, end) - begin;
        if (!ranges.empty() && ranges.back().first + ranges.back().second == run_begin) {
            ranges.back().second += run_end - run_begin;
        } else {
            ranges.emplace_back(run_begin, run_end - run_begin);
        }
    }
    return ranges;
}

bool Nx2InSparseRegionUnion(u64 gpu_address, u64 size) {
    if (size == 0 || gpu_address + size <= g_nx2_sparse_low.load(std::memory_order_relaxed) ||
        gpu_address >= g_nx2_sparse_high.load(std::memory_order_relaxed)) {
        return false;
    }
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    auto it = g_nx2_sparse_state.upper_bound(gpu_address);
    if (it == g_nx2_sparse_state.begin()) {
        return false;
    }
    --it;
    u64 current = gpu_address;
    const u64 end = gpu_address + size;
    while (current < end) {
        if (it == g_nx2_sparse_state.end()) {
            return false;
        }
        const u64 region_end = it->first + it->second.size;
        if (current < it->first || current >= region_end) {
            return false;
        }
        current = region_end;
        ++it;
    }
    return true;
}

bool Nx2InSparseRegion(u64 gpu_address, u64 size) {
    if (size == 0 || gpu_address + size <= g_nx2_sparse_low.load(std::memory_order_relaxed) ||
        gpu_address >= g_nx2_sparse_high.load(std::memory_order_relaxed)) {
        return false;
    }
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    auto it = g_nx2_sparse_state.upper_bound(gpu_address);
    if (it == g_nx2_sparse_state.begin()) {
        return false;
    }
    --it;
    return gpu_address + size <= it->first + it->second.size;
}

void Nx2SparseMarkWritten(u64 gpu_address, u64 size) {
    if (size == 0 || gpu_address + size <= g_nx2_sparse_low.load(std::memory_order_relaxed) ||
        gpu_address >= g_nx2_sparse_high.load(std::memory_order_relaxed)) {
        return;
    }
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    for (auto& [start, region] : g_nx2_sparse_state) {
        const u64 end = start + region.size;
        if (gpu_address >= end || gpu_address + size <= start) {
            continue;
        }
        const u64 first = ((std::max)(gpu_address, start) - start) / region.block_size;
        const u64 last = ((std::min)(gpu_address + size, end) - 1 - start) / region.block_size;
        for (u64 block = first; block <= last; ++block) {
            region.written[block] = true;
        }
    }
}

bool Nx2SparseUnwritten(u64 gpu_address, u64 size) {
    if (size == 0 || gpu_address + size <= g_nx2_sparse_low.load(std::memory_order_relaxed) ||
        gpu_address >= g_nx2_sparse_high.load(std::memory_order_relaxed)) {
        return false;
    }
    std::scoped_lock lk{g_nx2_sparse_state_mutex};
    auto it = g_nx2_sparse_state.upper_bound(gpu_address);
    if (it == g_nx2_sparse_state.begin()) {
        return false;
    }
    --it;
    const auto& [start, region] = *it;
    if (gpu_address + size > start + region.size) {
        return false;
    }
    const u64 last = (gpu_address + size - 1 - start) / region.block_size;
    for (u64 block = (gpu_address - start) / region.block_size; block <= last; ++block) {
        if (region.written[block]) {
            return false;
        }
    }
    return true;
}

u64 Nx2SemaphoreMirror(u64 address, u64 size) {
    for (size_t i = 0; i < g_nx2_semaphore_regions.size(); ++i) {
        const u64 start = g_nx2_semaphore_regions[i].load(std::memory_order_relaxed);
        if (start == 0 || address < start + 0x1000 || address >= start + 0x2000) {
            continue;
        }
        const u64 first = address - start - 0x1000;
        const u64 end = (std::min<u64>)(first + size, 0x1000);
        for (u64 word = first / 4; word < (end + 3) / 4; ++word) {
            if ((g_nx2_semaphore_direct[i][word / 64].load(std::memory_order_relaxed) >>
                 (word % 64)) &
                1) {
                return 0;
            }
        }
        return address - 0x1000;
    }
    return 0;
}

namespace Nx2PendingWake {

Common::Event wake_event;
std::atomic<bool> front_sleeping{};
std::atomic<u32> wake_reasons{};
std::atomic<u64> push_seq{};
std::atomic<u64> latch_seq{};
std::atomic<s64> last_latch_ns{};
std::atomic<u64> verify_unmet{};
bool verify_resume{};

bool On() {
    static const bool on = VideoCommon::Nx2Perf::On(VideoCommon::Nx2Perf::Opt::PendingWake);
    return on;
}

}

Nx2SemaphoreWaiters& Nx2SemaphoreWaiters::Get() {
    static Nx2SemaphoreWaiters waiters;
    return waiters;
}

bool Nx2SemaphoreWaiters::Add(const void* owner, u64 device_address, u32 value, u32 operation,
                              bool latched) {
    std::scoped_lock lk{mutex};
    Slot* free_slot = nullptr;
    for (Slot& slot : waiters) {
        const void* const current = slot.owner.load(std::memory_order_acquire);
        if (current == owner) {
            slot.owner.store(nullptr, std::memory_order_release);
            count.fetch_sub(1, std::memory_order_acq_rel);
        }
        if ((current == nullptr || current == owner) && free_slot == nullptr) {
            free_slot = &slot;
        }
    }
    if (free_slot == nullptr) {
        return false;
    }
    free_slot->address = device_address;
    free_slot->value = value;
    free_slot->operation = operation;
    free_slot->latched.store(latched, std::memory_order_relaxed);
    free_slot->owner.store(owner, std::memory_order_release);
    count.fetch_add(1, std::memory_order_release);
    return true;
}

void Nx2SemaphoreWaiters::Remove(const void* owner) {
    if (count.load(std::memory_order_acquire) == 0) {
        return;
    }
    std::scoped_lock lk{mutex};
    for (Slot& slot : waiters) {
        if (slot.owner.load(std::memory_order_acquire) == owner) {
            slot.owner.store(nullptr, std::memory_order_release);
            count.fetch_sub(1, std::memory_order_acq_rel);
        }
    }
}

void Nx2SemaphoreWaiters::OnWrite(u64 device_address, u32 value) {
    Note(device_address, value, Event::Written);
    if (count.load(std::memory_order_acquire) == 0) {
        return;
    }
    bool latched = false;
    {
        std::scoped_lock lk{mutex};
        for (Slot& slot : waiters) {
            if (slot.owner.load(std::memory_order_relaxed) != nullptr &&
                slot.address == device_address &&
                !slot.latched.load(std::memory_order_relaxed) && Matches(slot, value)) {
                slot.latched.store(true, std::memory_order_release);
                latched = true;
            }
        }
    }
    if (latched && Nx2PendingWake::On()) {
        Nx2PendingWake::last_latch_ns.store(Nx2PendingWake::NowNs(), std::memory_order_relaxed);
        Nx2PendingWake::Wake(Nx2PendingWake::latch_seq, Nx2PendingWake::ByLatch);
    }
}

}
