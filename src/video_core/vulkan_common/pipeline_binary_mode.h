// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstdlib>
#include <string_view>

namespace Vulkan {

enum class PipelineBinaryMode { Off, Uncached, Persist };

inline PipelineBinaryMode GetPipelineBinaryMode() {
    const char* const value = std::getenv("EDEN_NX2_NVN_PIPELINE_BINARY");
    if (value == nullptr) {
        return PipelineBinaryMode::Off;
    }
    const std::string_view mode{value};
    if (mode == "uncached") {
        return PipelineBinaryMode::Uncached;
    }
    if (mode == "1") {
        return PipelineBinaryMode::Persist;
    }
    return PipelineBinaryMode::Off;
}

} // namespace Vulkan
