// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <catch2/catch_test_macros.hpp>

#include "common/common_types.h"
#include "common/scope_exit.h"
#include "core/core.h"
#include "core/core_timing.h"
#include "core/device_memory.h"
#include "core/hle/kernel/k_memory_manager.h"
#include "core/hle/kernel/k_thread.h"
#include "core/hle/kernel/kernel.h"
#include "tests/core/system_test_context.h"

namespace {

template <typename Body>
void WithKernel(Body&& body) {
    ScopedSystemTestContext environment;
    Core::System system;
    system.Initialize();
    auto& kernel = system.Kernel();
    Kernel::KThread bootstrap{kernel};
    REQUIRE(Kernel::KThread::InitializeDummyThread(system, &bootstrap, nullptr).IsSuccess());
    kernel.SetCurrentEmuThread(&bootstrap);
    kernel.Initialize();
    SCOPE_EXIT {
        system.CoreTiming().ClearPendingEvents();
        kernel.Shutdown();
        kernel.SetCurrentEmuThread(nullptr);
        kernel.UnregisterKernelObject(&bootstrap);
    };
    body(system);
}

}

TEST_CASE("KMemoryManagerClose: marks only freed pages dirty", "[core][kernel]") {
    WithKernel([](Core::System& system) {
        auto& memory_manager = system.Kernel().MemoryManager();
        constexpr size_t num_pages = 32;
        const Kernel::KPhysicalAddress address = memory_manager.AllocateAndOpenContinuous(
            num_pages, num_pages,
            Kernel::KMemoryManager::EncodeOption(Kernel::KMemoryManager::Pool::Application,
                                                 Kernel::KMemoryManager::Direction::FromFront));
        REQUIRE(address != 0);
        auto& buffer = system.DeviceMemory().buffer;
        const size_t offset = address.GetValue() - Core::DramMemoryMap::Base;
        REQUIRE(offset % (16 * Kernel::PageSize) == 0);
        const size_t length = num_pages * Kernel::PageSize;
        buffer.ClearBackingRegion(offset, length, 0);
        u8* const backing = buffer.BackingBasePointer() + offset;
        backing[0] = 0x5A;
        backing[16 * Kernel::PageSize] = 0xA5;
        memory_manager.Open(address, 16);
        memory_manager.Close(address, num_pages);
        buffer.ClearBackingRegion(offset, length, 0);
        CHECK(backing[0] == 0x5A);
        CHECK(backing[16 * Kernel::PageSize] == 0);
        memory_manager.Close(address, 16);
    });
}
