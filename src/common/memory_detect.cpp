// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <chrono>
#include <mutex>

#ifdef _WIN32
// clang-format off
#include <windows.h>
#include <sysinfoapi.h>
// clang-format on
#elif defined(__linux__)
#include <algorithm>
#include <charconv>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <optional>
#include <sstream>
#include <string>
#include <string_view>
#include <sys/sysinfo.h>
#elif defined(__APPLE__)
#include <mach/mach.h>
#include <mach/vm_statistics.h>
#include <sys/sysctl.h>
#elif defined(__FreeBSD__)
#include <sys/sysctl.h>
#include <sys/types.h>
#else
#include <unistd.h>
#endif

#include "common/memory_detect.h"

namespace Common {

struct DetectedMemory : MemoryInfo {
    bool known{};
};

static DetectedMemory Detect() {
    DetectedMemory mem_info{};

#ifdef _WIN32
    MEMORYSTATUSEX memorystatus{};
    memorystatus.dwLength = sizeof(memorystatus);
    mem_info.known = GlobalMemoryStatusEx(&memorystatus) != 0;
    mem_info.TotalPhysicalMemory = memorystatus.ullTotalPhys;
    mem_info.AvailablePhysicalMemory = memorystatus.ullAvailPhys;
    mem_info.TotalSwapMemory = memorystatus.ullTotalPageFile - mem_info.TotalPhysicalMemory;
    mem_info.CommitLimitMemory = memorystatus.ullTotalPageFile;
    mem_info.CommitUsedMemory = memorystatus.ullTotalPageFile > memorystatus.ullAvailPageFile
                                    ? memorystatus.ullTotalPageFile - memorystatus.ullAvailPageFile
                                    : 0;
#elif defined(__APPLE__)
    u64 ramsize{};
    struct xsw_usage vmusage{};
    std::size_t sizeof_ramsize = sizeof(ramsize);
    std::size_t sizeof_vmusage = sizeof(vmusage);
    sysctlbyname("hw.memsize", &ramsize, &sizeof_ramsize, nullptr, 0);
    sysctlbyname("vm.swapusage", &vmusage, &sizeof_vmusage, nullptr, 0);
    mem_info.TotalPhysicalMemory = ramsize;
    mem_info.TotalSwapMemory = vmusage.xsu_total;
    vm_statistics64_data_t vmstat{};
    mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
    vm_size_t page_size = 0;
    const mach_port_t host = mach_host_self();
    if (host_page_size(host, &page_size) == KERN_SUCCESS &&
        host_statistics64(host, HOST_VM_INFO64, reinterpret_cast<host_info64_t>(&vmstat), &count) ==
            KERN_SUCCESS) {
        mem_info.known = true;
        mem_info.AvailablePhysicalMemory =
            static_cast<u64>(vmstat.free_count + vmstat.inactive_count) * page_size;
    }
    mach_port_deallocate(mach_task_self(), host);
#elif defined(__FreeBSD__)
    u_long physmem{}, swap_total{};
    std::size_t sizeof_u_long = sizeof(u_long);
    sysctlbyname("hw.physmem", &physmem, &sizeof_u_long, nullptr, 0);
    sysctlbyname("vm.swap_total", &swap_total, &sizeof_u_long, nullptr, 0);
    mem_info.TotalPhysicalMemory = physmem;
    mem_info.TotalSwapMemory = swap_total;
    u_int free_count = 0, inactive_count = 0;
    std::size_t counter_size = sizeof(u_int);
    const bool have_free =
        sysctlbyname("vm.stats.vm.v_free_count", &free_count, &counter_size, nullptr, 0) == 0;
    counter_size = sizeof(u_int);
    const bool have_inactive = sysctlbyname("vm.stats.vm.v_inactive_count", &inactive_count,
                                            &counter_size, nullptr, 0) == 0;
    long page_size = 0;
    std::size_t page_size_len = sizeof(page_size);
    const bool have_page = sysctlbyname("hw.pagesize", &page_size, &page_size_len, nullptr, 0) == 0;
    mem_info.known = have_free && have_inactive && have_page && page_size > 0;
    mem_info.AvailablePhysicalMemory =
        static_cast<u64>(free_count + inactive_count) * static_cast<u64>(page_size);
#elif defined(__linux__)
    struct sysinfo meminfo{};
    if (sysinfo(&meminfo) != 0) {
        return {};
    }
    mem_info.known = true;
    const u64 unit = meminfo.mem_unit != 0 ? meminfo.mem_unit : 1;
    mem_info.TotalPhysicalMemory = static_cast<u64>(meminfo.totalram) * unit;
    mem_info.TotalSwapMemory = static_cast<u64>(meminfo.totalswap) * unit;
    mem_info.AvailablePhysicalMemory = static_cast<u64>(meminfo.freeram) * unit;
    std::ifstream meminfo_file("/proc/meminfo");
    for (std::string line; std::getline(meminfo_file, line);) {
        if (!line.starts_with("MemAvailable:")) {
            continue;
        }
        const std::size_t first_digit = line.find_first_of("0123456789");
        if (first_digit != std::string::npos) {
            char* end = nullptr;
            const unsigned long long kib = std::strtoull(line.c_str() + first_digit, &end, 10);
            if (end != line.c_str() + first_digit) {
                mem_info.AvailablePhysicalMemory = static_cast<u64>(kib) * 1024;
            }
        }
        break;
    }
#else
    const long page_size = sysconf(_SC_PAGE_SIZE);
    mem_info.TotalPhysicalMemory = sysconf(_SC_PHYS_PAGES) * page_size;
    const long available_pages = sysconf(_SC_AVPHYS_PAGES);
    mem_info.known = available_pages >= 0 && page_size > 0;
    mem_info.AvailablePhysicalMemory = available_pages * page_size;
    mem_info.TotalSwapMemory = 0;
#endif

    return mem_info;
}

#ifdef __linux__
namespace Detail {

static std::optional<u64> ReadBytes(std::string_view text) {
    if (text.ends_with('\n')) {
        text.remove_suffix(1);
    }
    u64 bytes{};
    const auto end = text.data() + text.size();
    const auto result = std::from_chars(text.data(), end, bytes);
    if (result.ec != std::errc{} || result.ptr != end) {
        return std::nullopt;
    }
    return bytes;
}

static bool IsStalled(std::string_view pressure) {
    constexpr std::string_view prefix = "some avg10=";
    if (!pressure.starts_with(prefix)) {
        return false;
    }
    pressure.remove_prefix(prefix.size());
    const auto value = pressure.substr(0, pressure.find_first_of(" \n"));
    const auto point = value.find('.');
    const auto whole = ReadBytes(value.substr(0, point));
    if (!whole || *whole > 100) {
        return false;
    }
    if (point == std::string_view::npos) {
        return *whole > 5;
    }
    const auto fraction = ReadBytes(value.substr(point + 1));
    return fraction && (*whole < 100 || *fraction == 0) &&
           (*whole > 5 || (*whole == 5 && *fraction != 0));
}

static u64 ReclaimableFileCache(std::string_view stats) {
    constexpr std::string_view field = "inactive_file ";
    while (!stats.empty()) {
        const auto end = stats.find('\n');
        if (stats.starts_with(field)) {
            return ReadBytes(stats.substr(0, end).substr(field.size())).value_or(0);
        }
        if (end == std::string_view::npos) {
            break;
        }
        stats.remove_prefix(end + 1);
    }
    return 0;
}

HostMemoryBudget ApplyLinuxMemoryLimits(HostMemoryBudget host, const MemoryFileReader& read) {
    host.stalled = IsStalled(read("/proc/pressure/memory"));
    std::istringstream membership{read("/proc/self/cgroup")};
    for (std::string line; std::getline(membership, line);) {
        if (!line.starts_with("0::/")) {
            continue;
        }
        std::filesystem::path group{line.substr(3)};
        if (std::find(group.begin(), group.end(), "..") != group.end()) {
            break;
        }
        const u64 physical = host.capacity;
        const std::filesystem::path root{"/sys/fs/cgroup"};
        host.stalled = host.stalled ||
                       IsStalled(read((root / group.relative_path() / "memory.pressure").string()));
        for (;;) {
            const auto path = root / group.relative_path();
            const auto maximum = ReadBytes(read((path / "memory.max").string()));
            const auto high = ReadBytes(read((path / "memory.high").string()));
            if (maximum || high) {
                if (maximum) {
                    host.capacity = std::min(host.capacity, *maximum);
                }
                host.constrained |= maximum.value_or(physical) < physical ||
                                    high.value_or(physical) < physical;
                if (const auto current = ReadBytes(read((path / "memory.current").string()))) {
                    const auto inactive = ReclaimableFileCache(read((path / "memory.stat").string()));
                    const u64 working = *current - std::min(inactive, *current);
                    if (high && working >= *high - *high / 10) {
                        host.stalled = true;
                    }
                    if (maximum) {
                        const u64 remaining = *maximum - std::min(*maximum, working);
                        host.available = host.known ? std::min(host.available, remaining) : remaining;
                        host.known = true;
                    }
                }
            }
            if (group == group.root_path()) {
                break;
            }
            group = group.parent_path();
        }
        break;
    }
    return host;
}

}
#endif

static HostMemoryBudget SampleHostMemoryBudget() {
    const auto info = Detect();
    HostMemoryBudget budget{.capacity = info.TotalPhysicalMemory,
                            .available = info.AvailablePhysicalMemory,
                            .known = info.known};
#ifdef __linux__
    return Detail::ApplyLinuxMemoryLimits(budget, [](const std::string& path) {
        std::ifstream file{path};
        std::string contents;
        std::getline(file, contents, '\0');
        return contents;
    });
#else
    return budget;
#endif
}

HostMemoryBudget GetHostMemoryBudget() {
    using Clock = std::chrono::steady_clock;
    struct Sample {
        HostMemoryBudget budget{};
        Clock::time_point expires{Clock::time_point::min()};
    };
    thread_local Sample local;
    if (Clock::now() < local.expires) {
        return local.budget;
    }
    static std::mutex mutex;
    static Sample shared;
    const std::scoped_lock lock{mutex};
    if (Clock::now() >= shared.expires) {
        shared.budget = SampleHostMemoryBudget();
        shared.expires = Clock::now() + std::chrono::milliseconds{500};
    }
    local = shared;
    return local.budget;
}

u64 GetAvailablePhysicalMemory() {
    return Detect().AvailablePhysicalMemory;
}

const MemoryInfo& GetMemInfo() {
    static MemoryInfo mem_info = Detect();
    return mem_info;
}

}
