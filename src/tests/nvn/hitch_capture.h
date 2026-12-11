// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <array>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <optional>
#include <string>
#include <string_view>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/hitch_trace.h"
#include "tests/temp_path.h"

namespace Tests {

struct HitchRecord {
    u64 ns;
    u64 ordinal;
    u64 lane;
    u16 event;
    u16 reserved16;
    u32 reserved32;
    std::array<u64, 8> payload;
};
static_assert(sizeof(HitchRecord) == 96);

class HitchCapture {
public:
    explicit HitchCapture(bool enabled) {
        if (!enabled) {
            return;
        }
        directory.emplace("nvn-hitch-chain");
        path = directory->Path() / "trace.bin";
#ifdef _WIN32
        const auto* old = _wgetenv(L"EDEN_NX2_HITCH_CHAIN");
        previous = old ? old : L"";
        const int changed = _wputenv_s(L"EDEN_NX2_HITCH_CHAIN", path.c_str());
#else
        const auto* old = std::getenv("EDEN_NX2_HITCH_CHAIN");
        previous = old ? old : "";
        const int changed = setenv("EDEN_NX2_HITCH_CHAIN", path.c_str(), 1);
#endif
        REQUIRE(changed == 0);
        Common::HitchTrace::Initialize();
        const bool running = Common::HitchTrace::Enabled();
        RestoreEnvironment();
        REQUIRE(running);
    }

    ~HitchCapture() {
        if (directory.has_value()) {
            Common::HitchTrace::Close();
        }
    }

    std::vector<HitchRecord> Finish() {
        Common::HitchTrace::Close();
        std::ifstream output{path, std::ios::binary};
        std::array<char, 8> magic{};
        REQUIRE(output.read(magic.data(), magic.size()));
        CHECK((std::string_view{magic.data(), magic.size()} == "EDHITCH1"));
        std::vector<HitchRecord> records;
        HitchRecord record{};
        while (output.read(reinterpret_cast<char*>(&record), sizeof(record))) {
            records.push_back(record);
        }
        CHECK(output.gcount() == 0);
        REQUIRE_FALSE(records.empty());
        CHECK(records.back().event == 65535);
        CHECK(records.back().payload[1] == 0);
        for (const auto& row : records) {
            if (row.event == 65528) {
                CHECK(row.payload[1] == 0);
            }
        }
        return records;
    }

private:
    void RestoreEnvironment() const {
#ifdef _WIN32
        _wputenv_s(L"EDEN_NX2_HITCH_CHAIN", previous.c_str());
#else
        if (previous.empty()) {
            unsetenv("EDEN_NX2_HITCH_CHAIN");
        } else {
            setenv("EDEN_NX2_HITCH_CHAIN", previous.c_str(), 1);
        }
#endif
    }

    std::optional<TempDir> directory;
    std::filesystem::path path;
    std::filesystem::path::string_type previous;
};

} // namespace Tests
