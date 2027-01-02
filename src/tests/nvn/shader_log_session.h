// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <filesystem>
#include <optional>
#include <string>
#include <string_view>

#include <fmt/format.h>

#include "common/common_types.h"
#include "common/switches.h"
#include "tests/temp_path.h"
#include "video_core/shader_log.h"

namespace NvnTest {

class ShaderLogSession {
public:
    ShaderLogSession() {
        for (size_t i = 0; i < NAMES.size(); ++i) {
            if (const char* value = Common::Switch::Find(NAMES[i])) {
                saved[i] = value;
            }
        }
        Common::Switch::Set(NAMES[0], "1");
        Common::Switch::Set(NAMES[1], root.Path().string());
        VideoCommon::ShaderLog::Start();
        VideoCommon::ShaderLog::SetTitle(1, "test");
    }

    ~ShaderLogSession() {
        VideoCommon::ShaderLog::Stop();
        for (size_t i = 0; i < NAMES.size(); ++i) {
            Common::Switch::Set(NAMES[i], saved[i] ? std::optional<std::string_view>{*saved[i]}
                                                   : std::nullopt);
        }
    }

    ShaderLogSession(const ShaderLogSession&) = delete;
    ShaderLogSession& operator=(const ShaderLogSession&) = delete;

    void Finish() {
        VideoCommon::ShaderLog::Stop();
    }

    [[nodiscard]] bool Wrote(u64 hash, std::string_view suffix) const {
        const std::string name = fmt::format("{:016x}{}", hash, suffix);
        for (const auto& entry : std::filesystem::recursive_directory_iterator(root.Path())) {
            if (entry.path().filename() == name) {
                return entry.is_regular_file() && entry.file_size() != 0;
            }
        }
        return false;
    }

private:
    static constexpr std::array<std::string_view, 2> NAMES{"EDEN_NX2_SHADER_LOG",
                                                            "EDEN_NX2_SHADER_LOG_DIR"};
    std::array<std::optional<std::string>, 2> saved;
    Tests::TempDir root{"eglantine-shader-log"};
};

}
