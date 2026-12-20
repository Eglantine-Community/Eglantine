// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Zortos
// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted from https://github.com/zortos293/Lichii/pull/2344

#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>

#include <catch2/catch_test_macros.hpp>

#include "common/fs/path_util.h"
#include "common/settings.h"
#include "frontend_common/config.h"
#include "tests/temp_path.h"

namespace {

class TestConfig final : public Config {
public:
    TestConfig(const std::string& config_name, ConfigType config_type) : Config(config_type) {
        Initialize(config_name);
    }

    void ReloadAllValues() override {}
    void SaveAllValues() override {}
    void ReadHidbusValues() override {}
    void ReadDebugControlValues() override {}
    void ReadPathValues() override {}
    void ReadShortcutValues() override {}
    void ReadUIValues() override {}
    void ReadUIGamelistValues() override {}
    void ReadUILayoutValues() override {}
    void ReadMultiplayerValues() override {}
    void SaveHidbusValues() override {}
    void SaveDebugControlValues() override {}
    void SavePathValues() override {}
    void SaveShortcutValues() override {}
    void SaveUIValues() override {}
    void SaveUIGamelistValues() override {}
    void SaveUILayoutValues() override {}
    void SaveMultiplayerValues() override {}
    std::vector<Settings::BasicSetting*>& FindRelevantList(Settings::Category category) override {
        return Settings::values.linkage.by_category[category];
    }
};

std::string ReadText(const std::filesystem::path& path) {
    std::ifstream in(path, std::ios::binary);
    std::ostringstream out;
    out << in.rdbuf();
    return out.str();
}

void WriteText(const std::filesystem::path& path, const std::string& text) {
    std::filesystem::create_directories(path.parent_path());
    std::ofstream out(path, std::ios::binary | std::ios::trunc);
    out << text;
}

}

TEST_CASE("Precompile All Shaders sets only that game's precache to Always", "[frontend]") {
    const auto previous = Common::FS::GetEdenPath(Common::FS::EdenPath::ConfigDir);
    const auto root = Tests::UniqueTempPath("eglantine-config-test");
    std::filesystem::create_directories(root);
    Common::FS::SetEdenPath(Common::FS::EdenPath::ConfigDir, root);

    Settings::RestoreGlobalState(false);
    Settings::values.precache_shaders.SetGlobal(true);
    Settings::values.precache_shaders.SetValue(Settings::PrecacheShaders::Off);

    const auto global_file = root / "qt-config.ini";
    const auto other_file = root / "custom" / "0100000000000002.ini";
    WriteText(global_file, "[Renderer]\nprecache_shaders = 0\n");
    WriteText(other_file, "[Renderer]\nprecache_shaders/default = false\n"
                          "precache_shaders/use_global = true\n");

    Config::SaveGameValue("0100000000000001", Settings::values.precache_shaders,
                          std::to_string(static_cast<u32>(Settings::PrecacheShaders::Always)));

    REQUIRE(ReadText(global_file) == "[Renderer]\nprecache_shaders = 0\n");
    REQUIRE(ReadText(other_file) == "[Renderer]\nprecache_shaders/default = false\n"
                                   "precache_shaders/use_global = true\n");
    REQUIRE(Settings::values.precache_shaders.UsingGlobal());
    REQUIRE(Settings::values.precache_shaders.GetValue() == Settings::PrecacheShaders::Off);

    const auto game_file = root / "custom" / "0100000000000001.ini";
    REQUIRE(std::filesystem::exists(game_file));
    {
        TestConfig game{"0100000000000001", Config::ConfigType::PerGameConfig};
        REQUIRE_FALSE(Settings::values.precache_shaders.UsingGlobal());
        REQUIRE(Settings::values.precache_shaders.GetValue() == Settings::PrecacheShaders::Always);
        REQUIRE(Settings::values.precache_shaders.GetValue(true) == Settings::PrecacheShaders::Off);
    }
    Settings::RestoreGlobalState(false);
    {
        TestConfig other{"0100000000000002", Config::ConfigType::PerGameConfig};
        REQUIRE(Settings::values.precache_shaders.UsingGlobal());
        REQUIRE(Settings::values.precache_shaders.GetValue() == Settings::PrecacheShaders::Off);
    }
    Settings::RestoreGlobalState(false);
    Common::FS::SetEdenPath(Common::FS::EdenPath::ConfigDir, previous);
    std::error_code ec;
    std::filesystem::remove_all(root, ec);
}
