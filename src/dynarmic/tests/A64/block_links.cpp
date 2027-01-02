// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Lichii Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// Adapted from https://github.com/zortos293/Lichii/commit/99266633a3be6863cf71b30ef220875ecced7560

#include <array>
#include <cstddef>

#include <catch2/catch_test_macros.hpp>
#ifndef _WIN32
#include <csignal>
#include <sys/mman.h>
#include <unistd.h>

#include <catch2/reporters/catch_reporter_event_listener.hpp>
#include <catch2/reporters/catch_reporter_registrars.hpp>
#endif

#include "dynarmic/tests/A64/testenv.h"

using namespace Dynarmic;

namespace {

constexpr u32 Svc = 0xD4000001;
constexpr u64 FallbackValue = 0xF000'0000'0000'0000;
constexpr u64 ArenaValue = 0xA000'0000'0000'0000;

constexpr u32 AddImmediate(u32 rd, u32 rn, u32 imm) {
    return 0x91000000 | (imm << 10) | (rn << 5) | rd;
}

constexpr u32 Branch(u64 from, u64 to) {
    return 0x14000000 | (static_cast<u32>((to - from) / 4) & 0x3FFFFFF);
}

struct LinkEnv final : A64TestEnv {
    A64::Jit* jit = nullptr;
    u32 fallback_reads = 0;

    u64 MemoryRead(u64 vaddr, size_t) override {
        ++fallback_reads;
        return FallbackValue | vaddr;
    }

    void CallSVC(std::uint32_t) override {
        jit->HaltExecution();
    }
};

A64::UserConfig Config(LinkEnv& env) {
    A64::UserConfig config{};
    config.callbacks = &env;
    config.enable_cycle_counting = false;
    return config;
}

}

TEST_CASE("A64: linked blocks follow a target that is compiled again", "[a64]") {
    constexpr u64 target = 16;
    constexpr u64 second_source = 32;
    LinkEnv env;
    env.code_mem.assign(16, Svc);
    env.code_mem[0] = AddImmediate(0, 0, 1);
    env.code_mem[1] = Branch(4, target);
    env.code_mem[target / 4] = AddImmediate(1, 1, 2);
    env.code_mem[second_source / 4] = AddImmediate(0, 0, 3);
    env.code_mem[second_source / 4 + 1] = Branch(second_source + 4, target);
    A64::Jit jit{Config(env)};
    env.jit = &jit;

    const auto run = [&jit](u64 pc) {
        jit.SetRegister(0, 0);
        jit.SetRegister(1, 0);
        jit.SetPC(pc);
        jit.Run();
        return std::array{jit.GetRegister(0), jit.GetRegister(1)};
    };
    for (const u32 imm : {2u, 5u, 7u, 9u}) {
        INFO("the target adds " << imm);
        env.code_mem[target / 4] = AddImmediate(1, 1, imm);
        jit.InvalidateCacheRange(target, 4);
        for (int repeat = 0; repeat < 2; ++repeat) {
            REQUIRE(run(0) == std::array<u64, 2>{1, imm});
            REQUIRE(run(second_source) == std::array<u64, 2>{3, imm});
        }
    }
}

#ifndef _WIN32
namespace {

struct sigaction jit_fault_action{};

class JitFaultAction final : public Catch::EventListenerBase {
public:
    using Catch::EventListenerBase::EventListenerBase;

    void testRunStarting(const Catch::TestRunInfo&) override {
        LinkEnv env;
        const A64::Jit jit{Config(env)};
        sigaction(SIGSEGV, nullptr, &jit_fault_action);
    }
};

CATCH_REGISTER_LISTENER(JitFaultAction)

constexpr u32 LoadX(u32 rt, u32 rn) {
    return 0xF9400000 | (rn << 5) | rt;
}

}

TEST_CASE("A64: a fastmem fault resumes at the access that faulted", "[a64]") {
    const std::size_t page = static_cast<std::size_t>(sysconf(_SC_PAGESIZE));
    void* const map = mmap(nullptr, page * 4, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    REQUIRE(map != MAP_FAILED);
    for (std::size_t i = 0; i < page * 4 / sizeof(u64); ++i) {
        static_cast<u64*>(map)[i] = ArenaValue | (i * sizeof(u64));
    }
    REQUIRE(mprotect(static_cast<std::byte*>(map) + page * 2, page, PROT_NONE) == 0);

    struct sigaction test_action{};
    REQUIRE(sigaction(SIGSEGV, &jit_fault_action, &test_action) == 0);
    for (std::size_t faulting = 0; faulting < 4; ++faulting) {
        INFO("fault at load " << faulting);
        std::array<u64, 4> addresses{0x10, page + 0x20, page * 2 + 0x30, page * 3 + 0x40};
        std::swap(addresses[faulting], addresses[2]);

        LinkEnv env;
        A64::UserConfig config = Config(env);
        config.fastmem_pointer = reinterpret_cast<uintptr_t>(map);
        config.fastmem_address_space_bits = 64;
        config.recompile_on_fastmem_failure = false;
        A64::Jit jit{config};
        env.jit = &jit;
        for (u32 i = 0; i < 4; ++i) {
            env.code_mem.push_back(LoadX(2 + i, 10 + i));
            jit.SetRegister(10 + i, addresses[i]);
        }
        env.code_mem.push_back(Svc);
        jit.SetPC(0);
        jit.Run();

        for (u32 i = 0; i < 4; ++i) {
            CHECK(jit.GetRegister(2 + i) == ((i == faulting ? FallbackValue : ArenaValue) | addresses[i]));
        }
        CHECK(env.fallback_reads == 1);
    }
    sigaction(SIGSEGV, &test_action, nullptr);
    munmap(map, page * 4);
}
#endif
