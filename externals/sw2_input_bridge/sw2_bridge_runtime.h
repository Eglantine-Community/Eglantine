// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <cstdint>
#include <memory>
#include <string>

#include "sw2_input_bridge.h"

namespace Sw2Bridge {

enum class BleBackendKind : int {
    StandardWinRt = 0,
    WinUsbDirectHci = 1,
};

class Runtime {
public:
    Runtime();
    ~Runtime();

    Runtime(const Runtime&) = delete;
    Runtime& operator=(const Runtime&) = delete;

    void Start(const std::string& storage_dir_utf8);
    void Stop();
    void TriggerActiveScan(uint32_t duration_ms = 6000);
    void WakeRumbleSlot(uint32_t slot_index);
    void WakeAllRumble();
    void SleepAllControllers();
    void SleepSlot(uint32_t slot_index);
    void SetBleBackend(BleBackendKind backend);
    void SetSleepOnSuspend(bool enabled);
    std::string GetDiagnosticsText() const;

private:
    struct Impl;
    std::unique_ptr<Impl> impl_;
};

}
