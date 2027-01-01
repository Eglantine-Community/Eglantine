// SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#pragma once

#ifdef __linux__
#include <functional>
#include <string>
#endif
#include "common/common_types.h"

namespace Common {

struct MemoryInfo {
    u64 TotalPhysicalMemory{};
    u64 AvailablePhysicalMemory{};
    u64 TotalSwapMemory{};
    u64 CommitUsedMemory{};
    u64 CommitLimitMemory{};
};

struct HostMemoryBudget {
    u64 capacity{};
    u64 available{};
    bool constrained{};
    bool stalled{};
    bool known{};
};

[[nodiscard]] HostMemoryBudget GetHostMemoryBudget();
[[nodiscard]] u64 GetAvailablePhysicalMemory();
[[nodiscard]] const MemoryInfo& GetMemInfo();

#ifdef __linux__
namespace Detail {
using MemoryFileReader = std::function<std::string(const std::string&)>;
[[nodiscard]] HostMemoryBudget ApplyLinuxMemoryLimits(HostMemoryBudget host,
                                                      const MemoryFileReader& read);
}
#endif

}
