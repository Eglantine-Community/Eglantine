// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <mutex>
#include <string_view>
#include <vector>

#include "common/common_types.h"

namespace Common::CrashDiagnostics {

constexpr size_t MaxIpcCalls = 24;
constexpr size_t MaxServiceLength = 64;
constexpr size_t MaxFunctionLength = 96;

struct IpcCall {
    u32 at_s{};
    u32 command{};
    u32 result{};
    std::array<char, MaxServiceLength + 1> service{};
    std::array<char, MaxFunctionLength + 1> function{};
};

void Reset();
void RecordIpcCall(std::string_view service, std::string_view function, u32 command,
                   u32 result);
std::vector<IpcCall> RecentIpcCalls();

}
