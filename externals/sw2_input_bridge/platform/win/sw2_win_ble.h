// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <cstdint>
#include <memory>

namespace Sw2Bridge::Win {

class WinBleTransport {
public:
    WinBleTransport();
    ~WinBleTransport();

    WinBleTransport(const WinBleTransport&) = delete;
    WinBleTransport& operator=(const WinBleTransport&) = delete;

    void Start();
    void Stop();
    void TriggerActiveScan(uint32_t duration_ms = 6000);
    void WakeRumbleSlot(uint32_t slot_index);
    void WakeAllRumble();

private:
    struct Impl;
    std::unique_ptr<Impl> impl_;
};

} // namespace Sw2Bridge::Win
