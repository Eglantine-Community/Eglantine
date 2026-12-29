// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later


#pragma once

#if defined(__linux__) && !defined(__ANDROID__)

#include <cstddef>
#include <optional>
#include <span>

#include <sched.h>

#include "common/common_types.h"

namespace Common::detail {

enum class AffinityRead : u8 { Read, Exited, Failed };
enum class AffinityWrite : u8 { Set, Exited, Failed };

enum class ThreadOwnership : u8 { Own, Gone, Unknown };
struct ThreadAccess {

    bool (*list)(void* context, void (*visit)(void*, int), void* visit_context);

    ThreadOwnership (*owner)(void* context, int tid);

    AffinityRead (*read)(void* context, int tid, void* mask, std::size_t size);

    AffinityWrite (*write)(void* context, int tid, const void* mask, std::size_t size);
    void* context;
};

[[nodiscard]] inline cpu_set_t TakenCpus(const cpu_set_t& before, const cpu_set_t& left) noexcept {
    cpu_set_t taken;
    CPU_ZERO(&taken);
    for (int cpu = 0; cpu < CPU_SETSIZE; ++cpu) {
        if (CPU_ISSET(cpu, &before) && !CPU_ISSET(cpu, &left)) {
            CPU_SET(cpu, &taken);
        }
    }
    return taken;
}

[[nodiscard]] inline cpu_set_t RestoredMask(const cpu_set_t& current,
                                            const cpu_set_t& taken) noexcept {
    cpu_set_t restored;
    CPU_OR(&restored, &current, &taken);
    return restored;
}

[[nodiscard]] ThreadAccess ProcessThreadAccess() noexcept;

std::optional<size_t> ReserveCpusForCurrentThread(std::span<const u32> cpus,
                                                  const ThreadAccess& access) noexcept;
void ReleaseReservedCpus(const ThreadAccess& access) noexcept;

}

#endif
