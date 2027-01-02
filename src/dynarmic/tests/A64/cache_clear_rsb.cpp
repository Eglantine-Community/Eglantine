// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Adapted from https://github.com/zortos293/Lichii/commit/115ab2b87bc4968441a007b85f96fbac5af467a0

#include <catch2/catch_test_macros.hpp>

#include "dynarmic/tests/A64/testenv.h"

using namespace Dynarmic;

namespace {

constexpr u64 OuterFunction = 28;
constexpr u64 OuterReturn = 36;
constexpr u64 InnerFunction = 44;

constexpr u32 BranchLink(u64 from, u64 to) {
    return 0x94000000 | (static_cast<u32>((static_cast<s64>(to) - static_cast<s64>(from)) / 4) & 0x3FFFFFF);
}

constexpr u32 MoveImmediate(u32 rd, u32 imm) {
    return 0xD2800000 | (imm << 5) | rd;
}

struct ReturnEnv final : A64TestEnv {
    A64::Jit* jit = nullptr;
    u32 return_block_compiles = 0;

    std::optional<std::uint32_t> MemoryReadCode(u64 vaddr) override {
        return_block_compiles += vaddr == OuterReturn ? 1 : 0;
        return A64TestEnv::MemoryReadCode(vaddr);
    }

    void CallSVC(std::uint32_t) override {
        jit->HaltExecution();
    }
};

}

TEST_CASE("A64: returns after a full code cache clear reach the compiled code", "[a64]") {
    constexpr u32 blocks = 6000;
    constexpr u32 add_x4_1 = 0x91000484;
    constexpr u32 branch_next = 0x14000001;
    constexpr u32 cbz_x3 = 0xB4000003;
    constexpr u32 mov_x19_lr = 0xAA1E03F3;
    constexpr u32 mov_lr_x19 = 0xAA1303FE;
    constexpr u32 ret = 0xD65F03C0;
    constexpr u32 svc = 0xD4000001;

    ReturnEnv env;
    env.code_mem = {MoveImmediate(3, 0), BranchLink(4, OuterFunction),
                    BranchLink(8, OuterFunction), MoveImmediate(3, 1),
                    BranchLink(16, OuterFunction), MoveImmediate(6, 0x1234), svc};
    env.code_mem.insert(env.code_mem.end(),
                        {mov_x19_lr, BranchLink(32, InnerFunction), mov_lr_x19, ret});
    env.code_mem.push_back(cbz_x3 | ((2 * blocks + 1) << 5));
    for (u32 i = 0; i < blocks; ++i) {
        env.code_mem.insert(env.code_mem.end(), {add_x4_1, branch_next});
    }
    env.code_mem.push_back(ret);
    env.ticks_left = u64{1} << 40;

    A64::UserConfig config{};
    config.callbacks = &env;
    config.code_cache_size = (1u << 20) + (64u << 10);
    A64::Jit jit{config};
    env.jit = &jit;
    jit.SetPC(0);
    jit.Run();

    REQUIRE(env.return_block_compiles > 1);
    REQUIRE(jit.GetRegister(4) == blocks);
    REQUIRE(jit.GetRegister(6) == 0x1234);
    REQUIRE(jit.GetPC() == OuterFunction);
}
