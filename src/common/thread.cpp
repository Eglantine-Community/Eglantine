// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later
// Ported from https://github.com/zortos293/Lichii/pull/1016 and https://github.com/zortos293/Lichii/pull/1733

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: 2013 Dolphin Emulator Project
// SPDX-FileCopyrightText: 2014 Citra Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <cstring>
#include <limits>
#include <mutex>
#include <optional>
#include <set>
#include <string>
#include <thread>
#include <vector>

#include "common/adpf.h"
#include "common/core_pinning.h"
#include "common/error.h"
#include "common/event_wait.h"
#include "common/logging.h"
#include "common/assert.h"
#include "common/scope_exit.h"
#include "common/settings.h"
#include "common/thread.h"
#include "common/thread_reservation.h"
#ifdef __APPLE__
#include <mach/mach.h>
#elif defined(__HAIKU__)
#include <kernel/OS.h>
#elif defined(_WIN32)
#include <windows.h>
#include "common/string_util.h"
#include "common/windows/cpu_layout.h"
#include "common/windows/timer_resolution.h"
#else
#if defined(__FreeBSD__)
#include <sys/cpuset.h>
#include <sys/_cpuset.h>
#include <pthread_np.h>
#define cpu_set_t cpuset_t
#elif defined(__DragonFly__) || defined(__OpenBSD__) || defined(__Bitrig__)
#include <pthread_np.h>
#endif
#include <pthread.h>
#include <sched.h>
#endif

#ifndef _WIN32
#include <unistd.h>
#endif

#ifdef __linux__
#include <sys/resource.h>
#include <algorithm>
#include <cerrno>
#include <charconv>
#include <dirent.h>
#include <fstream>
#include <sys/syscall.h>

namespace {
constexpr int NICE_AUDIO = -16;
constexpr int NICE_URGENT_DISPLAY = -8;
constexpr int NICE_DISPLAY = -4;
constexpr int NICE_DEFAULT = 0;
constexpr int NICE_BACKGROUND = 10;

int LowestAllowedNice() {
    static const int lowest = [] {
        rlimit limit{};
        if (getrlimit(RLIMIT_NICE, &limit) != 0) {
            return 0;
        }
        if (limit.rlim_cur >= 40) {
            return -20;
        }
        return 20 - static_cast<int>(limit.rlim_cur);
    }();
    return lowest;
}

int NiceValueForPriority(Common::ThreadPriority priority) {
    const int wanted = [priority] {
        switch (priority) {
        case Common::ThreadPriority::Low: return NICE_BACKGROUND;
        case Common::ThreadPriority::Normal: return NICE_DEFAULT;
        case Common::ThreadPriority::High: return NICE_DISPLAY;
        case Common::ThreadPriority::VeryHigh: return NICE_URGENT_DISPLAY;
        case Common::ThreadPriority::Critical: return NICE_AUDIO;
        default: return NICE_DEFAULT;
        }
    }();
    return (std::max)(wanted, (std::min)(NICE_DEFAULT, LowestAllowedNice()));
}
}
#endif

#ifdef __ANDROID__
#include <sys/utsname.h>
#include <atomic>
#include <cerrno>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <mutex>
#include <vector>

namespace {
constexpr size_t ANDROID_MINIMUM_PERFORMANCE_CORES = 4;

constexpr s64 ANDROID_PERFORMANCE_CAPACITY_PERCENT = 50;

constexpr std::chrono::nanoseconds ANDROID_POLICY_POLL_INTERVAL = std::chrono::milliseconds{500};

enum class CoreGroup {
    Unrestricted,
    Performance,
    Efficiency,
};

struct ThreadPolicy {
    pid_t tid;
    CoreGroup group;
    s32 nice_value;
    bool has_nice;
};

struct CoreInfo {
    s64 weight;
    u64 midr;
    s32 cpu;
};

struct CpuTopologyState {
    std::mutex topology_mutex;
    cpu_set_t allowed{};
    cpu_set_t performance{};
    cpu_set_t efficiency{};
    bool separated = false;
    bool initialized = false;

    pid_t canary_tid = 0;
    cpu_set_t canary_mask{};
    bool canary_valid = false;

    std::atomic<s64> next_poll_ns{0};

    std::mutex policy_mutex;
    std::vector<ThreadPolicy> policies;
};

CpuTopologyState& State() {
    static CpuTopologyState* const state = new CpuTopologyState();
    return *state;
}

struct PolicyRegistration {
    ~PolicyRegistration() {
        const pid_t tid = gettid();
        ::Common::ADPF::RemoveCurrentThread();
        CpuTopologyState& state = State();
        std::scoped_lock lock{state.policy_mutex};
        std::erase_if(state.policies,
                      [tid](const ThreadPolicy& policy) { return policy.tid == tid; });
    }
};

thread_local PolicyRegistration t_policy_registration;

s32 PossibleCpuCount() {
    std::ifstream file("/sys/devices/system/cpu/possible");
    std::string list;
    if (file && std::getline(file, list) && !list.empty()) {
        s64 highest = -1;
        const char* cursor = list.c_str();
        while (*cursor != '\0') {
            char* end = nullptr;
            const s64 value = std::strtol(cursor, &end, 10);
            if (end == cursor) {
                break;
            }
            highest = (std::max)(highest, value);
            cursor = end;
            while (*cursor == '-' || *cursor == ',') {
                ++cursor;
            }
        }
        if (highest >= 0) {
            return static_cast<s32>((std::min<s64>)(highest + 1, CPU_SETSIZE));
        }
    }
    const s64 configured = sysconf(_SC_NPROCESSORS_CONF);
    if (configured > 0) {
        return static_cast<s32>((std::min<s64>)(configured, CPU_SETSIZE));
    }
    return static_cast<s32>((std::min<s64>)(std::thread::hardware_concurrency(), CPU_SETSIZE));
}

s64 ReadCpuScalar(s32 cpu, const char* node) {
    s64 value = 0;
    std::ifstream file("/sys/devices/system/cpu/cpu" + std::to_string(cpu) + "/" + node);
    if (!file || !(file >> value) || value <= 0) {
        return 0;
    }
    return value;
}

u64 ReadCpuMidr(s32 cpu) {
    u64 midr = 0;
    std::ifstream file("/sys/devices/system/cpu/cpu" + std::to_string(cpu) +
                       "/regs/identification/midr_el1");
    if (!file || !(file >> std::hex >> midr)) {
        return 0;
    }
    return midr;
}

std::vector<CoreInfo> CollectCores(const cpu_set_t& allowed, s32 total, const char* node,
                                   bool require_all) {
    std::vector<CoreInfo> cores;
    for (s32 cpu = 0; cpu < total; ++cpu) {
        if (!CPU_ISSET(cpu, &allowed)) {
            continue;
        }
        const s64 weight = ReadCpuScalar(cpu, node);
        if (weight <= 0) {
            if (require_all) {
                return {};
            }
            LOG_WARNING(Common, "Could not read {} for CPU {}, treating it as an efficiency core",
                        node, cpu);
            continue;
        }
        cores.push_back(CoreInfo{weight, ReadCpuMidr(cpu), cpu});
    }
    return cores;
}

bool WeightsAreUniform(const std::vector<CoreInfo>& cores) {
    return std::all_of(cores.begin(), cores.end(),
                       [&](const CoreInfo& core) { return core.weight == cores.front().weight; });
}

bool MidrsAreDistinct(const std::vector<CoreInfo>& cores) {
    return std::none_of(cores.begin(), cores.end(),
                        [](const CoreInfo& core) { return core.midr == 0; }) &&
           std::any_of(cores.begin(), cores.end(),
                       [&](const CoreInfo& core) { return core.midr != cores.front().midr; });
}

void ComputeTopologyLocked(CpuTopologyState& state) {
    state.initialized = true;
    state.separated = false;
    CPU_ZERO(&state.allowed);
    CPU_ZERO(&state.performance);
    CPU_ZERO(&state.efficiency);

    if (sched_getaffinity(getpid(), sizeof(state.allowed), &state.allowed) != 0) {
        LOG_WARNING(Common, "Could not query process CPU affinity: {}",
                    ::Common::GetLastErrorMsg());
        return;
    }

    const s32 total = PossibleCpuCount();
    auto cores = CollectCores(state.allowed, total, "cpu_capacity", true);
    if (cores.empty() || (WeightsAreUniform(cores) && MidrsAreDistinct(cores))) {
        auto by_frequency = CollectCores(state.allowed, total, "cpufreq/cpuinfo_max_freq", false);
        if (!by_frequency.empty()) {
            cores = std::move(by_frequency);
        }
    }
    if (cores.empty()) {
        LOG_WARNING(Common, "Could not determine CPU topology, thread placement is disabled");
        return;
    }

    if (WeightsAreUniform(cores)) {
        if (MidrsAreDistinct(cores)) {
            LOG_WARNING(Common, "CPU clusters differ but rank identically, thread placement is "
                                "disabled");
        } else {
            LOG_INFO(Common, "CPU cores are symmetric, thread placement is disabled");
        }
        return;
    }

    std::sort(cores.begin(), cores.end(), [](const CoreInfo& lhs, const CoreInfo& rhs) {
        if (lhs.weight != rhs.weight) {
            return lhs.weight > rhs.weight;
        }
        return lhs.cpu < rhs.cpu;
    });

    const s64 fastest = cores.front().weight;
    size_t taken = 0;
    for (const auto& core : cores) {
        const bool fast_enough =
            core.weight * 100 >= fastest * ANDROID_PERFORMANCE_CAPACITY_PERCENT;
        if (!fast_enough && taken >= ANDROID_MINIMUM_PERFORMANCE_CORES) {
            break;
        }
        CPU_SET(core.cpu, &state.performance);
        ++taken;
    }
    if (taken == 0) {
        return;
    }

    for (s32 cpu = 0; cpu < total; ++cpu) {
        if (CPU_ISSET(cpu, &state.allowed) && !CPU_ISSET(cpu, &state.performance)) {
            CPU_SET(cpu, &state.efficiency);
        }
    }

    state.separated = CPU_COUNT(&state.efficiency) > 0;
    LOG_INFO(Common, "CPU topology: {} performance cores, {} efficiency cores, separation {}",
             CPU_COUNT(&state.performance), CPU_COUNT(&state.efficiency),
             state.separated ? "enabled" : "unavailable");
}

void EnsureTopologyLocked(CpuTopologyState& state) {
    if (!state.initialized) {
        ComputeTopologyLocked(state);
    }
}

void RefreshTopologyLocked(CpuTopologyState& state) {
    if (!state.initialized) {
        ComputeTopologyLocked(state);
        return;
    }
    cpu_set_t current;
    CPU_ZERO(&current);
    if (sched_getaffinity(getpid(), sizeof(current), &current) != 0) {
        return;
    }
    if (std::memcmp(&current, &state.allowed, sizeof(current)) != 0) {
        ComputeTopologyLocked(state);
    }
}

bool ApplyCoreGroupLocked(CpuTopologyState& state, pid_t tid, CoreGroup group,
                          bool* gone = nullptr) {
    const bool restrict_group = group != CoreGroup::Unrestricted && state.separated;
    const cpu_set_t* mask = &state.allowed;
    if (restrict_group) {
        mask = group == CoreGroup::Performance ? &state.performance : &state.efficiency;
    }
    if (CPU_COUNT(mask) == 0) {
        return false;
    }
    if (sched_setaffinity(tid, sizeof(*mask), mask) != 0) {
        if (gone != nullptr && errno == ESRCH) {
            *gone = true;
            return false;
        }
        LOG_WARNING(Common, "Could not restrict thread {} to its core group: {}", tid,
                    ::Common::GetLastErrorMsg());
        return false;
    }
    return true;
}

bool KernelPreservesRequestedAffinity() {
    utsname info{};
    if (uname(&info) != 0) {
        return false;
    }
    s32 major = 0;
    s32 minor = 0;
    if (std::sscanf(info.release, "%d.%d", &major, &minor) != 2) {
        return false;
    }
    return major > 6 || (major == 6 && minor >= 2);
}

void SnapshotCanaryLocked(CpuTopologyState& state) {
    state.canary_valid = false;
    if (!state.separated) {
        return;
    }
    for (const auto& policy : state.policies) {
        if (policy.group == CoreGroup::Unrestricted) {
            continue;
        }
        cpu_set_t mask;
        CPU_ZERO(&mask);
        if (sched_getaffinity(policy.tid, sizeof(mask), &mask) != 0) {
            continue;
        }
        state.canary_tid = policy.tid;
        state.canary_mask = mask;
        state.canary_valid = true;
        return;
    }
}

bool DueForPoll(CpuTopologyState& state) {
    const auto now = std::chrono::steady_clock::now().time_since_epoch();
    const s64 now_ns = std::chrono::duration_cast<std::chrono::nanoseconds>(now).count();
    s64 next = state.next_poll_ns.load(std::memory_order_relaxed);
    if (now_ns < next) {
        return false;
    }
    return state.next_poll_ns.compare_exchange_strong(
        next, now_ns + ANDROID_POLICY_POLL_INTERVAL.count(), std::memory_order_relaxed);
}

ThreadPolicy& AcquirePolicyLocked(CpuTopologyState& state, pid_t tid) {
    for (auto& policy : state.policies) {
        if (policy.tid == tid) {
            return policy;
        }
    }
    return state.policies.emplace_back(ThreadPolicy{tid, CoreGroup::Unrestricted, 0, false});
}

void SetCurrentThreadCoreGroup(CoreGroup group) {
    const pid_t tid = gettid();
    (void)&t_policy_registration;

    CoreGroup effective = group;
    if (tid == getpid() && group != CoreGroup::Unrestricted) {
        LOG_WARNING(Common, "Refusing to place the main thread: the CPU topology is read from it");
        effective = CoreGroup::Unrestricted;
    }

    CpuTopologyState& state = State();
    std::scoped_lock topology_lock{state.topology_mutex};
    EnsureTopologyLocked(state);
    ApplyCoreGroupLocked(state, tid, effective);

    std::scoped_lock policy_lock{state.policy_mutex};
    AcquirePolicyLocked(state, tid).group = effective;
    if (!state.canary_valid) {
        SnapshotCanaryLocked(state);
    }
}

void RememberCurrentThreadNice(pid_t tid, s32 nice_value) {
    (void)&t_policy_registration;
    CpuTopologyState& state = State();
    std::scoped_lock lock{state.policy_mutex};
    ThreadPolicy& policy = AcquirePolicyLocked(state, tid);
    policy.nice_value = nice_value;
    policy.has_nice = true;
}
}
#endif

#include "common/cpu_features.h"
#ifdef ARCHITECTURE_x86_64
#ifdef _MSC_VER
#include <intrin.h>
#else
#include <x86intrin.h>
#endif
#include "common/x64/rdtsc.h"
#endif

#ifdef _WIN32
namespace {
struct WindowsCpuSets {
    std::vector<Common::LogicalProcessor> processors;
    std::vector<ULONG> performance;
    std::vector<ULONG> efficiency;
    std::vector<ULONG> replay;
    std::vector<ULONG> shared;
    bool hybrid = false;
};

const WindowsCpuSets& CpuSets() {
    static const WindowsCpuSets sets = [] {
        WindowsCpuSets result;
        if (const char* text = std::getenv("EDEN_HYBRID_CORES");
            text != nullptr && std::strtol(text, nullptr, 10) == 0) {
            LOG_INFO(Common, "Hybrid core placement off (EDEN_HYBRID_CORES=0)");
            return result;
        }
        using PFN_GetSystemCpuSetInformation = BOOL(WINAPI*)(PSYSTEM_CPU_SET_INFORMATION, ULONG,
                                                             PULONG, HANDLE, ULONG);
        const HMODULE kernel32 = GetModuleHandleW(L"kernel32.dll");
        const auto get = reinterpret_cast<PFN_GetSystemCpuSetInformation>(
            reinterpret_cast<void*>(GetProcAddress(kernel32, "GetSystemCpuSetInformation")));
        if (get == nullptr) {
            return result;
        }
        ULONG length = 0;
        get(nullptr, 0, &length, GetCurrentProcess(), 0);
        if (length == 0) {
            return result;
        }
        std::vector<u8> buffer(length);
        if (!get(reinterpret_cast<PSYSTEM_CPU_SET_INFORMATION>(buffer.data()), length, &length,
                 GetCurrentProcess(), 0)) {
            return result;
        }
        u8 best = 0;
        for (ULONG offset = 0; offset + sizeof(SYSTEM_CPU_SET_INFORMATION) <= length;) {
            const auto* info =
                reinterpret_cast<const SYSTEM_CPU_SET_INFORMATION*>(buffer.data() + offset);
            if (info->Size == 0) {
                break;
            }
            if (info->Type == CpuSetInformation) {
                const u32 core =
                    (static_cast<u32>(info->CpuSet.Group) << 8) | info->CpuSet.CoreIndex;
                const u32 cache_domain = (static_cast<u32>(info->CpuSet.Group) << 8) |
                                         info->CpuSet.LastLevelCacheIndex;
                result.processors.push_back({static_cast<u32>(info->CpuSet.Id), core,
                                             static_cast<u8>(info->CpuSet.EfficiencyClass),
                                             cache_domain});
                best = (std::max)(best, static_cast<u8>(info->CpuSet.EfficiencyClass));
            }
            offset += info->Size;
        }
        std::set<u32> performance_cores;
        for (const Common::LogicalProcessor& processor : result.processors) {
            if (processor.efficiency_class == best) {
                performance_cores.insert(processor.core);
            }
        }
        const bool reservable = performance_cores.size() >= 6;
        const u32 last_core = performance_cores.empty() ? 0 : *performance_cores.rbegin();
        for (const Common::LogicalProcessor& processor : result.processors) {
            if (processor.efficiency_class != best) {
                result.efficiency.push_back(processor.id);
                continue;
            }
            result.performance.push_back(processor.id);
            if (reservable) {
                (processor.core == last_core ? result.replay : result.shared)
                    .push_back(processor.id);
            }
        }
        result.hybrid = !result.efficiency.empty() && result.performance.size() >= 2;
        if (result.hybrid) {
            LOG_INFO(Common,
                     "Hybrid CPU: {} performance and {} efficiency logical processors, "
                     "time-critical threads stay on the performance cores",
                     result.performance.size(), result.efficiency.size());
        }
        return result;
    }();
    return sets;
}

void SelectThreadCpuSets(HANDLE thread, const std::vector<ULONG>& ids) {
    using PFN_SetThreadSelectedCpuSets = BOOL(WINAPI*)(HANDLE, const ULONG*, ULONG);
    static const auto set = reinterpret_cast<PFN_SetThreadSelectedCpuSets>(reinterpret_cast<void*>(
        GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "SetThreadSelectedCpuSets")));
    if (set == nullptr) {
        return;
    }
    if (!set(thread, ids.empty() ? nullptr : ids.data(),
             static_cast<ULONG>(ids.size()))) {
        LOG_WARNING(Common, "SetThreadSelectedCpuSets failed: {}", Common::GetLastErrorMsg());
    }
}

void KeepOtherThreadsOffReplayCore(bool reserve) {
    static bool applied = false;
    if (!reserve && !applied) {
        return;
    }
    using PFN_SetProcessDefaultCpuSets = BOOL(WINAPI*)(HANDLE, const ULONG*, ULONG);
    static const auto set = reinterpret_cast<PFN_SetProcessDefaultCpuSets>(reinterpret_cast<void*>(
        GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "SetProcessDefaultCpuSets")));
    if (set == nullptr) {
        return;
    }
    std::vector<ULONG> ids;
    if (reserve) {
        ids = CpuSets().shared;
        ids.insert(ids.end(), CpuSets().efficiency.begin(), CpuSets().efficiency.end());
    }
    if (!set(GetCurrentProcess(), ids.empty() ? nullptr : ids.data(),
             static_cast<ULONG>(ids.size()))) {
        LOG_WARNING(Common, "SetProcessDefaultCpuSets failed: {}", Common::GetLastErrorMsg());
        return;
    }
    applied = reserve;
    LOG_INFO(Common, "Threads without a placement {} the replay core",
             reserve ? "stay off" : "may use");
}

struct PerformanceThreads {
    std::mutex mutex;
    std::vector<std::pair<DWORD, HANDLE>> threads;
    bool reserved = false;

    void RemoveLocked(DWORD tid) {
        std::erase_if(threads, [tid](const auto& entry) {
            if (entry.first != tid) {
                return false;
            }
            CloseHandle(entry.second);
            return true;
        });
    }
};

PerformanceThreads& GetPerformanceThreads() {
    static PerformanceThreads* const state = new PerformanceThreads();
    return *state;
}

struct PerformanceThreadRegistration {
    ~PerformanceThreadRegistration() {
        PerformanceThreads& state = GetPerformanceThreads();
        std::scoped_lock lock{state.mutex};
        state.RemoveLocked(GetCurrentThreadId());
    }
};

thread_local PerformanceThreadRegistration t_performance_thread;

void SelectCurrentThreadCpuSets(const std::vector<ULONG>& ids, bool performance = false) {
    PerformanceThreads& state = GetPerformanceThreads();
    std::scoped_lock lock{state.mutex};
    state.RemoveLocked(GetCurrentThreadId());
    if (performance) {
        (void)&t_performance_thread;
        HANDLE handle = nullptr;
        if (DuplicateHandle(GetCurrentProcess(), GetCurrentThread(), GetCurrentProcess(), &handle,
                            THREAD_SET_LIMITED_INFORMATION | THREAD_QUERY_LIMITED_INFORMATION,
                            FALSE, 0)) {
            state.threads.emplace_back(GetCurrentThreadId(), handle);
        }
    }
    SelectThreadCpuSets(GetCurrentThread(),
                        performance && state.reserved ? CpuSets().shared : ids);
}
}
#endif

#if defined(__linux__) && !defined(__ANDROID__)
namespace {

cpu_set_t ReadCpuList(const char* path) {
    cpu_set_t set;
    CPU_ZERO(&set);
    std::ifstream file{path};
    std::string list;
    if (!(file >> list)) {
        return set;
    }
    for (const u32 cpu : Common::ParseCpuList(list)) {
        if (cpu < CPU_SETSIZE) {
            CPU_SET(static_cast<int>(cpu), &set);
        }
    }
    return set;
}

std::vector<Common::LogicalProcessor> LinuxProcessors() {
    std::vector<Common::LogicalProcessor> processors;
    cpu_set_t allowed;
    CPU_ZERO(&allowed);
    if (sched_getaffinity(0, sizeof(allowed), &allowed) != 0) {
        return processors;
    }

    const cpu_set_t efficiency = ReadCpuList("/sys/devices/cpu_atom/cpus");
    const auto read = [](int cpu, const char* node) -> std::optional<u32> {
        std::ifstream file{"/sys/devices/system/cpu/cpu" + std::to_string(cpu) + "/" + node};
        u32 value{};
        if (file >> value) {
            return value;
        }
        return std::nullopt;
    };
    for (int cpu = 0; cpu < CPU_SETSIZE; ++cpu) {
        if (!CPU_ISSET(cpu, &allowed)) {
            continue;
        }
        const auto core = read(cpu, "topology/core_id");
        const auto package = read(cpu, "topology/physical_package_id");
        if (!core || !package) {
            return {};
        }

        const u32 capacity =
            read(cpu, "cpu_capacity").value_or(CPU_ISSET(cpu, &efficiency) ? 512U : 1024U);
        processors.push_back({static_cast<u32>(cpu), (*package << 16) | *core,
                              static_cast<u8>((std::min)(capacity, 1024U) >> 3)});
    }
    return processors;
}

void SetCurrentThreadAffinity(const std::vector<u32>& cpus) {
    cpu_set_t set;
    CPU_ZERO(&set);
    for (const u32 cpu : cpus) {
        CPU_SET(cpu, &set);
    }
    if (const int error = pthread_setaffinity_np(pthread_self(), sizeof(set), &set); error != 0) {
        LOG_WARNING(Common, "pthread_setaffinity_np failed: {}", std::strerror(error));
    }
}

const Common::GpuThreadPinning& LinuxPinningPlan() {
    static const Common::GpuThreadPinning plan = [] {
        const char* const render_follower = std::getenv("EDEN_NX2_RENDER_FOLLOWER");
        const bool render_thread = render_follower != nullptr && render_follower[0] == '1';
        Common::GpuThreadPinning result =
            Common::PlanGpuThreadPinning(LinuxProcessors(), render_thread);
        if (result.back_core_reserved) {
            LOG_INFO(Common,
                     "GPU thread pinning: {} cores with SMT; while a GPU back thread runs, it "
                     "gets a physical core of its own and every other thread the other {} "
                     "logical processors",
                     result.performance_cores, result.guest.size());
        } else if (result.front.empty()) {
            LOG_WARNING(Common,
                        "GPU thread pinning skipped: {} physical performance cores, needs {}",
                        result.performance_cores, Common::MinCoresForGpuThreadPinning);
        } else if (result.render_core_dedicated) {
            LOG_INFO(Common,
                     "GPU thread pinning: front, back, and render on a physical core each, guest "
                     "cores on the other {} performance cores ({} logical processors)",
                     result.domain_cores - 3, result.guest.size());
        } else {
            LOG_INFO(Common,
                     "GPU thread pinning: front and back on a physical core each, guest cores on "
                     "the other {} performance cores ({} logical processors)",
                     result.domain_cores - 2, result.guest.size());
        }
        return result;
    }();
    return plan;
}

thread_local int t_list_errno = 0;

bool ForEachProcessThread(void (*visit)(void*, int), void* context) {
    DIR* const dir = opendir("/proc/self/task");
    if (dir == nullptr) {
        t_list_errno = errno;
        return false;
    }

    SCOPE_EXIT {
        closedir(dir);
    };
    bool ok = true;
    for (;;) {
        errno = 0;
        const dirent* const entry = readdir(dir);
        if (entry == nullptr) {
            t_list_errno = errno;
            ok = errno == 0;
            break;
        }
        const char* const name = entry->d_name;
        const char* const end = name + std::strlen(name);
        pid_t tid{};
        if (const auto [ptr, ec] = std::from_chars(name, end, tid);
            ec == std::errc{} && ptr == end) {
            visit(context, tid);
        }
    }
    return ok;
}

const char* ListFailure() noexcept {
    return t_list_errno != 0 ? std::strerror(t_list_errno) : "the lister gave no reason";
}

Common::detail::AffinityWrite WriteMask(const Common::detail::ThreadAccess& access, pid_t tid,
                                        const cpu_set_t& mask) {
    return access.write(access.context, tid, &mask, sizeof(mask));
}

Common::detail::ThreadOwnership OwnerOf(const Common::detail::ThreadAccess& access, pid_t tid) {
    return access.owner(access.context, tid);
}

enum class Narrowed {
    Changed,

    Unchanged,

    Failed,
};

Narrowed NarrowThread(const Common::detail::ThreadAccess& access, pid_t tid, const cpu_set_t& mask,
                      const cpu_set_t& reserved, cpu_set_t& result) {
    result = mask;
    cpu_set_t narrowed;
    CPU_ZERO(&narrowed);
    for (int cpu = 0; cpu < CPU_SETSIZE; ++cpu) {
        if (CPU_ISSET(cpu, &mask) && !CPU_ISSET(cpu, &reserved)) {
            CPU_SET(cpu, &narrowed);
        }
    }
    if (CPU_COUNT(&narrowed) == 0 || CPU_EQUAL(&narrowed, &mask)) {
        return Narrowed::Unchanged;
    }
    switch (WriteMask(access, tid, narrowed)) {
    case Common::detail::AffinityWrite::Set:
        result = narrowed;
        return Narrowed::Changed;
    case Common::detail::AffinityWrite::Exited:
        return Narrowed::Unchanged;
    case Common::detail::AffinityWrite::Failed:
        break;
    }
    return Narrowed::Failed;
}

struct ThreadRecord {
    pid_t tid;
    cpu_set_t taken;

    bool pending = false;

    bool late = false;
};

struct CpuReservation {
    std::mutex mutex;
    bool active{};
    cpu_set_t reserved{};

    cpu_set_t caller{};

    std::vector<ThreadRecord> saved;

    std::vector<ThreadRecord> pending;
};

CpuReservation& Reservation() {
    static CpuReservation reservation;
    return reservation;
}
}
#endif

namespace Common {

#ifdef _WIN32
namespace {

struct Win32CacheTopology {
    DWORD_PTR process_mask = 0;
    DWORD_PTR performance_mask = 0;
    DWORD_PTR efficiency_mask = 0;
    bool asymmetric = false;
};

const Win32CacheTopology& GetWin32CacheTopology() {
    static const Win32CacheTopology topology = [] {
        Win32CacheTopology result{};
        DWORD_PTR system_mask = 0;
        if (!GetProcessAffinityMask(GetCurrentProcess(), &result.process_mask, &system_mask) ||
            result.process_mask == 0) {
            return result;
        }
        DWORD length = 0;
        GetLogicalProcessorInformationEx(RelationCache, nullptr, &length);
        if (length == 0) {
            return result;
        }
        std::vector<u8> buffer(length);
        auto* info = reinterpret_cast<SYSTEM_LOGICAL_PROCESSOR_INFORMATION_EX*>(buffer.data());
        if (!GetLogicalProcessorInformationEx(RelationCache, info, &length)) {
            return result;
        }
        DWORD max_l3_size = 0;
        DWORD min_l3_size = (std::numeric_limits<DWORD>::max)();
        struct L3Domain {
            DWORD size;
            DWORD_PTR mask;
        };
        std::vector<L3Domain> domains;
        for (DWORD offset = 0; offset < length;) {
            const auto* entry =
                reinterpret_cast<const SYSTEM_LOGICAL_PROCESSOR_INFORMATION_EX*>(buffer.data() + offset);
            if (entry->Size == 0) {
                break;
            }
            if (entry->Relationship == RelationCache && entry->Cache.Level == 3 &&
                (entry->Cache.Type == CacheUnified || entry->Cache.Type == CacheData)) {
                DWORD_PTR domain_mask = 0;
                const WORD group_count = entry->Cache.GroupCount > 0 ? entry->Cache.GroupCount : 1;
                for (WORD g = 0; g < group_count; ++g) {
                    if (entry->Cache.GroupMasks[g].Group == 0) {
                        domain_mask |= entry->Cache.GroupMasks[g].Mask & result.process_mask;
                    }
                }
                if (domain_mask != 0 && entry->Cache.CacheSize > 0) {
                    max_l3_size = (std::max)(max_l3_size, entry->Cache.CacheSize);
                    min_l3_size = (std::min)(min_l3_size, entry->Cache.CacheSize);
                    domains.push_back({entry->Cache.CacheSize, domain_mask});
                }
            }
            offset += entry->Size;
        }
        if (domains.size() >= 2 && max_l3_size > min_l3_size) {
            for (const auto& domain : domains) {
                if (domain.size == max_l3_size) {
                    result.performance_mask |= domain.mask;
                } else {
                    result.efficiency_mask |= domain.mask;
                }
            }
            result.efficiency_mask &= ~result.performance_mask;
            result.asymmetric = result.performance_mask != 0 && result.efficiency_mask != 0;
            if (result.asymmetric) {
                LOG_INFO(Common,
                         "Detected asymmetric L3 cache ({} MiB vs {} MiB): 3D V-Cache mask={:#x}, "
                         "secondary CCD mask={:#x}",
                         max_l3_size >> 20, min_l3_size >> 20, result.performance_mask,
                         result.efficiency_mask);
            }
        }
        return result;
    }();
    return topology;
}

bool IsVCachePinningEnabled() {
    static const int env_override = [] {
        if (const char* env = std::getenv("EDEN_NX2_VCACHE")) {
            return env[0] == '0' ? 0 : 1;
        }
        return -1;
    }();
    if (env_override >= 0) {
        return env_override != 0;
    }
    return Settings::values.prefer_3d_vcache.GetValue();
}

enum class Win32CoreGroup {
    Unrestricted,
    Performance,
    Efficiency,
};

struct Win32ThreadPolicy {
    DWORD tid;
    HANDLE handle;
    Win32CoreGroup group;
};

struct Win32PolicyState {
    std::mutex mutex;
    std::vector<Win32ThreadPolicy> policies;
};

Win32PolicyState& GetWin32PolicyState() {
    static Win32PolicyState* const state = new Win32PolicyState();
    return *state;
}

DWORD_PTR MaskForWin32Group(const Win32CacheTopology& topology, Win32CoreGroup group,
                            bool vcache_enabled) {
    if (!vcache_enabled || group == Win32CoreGroup::Unrestricted) {
        return topology.process_mask;
    }
    return group == Win32CoreGroup::Performance ? topology.performance_mask
                                                : topology.efficiency_mask;
}

struct Win32PolicyRegistration {
    ~Win32PolicyRegistration() {
        const DWORD tid = GetCurrentThreadId();
        Win32PolicyState& state = GetWin32PolicyState();
        std::scoped_lock lock{state.mutex};
        for (auto it = state.policies.begin(); it != state.policies.end(); ++it) {
            if (it->tid == tid) {
                if (it->handle != nullptr) {
                    CloseHandle(it->handle);
                }
                state.policies.erase(it);
                break;
            }
        }
    }
};

thread_local Win32PolicyRegistration t_win32_policy_registration;

void SetCurrentThreadWin32Group(Win32CoreGroup group) {
    const auto& topology = GetWin32CacheTopology();
    if (!topology.asymmetric) {
        return;
    }
    (void)&t_win32_policy_registration;
    const DWORD tid = GetCurrentThreadId();
    SetThreadAffinityMask(GetCurrentThread(),
                          MaskForWin32Group(topology, group, IsVCachePinningEnabled()));

    Win32PolicyState& state = GetWin32PolicyState();
    std::scoped_lock lock{state.mutex};
    for (auto& policy : state.policies) {
        if (policy.tid == tid) {
            policy.group = group;
            return;
        }
    }
    HANDLE dup_handle = nullptr;
    if (DuplicateHandle(GetCurrentProcess(), GetCurrentThread(), GetCurrentProcess(), &dup_handle,
                        THREAD_SET_INFORMATION | THREAD_QUERY_INFORMATION, FALSE, 0)) {
        state.policies.push_back(Win32ThreadPolicy{tid, dup_handle, group});
    }
}

}
#elif defined(__linux__) && !defined(__ANDROID__)
namespace {

enum class LinuxCoreGroup {
    Unrestricted,
    Performance,
    Efficiency,
};

struct LinuxCacheTopology {
    cpu_set_t process_mask{};
    cpu_set_t performance_mask{};
    cpu_set_t efficiency_mask{};
    bool asymmetric = false;
};

u64 ReadLinuxL3CacheSize(s32 cpu) {
    std::ifstream file("/sys/devices/system/cpu/cpu" + std::to_string(cpu) + "/cache/index3/size");
    std::string text;
    if (!file || !(file >> text) || text.empty()) {
        return 0;
    }
    char* end = nullptr;
    u64 value = std::strtoull(text.c_str(), &end, 10);
    if (end != nullptr) {
        if (*end == 'K' || *end == 'k') {
            value <<= 10;
        } else if (*end == 'M' || *end == 'm') {
            value <<= 20;
        }
    }
    return value;
}

const LinuxCacheTopology& GetLinuxCacheTopology() {
    static const LinuxCacheTopology topology = [] {
        LinuxCacheTopology result{};
        CPU_ZERO(&result.process_mask);
        CPU_ZERO(&result.performance_mask);
        CPU_ZERO(&result.efficiency_mask);
        if (sched_getaffinity(0, sizeof(result.process_mask), &result.process_mask) != 0) {
            return result;
        }
        u64 max_l3 = 0;
        u64 min_l3 = (std::numeric_limits<u64>::max)();
        std::vector<std::pair<s32, u64>> cpu_l3;
        for (s32 cpu = 0; cpu < CPU_SETSIZE; ++cpu) {
            if (!CPU_ISSET(cpu, &result.process_mask)) {
                continue;
            }
            const u64 l3 = ReadLinuxL3CacheSize(cpu);
            if (l3 > 0) {
                max_l3 = (std::max)(max_l3, l3);
                min_l3 = (std::min)(min_l3, l3);
                cpu_l3.emplace_back(cpu, l3);
            }
        }
        if (cpu_l3.size() >= 2 && max_l3 > min_l3) {
            for (const auto& [cpu, l3] : cpu_l3) {
                if (l3 == max_l3) {
                    CPU_SET(cpu, &result.performance_mask);
                } else {
                    CPU_SET(cpu, &result.efficiency_mask);
                }
            }
            result.asymmetric =
                CPU_COUNT(&result.performance_mask) > 0 && CPU_COUNT(&result.efficiency_mask) > 0;
            if (result.asymmetric) {
                LOG_INFO(Common,
                         "Detected asymmetric L3 cache ({} MiB vs {} MiB): {} 3D V-Cache threads, "
                         "{} secondary threads",
                         max_l3 >> 20, min_l3 >> 20, CPU_COUNT(&result.performance_mask),
                         CPU_COUNT(&result.efficiency_mask));
            }
        }
        return result;
    }();
    return topology;
}

bool IsVCachePinningEnabled() {
    static const int env_override = [] {
        if (const char* env = std::getenv("EDEN_NX2_VCACHE")) {
            return env[0] == '0' ? 0 : 1;
        }
        return -1;
    }();
    if (env_override >= 0) {
        return env_override != 0;
    }
    return Settings::values.prefer_3d_vcache.GetValue();
}

struct LinuxThreadPolicy {
    pid_t tid;
    LinuxCoreGroup group;
};

struct LinuxPolicyState {
    std::mutex mutex;
    std::vector<LinuxThreadPolicy> policies;
};

LinuxPolicyState& GetLinuxPolicyState() {
    static LinuxPolicyState* const state = new LinuxPolicyState();
    return *state;
}

const cpu_set_t& MaskForLinuxGroup(const LinuxCacheTopology& topology, LinuxCoreGroup group,
                                   bool vcache_enabled) {
    if (!vcache_enabled || group == LinuxCoreGroup::Unrestricted) {
        return topology.process_mask;
    }
    return group == LinuxCoreGroup::Performance ? topology.performance_mask
                                                : topology.efficiency_mask;
}

struct LinuxPolicyRegistration {
    ~LinuxPolicyRegistration() {
        const pid_t tid = gettid();
        LinuxPolicyState& state = GetLinuxPolicyState();
        std::scoped_lock lock{state.mutex};
        std::erase_if(state.policies,
                      [tid](const LinuxThreadPolicy& policy) { return policy.tid == tid; });
    }
};

thread_local LinuxPolicyRegistration t_linux_policy_registration;

void SetCurrentThreadLinuxGroup(LinuxCoreGroup group) {
    const auto& topology = GetLinuxCacheTopology();
    if (!topology.asymmetric) {
        return;
    }
    (void)&t_linux_policy_registration;
    const pid_t tid = gettid();
    const auto& mask = MaskForLinuxGroup(topology, group, IsVCachePinningEnabled());
    sched_setaffinity(tid, sizeof(mask), &mask);

    LinuxPolicyState& state = GetLinuxPolicyState();
    std::scoped_lock lock{state.mutex};
    for (auto& policy : state.policies) {
        if (policy.tid == tid) {
            policy.group = group;
            return;
        }
    }
    state.policies.push_back(LinuxThreadPolicy{tid, group});
}

}
#endif

#ifdef _WIN32
RaisableThread::RaisableThread()
    : handle{OpenThread(THREAD_SET_INFORMATION | THREAD_QUERY_INFORMATION, FALSE,
                        GetCurrentThreadId())},
      previous{GetThreadPriority(GetCurrentThread())} {}

RaisableThread::~RaisableThread() {
    if (handle != nullptr) {
        CloseHandle(handle);
    }
}

void RaisableThread::Raise(ThreadPriority priority) {
    const int wanted = priority == ThreadPriority::High ? THREAD_PRIORITY_ABOVE_NORMAL
                                                        : THREAD_PRIORITY_NORMAL;
    if (handle != nullptr && previous < wanted) {
        SetThreadPriority(handle, wanted);
    }
}

void RaisableThread::Restore() {
    if (handle != nullptr) {
        SetThreadPriority(handle, previous);
    }
}
#else
RaisableThread::RaisableThread() = default;
RaisableThread::~RaisableThread() = default;
void RaisableThread::Raise(ThreadPriority) {}
void RaisableThread::Restore() {}
#endif

void SetCurrentThreadPriority(ThreadPriority new_priority) {
#ifdef _WIN32
    int windows_priority = [&]() {
        switch (new_priority) {
        case ThreadPriority::Low: return THREAD_PRIORITY_BELOW_NORMAL;
        case ThreadPriority::Normal: return THREAD_PRIORITY_NORMAL;
        case ThreadPriority::High: return THREAD_PRIORITY_ABOVE_NORMAL;
        case ThreadPriority::VeryHigh: return THREAD_PRIORITY_HIGHEST;
        case ThreadPriority::Critical: return THREAD_PRIORITY_TIME_CRITICAL;
        default: return THREAD_PRIORITY_NORMAL;
        }
    }();
    SetThreadPriority(GetCurrentThread(), windows_priority);
#elif defined(__HAIKU__)
    int priority = [&]() {
        switch (new_priority) {
        case ThreadPriority::Low: return B_LOW_PRIORITY;
        case ThreadPriority::Normal: return B_NORMAL_PRIORITY;
        case ThreadPriority::High: return B_DISPLAY_PRIORITY;
        case ThreadPriority::VeryHigh: return B_URGENT_DISPLAY_PRIORITY;
        case ThreadPriority::Critical: return B_URGENT_PRIORITY;
        default: return B_NORMAL_PRIORITY;
        }
    }();
    set_thread_priority(find_thread(NULL), priority);
#elif defined(__ANDROID__)
    const int nice_value = NiceValueForPriority(new_priority);
    const pid_t tid = gettid();
    if (setpriority(PRIO_PROCESS, static_cast<id_t>(tid), nice_value) != 0) {
        LOG_WARNING(Common, "Could not set thread nice value to {}: {}", nice_value,
                    GetLastErrorMsg());
        return;
    }
    RememberCurrentThreadNice(tid, nice_value);
#elif defined(__linux__)
    const int nice_value = NiceValueForPriority(new_priority);
    if (setpriority(PRIO_PROCESS, 0, nice_value) != 0) {
        LOG_DEBUG(Common, "Could not set thread nice value to {}: {}", nice_value,
                  GetLastErrorMsg());
    }
#else
    const s32 max_prio = sched_get_priority_max(SCHED_OTHER);
    const s32 min_prio = sched_get_priority_min(SCHED_OTHER);
    if (max_prio > min_prio) {
        const u32 level = (std::min)(static_cast<u32>(new_priority), 4U);
        sched_param params{};
        params.sched_priority =
            min_prio + static_cast<s32>(static_cast<u32>(max_prio - min_prio) * level) / 4;
        pthread_setschedparam(pthread_self(), SCHED_OTHER, &params);
    }
#endif
}

void SetCurrentThreadName(const char* name) {
#ifdef _WIN32
    using SetThreadDescriptionFn = HRESULT(WINAPI*)(HANDLE, PCWSTR);
    if (const auto set_description = reinterpret_cast<SetThreadDescriptionFn>(
            GetProcAddress(GetModuleHandleW(L"KernelBase.dll"), "SetThreadDescription"))) {
        set_description(GetCurrentThread(), UTF8ToUTF16W(name).c_str());
    }
#elif  defined(__APPLE__)
    pthread_setname_np(name);
#elif defined(__HAIKU__)
    rename_thread(find_thread(NULL), name);
#elif defined(__Bitrig__) || defined(__DragonFly__) || defined(__FreeBSD__) || defined(__OpenBSD__)
    pthread_set_name_np(pthread_self(), name);
#elif defined(__NetBSD__)
    pthread_setname_np(pthread_self(), "%s", (void*)name);
#elif defined(__linux__) || defined(__CYGWIN__) || defined(__sun__) || defined(__glibc__) || defined(__managarm__)
    int ret = pthread_setname_np(pthread_self(), name);
    if (ret == ERANGE) {
        char buf[16];
        size_t const len = std::min<size_t>(std::strlen(name), sizeof(buf) - 1);
        std::memcpy(buf, name, len);
        buf[len] = '\0';
        pthread_setname_np(pthread_self(), buf);
    }
#else
    pthread_setname_np(pthread_self(), name);
#endif
#ifdef _WIN32
    if (std::strcmp(name, "GPUBack") == 0) {
        Windows::StartNx2CpuLayout();
    }
#endif
}

void SetCurrentThreadToPerformanceCores() {
#if defined(__ANDROID__)
    if (ADPF::AddCurrentThread(ADPF::Session::Render)) {
        SetCurrentThreadCoreGroup(CoreGroup::Unrestricted);
        return;
    }
    SetCurrentThreadCoreGroup(CoreGroup::Performance);
#elif defined(_WIN32)
    SetCurrentThreadWin32Group(Win32CoreGroup::Performance);
    if (const WindowsCpuSets& sets = CpuSets(); sets.hybrid) {
        SelectCurrentThreadCpuSets(sets.performance, true);
    }
#elif defined(__linux__)
    SetCurrentThreadLinuxGroup(LinuxCoreGroup::Performance);
#endif
}

void PinCurrentThread(PinnedRole role) {
#ifdef _WIN32
    struct PinnedCpuSets {
        std::vector<ULONG> front;
        std::vector<ULONG> back;
        std::vector<ULONG> render;
        std::vector<ULONG> guest;
    };
    static const PinnedCpuSets pinned = [] {
        const char* const render_follower = std::getenv("EDEN_NX2_RENDER_FOLLOWER");
        const bool render_thread = render_follower != nullptr && render_follower[0] == '1';
        const GpuThreadPinning plan =
            PlanGpuThreadPinning(CpuSets().processors, render_thread);
        if (plan.back_core_reserved) {
            LOG_INFO(Common,
                     "GPU thread pinning ({}-core SMT plan): back on a physical core, front, "
                     "render, and guest on the other {} cores ({} logical processors)",
                     plan.performance_cores, plan.performance_cores - 1, plan.guest.size());
            return PinnedCpuSets{{plan.front.begin(), plan.front.end()},
                                 {plan.back.begin(), plan.back.end()},
                                 {plan.render.begin(), plan.render.end()},
                                 {plan.guest.begin(), plan.guest.end()}};
        }
        if (plan.front.empty()) {
            LOG_WARNING(Common,
                        "GPU thread pinning skipped: {} physical performance cores, needs {}",
                        plan.performance_cores, MinCoresForGpuThreadPinning);
            return PinnedCpuSets{};
        }
        const std::size_t dedicated_gpu_cores = plan.render_core_dedicated ? 3 : 2;
        if (plan.single_cache_domain) {
            LOG_INFO(Common,
                     "GPU thread pinning (single L3 domain: {} of {} performance cores): {} on a "
                     "physical core each, guest and GPU workers on the other {} cores "
                     "({} logical processors)",
                     plan.domain_cores, plan.performance_cores,
                     plan.render_core_dedicated ? "front, back, and render" : "front and back",
                     plan.domain_cores - dedicated_gpu_cores, plan.guest.size());
        } else {
            LOG_INFO(Common,
                     "GPU thread pinning: {} on a physical core each, guest cores on "
                     "the other {} performance cores ({} logical processors)",
                     plan.render_core_dedicated ? "front, back, and render" : "front and back",
                     plan.performance_cores - dedicated_gpu_cores, plan.guest.size());
        }
        return PinnedCpuSets{{plan.front.begin(), plan.front.end()},
                             {plan.back.begin(), plan.back.end()},
                             {plan.render.begin(), plan.render.end()},
                             {plan.guest.begin(), plan.guest.end()}};
    }();
    const std::vector<ULONG>& ids = role == PinnedRole::GpuFront   ? pinned.front
                                    : role == PinnedRole::GpuBack  ? pinned.back
                                    : role == PinnedRole::GpuRender ? pinned.render
                                                                    : pinned.guest;
    if (!ids.empty()) {
        SetCurrentThreadWin32Group(Win32CoreGroup::Unrestricted);
        SelectCurrentThreadCpuSets(ids);
    }
#elif defined(__linux__) && !defined(__ANDROID__)
    const GpuThreadPinning& plan = LinuxPinningPlan();
    if (plan.back_core_reserved && role != PinnedRole::GpuBack) {
        return;
    }
    const std::vector<u32>& cpus = role == PinnedRole::GpuFront    ? plan.front
                                   : role == PinnedRole::GpuBack   ? plan.back
                                   : role == PinnedRole::GpuRender ? plan.render
                                                                   : plan.guest;
    if (!cpus.empty()) {
        SetCurrentThreadAffinity(cpus);
        const pid_t tid = gettid();
        LinuxPolicyState& state = GetLinuxPolicyState();
        std::scoped_lock lock{state.mutex};
        std::erase_if(state.policies,
                      [tid](const LinuxThreadPolicy& policy) { return policy.tid == tid; });
    }
#else
    (void)role;
    [[maybe_unused]] static const bool logged = [] {
        LOG_INFO(Common, "GPU thread pinning is only supported on Windows and Linux");
        return true;
    }();
#endif
}

#if defined(__linux__) && !defined(__ANDROID__)
namespace {

constexpr int ListAttempts = 3;

template <typename Visit>
bool ListOnce(const detail::ThreadAccess& access, const Visit& visit) {
    t_list_errno = 0;
    return access.list(
        access.context, [](void* p, int tid) { (*static_cast<const Visit*>(p))(tid); },
        const_cast<void*>(static_cast<const void*>(&visit)));
}

detail::AffinityRead ReadMask(const detail::ThreadAccess& access, pid_t tid, cpu_set_t& mask) {
    return access.read(access.context, tid, &mask, sizeof(mask));
}

bool RestoreOne(const CpuReservation& reservation, const detail::ThreadAccess& access, pid_t tid,
                const cpu_set_t* taken, cpu_set_t& used, bool& classified) noexcept {
    used = taken != nullptr ? *taken : reservation.reserved;
    classified = taken != nullptr;
    switch (OwnerOf(access, tid)) {
    case detail::ThreadOwnership::Own:
        break;
    case detail::ThreadOwnership::Gone:
        return true;
    case detail::ThreadOwnership::Unknown:
        return false;
    }
    cpu_set_t current;
    switch (ReadMask(access, tid, current)) {
    case detail::AffinityRead::Read:
        break;
    case detail::AffinityRead::Exited:
        return true;
    case detail::AffinityRead::Failed:
        return false;
    }
    if (taken == nullptr) {
        cpu_set_t inside;
        CPU_AND(&inside, &current, &reservation.reserved);
        if (CPU_EQUAL(&inside, &current)) {
            used = reservation.caller;
        }
        classified = true;
    }
    for (int attempt = 0; attempt < 2; ++attempt) {
        if (attempt != 0) {
            switch (ReadMask(access, tid, current)) {
            case detail::AffinityRead::Read:
                break;
            case detail::AffinityRead::Exited:
                return true;
            case detail::AffinityRead::Failed:
                return false;
            }
        }
        const cpu_set_t target = detail::RestoredMask(current, used);
        if (CPU_EQUAL(&target, &current)) {
            return true;
        }
        switch (WriteMask(access, tid, target)) {
        case detail::AffinityWrite::Set:
        case detail::AffinityWrite::Exited:
            return true;
        case detail::AffinityWrite::Failed:
            break;
        }
    }
    return false;
}

size_t RestoreEntries(const CpuReservation& reservation, const detail::ThreadAccess& access,
                      std::vector<ThreadRecord>& entries) noexcept {
    size_t pending = 0;
    for (ThreadRecord& entry : entries) {
        entry.pending = false;
        if (CPU_COUNT(&entry.taken) == 0) {
            continue;
        }
        cpu_set_t used;
        bool classified = false;
        entry.pending = !RestoreOne(reservation, access, entry.tid,
                                    entry.late ? nullptr : &entry.taken, used, classified);
        if (entry.pending && entry.late && classified) {

            entry.taken = used;
            entry.late = false;
        }
        pending += entry.pending ? 1 : 0;
    }
    return pending;
}

void KeepPending(CpuReservation& reservation) noexcept {
    std::erase_if(reservation.saved, [](const ThreadRecord& entry) { return !entry.pending; });
    if (reservation.pending.empty()) {
        reservation.pending.swap(reservation.saved);
    } else if (!reservation.saved.empty()) {
        reservation.pending.insert(reservation.pending.end(), reservation.saved.begin(),
                                   reservation.saved.end());
    }
    reservation.saved.clear();
}

bool RetryPending(CpuReservation& reservation, const detail::ThreadAccess& access) noexcept {
    if (reservation.pending.empty()) {
        return true;
    }
    const size_t left = RestoreEntries(reservation, access, reservation.pending);
    std::erase_if(reservation.pending, [](const ThreadRecord& entry) { return !entry.pending; });
    if (left != 0) {
        LOG_WARNING(Common,
                            "{} thread(s) narrowed by a CPU reservation still could not get their "
                            "masks back",
                            left);
    }
    return left == 0;
}

void RestoreReservation(CpuReservation& reservation, const detail::ThreadAccess& access) noexcept {
    const size_t pending = RestoreEntries(reservation, access, reservation.saved);
    size_t late_pending = 0;

    std::vector<pid_t> kept_now;

    const auto visit = [&](int tid) {
        if (std::ranges::binary_search(reservation.saved, tid, {}, &ThreadRecord::tid)) {
            return;
        }
        cpu_set_t used;
        bool classified = false;
        if (RestoreOne(reservation, access, tid, nullptr, used, classified)) {
            const size_t removed =
                std::erase_if(reservation.pending,
                              [tid](const ThreadRecord& entry) { return entry.tid == tid; });
            if (removed != 0 && std::ranges::find(kept_now, tid) != kept_now.end()) {
                std::erase(kept_now, tid);
                --late_pending;
            }
            return;
        }
        if (std::ranges::find(reservation.pending, tid, &ThreadRecord::tid) !=
            reservation.pending.end()) {
            return;
        }
        ++late_pending;
        kept_now.push_back(tid);
        reservation.pending.push_back(ThreadRecord{tid, used, true, !classified});
    };
    bool listed = false;
    for (int attempt = 0; attempt < ListAttempts && !listed; ++attempt) {
        listed = ListOnce(access, visit);
    }
    if (!listed) {
        LOG_WARNING(Common,
                    "Could not list the threads to restore the reserved CPUs ({}): "
                    "threads created during the reservation may keep a narrowed mask",
                    ListFailure());
    }
    if (pending + late_pending != 0) {
        LOG_WARNING(Common,
                    "{} thread(s) could not get their masks back after the CPU reservation: "
                    "kept, and tried again by the next release or reservation (which reserves "
                    "nothing until then)",
                    pending + late_pending);
    }
}

}

namespace detail {

ThreadAccess ProcessThreadAccess() noexcept {
    return ThreadAccess{
        .list = [](void*, void (*visit)(void*, int),
                   void* visit_context) { return ForEachProcessThread(visit, visit_context); },
        .owner =
            [](void*, int tid) {
                if (syscall(SYS_tgkill, getpid(), tid, 0) == 0) {
                    return ThreadOwnership::Own;
                }
                if (errno == ESRCH) {
                    return ThreadOwnership::Gone;
                }
                LOG_WARNING(Common, "Could not check that thread {} is ours: {}", tid,
                                    std::strerror(errno));
                return ThreadOwnership::Unknown;
            },
        .read =
            [](void*, int tid, void* mask, std::size_t size) {
                if (sched_getaffinity(tid, size, static_cast<cpu_set_t*>(mask)) == 0) {
                    return AffinityRead::Read;
                }
                if (errno == ESRCH) {
                    return AffinityRead::Exited;
                }
                LOG_WARNING(Common, "Could not read the affinity of thread {}: {}", tid,
                                    std::strerror(errno));
                return AffinityRead::Failed;
            },
        .write =
            [](void*, int tid, const void* mask, std::size_t size) {
                if (sched_setaffinity(tid, size, static_cast<const cpu_set_t*>(mask)) == 0) {
                    return AffinityWrite::Set;
                }
                if (errno == ESRCH) {
                    return AffinityWrite::Exited;
                }
                LOG_WARNING(Common, "Could not set the affinity of thread {}: {}", tid,
                                    std::strerror(errno));
                return AffinityWrite::Failed;
            },
        .context = nullptr,
    };
}

namespace {

std::optional<size_t> ReserveLocked(CpuReservation& reservation, std::span<const u32> cpus,
                                    const ThreadAccess& access) {
    if (reservation.active || cpus.empty()) {
        return std::nullopt;
    }

    if (!RetryPending(reservation, access)) {
        return std::nullopt;
    }
    CPU_ZERO(&reservation.reserved);
    for (const u32 cpu : cpus) {
        if (cpu < CPU_SETSIZE) {
            CPU_SET(cpu, &reservation.reserved);
        }
    }

    if (CPU_COUNT(&reservation.reserved) == 0) {
        LOG_WARNING(Common, "CPU reservation not made: no CPU below {} to reserve",
                            CPU_SETSIZE);
        return std::nullopt;
    }
    if (sched_getaffinity(0, sizeof(reservation.caller), &reservation.caller) != 0) {
        return std::nullopt;
    }

    for (int cpu = 0; cpu < CPU_SETSIZE; ++cpu) {
        if (CPU_ISSET(cpu, &reservation.reserved) && !CPU_ISSET(cpu, &reservation.caller)) {
            LOG_WARNING(Common,
                                "CPU reservation not made: CPU {} is offline or outside the "
                                "calling thread's mask",
                                cpu);
            return std::nullopt;
        }
    }
    const pid_t self = gettid();

    bool listed = false;
    bool read_failed = false;
    for (int attempt = 0; attempt < ListAttempts && !listed; ++attempt) {
        reservation.saved.clear();
        read_failed = false;
        const auto visit = [&](int tid) {

            switch (OwnerOf(access, tid)) {
            case ThreadOwnership::Own:
                break;
            case ThreadOwnership::Gone:
                return;
            case ThreadOwnership::Unknown:
                read_failed = true;
                return;
            }

            cpu_set_t mask;
            switch (ReadMask(access, tid, mask)) {
            case AffinityRead::Read:
                reservation.saved.push_back(ThreadRecord{tid, {}, false});
                break;
            case AffinityRead::Exited:
                break;
            case AffinityRead::Failed:
                read_failed = true;
                break;
            }
        };
        listed = ListOnce(access, visit);
    }
    if (!listed) {
        LOG_WARNING(Common, "Could not list the threads of the process: {}", ListFailure());
    }
    if (!listed || read_failed) {
        reservation.saved.clear();
        return std::nullopt;
    }
    std::ranges::sort(reservation.saved, {}, &ThreadRecord::tid);

    const auto caller_entry =
        std::ranges::lower_bound(reservation.saved, self, {}, &ThreadRecord::tid);
    if (caller_entry == reservation.saved.end() || caller_entry->tid != self) {
        LOG_WARNING(Common, "The thread listing does not include the calling thread: "
                                    "nothing is reserved");
        reservation.saved.clear();
        return std::nullopt;
    }
    caller_entry->taken = reservation.caller;
    size_t count = 0;

    bool narrow_failed = false;
    for (ThreadRecord& entry : reservation.saved) {
        if (entry.tid == self) {
            continue;
        }
        const ThreadOwnership owner = OwnerOf(access, entry.tid);
        if (owner == ThreadOwnership::Gone) {
            continue;
        }

        cpu_set_t current;
        const AffinityRead read = owner == ThreadOwnership::Own
                                      ? ReadMask(access, entry.tid, current)
                                      : AffinityRead::Failed;
        if (read == AffinityRead::Exited) {
            continue;
        }
        if (read == AffinityRead::Failed) {
            narrow_failed = true;
            break;
        }
        cpu_set_t left;
        const Narrowed narrowed =
            NarrowThread(access, entry.tid, current, reservation.reserved, left);
        if (narrowed == Narrowed::Failed) {
            narrow_failed = true;
            break;
        }
        entry.taken = TakenCpus(current, left);
        count += narrowed == Narrowed::Changed ? 1 : 0;
    }

    bool relisted = false;
    bool relist_read_failed = false;
    for (int attempt = 0; attempt < ListAttempts && !relisted && !narrow_failed; ++attempt) {
        relist_read_failed = false;
        const auto visit = [&](int tid) {
            if (narrow_failed ||
                std::ranges::binary_search(reservation.saved, tid, {}, &ThreadRecord::tid)) {
                return;
            }

            switch (OwnerOf(access, tid)) {
            case ThreadOwnership::Own:
                break;
            case ThreadOwnership::Gone:
                return;
            case ThreadOwnership::Unknown:
                narrow_failed = true;
                return;
            }
            cpu_set_t mask;
            cpu_set_t left;
            switch (ReadMask(access, tid, mask)) {
            case AffinityRead::Read:
                switch (NarrowThread(access, tid, mask, reservation.reserved, left)) {
                case Narrowed::Changed: {
                    ++count;

                    const auto at =
                        std::ranges::lower_bound(reservation.saved, tid, {}, &ThreadRecord::tid);
                    reservation.saved.insert(at, ThreadRecord{tid, TakenCpus(mask, left), false});
                    break;
                }
                case Narrowed::Unchanged:
                    break;
                case Narrowed::Failed: {
                    narrow_failed = true;

                    const auto at =
                        std::ranges::lower_bound(reservation.saved, tid, {}, &ThreadRecord::tid);
                    reservation.saved.insert(at, ThreadRecord{tid, {}, false});
                    break;
                }
                }
                break;
            case AffinityRead::Exited:
                break;
            case AffinityRead::Failed:
                relist_read_failed = true;
                break;
            }
        };
        relisted = ListOnce(access, visit);
    }
    if (narrow_failed) {
        LOG_WARNING(Common, "A thread could not be moved off the CPUs to reserve: nothing "
                                    "is reserved");
    } else if (!relisted) {
        LOG_WARNING(Common, "Could not list the threads of the process again: {}",
                            ListFailure());
    }
    if (narrow_failed || !relisted || relist_read_failed) {

        RestoreReservation(reservation, access);
        KeepPending(reservation);
        return std::nullopt;
    }
    reservation.active = true;
    return count;
}

}

std::optional<size_t> ReserveCpusForCurrentThread(std::span<const u32> cpus,
                                                  const ThreadAccess& access) noexcept {
    CpuReservation& reservation = Reservation();
    std::scoped_lock lock{reservation.mutex};
    return ReserveLocked(reservation, cpus, access);
}

void ReleaseReservedCpus(const ThreadAccess& access) noexcept {
    CpuReservation& reservation = Reservation();
    std::scoped_lock lock{reservation.mutex};
    (void)RetryPending(reservation, access);
    if (!reservation.active) {
        return;
    }
    RestoreReservation(reservation, access);
    reservation.active = false;
    KeepPending(reservation);
}

}
#endif

std::optional<size_t> ReserveCpusForCurrentThread(std::span<const u32> cpus) noexcept {
#if defined(__linux__) && !defined(__ANDROID__)
    return detail::ReserveCpusForCurrentThread(cpus, detail::ProcessThreadAccess());
#else
    (void)cpus;
    return std::nullopt;
#endif
}

void ReleaseReservedCpus() noexcept {
#if defined(__linux__) && !defined(__ANDROID__)
    detail::ReleaseReservedCpus(detail::ProcessThreadAccess());
#endif
}

bool ReserveGpuBackCore() noexcept {
#if defined(__linux__) && !defined(__ANDROID__)
    const GpuThreadPinning& plan = LinuxPinningPlan();
    if (!plan.back_core_reserved) {
        return true;
    }
    if (const auto count = ReserveCpusForCurrentThread(plan.back)) {
        LOG_INFO(Common, "GPU back core reserved: {} other threads moved off it", *count);
        return true;
    }
    LOG_WARNING(Common, "GPU back core not reserved: the GPU back thread is left unpinned");
    return false;
#else
    return true;
#endif
}

void ReleaseGpuBackCore() noexcept {
    ReleaseReservedCpus();
}

bool ReservesGpuBackCore() {
#if defined(__linux__) && !defined(__ANDROID__)
    return LinuxPinningPlan().back_core_reserved;
#else
    return false;
#endif
}

bool PlansGpuThreadPinning() {
#if defined(__linux__) && !defined(__ANDROID__)
    return !LinuxPinningPlan().back.empty();
#else
    return false;
#endif
}

bool ReserveReplayCore(bool reserve) {
#ifdef _WIN32
    const WindowsCpuSets& sets = CpuSets();
    if (!sets.hybrid || sets.replay.empty()) {
        return false;
    }
    PerformanceThreads& state = GetPerformanceThreads();
    std::scoped_lock lock{state.mutex};
    if (state.reserved != reserve) {
        state.reserved = reserve;
        for (const auto& [tid, handle] : state.threads) {
            SelectThreadCpuSets(handle, reserve ? sets.shared : sets.performance);
        }
        KeepOtherThreadsOffReplayCore(reserve);
    }
    return true;
#else
    return false;
#endif
}

void SetCurrentThreadToReplayCore() {
#ifdef _WIN32
    if (const WindowsCpuSets& sets = CpuSets(); sets.hybrid && !sets.replay.empty()) {
        SelectCurrentThreadCpuSets(sets.replay);
    }
#endif
}

void SetCurrentThreadToEfficiencyCores() {
#if defined(__ANDROID__)
    if (ADPF::AddCurrentThread(ADPF::Session::Background)) {
        SetCurrentThreadCoreGroup(CoreGroup::Unrestricted);
        return;
    }
    SetCurrentThreadCoreGroup(CoreGroup::Efficiency);
#elif defined(_WIN32)
    SetCurrentThreadWin32Group(Win32CoreGroup::Efficiency);
    if (const WindowsCpuSets& sets = CpuSets(); sets.hybrid) {
        SelectCurrentThreadCpuSets(sets.efficiency);
    }
#elif defined(__linux__)
    SetCurrentThreadLinuxGroup(LinuxCoreGroup::Efficiency);
#endif
}

void SetCurrentThreadToBackgroundWork() {
#if defined(__ANDROID__)
    ADPF::AddCurrentThread(ADPF::Session::Background);
    SetCurrentThreadCoreGroup(CoreGroup::Unrestricted);
#elif defined(_WIN32)
    SetCurrentThreadWin32Group(Win32CoreGroup::Efficiency);
    if (const WindowsCpuSets& sets = CpuSets(); sets.hybrid) {
        SelectCurrentThreadCpuSets({});
    }
#elif defined(__linux__)
    SetCurrentThreadLinuxGroup(LinuxCoreGroup::Efficiency);
#endif
}

void SetCurrentThreadToAllCores() {
#if defined(__ANDROID__)
    ADPF::RemoveCurrentThread();
    SetCurrentThreadCoreGroup(CoreGroup::Unrestricted);
#elif defined(_WIN32)
    SetCurrentThreadWin32Group(Win32CoreGroup::Unrestricted);
    if (const WindowsCpuSets& sets = CpuSets(); sets.hybrid) {
        SelectCurrentThreadCpuSets({});
    }
#elif defined(__linux__)
    SetCurrentThreadLinuxGroup(LinuxCoreGroup::Unrestricted);
#endif
}

void RefreshThreadPolicies() {
#if defined(__ANDROID__)
    CpuTopologyState& state = State();
    std::scoped_lock topology_lock{state.topology_mutex};
    RefreshTopologyLocked(state);

    std::scoped_lock policy_lock{state.policy_mutex};
    std::erase_if(state.policies, [&state](const ThreadPolicy& policy) {
        bool gone = false;
        if (policy.has_nice &&
            setpriority(PRIO_PROCESS, static_cast<id_t>(policy.tid), policy.nice_value) != 0 &&
            errno == ESRCH) {
            gone = true;
        }
        if (!gone) {
            ApplyCoreGroupLocked(state, policy.tid, policy.group, &gone);
        }
        return gone;
    });
    SnapshotCanaryLocked(state);
#elif defined(_WIN32)
    const auto& topology = GetWin32CacheTopology();
    if (!topology.asymmetric) {
        return;
    }
    const bool vcache_enabled = IsVCachePinningEnabled();
    Win32PolicyState& state = GetWin32PolicyState();
    std::scoped_lock lock{state.mutex};
    for (const auto& policy : state.policies) {
        if (policy.handle != nullptr) {
            SetThreadAffinityMask(policy.handle,
                                  MaskForWin32Group(topology, policy.group, vcache_enabled));
        }
    }
#elif defined(__linux__)
    const auto& topology = GetLinuxCacheTopology();
    if (!topology.asymmetric) {
        return;
    }
    const bool vcache_enabled = IsVCachePinningEnabled();
    LinuxPolicyState& state = GetLinuxPolicyState();
    std::scoped_lock lock{state.mutex};
    for (const auto& policy : state.policies) {
        const auto& mask = MaskForLinuxGroup(topology, policy.group, vcache_enabled);
        sched_setaffinity(policy.tid, sizeof(mask), &mask);
    }
#endif
}

void PollThreadPolicies() {
#if defined(__ANDROID__)
    static const bool needed = !KernelPreservesRequestedAffinity();
    if (!needed) {
        return;
    }

    CpuTopologyState& state = State();
    if (!DueForPoll(state)) {
        return;
    }

    pid_t tid;
    cpu_set_t expected;
    {
        std::scoped_lock lock{state.topology_mutex};
        if (!state.canary_valid) {
            return;
        }
        tid = state.canary_tid;
        expected = state.canary_mask;
    }

    cpu_set_t current;
    CPU_ZERO(&current);
    if (sched_getaffinity(tid, sizeof(current), &current) == 0 &&
        std::memcmp(&current, &expected, sizeof(current)) == 0) {
        return;
    }
    RefreshThreadPolicies();
#endif
}

#ifdef ARCHITECTURE_x86_64
#ifdef __clang__
__attribute__((target("waitpkg,mwaitx")))
#elif defined(__GNUC__)
#pragma GCC target("waitpkg")
#pragma GCC target("mwaitx")
#endif
bool Event::WaitFor(const std::chrono::nanoseconds time) {
#ifdef _WIN32
    auto const& caps = Common::g_cpu_caps;
    const auto deadline = EventWaitDeadline(
        std::chrono::duration_cast<std::chrono::nanoseconds>(
            std::chrono::steady_clock::now().time_since_epoch()), time);
    const auto remaining = [deadline] {
        return deadline - std::chrono::duration_cast<std::chrono::nanoseconds>(
                              std::chrono::steady_clock::now().time_since_epoch());
    };
    const u64 ticks_per_second = Common::g_wall_clock.NsToTicks(std::chrono::seconds{1});
    if (caps.monitorx) {
        while (true) {
            _mm_monitorx(reinterpret_cast<u64*>(std::addressof(is_set)), 0, 0);
            if (!is_set.load()) {
                const u32 cycles = MwaitxTimeoutCycles(remaining(), ticks_per_second);
                if (cycles != 0) {
                    _mm_mwaitx(1 << 1, 0u, cycles);
                    continue;
                } else
                    return false;
            }
            bool expected = true;
            if (is_set.compare_exchange_weak(expected, false, std::memory_order_release))
                return true;
        }
    }
    if (caps.waitpkg) {
        while (true) {
            _umonitor(std::addressof(is_set));
            if (!is_set.load()) {
                const u32 cycles = MwaitxTimeoutCycles(remaining(), ticks_per_second);
                if (cycles == 0)
                    return false;
                _umwait(0, Common::X64::FencedRDTSC() + cycles);
                continue;
            }
            bool expected = true;
            if (is_set.compare_exchange_weak(expected, false, std::memory_order_release))
                return true;
        }
    }
    while (!is_set.load() && remaining() > std::chrono::nanoseconds::zero())
        Common::Windows::SleepForOneTick();
    bool expected = true;
    return is_set.compare_exchange_strong(expected, false, std::memory_order_release);
#else
    std::unique_lock lk{mutex};
    const auto now = std::chrono::steady_clock::now();
    const auto deadline = std::chrono::steady_clock::time_point{EventWaitDeadline(
        std::chrono::duration_cast<std::chrono::nanoseconds>(now.time_since_epoch()), time)};
    if (!condvar.wait_until(lk, deadline, [this] { return is_set.load(); }))
        return false;
    is_set = false;
    return true;
#endif
}
#else
bool Event::WaitFor(const std::chrono::nanoseconds time) {
#ifdef _WIN32
    auto const end = Common::g_wall_clock.GetTimeNS() + time;
    while (!is_set.load() && end > Common::g_wall_clock.GetTimeNS())
        Common::Windows::SleepForOneTick();
    if (is_set.load())
        Reset();
    return true;
#else
    std::unique_lock lk{mutex};
    const auto now = std::chrono::steady_clock::now();
    const auto deadline = std::chrono::steady_clock::time_point{EventWaitDeadline(
        std::chrono::duration_cast<std::chrono::nanoseconds>(now.time_since_epoch()), time)};
    if (!condvar.wait_until(lk, deadline, [this] { return is_set.load(); }))
        return false;
    is_set = false;
    return true;
#endif
}
#endif

#if defined(ARCHITECTURE_x86_64) && defined(__clang__)
__attribute__((target("waitpkg,mwaitx")))
#endif
bool WaitForFlag(const std::atomic<bool>& flag, std::chrono::steady_clock::time_point deadline) {
#ifdef ARCHITECTURE_x86_64
    if (const auto& caps = Common::g_cpu_caps; caps.monitorx || caps.waitpkg) {
        auto* const line = const_cast<std::atomic<bool>*>(std::addressof(flag));
        const u64 ticks_per_second = Common::g_wall_clock.NsToTicks(std::chrono::seconds{1});
        while (true) {
            if (caps.monitorx) {
                _mm_monitorx(line, 0, 0);
            } else {
                _umonitor(line);
            }
            if (flag.load(std::memory_order_acquire)) {
                return true;
            }
            const u32 cycles = MwaitxTimeoutCycles(
                std::chrono::duration_cast<std::chrono::nanoseconds>(
                    deadline - std::chrono::steady_clock::now()),
                ticks_per_second);
            if (cycles == 0) {
                return false;
            }
            if (caps.monitorx) {
                _mm_mwaitx(1 << 1, 0u, cycles);
            } else {
                _umwait(0, Common::X64::FencedRDTSC() + cycles);
            }
        }
    }
#endif
    while (!flag.load(std::memory_order_acquire) && std::chrono::steady_clock::now() < deadline) {
        std::this_thread::yield();
    }
    return flag.load(std::memory_order_acquire);
}

bool Event::SpinFor(const std::chrono::nanoseconds time) {
    const auto deadline = std::chrono::steady_clock::now() + time;
    while (WaitForFlag(is_set, deadline)) {
        bool expected = true;
        if (is_set.compare_exchange_strong(expected, false, std::memory_order_acquire)) {
            return true;
        }
    }
    return false;
}

#ifdef _WIN32
#ifndef CREATE_WAITABLE_TIMER_HIGH_RESOLUTION
#define CREATE_WAITABLE_TIMER_HIGH_RESOLUTION 0x00000002
#endif

Event::~Event() {
    if (sleep_wake) {
        CloseHandle(sleep_wake);
    }
}

void Event::WakeSleeper() {
    SetEvent(sleep_wake);
}

bool Event::SleepFor(const std::chrono::nanoseconds time) {
    struct Timer {
        Timer() {
            handle = CreateWaitableTimerExW(nullptr, nullptr, CREATE_WAITABLE_TIMER_HIGH_RESOLUTION,
                                            TIMER_ALL_ACCESS);
            if (!handle) {
                handle = CreateWaitableTimerExW(nullptr, nullptr, 0, TIMER_ALL_ACCESS);
            }
        }
        ~Timer() {
            if (handle) {
                CloseHandle(handle);
            }
        }
        HANDLE handle;
    };
    static thread_local Timer timer;
    using TimerTicks = std::chrono::duration<s64, std::ratio<1, 10'000'000>>;

    std::unique_lock lk{mutex};
    const auto deadline = std::chrono::steady_clock::time_point{EventWaitDeadline(
        std::chrono::duration_cast<std::chrono::nanoseconds>(
            std::chrono::steady_clock::now().time_since_epoch()), time)};
    if (!sleep_wake) {
        sleep_wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    }
    while (!is_set.load()) {
        const auto remaining = deadline - std::chrono::steady_clock::now();
        if (remaining <= std::chrono::nanoseconds::zero()) {
            return false;
        }
        LARGE_INTEGER due{};
        due.QuadPart = -std::chrono::ceil<TimerTicks>(remaining).count();
        if (!sleep_wake || !timer.handle ||
            !SetWaitableTimerEx(timer.handle, &due, 0, nullptr, nullptr, nullptr, 0)) {
            condvar.wait_until(lk, deadline, [this] { return is_set.load(); });
            continue;
        }
        ++sleepers;
        lk.unlock();
        const HANDLE handles[]{static_cast<HANDLE>(sleep_wake), timer.handle};
        const auto backstop = std::chrono::ceil<std::chrono::milliseconds>(remaining).count() + 1;
        const DWORD result = WaitForMultipleObjects(
            2, handles, FALSE, static_cast<DWORD>((std::min<s64>)(backstop, INFINITE - 1)));
        lk.lock();
        --sleepers;
        if (result == WAIT_FAILED) {
            condvar.wait_until(lk, deadline, [this] { return is_set.load(); });
        }
    }
    is_set = false;
    return true;
}
#else
bool Event::SleepFor(const std::chrono::nanoseconds time) {
    return WaitFor(time);
}
#endif

}
