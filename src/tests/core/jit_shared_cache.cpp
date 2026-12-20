// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <array>
#include <atomic>
#include <memory>
#include <optional>
#include <thread>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#include "common/common_types.h"

#ifdef __GNUC__
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wshadow"
#endif
#include "dynarmic/interface/A64/a64.h"
#include "dynarmic/interface/exclusive_monitor.h"
#include "dynarmic/interface/jit_stats.h"
#ifdef __GNUC__
#pragma GCC diagnostic pop
#endif

namespace {

using namespace Dynarmic;
using Vector = A64::Vector;

constexpr u64 CallerBase = 0x1000;
constexpr u64 MutableBase = 0x2000;
constexpr u64 WriterBase = 0x3000;
constexpr u64 InvalidateBase = 0x4000;
constexpr u64 FastmemBase = 0x5000;
constexpr u64 LargeCallerBase = 0x6000;
constexpr u64 LargeFuncBase = 0x2000'0000;
constexpr u64 DataAddress = 0x400;
constexpr u64 CounterAddress = 0x8000;
constexpr u64 DataValue = 0x1234'5678'9ABC'DEF0ull;
constexpr u64 FuncBase = 0x1000'0000;

constexpr size_t Runners = 4;
constexpr u64 Rounds = 4;
constexpr u64 Iterations = 20000;

constexpr u32 Movz(u32 d, u64 imm) { return 0xD2800000 | u32(imm & 0xFFFF) << 5 | d; }
constexpr u32 AddReg(u32 d, u32 n, u32 m) { return 0x8B000000 | m << 16 | n << 5 | d; }
constexpr u32 AddImm(u32 d, u32 n, u32 imm) { return 0x91000000 | imm << 10 | n << 5 | d; }
constexpr u32 SubsImm(u32 d, u32 n, u32 imm) { return 0xF1000000 | imm << 10 | n << 5 | d; }
constexpr u32 CmpReg(u32 n, u32 m) { return 0xEB000000 | m << 16 | n << 5 | 31; }
constexpr u32 Blr(u32 n) { return 0xD63F0000 | n << 5; }
constexpr u32 Bl(s64 offset) { return 0x94000000 | (u32(offset / 4) & 0x3FFFFFF); }
constexpr u32 BCond(s32 offset, u32 cond) { return 0x54000000 | (u32(offset / 4) & 0x7FFFF) << 5 | cond; }
constexpr u32 CbnzW(u32 t, s32 offset) { return 0x35000000 | (u32(offset / 4) & 0x7FFFF) << 5 | t; }
constexpr u32 Ldaxr(u32 t, u32 n) { return 0xC85FFC00 | n << 5 | t; }
constexpr u32 Stlxr(u32 s, u32 t, u32 n) { return 0xC800FC00 | s << 16 | n << 5 | t; }
constexpr u32 Ldr(u32 t, u32 n) { return 0xF9400000 | n << 5 | t; }
constexpr u32 Svc(u32 imm) { return 0xD4000001 | imm << 5; }
constexpr u32 Ret = 0xD65F03C0;
constexpr u32 Nop = 0xD503201F;
constexpr u32 CondNe = 1;
constexpr u32 CondLo = 3;

constexpr std::array<u32, 13> Caller{
    Blr(3),
    Bl(s64(MutableBase) - s64(CallerBase + 4)),
    CmpReg(5, 6),
    BCond(9 * 4, CondLo),
    Ldaxr(9, 8),
    AddImm(9, 9, 1),
    Stlxr(10, 9, 8),
    CbnzW(10, -3 * 4),
    AddImm(3, 3, 16),
    SubsImm(1, 1, 1),
    BCond(-10 * 4, CondNe),
    Svc(0),
    Svc(1),
};

constexpr std::array<u32, 5> LargeCaller{
    Blr(3),
    AddImm(3, 3, 32),
    SubsImm(1, 1, 1),
    BCond(-12, CondNe),
    Svc(0),
};

struct Guest {
    std::atomic<u64> version{1};
    std::atomic<u64> published{1};
    std::atomic<u64> counter{0};
    std::atomic<u64> data{DataValue};
};

class Env final : public A64::UserCallbacks {
public:
    explicit Env(Guest& guest_) : guest{guest_} {}

    Guest& guest;
    A64::Jit* jit = nullptr;
    std::optional<u32> svc;

    std::optional<u32> MemoryReadCode(u64 vaddr) override {
        if (vaddr - CallerBase < Caller.size() * 4) {
            return Caller[(vaddr - CallerBase) / 4];
        }
        if (vaddr == MutableBase) {
            return Movz(5, guest.version.load());
        }
        if (vaddr == MutableBase + 4) {
            return Ret;
        }
        if (vaddr == WriterBase) {
            return Bl(s64(MutableBase) - s64(WriterBase));
        }
        if (vaddr == WriterBase + 4) {
            return Svc(0);
        }
        if (vaddr == InvalidateBase) {
            return Movz(5, guest.version.load());
        }
        if (vaddr == InvalidateBase + 4) {
            return Svc(0);
        }
        if (vaddr == FastmemBase) {
            return Ldr(0, 1);
        }
        if (vaddr == FastmemBase + 4) {
            return Svc(0);
        }
        if (vaddr - LargeCallerBase < LargeCaller.size() * 4) {
            return LargeCaller[(vaddr - LargeCallerBase) / 4];
        }
        if (vaddr >= LargeFuncBase) {
            const u64 i = (vaddr - LargeFuncBase) / 32;
            const std::array<u32, 8> func{Movz(2, i & 0xFFFF), AddReg(0, 0, 2), AddReg(0, 0, 2),
                                           AddReg(0, 0, 2), AddReg(0, 0, 2), Ret, Nop, Nop};
            return func[(vaddr - LargeFuncBase) / 4 % 8];
        }
        if (vaddr >= FuncBase) {
            const u64 i = (vaddr - FuncBase) / 16;
            const std::array<u32, 4> func{Movz(2, i), AddReg(0, 0, 2), Ret, Nop};
            return func[(vaddr - FuncBase) / 4 % 4];
        }
        return Svc(2);
    }
    u64 MemoryRead(u64 vaddr, size_t size) override {
        if (vaddr == CounterAddress && size == 8) {
            return guest.counter.load();
        }
        if (vaddr == DataAddress && size == 8) {
            return guest.data.load();
        }
        return 0;
    }
    Vector MemoryRead128(u64) override { return {}; }
    void MemoryWrite(u64, u64, size_t) override { svc = 3; }
    void MemoryWrite128(u64, Vector) override { svc = 3; }
    bool MemoryWriteExclusive64(u64 vaddr, u64 value, u64 expected) override {
        return vaddr == CounterAddress && guest.counter.compare_exchange_strong(expected, value);
    }
    void CallSVC(u32 imm) override {
        svc = imm;
        jit->HaltExecution();
    }
    void ExceptionRaised(u64, A64::Exception) override {
        svc = 4;
        jit->HaltExecution();
    }
    void AddTicks(u64) override {}
    u64 GetTicksRemaining() override { return 0; }
    u64 GetCNTPCT() override { return 0; }
};

A64::UserConfig Config(Env& env, ExclusiveMonitor& monitor, std::shared_ptr<A64::SharedCodeCache> cache, u8 id) {
    A64::UserConfig config{};
    config.callbacks = &env;
    config.global_monitor = &monitor;
    config.processor_id = id;
    config.shared_code_cache = std::move(cache);
    config.code_cache_size = 8 * 1024 * 1024;
    config.enable_cycle_counting = false;
    return config;
}

void RunToSvc(A64::Jit& jit, Env& env) {
    env.svc.reset();
    while (!env.svc) {
        jit.Run();
    }
}

u64 Compiled() {
    return g_jit_stats.blocks_compiled.load(std::memory_order_relaxed);
}

u64 FullClears() {
    return g_jit_stats.code_cache_full.load(std::memory_order_relaxed);
}

u64 FastmemRecompiles() {
    return g_jit_stats.fastmem_recompiles.load(std::memory_order_relaxed);
}

}

TEST_CASE("Shared code cache compiles a block once and serves every Jit", "[jit_shared_cache]") {
    Guest guest;
    ExclusiveMonitor monitor{2};
    const auto cache = A64::MakeSharedCodeCache();
#ifdef DYNARMIC_ENABLE_NO_EXECUTE_SUPPORT
    REQUIRE_FALSE(cache);
#else
    REQUIRE(cache);
#endif

    Env first{guest};
    Env second{guest};
    A64::Jit jit1{Config(first, monitor, cache, 0)};
    A64::Jit jit2{Config(second, monitor, cache, 1)};
    first.jit = &jit1;
    second.jit = &jit2;
    const u64 before = Compiled();
    for (auto* env : {&first, &second}) {
        env->jit->SetPC(0);
        RunToSvc(*env->jit, *env);
        REQUIRE(env->svc == 2);
    }
    CHECK(Compiled() - before == (cache ? 1u : 2u));
}

TEST_CASE("Jits without a shared cache keep private code caches", "[jit_shared_cache]") {
    Guest guest;
    ExclusiveMonitor monitor{2};
    Env first{guest};
    Env second{guest};
    A64::Jit jit1{Config(first, monitor, nullptr, 0)};
    A64::Jit jit2{Config(second, monitor, nullptr, 1)};
    first.jit = &jit1;
    second.jit = &jit2;
    const u64 before = Compiled();
    for (auto* env : {&first, &second}) {
        env->jit->SetPC(0);
        RunToSvc(*env->jit, *env);
        REQUIRE(env->svc == 2);
    }
    CHECK(Compiled() - before == 2);
}

TEST_CASE("Range invalidation drops a shared block for every Jit", "[jit_shared_cache]") {
    Guest guest;
    ExclusiveMonitor monitor{2};
    const auto cache = A64::MakeSharedCodeCache();
    if (!cache) {
        SKIP("This build does not share executable memory");
    }
    Env first{guest};
    Env second{guest};
    A64::Jit jit1{Config(first, monitor, cache, 0)};
    A64::Jit jit2{Config(second, monitor, cache, 1)};
    first.jit = &jit1;
    second.jit = &jit2;

    for (auto* env : {&first, &second}) {
        env->jit->SetPC(InvalidateBase);
        RunToSvc(*env->jit, *env);
        REQUIRE(env->svc == 0);
        CHECK(env->jit->GetRegister(5) == 1);
    }
    const u64 before = Compiled();
    guest.version.store(2);
    jit1.InvalidateCacheRange(InvalidateBase, 8);
    for (auto* env : {&first, &second}) {
        env->jit->SetPC(InvalidateBase);
        RunToSvc(*env->jit, *env);
        REQUIRE(env->svc == 0);
        CHECK(env->jit->GetRegister(5) == 2);
    }
    CHECK(Compiled() - before == 1);
}

TEST_CASE("Fastmem fault evicts one shared block and recompiles without fastmem", "[jit_shared_cache]") {
    Guest guest;
    ExclusiveMonitor monitor{2};
    const auto cache = A64::MakeSharedCodeCache();
    if (!cache) {
        SKIP("This build does not share executable memory");
    }
    Env first{guest};
    Env second{guest};
    auto config1 = Config(first, monitor, cache, 0);
    auto config2 = Config(second, monitor, cache, 1);
    config1.fastmem_pointer = std::uintptr_t{0};
    config2.fastmem_pointer = std::uintptr_t{0};
    config1.fastmem_address_space_bits = 16;
    config2.fastmem_address_space_bits = 16;
    A64::Jit jit1{config1};
    A64::Jit jit2{config2};
    first.jit = &jit1;
    second.jit = &jit2;

    const u64 compiled_before = Compiled();
    const u64 recompiles_before = FastmemRecompiles();
    jit1.SetRegister(1, DataAddress);
    jit1.SetPC(FastmemBase);
    RunToSvc(jit1, first);
    REQUIRE(first.svc == 0);
    CHECK(jit1.GetRegister(0) == DataValue);
    CHECK(Compiled() - compiled_before == 1);
    CHECK(FastmemRecompiles() - recompiles_before == 1);

    const u64 after_fault = Compiled();
    jit2.SetRegister(1, DataAddress);
    jit2.SetPC(FastmemBase);
    RunToSvc(jit2, second);
    REQUIRE(second.svc == 0);
    CHECK(jit2.GetRegister(0) == DataValue);
    CHECK(Compiled() - after_fault == 1);
    CHECK(FastmemRecompiles() - recompiles_before == 1);

    const u64 after_second = Compiled();
    jit1.SetRegister(1, DataAddress);
    jit1.SetPC(FastmemBase);
    RunToSvc(jit1, first);
    REQUIRE(first.svc == 0);
    CHECK(jit1.GetRegister(0) == DataValue);
    CHECK(Compiled() - after_second == 0);
    CHECK(FastmemRecompiles() - recompiles_before == 1);
}

TEST_CASE("Jits on one code cache run while others compile, invalidate and clear", "[jit_shared_cache]") {
    Guest guest;
    ExclusiveMonitor monitor{Runners + 1};
    const auto cache = A64::MakeSharedCodeCache();
    if (!cache) {
        SKIP("This build does not share executable memory");
    }

    std::vector<std::unique_ptr<Env>> envs;
    std::vector<std::unique_ptr<A64::Jit>> jits;
    for (size_t i = 0; i <= Runners; ++i) {
        envs.push_back(std::make_unique<Env>(guest));
        jits.push_back(std::make_unique<A64::Jit>(Config(*envs[i], monitor, cache, u8(i))));
        envs[i]->jit = jits[i].get();
    }

    std::atomic<size_t> finished{0};
    std::atomic<u64> bad_sums{0};
    std::atomic<u64> bad_svcs{0};
    std::vector<std::thread> threads;
    for (size_t r = 0; r < Runners; ++r) {
        threads.emplace_back([&, r] {
            A64::Jit& jit = *jits[r];
            Env& env = *envs[r];
            for (u64 round = 0; round < Rounds; ++round) {
                const u64 start = (r % 2) * Iterations / 2 + round * Iterations;
                jit.SetRegister(0, 0);
                jit.SetRegister(1, Iterations);
                jit.SetRegister(3, FuncBase + 16 * start);
                jit.SetRegister(6, guest.published.load());
                jit.SetRegister(8, CounterAddress);
                jit.SetPC(CallerBase);
                RunToSvc(jit, env);
                u64 sum = 0;
                for (u64 i = start; i < start + Iterations; ++i) {
                    sum += i & 0xFFFF;
                }
                bad_sums += jit.GetRegister(0) != sum;
                bad_svcs += !env.svc || *env.svc != 0;
            }
            ++finished;
        });
    }

    u64 rewrites = 0;
    u64 stale = 0;
    threads.emplace_back([&] {
        A64::Jit& jit = *jits[Runners];
        Env& env = *envs[Runners];
        while (finished.load() < Runners && guest.version.load() < 0xFFFF) {
            const u64 version = guest.version.load() + 1;
            guest.version.store(version);
            jit.InvalidateCacheRange(MutableBase, 8);
            guest.published.store(version);
            if (++rewrites % 64 == 0) {
                jit.ClearCache();
            }
            jit.SetPC(WriterBase);
            RunToSvc(jit, env);
            stale += jit.GetRegister(5) != version;
            bad_svcs += !env.svc || *env.svc != 0;
        }
    });

    for (std::thread& thread : threads) {
        thread.join();
    }

    INFO("rewrites " << rewrites);
    CHECK(bad_sums.load() == 0);
    CHECK(bad_svcs.load() == 0);
    CHECK(stale == 0);
    CHECK(guest.counter.load() == Runners * Rounds * Iterations);
    CHECK(rewrites > 0);
}


TEST_CASE("Shared cache full clear evicts blocks and recompiles for every Jit", "[jit_shared_cache]") {
    Guest guest;
    ExclusiveMonitor monitor{2};
    const auto cache = A64::MakeSharedCodeCache();
    if (!cache) {
        SKIP("This build does not share executable memory");
    }
    Env first{guest};
    Env second{guest};
    A64::Jit jit1{Config(first, monitor, cache, 0)};
    A64::Jit jit2{Config(second, monitor, cache, 1)};
    first.jit = &jit1;
    second.jit = &jit2;

    constexpr u64 Count = 120000;
    u64 expected = 0;
    for (u64 i = 0; i < Count; ++i) {
        expected += 4 * (i & 0xFFFF);
    }
    const u64 clears_before = FullClears();
    jit1.SetRegister(0, 0);
    jit1.SetRegister(1, Count);
    jit1.SetRegister(3, LargeFuncBase);
    jit1.SetPC(LargeCallerBase);
    RunToSvc(jit1, first);
    REQUIRE(first.svc == 0);
    CHECK(jit1.GetRegister(0) == expected);
    CHECK(FullClears() > clears_before);

    u64 expected_second = 0;
    for (u64 i = Count; i < Count + 1000; ++i) {
        expected_second += 4 * (i & 0xFFFF);
    }
    jit2.SetRegister(0, 0);
    jit2.SetRegister(1, 1000);
    jit2.SetRegister(3, LargeFuncBase + 32 * Count);
    jit2.SetPC(LargeCallerBase);
    RunToSvc(jit2, second);
    REQUIRE(second.svc == 0);
    CHECK(jit2.GetRegister(0) == expected_second);
}
