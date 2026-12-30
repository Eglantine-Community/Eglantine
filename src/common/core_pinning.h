// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Adapted from https://github.com/zortos293/Lichii/commit/b04bdf269eed410d1fa985d434cee2e12dc17112

#pragma once

#include <cstddef>
#include <filesystem>
#include <optional>
#include <span>
#include <string_view>
#include <vector>

#include "common/common_types.h"

namespace Common {

struct LogicalProcessor {
    u32 id;
    u32 core;
    u8 efficiency_class;
    u32 cache_domain = 0;
};

constexpr std::size_t MinCoresForGpuThreadPinning = 6;
constexpr std::size_t MinCoresForDedicatedRenderThread = 8;
constexpr std::size_t CoresForGpuBackCorePinning = 4;

struct GpuThreadPinning {
    std::size_t performance_cores{};
    std::size_t domain_cores{};
    std::vector<u32> front;
    std::vector<u32> back;
    std::vector<u32> render;
    std::vector<u32> guest;
    bool single_cache_domain{};
    bool render_core_dedicated{};
    bool back_core_reserved{};
};

constexpr std::size_t NvnGuestCoreThreads = 6;

struct NvnThreadPinning {
    std::vector<std::vector<u32>> guest;
    std::vector<u32> replay;
    std::vector<u32> encode;
};

enum class PinnedRole : u32 {
    GpuFront,
    GpuBack,
    GpuRender,
    GuestCore,
};

[[nodiscard]] GpuThreadPinning PlanGpuThreadPinning(
    std::span<const LogicalProcessor> processors);
[[nodiscard]] std::vector<u32> ParseCpuList(std::string_view list);
[[nodiscard]] bool GpuThreadPinningEnabled();
void PinCurrentThread(PinnedRole role);

[[nodiscard]] std::optional<u32> L3CacheDomain(const std::filesystem::path& cpu_directory);
[[nodiscard]] NvnThreadPinning PlanNvnThreadPinning(std::span<const LogicalProcessor> processors);
void PinNvnThreads();
void ClearInheritedNvnPin();

class NvnPinnedThread {
public:
    static constexpr std::size_t Replay = NvnGuestCoreThreads;
    static constexpr std::size_t Encode = NvnGuestCoreThreads + 1;
    static constexpr std::size_t Slots = NvnGuestCoreThreads + 2;

    explicit NvnPinnedThread(std::size_t slot);
    ~NvnPinnedThread();
    NvnPinnedThread(const NvnPinnedThread&) = delete;
    NvnPinnedThread& operator=(const NvnPinnedThread&) = delete;

private:
    [[maybe_unused]] std::size_t slot;
};

}
