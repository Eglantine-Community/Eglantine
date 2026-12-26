// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "core/arm/exclusive_monitor.h"
#include "core/memory.h"

namespace Core {

ExclusiveMonitor::ExclusiveMonitor(Memory::Memory& memory, std::size_t num_cores)
    : m_memory{memory}, m_reservations(num_cores) {}

ExclusiveMonitor::~ExclusiveMonitor() = default;

u32 ExclusiveMonitor::ExclusiveRead32(std::size_t core_index, VAddr addr) {
    const u32 value = m_memory.Read32(addr);
    m_reservations[core_index] = {addr, value, true};
    return value;
}

bool ExclusiveMonitor::ExclusiveWrite32(std::size_t core_index, VAddr addr, u32 value) {
    auto& reservation = m_reservations[core_index];
    const bool reserved = reservation.valid && reservation.address == addr;
    reservation.valid = false;
    return reserved && m_memory.WriteExclusive32(addr, value, reservation.value);
}

void ExclusiveMonitor::ClearExclusive(std::size_t core_index) {
    m_reservations[core_index].valid = false;
}

std::unique_ptr<Core::ExclusiveMonitor> MakeExclusiveMonitor(Memory::Memory& memory,
                                                             std::size_t num_cores) {
    return std::make_unique<Core::ExclusiveMonitor>(memory, num_cores);
}

}
