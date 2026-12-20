// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstring>
#include <memory>
#include <string_view>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "core/memory/dmnt_cheat_vm.h"

namespace {

using Core::Memory::CheatEntry;
using Core::Memory::CheatProcessMetadata;
using Core::Memory::DmntCheatVm;

class RecordingCallbacks final : public DmntCheatVm::Callbacks {
public:
    void MemoryReadUnsafe(VAddr, void* data, u64 size) override {
        std::memset(data, 0, static_cast<std::size_t>(size));
    }

    void MemoryWriteUnsafe(VAddr address, const void* data, u64 size) override {
        u64 value{};
        std::memcpy(&value, data, static_cast<std::size_t>(size));
        writes.emplace_back(address, value);
    }

    u64 HidKeysDown() override {
        return 0;
    }

    void PauseProcess() override {}

    void ResumeProcess() override {}

    void DebugLog(u8, u64) override {}

    void CommandLog(std::string_view) override {
        ++command_logs;
    }

    bool IsCommandLogEnabled() const override {
        return log_enabled;
    }

    void FlushInvalidations() override {
        ++flushes;
    }

    bool log_enabled{};
    int command_logs{};
    int flushes{};
    std::vector<std::pair<VAddr, u64>> writes;
};

CheatEntry StoreStaticEntry(u64 value) {
    CheatEntry entry{};
    entry.enabled = true;
    entry.definition.num_opcodes = 3;
    entry.definition.opcodes[0] = 0x04000000;
    entry.definition.opcodes[1] = 0x1000;
    entry.definition.opcodes[2] = static_cast<u32>(value);
    return entry;
}

CheatProcessMetadata Metadata() {
    CheatProcessMetadata metadata{};
    metadata.main_nso_extents = {0x8000000, 0x1000000};
    return metadata;
}

}

TEST_CASE("Cheat VM flushes invalidations after each execution", "[core][cheats]") {
    auto callbacks = std::make_unique<RecordingCallbacks>();
    auto* const raw = callbacks.get();
    DmntCheatVm vm{std::move(callbacks)};
    REQUIRE(vm.LoadProgram({StoreStaticEntry(0x11223344)}));

    vm.Execute(Metadata());
    CHECK(raw->flushes == 1);
    CHECK(raw->command_logs == 0);
    REQUIRE(raw->writes.size() == 1);
    CHECK(raw->writes[0].first == 0x8001000);
    CHECK(raw->writes[0].second == 0x11223344);

    vm.Execute(Metadata());
    CHECK(raw->flushes == 2);
    CHECK(raw->command_logs == 0);
}

TEST_CASE("Cheat VM skips command trace formatting unless debug logging is enabled",
          "[core][cheats]") {
    auto callbacks = std::make_unique<RecordingCallbacks>();
    auto* const raw = callbacks.get();
    DmntCheatVm vm{std::move(callbacks)};
    REQUIRE(vm.LoadProgram({StoreStaticEntry(0x55)}));

    raw->log_enabled = true;
    vm.Execute(Metadata());
    CHECK(raw->flushes == 1);
    CHECK(raw->command_logs > 0);
}

TEST_CASE("Cheat VM flushes invalidations even when the program is empty", "[core][cheats]") {
    auto callbacks = std::make_unique<RecordingCallbacks>();
    auto* const raw = callbacks.get();
    DmntCheatVm vm{std::move(callbacks)};
    REQUIRE(vm.LoadProgram({}));

    vm.Execute(Metadata());
    CHECK(raw->flushes == 1);
    CHECK(raw->writes.empty());
}
