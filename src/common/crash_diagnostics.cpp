// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <span>

#include "common/crash_diagnostics.h"
#include "common/crash_record.h"

namespace Common::CrashDiagnostics {
namespace {

std::mutex ipc_mutex;
std::array<IpcCall, MaxIpcCalls> ipc_ring{};
u64 ipc_total{};

bool IsTokenChar(char c) {
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') ||
           c == '_' || c == ':' || c == '.' || c == '-' || c == '<' || c == '>' || c == '~' ||
           c == ',' || c == '*';
}

void CopyToken(std::span<char> out, std::string_view text) {
    size_t at = 0;
    for (const char c : text) {
        if (at + 1 >= out.size()) {
            break;
        }
        out[at++] = IsTokenChar(c) ? c : '_';
    }
    out[at] = '\0';
}

}

void Reset() {
    std::scoped_lock lock{ipc_mutex};
    ipc_ring = {};
    ipc_total = 0;
}

void RecordIpcCall(std::string_view service, std::string_view function, u32 command,
                   u32 result) {
    if (!CrashRecord::IsEnabled()) {
        return;
    }
    std::unique_lock lock{ipc_mutex, std::try_to_lock};
    if (!lock.owns_lock()) {
        return;
    }
    IpcCall& entry = ipc_ring[ipc_total % MaxIpcCalls];
    entry = {};
    entry.at_s = CrashRecord::ElapsedSeconds();
    entry.command = command;
    entry.result = result;
    CopyToken(entry.service, service);
    CopyToken(entry.function, function);
    ++ipc_total;
}

std::vector<IpcCall> RecentIpcCalls() {
    std::scoped_lock lock{ipc_mutex};
    const u64 count = std::min<u64>(ipc_total, MaxIpcCalls);
    std::vector<IpcCall> calls;
    calls.reserve(static_cast<size_t>(count));
    for (u64 i = ipc_total - count; i < ipc_total; ++i) {
        calls.push_back(ipc_ring[i % MaxIpcCalls]);
    }
    return calls;
}

}
