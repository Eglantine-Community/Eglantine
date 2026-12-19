// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include <dynarmic/interface/exclusive_monitor.h>
#include "dynarmic/tests/A64/testenv.h"

TEST_CASE("Dynarmic preserves live scalar and vector values across spills", "[dynarmic]") {
    A64TestEnv env;
    Dynarmic::A64::UserConfig config{};
    config.callbacks = &env;
    config.code_cache_size = 8 * 1024 * 1024;
    Dynarmic::A64::Jit jit{config};
    auto regs = jit.GetRegisters();
    auto vectors = jit.GetVectors();
    for (u32 i = 0; i < regs.size(); ++i) {
        regs[i] = (u64{i} + 1) * 0x9e3779b97f4a7c15ULL;
        vectors[i] = {regs[i], ~regs[i]};
    }
    jit.SetRegisters(regs);
    jit.SetVectors(vectors);

    for (u32 round = 0; round < 4; ++round) {
        for (u32 i = 0; i < regs.size(); ++i) {
            const u32 n = (i + 7) % 31;
            const u32 m = round == 2 ? n : (i + 17) % 31;
            const u32 operands = (m << 16) | (n << 5) | i;
            env.code_mem.push_back(0x8b000000 | operands);
            regs[i] = regs[n] + regs[m];
            env.code_mem.push_back(0x4ee08400 | operands);
            for (size_t lane = 0; lane < 2; ++lane) {
                vectors[i][lane] = vectors[n][lane] + vectors[m][lane];
            }
        }
    }
    env.code_mem.push_back(0x14000000);
    env.ticks_left = env.code_mem.size();
    jit.Run();
    CHECK(jit.GetRegisters() == regs);
    CHECK(jit.GetVectors() == vectors);
    CHECK(jit.GetPC() == (env.code_mem.size() - 1) * sizeof(u32));
}

TEST_CASE("ExclusiveMonitor keeps per-processor reservations separate", "[dynarmic]") {
    Dynarmic::ExclusiveMonitor monitor{4};
    constexpr Dynarmic::VAddr first = 0x1000;
    constexpr Dynarmic::VAddr second = 0x2000;
    constexpr u64 failed = ~u64{0};

    const auto mark = [&](size_t processor, Dynarmic::VAddr address, u64 value) {
        return monitor.ReadAndMark<u64>(processor, address, [value] { return value; });
    };
    const auto store = [&](size_t processor, Dynarmic::VAddr address) {
        u64 saved{};
        if (!monitor.DoExclusiveOperation<u64>(processor, address, [&](u64 expected) {
                saved = expected;
                return true;
            })) {
            return failed;
        }
        return saved;
    };

    CHECK(mark(0, first, 7) == 7);
    CHECK(mark(1, first, 7) == 7);
    CHECK(mark(2, second, 21) == 21);
    CHECK(store(1, first) == 7);
    CHECK(store(0, first) == failed);
    CHECK(store(2, second) == 21);
    CHECK(store(2, second) == failed);

    CHECK(mark(3, first, 9) == 9);
    monitor.ClearProcessor(3);
    CHECK(store(3, first) == failed);

    CHECK(mark(0, first, 1) == 1);
    CHECK(mark(2, second, 2) == 2);
    monitor.Clear();
    CHECK(store(0, first) == failed);
    CHECK(store(2, second) == failed);
}
