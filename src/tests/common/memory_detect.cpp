// SPDX-FileCopyrightText: Copyright 2027 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>
#include "common/memory_pressure.h"

TEST_CASE("Host pressure separates speculative allocations from page-out", "[common][memory_detect]") {
    using Common::ClassifyMemoryPressure;
    using Common::MemoryPressure;
    constexpr u64 MiB = 1ULL << 20;
    CHECK(ClassifyMemoryPressure({}) == MemoryPressure::Normal);
    CHECK(ClassifyMemoryPressure({.stalled = true}) == MemoryPressure::Low);
    for (const u64 size : {12, 14, 16}) {
        Common::HostMemoryBudget host{.capacity = size << 30, .known = true};
        CHECK(ClassifyMemoryPressure(host) == MemoryPressure::Critical);
        host.available = host.capacity / 10;
        CHECK(ClassifyMemoryPressure(host) == MemoryPressure::Low);
        host.available = host.capacity / 5;
        CHECK(ClassifyMemoryPressure(host) == MemoryPressure::Normal);
    }
    {
        Common::HostMemoryBudget host{.capacity = 32ULL << 30, .known = true};
        host.available = 2048 * MiB - 1;
        CHECK(ClassifyMemoryPressure(host) == MemoryPressure::Critical);
        host.available = 2048 * MiB;
        CHECK(ClassifyMemoryPressure(host) == MemoryPressure::Low);
        host.available = 4096 * MiB - 1;
        CHECK(ClassifyMemoryPressure(host) == MemoryPressure::Low);
        host.available = 4096 * MiB;
        CHECK(ClassifyMemoryPressure(host) == MemoryPressure::Normal);
    }
    CHECK(ClassifyMemoryPressure({.capacity = 64ULL << 30, .available = 2048 * MiB, .known = true}) ==
          MemoryPressure::Low);
}

#ifdef __linux__
#include <map>
#include <string>
namespace {

constexpr u64 GiB = 1ULL << 30;
constexpr Common::HostMemoryBudget Host{.capacity = 32 * GiB, .available = 20 * GiB, .known = true};

struct MemoryFiles {
    std::map<std::string, std::string> files{
        {"/proc/self/cgroup", "2:cpu:/other\n0::/parent/game\n"}};

    Common::HostMemoryBudget Sample(Common::HostMemoryBudget host = Host) const {
        return Common::Detail::ApplyLinuxMemoryLimits(host, [&](const std::string& path) {
            const auto entry = files.find(path);
            return entry == files.end() ? std::string{} : entry->second;
        });
    }
};

TEST_CASE("Host budget uses each cgroup's own usage", "[common][memory_detect]") {
    MemoryFiles fs;
    fs.files["/sys/fs/cgroup/parent/game/memory.max"] = std::to_string(12 * GiB);
    fs.files["/sys/fs/cgroup/parent/game/memory.current"] = std::to_string(8 * GiB);
    fs.files["/sys/fs/cgroup/parent/memory.max"] = std::to_string(16 * GiB) + "\n";
    fs.files["/sys/fs/cgroup/parent/memory.current"] = std::to_string(15 * GiB);
    const auto nested = fs.Sample();
    CHECK(nested.capacity == 12 * GiB);
    CHECK(nested.available == GiB);
    CHECK(nested.constrained);
    CHECK(nested.known);

    fs.files["/sys/fs/cgroup/parent/game/memory.max"] = "max\n";
    const auto parent = fs.Sample();
    CHECK(parent.capacity == 16 * GiB);
    CHECK(parent.available == GiB);

    fs.files["/sys/fs/cgroup/parent/memory.high"] = std::to_string(14 * GiB);
    const auto over = fs.Sample();
    CHECK(over.capacity == 16 * GiB);
    CHECK(over.available == GiB);
    CHECK(over.stalled);
    CHECK(over.known);
    fs.files["/sys/fs/cgroup/parent/memory.stat"] = "anon 88\ninactive_file 4294967296\nfile 100\n";
    const auto cached = fs.Sample();
    CHECK(cached.available == 5 * GiB);
    CHECK_FALSE(cached.stalled);
}

TEST_CASE("Host budget distinguishes missing data and zero", "[common][memory_detect]") {
    MemoryFiles fs;
    CHECK_FALSE(fs.Sample({}).known);
    fs.files["/proc/self/cgroup"] = "0::/\n";
    fs.files["/sys/fs/cgroup/memory.max"] = "0";
    fs.files["/sys/fs/cgroup/memory.current"] = "0";
    const auto zero = fs.Sample();
    CHECK(zero.capacity == 0);
    CHECK(zero.constrained);
    CHECK(zero.known);
    CHECK(zero.available == 0);

    fs.files["/sys/fs/cgroup/memory.high"] = "max";
    fs.files["/sys/fs/cgroup/memory.max"] = std::to_string(Host.capacity);
    auto empty = Host;
    empty.available = 0;
    CHECK(fs.Sample(empty).available == 0);
    CHECK(fs.Sample(empty).known);
    CHECK_FALSE(fs.Sample().constrained);
    CHECK(fs.Sample().available == Host.available);
}

TEST_CASE("Host budget ignores invalid and absent counters", "[common][memory_detect]") {
    MemoryFiles fs;
    fs.files["/sys/fs/cgroup/parent/game/memory.high"] = "max\n";
    fs.files["/sys/fs/cgroup/parent/game/memory.current"] = "123";
    for (const auto value : {"", "max", "-1", "12oops", "18446744073709551616"}) {
        fs.files["/sys/fs/cgroup/parent/game/memory.max"] = value;
        const auto sample = fs.Sample();
        CHECK(sample.capacity == Host.capacity);
        CHECK(sample.available == Host.available);
        CHECK_FALSE(sample.constrained);
    }
    fs.files["/sys/fs/cgroup/parent/game/memory.max"] = "1024";
    fs.files["/sys/fs/cgroup/parent/game/memory.current"] = "broken";
    CHECK(fs.Sample().capacity == 1024);
    CHECK(fs.Sample().available == Host.available);
    fs.files.erase("/proc/self/cgroup");
    CHECK(fs.Sample().capacity == Host.capacity);
}

TEST_CASE("Host budget detects process or system PSI above five percent",
          "[common][memory_detect]") {
    MemoryFiles fs;
    auto& pressure = fs.files["/sys/fs/cgroup/parent/game/memory.pressure"];
    pressure = "some avg10=5.00 avg60=9.00\nfull avg10=8.00\n";
    CHECK_FALSE(fs.Sample().stalled);
    pressure = "some avg10=5.01 avg60=0.00\n";
    CHECK(fs.Sample().stalled);
    pressure = "some avg10=9bad";
    CHECK_FALSE(fs.Sample().stalled);
    fs.files["/proc/pressure/memory"] = "some avg10=6.00 avg60=0.00\n";
    CHECK(fs.Sample().stalled);
    fs.files.clear();
    CHECK_FALSE(fs.Sample().stalled);
}

}
#endif
