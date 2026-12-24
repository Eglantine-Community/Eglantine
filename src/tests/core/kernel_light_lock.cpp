// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <atomic>
#include <chrono>
#include <thread>

#include <catch2/catch_test_macros.hpp>

#include "core/core.h"
#include "core/core_timing.h"
#include "core/hle/kernel/k_light_lock.h"
#include "core/hle/kernel/k_thread.h"
#include "core/hle/kernel/kernel.h"
#include "tests/core/system_test_context.h"

TEST_CASE("A host thread acting as a guest thread waits for a light lock", "[core][kernel]") {
    ScopedSystemTestContext environment;
    Core::System system;
    system.Initialize();
    auto& kernel = system.Kernel();
    Kernel::KThread bootstrap{kernel};
    REQUIRE(Kernel::KThread::InitializeDummyThread(system, &bootstrap, nullptr).IsSuccess());
    kernel.SetCurrentEmuThread(&bootstrap);
    kernel.Initialize();

    Kernel::KThread guest{kernel};
    REQUIRE_FALSE(guest.IsDummyThread());

    Kernel::KLightLock light_lock{kernel};
    std::atomic<bool> acquired{false};
    std::atomic<bool> owned{false};
    light_lock.Lock();
    std::thread host{[&] {
        kernel.SetCurrentEmuThread(&guest);
        light_lock.Lock();
        acquired = true;
        owned = light_lock.IsLockedByCurrentThread();
        if (owned) {
            light_lock.Unlock();
        }
        kernel.SetCurrentEmuThread(nullptr);
    }};
    std::this_thread::sleep_for(std::chrono::milliseconds{100});
    CHECK_FALSE(acquired);
    light_lock.Unlock();
    host.join();
    CHECK(owned);
    CHECK_FALSE(light_lock.IsLocked());

    system.CoreTiming().ClearPendingEvents();
    kernel.Shutdown();
    kernel.SetCurrentEmuThread(nullptr);
    kernel.UnregisterKernelObject(&guest);
    kernel.UnregisterKernelObject(&bootstrap);
}
