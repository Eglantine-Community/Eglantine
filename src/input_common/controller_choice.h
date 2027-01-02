// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <cstddef>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

#include "common/param_package.h"

namespace InputCommon {

[[nodiscard]] inline bool IsGamepad(const Common::ParamPackage& params) {
    const std::string engine = params.Get("engine", "");
    return engine == "sdl" || engine == "joycon" || engine == "switch2_native" ||
           engine == "gcpad";
}

[[nodiscard]] inline bool IsBoundTo(const Common::ParamPackage& binding,
                                    const Common::ParamPackage& device) {
    const std::string guid = binding.Get("guid", "");
    return binding.Get("engine", "") == device.Get("engine", "") &&
           binding.Get("port", 0) == device.Get("port", 0) &&
           (device.Get("guid", "") == guid || device.Get("guid2", "") == guid);
}

[[nodiscard]] inline bool IsSameModel(const Common::ParamPackage& binding,
                                      const Common::ParamPackage& device) {
    constexpr std::size_t MODEL_BEGIN = 8;
    constexpr std::size_t MODEL_SIZE = 16;
    constexpr std::size_t GUID_SIZE = 32;
    const std::string left = binding.Get("guid", "");
    const std::string right = device.Get("guid", "");
    return binding.Get("engine", "") == "sdl" && device.Get("engine", "") == "sdl" &&
           left.size() == GUID_SIZE && right.size() == GUID_SIZE &&
           std::string_view{left}.substr(MODEL_BEGIN, MODEL_SIZE) ==
               std::string_view{right}.substr(MODEL_BEGIN, MODEL_SIZE);
}

[[nodiscard]] inline std::optional<std::size_t> ControllerToSelect(
    const std::vector<Common::ParamPackage>& devices,
    const std::vector<Common::ParamPackage>& bindings) {
    std::optional<std::size_t> choice;
    int best = 0;
    for (std::size_t index = 0; index < devices.size(); ++index) {
        const auto& device = devices[index];
        if (!IsGamepad(device)) {
            continue;
        }
        if (std::ranges::any_of(
                bindings, [&](const auto& binding) { return IsBoundTo(binding, device); })) {
            return std::nullopt;
        }
        const bool same_model = std::ranges::any_of(
            bindings, [&](const auto& binding) { return IsSameModel(binding, device); });
        const int rank = same_model ? 3 : device.Has("guid2") ? 2 : 1;
        if (rank > best) {
            best = rank;
            choice = index;
        }
    }
    return choice;
}

}
