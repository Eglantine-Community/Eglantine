// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <memory>
#include <vector>

#include "common/common_types.h"

namespace Core::Memory {
class Memory;
}

namespace Core {

class ExclusiveMonitor {
public:
    ExclusiveMonitor(Memory::Memory& memory, std::size_t num_cores);
    ~ExclusiveMonitor();

    u32 ExclusiveRead32(std::size_t core_index, VAddr addr);
    bool ExclusiveWrite32(std::size_t core_index, VAddr addr, u32 value);
    void ClearExclusive(std::size_t core_index);

private:
    struct alignas(64) Reservation {
        VAddr address{};
        u32 value{};
        bool valid{};
    };

    Memory::Memory& m_memory;
    std::vector<Reservation> m_reservations;
};

std::unique_ptr<Core::ExclusiveMonitor> MakeExclusiveMonitor(Memory::Memory& memory,
                                                             std::size_t num_cores);

}
