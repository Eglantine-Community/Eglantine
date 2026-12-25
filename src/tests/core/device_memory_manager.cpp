// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <cstring>
#include <memory>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/page_table.h"
#include "core/device_memory.h"
#include "core/device_memory_manager.inc"
#include "core/hle/kernel/k_process.h"
#include "core/memory.h"
#include "tests/core/system_test_context.h"

namespace {

struct TestInterface {
    void InvalidateRegion(DAddr, u64 size) {
        ++invalidations;
        invalidated_bytes += size;
    }

    void FlushRegion(DAddr, u64) {
        ++flushes;
    }

    int invalidations{};
    int flushes{};
    u64 invalidated_bytes{};
};

struct TestMethods {
    static void MarkRegionCaching(Core::Memory::Memory*, VAddr address, size_t size, bool caching) {
        calls.emplace_back(address, size);
        caching_values.push_back(caching);
    }

    static void MarkRegionReadTrap(Core::Memory::Memory*, VAddr, size_t) {}

    static bool CanBridgeCachedProtection(Core::Memory::Memory*) {
        return bridge;
    }

    inline static std::vector<std::pair<VAddr, size_t>> calls;
    inline static std::vector<bool> caching_values;
    inline static bool bridge{true};
};

struct TestTraits {
    static constexpr size_t device_virtual_bits = 36;
    using DeviceInterface = TestInterface;
    using DeviceMethods = TestMethods;
};

using TestDeviceMemoryManager = Core::DeviceMemoryManager<TestTraits>;

struct ManagerFixture {
    ManagerFixture() : manager{physical} {
        system.Initialize();
        process = std::make_unique<Kernel::KProcess>(system.Kernel());
        auto& table = process->GetPageTable().GetImpl();
        table.Resize(20, 12);
        u8* const backing = physical.GetPointerFromRaw<u8>(0x10000);
        for (u64 page = 0; page < 8; ++page) {
            table.entries.GetAndFault(4 + page)
                .Store(false, Common::PageType::Memory, 1,
                       reinterpret_cast<uintptr_t>(backing) - 0x4000);
        }
        process->GetMemory().SetCurrentPageTable(*process);
        asid = manager.RegisterProcess(&process->GetMemory());
        manager.BindInterface(&interface);
        manager.Map(0x1000, 0x4000, 0x3000, asid, true);
        TestMethods::calls.clear();
        TestMethods::caching_values.clear();
        TestMethods::bridge = true;
        for (u32 i = 0; i < 0x3000; ++i) {
            backing[i] = static_cast<u8>(i * 7);
        }
    }

    ~ManagerFixture() {
        manager.UnregisterProcess(asid);
        system.Kernel().UnregisterKernelObject(process.get());
    }

    ScopedSystemTestContext context;
    Core::System system;
    Core::DeviceMemory physical;
    TestDeviceMemoryManager manager;
    TestInterface interface;
    std::unique_ptr<Kernel::KProcess> process;
    Core::Asid asid{};
};

}

TEST_CASE("Device memory manager reuses write translations and copies mapped spans",
          "[core][device_memory]") {
    ManagerFixture f;
    u8* const backing = f.physical.GetPointerFromRaw<u8>(0x10000);

    std::array<u8, 0x2000> read{};
    f.manager.ReadBlockUnsafe(0x1100, read.data(), read.size());
    REQUIRE(std::memcmp(read.data(), backing + 0x100, read.size()) == 0);
    CHECK(f.interface.flushes == 0);
    CHECK(f.interface.invalidations == 0);

    f.manager.ReadBlock(0x1200, read.data(), 0x400);
    CHECK(f.interface.flushes == 1);
    f.manager.ReadBlock(0x1200, read.data(), 0x400);
    CHECK(f.interface.flushes == 2);

    std::array<u8, 0x100> page{};
    for (u32 i = 0; i < page.size(); ++i) {
        page[i] = static_cast<u8>(0xA0 + i);
    }
    f.manager.WriteBlockUnsafe(0x1840, page.data(), page.size());
    REQUIRE(std::memcmp(backing + 0x840, page.data(), page.size()) == 0);
    CHECK(f.interface.invalidations == 0);
    f.manager.WriteBlockUnsafe(0x1880, page.data(), 0x40);
    REQUIRE(std::memcmp(backing + 0x880, page.data(), 0x40) == 0);

    f.manager.WriteBlock(0x1200, page.data(), 0x10);
    CHECK(f.interface.invalidations == 1);
    CHECK(f.interface.invalidated_bytes == 0x10);
    REQUIRE(std::memcmp(backing + 0x200, page.data(), 0x10) == 0);

    std::array<u8, 0x2000> span{};
    for (u32 i = 0; i < span.size(); ++i) {
        span[i] = static_cast<u8>(i * 3 + 1);
    }
    f.manager.WriteBlock(0x1500, span.data(), span.size());
    CHECK(f.interface.invalidations == 2);
    CHECK(f.interface.invalidated_bytes == 0x2010);
    REQUIRE(std::memcmp(backing + 0x500, span.data(), span.size()) == 0);

    backing[0] = 0x77;
    u8 marker = 0x5A;
    f.manager.ReadBlockUnsafe(0x1000, &marker, 0);
    f.manager.WriteBlockUnsafe(0x1000, &marker, 0);
    CHECK(backing[0] == 0x77);
    CHECK(f.interface.invalidations == 2);

    u8* const replacement = f.physical.GetPointerFromRaw<u8>(0x20000);
    auto& table = f.process->GetPageTable().GetImpl();
    table.entries.GetAndFault(4)
        .Store(false, Common::PageType::Memory, 1,
               reinterpret_cast<uintptr_t>(replacement) - 0x4000);
    f.manager.Unmap(0x1000, 0x1000);
    f.manager.Map(0x1000, 0x4000, 0x1000, f.asid, false);
    const u8 fresh = 0x3C;
    f.manager.WriteBlockUnsafe(0x1000, &fresh, 1);
    CHECK(backing[0] == 0x77);
    CHECK(replacement[0] == fresh);
}

TEST_CASE("Device memory manager reports unbacked zero ranges and readable spans",
          "[core][device_memory]") {
    ManagerFixture f;
    const u8* const backing = f.physical.GetPointerFromRaw<u8>(0x10000);

    CHECK(f.manager.IsRangeUnbackedZero(0x8000, 0x2000));
    CHECK_FALSE(f.manager.IsRangeUnbackedZero(0x1000, 0x1000));
    CHECK(f.manager.IsRangeUnbackedZero(0x1000, 0));

    std::vector<std::span<const u8>> spans;
    REQUIRE(f.manager.CollectReadableHostSpans(0x1000, 0x3000, spans));
    REQUIRE(spans.size() == 1);
    CHECK(spans[0].data() == backing);
    CHECK(spans[0].size() == 0x3000);

    spans.clear();
    REQUIRE(f.manager.CollectReadableHostSpans(0x3000, 0x2000, spans));
    REQUIRE(spans.size() == 1);
    CHECK(spans[0].data() == backing + 0x2000);
    CHECK(spans[0].size() == 0x1000);

    const DAddr end = DAddr{1} << TestTraits::device_virtual_bits;
    CHECK_FALSE(f.manager.IsRangeUnbackedZero(end - 0x1000, 0x2000));
    CHECK_FALSE(f.manager.CollectReadableHostSpans(end - 0x1000, 0x2000, spans));
}

TEST_CASE("Device memory manager batches cached page protection updates across gaps",
          "[core][device_memory]") {
    ManagerFixture f;
    const std::array<std::pair<DAddr, size_t>, 2> ranges{
        {{0x1000, 0x1000}, {0x3000, 0x1000}}};

    f.manager.UpdatePagesCachedCount(0x2000, 0x1000, 1);
    TestMethods::calls.clear();
    TestMethods::caching_values.clear();

    f.manager.UpdatePagesCachedBatch(ranges, 1);
    REQUIRE(TestMethods::calls.size() == 1);
    CHECK(TestMethods::calls[0] == std::pair<VAddr, size_t>{0x4000, 0x3000});
    REQUIRE(TestMethods::caching_values.size() == 1);
    CHECK(TestMethods::caching_values[0]);

    f.manager.UpdatePagesCachedCount(0x1000, 0x3000, -1);
    f.manager.UpdatePagesCachedCount(0x2000, 0x1000, 1);
    TestMethods::calls.clear();
    TestMethods::caching_values.clear();
    TestMethods::bridge = false;

    f.manager.UpdatePagesCachedBatch(ranges, 1);
    REQUIRE(TestMethods::calls.size() == 2);
    CHECK(TestMethods::calls[0] == std::pair<VAddr, size_t>{0x4000, 0x1000});
    CHECK(TestMethods::calls[1] == std::pair<VAddr, size_t>{0x6000, 0x1000});
    REQUIRE(TestMethods::caching_values.size() == 2);
    CHECK(TestMethods::caching_values[0]);
    CHECK(TestMethods::caching_values[1]);
}
