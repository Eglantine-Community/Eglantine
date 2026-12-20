// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <memory>
#include <optional>
#include <thread>
#include <vector>

#include <catch2/catch_test_macros.hpp>

#ifdef _WIN32
#include <windows.h>
#else
#include <sys/mman.h>
#endif

#include "common/common_types.h"
#include "dynarmic/interface/A64/a64.h"
#include "dynarmic/interface/A64/config.h"
#include "dynarmic/interface/exclusive_monitor.h"
#include "dynarmic/interface/halt_reason.h"
#include "dynarmic/interface/optimization_flags.h"

using namespace Dynarmic;

namespace {

constexpr u32 AddressSpaceBits = 18;
constexpr size_t ArenaSize = size_t{1} << AddressSpaceBits;
constexpr u64 Writable = 0x4000;
constexpr u32 Svc = 0xD4000001;
constexpr u32 SubsX2X2One = 0xF1000442;
constexpr u32 AddX5ZR1 = 0x910007E5;
constexpr u32 AddX5ZR2 = 0x91000BE5;
constexpr u32 BranchNotEqualBack2 = 0x54FFFFC1;
constexpr u64 SvcHalt = static_cast<u64>(Dynarmic::HaltReason::UserDefined8);
constexpr u64 RetireHalt = static_cast<u64>(Dynarmic::HaltReason::UserDefined2);

constexpr u32 AtomicMem(u32 size, bool acquire, bool release, u32 op, u32 rs, u32 rn, u32 rt) {
    return 0x38200000U | (size << 30) | (u32(acquire) << 23) | (u32(release) << 22) |
           (rs << 16) | (op << 12) | (rn << 5) | rt;
}

constexpr u32 Ldadd(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 0, rs, rn, rt);
}

constexpr u32 Ldclr(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 1, rs, rn, rt);
}

constexpr u32 Ldeor(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 2, rs, rn, rt);
}

constexpr u32 Ldset(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 3, rs, rn, rt);
}

constexpr u32 Ldsmax(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 4, rs, rn, rt);
}

constexpr u32 Ldsmin(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 5, rs, rn, rt);
}

constexpr u32 Ldumax(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 6, rs, rn, rt);
}

constexpr u32 Ldumin(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 7, rs, rn, rt);
}

constexpr u32 Swp(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return AtomicMem(size, acquire, release, 8, rs, rn, rt);
}

constexpr u32 Cas(bool acquire, bool release, u32 size, u32 rs, u32 rn, u32 rt) {
    return 0x08000000U | (size << 30) | (1U << 23) | (u32(acquire) << 22) | (1U << 21) |
           (rs << 16) | (u32(release) << 15) | (0x1FU << 10) | (rn << 5) | rt;
}

class Arena {
public:
    Arena() {
#ifdef _WIN32
        base = static_cast<u8*>(VirtualAlloc(nullptr, ArenaSize, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE));
        REQUIRE(base != nullptr);
#else
        void* const mapping = mmap(nullptr, ArenaSize, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
        REQUIRE(mapping != MAP_FAILED);
        base = static_cast<u8*>(mapping);
#endif
    }

    ~Arena() {
#ifdef _WIN32
        VirtualFree(base, 0, MEM_RELEASE);
#else
        munmap(base, ArenaSize);
#endif
    }

    Arena(const Arena&) = delete;
    Arena& operator=(const Arena&) = delete;

    void ProtectNone(size_t offset, size_t length) {
#ifdef _WIN32
        DWORD old{};
        REQUIRE(VirtualProtect(base + offset, length, PAGE_NOACCESS, &old) != 0);
#else
        REQUIRE(mprotect(base + offset, length, PROT_NONE) == 0);
#endif
    }

    u8* base{};
};

enum class Mode {
    FastmemInline,
    FastmemMonitor,
    CallbackMonitor,
    CallbackNoMonitor,
};

class Environment final : public Dynarmic::A64::UserCallbacks {
public:
    Dynarmic::A64::Jit* jit{};
    u8* memory{};
    std::vector<u32> code;
    u64 callbacks = 0;
    u64 read_calls = 0;
    u64 exclusive_calls = 0;
    u64 svc_calls = 0;
    bool fail_exclusive_with_halt = false;
    bool fail_exclusive_done = false;
    bool abort_on_first_read = false;
    bool read_aborted = false;
    bool inject_concurrent_write = false;
    bool concurrent_write_done = false;
    u64 concurrent_value = 0;
    bool atomic_shared = false;

    std::optional<u32> MemoryReadCode(u64 address) override {
        if ((address & 3) != 0 || address / 4 >= code.size()) {
            return 0x14000000U;
        }
        return code[address / 4];
    }

    u64 MemoryRead(u64 address, size_t size) override {
        ++callbacks;
        ++read_calls;
        if (abort_on_first_read && !read_aborted) {
            read_aborted = true;
            jit->HaltExecution(Dynarmic::HaltReason::MemoryAbort);
        }
        if (atomic_shared) {
            switch (size) {
            case 1:
                return std::atomic_ref<u8>{*reinterpret_cast<u8*>(memory + address)}.load(std::memory_order_relaxed);
            case 2:
                return std::atomic_ref<u16>{*reinterpret_cast<u16*>(memory + address)}.load(std::memory_order_relaxed);
            case 4:
                return std::atomic_ref<u32>{*reinterpret_cast<u32*>(memory + address)}.load(std::memory_order_relaxed);
            case 8:
                return std::atomic_ref<u64>{*reinterpret_cast<u64*>(memory + address)}.load(std::memory_order_relaxed);
            default:
                break;
            }
        }
        u64 value{};
        std::memcpy(&value, memory + address, size);
        return value;
    }

    Dynarmic::A64::Vector MemoryRead128(u64 address) override {
        ++callbacks;
        ++read_calls;
        Dynarmic::A64::Vector value{};
        std::memcpy(value.data(), memory + address, sizeof(value));
        return value;
    }

    void MemoryWrite(u64 address, u64 value, size_t size) override {
        ++callbacks;
        std::memcpy(memory + address, &value, size);
    }

    void MemoryWrite128(u64 address, Dynarmic::A64::Vector value) override {
        ++callbacks;
        std::memcpy(memory + address, value.data(), sizeof(value));
    }

    template<typename T>
    bool ExclusiveWrite(u64 address, T value, T expected) {
        ++callbacks;
        ++exclusive_calls;
        if (fail_exclusive_with_halt && !fail_exclusive_done) {
            fail_exclusive_done = true;
            jit->HaltExecution(Dynarmic::HaltReason::UserDefined2);
            return false;
        }
        if (inject_concurrent_write && !concurrent_write_done) {
            concurrent_write_done = true;
            const T other = static_cast<T>(concurrent_value);
            std::memcpy(memory + address, &other, sizeof(T));
            return false;
        }
        if (atomic_shared) {
            return std::atomic_ref<T>{*reinterpret_cast<T*>(memory + address)}.compare_exchange_strong(expected, value);
        }
        T current{};
        std::memcpy(&current, memory + address, sizeof(T));
        if (current != expected) {
            return false;
        }
        std::memcpy(memory + address, &value, sizeof(T));
        return true;
    }

    bool MemoryWriteExclusive8(u64 address, u8 value, u8 expected) override {
        return ExclusiveWrite<u8>(address, value, expected);
    }
    bool MemoryWriteExclusive16(u64 address, u16 value, u16 expected) override {
        return ExclusiveWrite<u16>(address, value, expected);
    }
    bool MemoryWriteExclusive32(u64 address, u32 value, u32 expected) override {
        return ExclusiveWrite<u32>(address, value, expected);
    }
    bool MemoryWriteExclusive64(u64 address, u64 value, u64 expected) override {
        return ExclusiveWrite<u64>(address, value, expected);
    }
    bool MemoryWriteExclusive128(u64 address, Dynarmic::A64::Vector value, Dynarmic::A64::Vector expected) override {
        ++callbacks;
        ++exclusive_calls;
        Dynarmic::A64::Vector current{};
        std::memcpy(current.data(), memory + address, sizeof(current));
        if (current != expected) {
            return false;
        }
        std::memcpy(memory + address, value.data(), sizeof(value));
        return true;
    }

    void CallSVC(u32) override {
        ++svc_calls;
        jit->HaltExecution(Dynarmic::HaltReason::UserDefined8);
    }

    void ExceptionRaised(u64, Dynarmic::A64::Exception) override {
        FAIL("Unexpected A64 exception");
    }

    void AddTicks(u64) override {}
    u64 GetTicksRemaining() override {
        return 1000;
    }
    u64 GetCNTPCT() override {
        return 0;
    }
};

struct Setup {
    std::unique_ptr<Arena> arena = std::make_unique<Arena>();
    Environment env;
    Dynarmic::ExclusiveMonitor monitor{1};

    explicit Setup(Mode mode) {
        env.memory = arena->base;
        std::memset(arena->base, 0, ArenaSize);
        Dynarmic::A64::UserConfig config{};
        config.callbacks = &env;
        config.code_cache_size = 16 * 1024 * 1024;
        config.enable_cycle_counting = false;
        config.global_monitor = &monitor;
        config.processor_id = 0;
        config.unsafe_optimizations = true;
        config.fastmem_address_space_bits = AddressSpaceBits;
        config.silently_mirror_fastmem = true;
        if (mode == Mode::FastmemInline || mode == Mode::FastmemMonitor) {
            config.fastmem_pointer = reinterpret_cast<uintptr_t>(arena->base);
            config.fastmem_exclusive_access = true;
        }
        if (mode == Mode::FastmemInline || mode == Mode::CallbackNoMonitor) {
            config.optimizations |= Dynarmic::OptimizationFlag::Unsafe_IgnoreGlobalMonitor;
        }
        jit = std::make_unique<Dynarmic::A64::Jit>(config);
        env.jit = jit.get();
    }

    std::unique_ptr<Dynarmic::A64::Jit> jit;
};

template<typename T>
void Store(u8* memory, u64 address, T value) {
    std::memcpy(memory + address, &value, sizeof(T));
}

template<typename T>
T Load(const u8* memory, u64 address) {
    T value{};
    std::memcpy(&value, memory + address, sizeof(T));
    return value;
}

Dynarmic::HaltReason RunAt(Dynarmic::A64::Jit& jit, u64 pc = 0) {
    jit.SetPC(pc);
    return jit.Run();
}

void RunToSvc(Setup& setup) {
    setup.env.jit = setup.jit.get();
    const Dynarmic::HaltReason hr = RunAt(*setup.jit);
    REQUIRE(Has(hr, Dynarmic::HaltReason::UserDefined8));
}

u64 ResultFor(u32 op, u64 old_value, u64 operand) {
    switch (op) {
    case 1:
        return old_value & ~operand;
    case 2:
        return old_value ^ operand;
    case 3:
        return old_value | operand;
    case 4:
        return static_cast<u64>(std::max(static_cast<s64>(old_value), static_cast<s64>(operand)));
    case 5:
        return static_cast<u64>(std::min(static_cast<s64>(old_value), static_cast<s64>(operand)));
    case 6:
        return std::max(old_value, operand);
    case 7:
        return std::min(old_value, operand);
    default:
        return operand;
    }
}

}

TEST_CASE("LSE atomics LDADD, SWP and CAS cover widths across backends and fallbacks",
          "[core][dynarmic][lse]") {
    for (const Mode mode : {Mode::FastmemInline, Mode::FastmemMonitor,
                            Mode::CallbackMonitor, Mode::CallbackNoMonitor}) {
        Setup setup{mode};
        setup.env.code = {
            Ldadd(true, true, 0, 1, 0, 10),
            Swp(true, true, 0, 2, 0, 11),
            Cas(true, true, 0, 3, 0, 4),
            Cas(true, true, 0, 5, 0, 6),
            Ldadd(true, true, 1, 1, 7, 12),
            Swp(true, true, 1, 2, 7, 13),
            Cas(true, true, 1, 14, 7, 15),
            Ldadd(true, true, 2, 1, 8, 16),
            Swp(true, true, 2, 2, 8, 17),
            Cas(true, true, 2, 18, 8, 19),
            Ldadd(true, true, 3, 1, 9, 31),
            Swp(true, true, 3, 2, 9, 20),
            Cas(true, true, 3, 21, 9, 22),
            Cas(true, true, 3, 23, 9, 24),
            Svc,
        };
        Store<u64>(setup.arena->base, Writable + 0, 0xFFEEDDCCBBAA00F0ULL);
        Store<u64>(setup.arena->base, Writable + 8, 0xFFEEDDCCBBAAFF10ULL);
        Store<u64>(setup.arena->base, Writable + 16, 0x11223344FFFFFFF0ULL);
        Store<u64>(setup.arena->base, Writable + 24, 0x0102030405060708ULL);

        auto& jit = *setup.jit;
        jit.SetRegister(0, Writable + 0);
        jit.SetRegister(7, Writable + 8);
        jit.SetRegister(8, Writable + 16);
        jit.SetRegister(9, Writable + 24);
        jit.SetRegister(1, 0x20);
        jit.SetRegister(2, 0x123456789ABCDE55ULL);
        jit.SetRegister(3, 0x55);
        jit.SetRegister(4, 0x77);
        jit.SetRegister(5, 0x11);
        jit.SetRegister(6, 0x99);
        jit.SetRegister(14, 0xDE55);
        jit.SetRegister(15, 0x4321);
        jit.SetRegister(18, 0x9ABCDE55U);
        jit.SetRegister(19, 0xCAFEBABEU);
        jit.SetRegister(21, 0x123456789ABCDE55ULL);
        jit.SetRegister(22, 0xDEADBEEFCAFEBABEULL);
        jit.SetRegister(23, 0x1111111111111111ULL);
        jit.SetRegister(24, 0x2222222222222222ULL);
        RunToSvc(setup);

        REQUIRE(jit.GetRegister(10) == 0xF0);
        REQUIRE(jit.GetRegister(11) == 0x10);
        REQUIRE(jit.GetRegister(3) == 0x55);
        REQUIRE(jit.GetRegister(5) == 0x77);
        REQUIRE(Load<u64>(setup.arena->base, Writable + 0) == 0xFFEEDDCCBBAA0077ULL);
        REQUIRE(jit.GetRegister(12) == 0xFF10);
        REQUIRE(jit.GetRegister(13) == 0xFF30);
        REQUIRE(jit.GetRegister(14) == 0xDE55);
        REQUIRE(Load<u64>(setup.arena->base, Writable + 8) == 0xFFEEDDCCBBAA4321ULL);
        REQUIRE(jit.GetRegister(16) == 0xFFFFFFF0U);
        REQUIRE(jit.GetRegister(17) == 0x00000010U);
        REQUIRE(jit.GetRegister(18) == 0x9ABCDE55U);
        REQUIRE(Load<u64>(setup.arena->base, Writable + 16) == 0x11223344CAFEBABEULL);
        REQUIRE(jit.GetRegister(20) == 0x0102030405060728ULL);
        REQUIRE(jit.GetRegister(21) == 0x123456789ABCDE55ULL);
        REQUIRE(jit.GetRegister(23) == 0xDEADBEEFCAFEBABEULL);
        REQUIRE(Load<u64>(setup.arena->base, Writable + 24) == 0xDEADBEEFCAFEBABEULL);
        if (mode == Mode::FastmemInline) {
            REQUIRE(setup.env.callbacks == 0);
        } else {
            REQUIRE(setup.env.exclusive_calls >= 14);
        }
    }
}

TEST_CASE("LSE order variants execute identically on inline and fallback paths",
          "[core][dynarmic][lse]") {
    const u64 initial = 0x11223344ULL;
    const u64 operand = 0x01020304ULL;
    const u64 desired = 0xA5A5A5A5ULL;

    for (const Mode mode : {Mode::FastmemInline, Mode::CallbackMonitor}) {
        for (const bool acquire : {false, true}) {
            for (const bool release : {false, true}) {
                {
                    Setup setup{mode};
                    setup.env.code = {Ldadd(acquire, release, 2, 1, 0, 2), Svc};
                    Store<u32>(setup.arena->base, Writable, static_cast<u32>(initial));
                    setup.jit->SetRegister(0, Writable);
                    setup.jit->SetRegister(1, operand);
                    setup.jit->SetRegister(2, 0xDEADBEEF);
                    RunToSvc(setup);
                    REQUIRE(setup.jit->GetRegister(2) == initial);
                    REQUIRE(Load<u32>(setup.arena->base, Writable) == static_cast<u32>(initial + operand));
                }
                {
                    Setup setup{mode};
                    setup.env.code = {Swp(acquire, release, 2, 1, 0, 2), Svc};
                    Store<u32>(setup.arena->base, Writable, static_cast<u32>(initial));
                    setup.jit->SetRegister(0, Writable);
                    setup.jit->SetRegister(1, desired);
                    setup.jit->SetRegister(2, 0xDEADBEEF);
                    RunToSvc(setup);
                    REQUIRE(setup.jit->GetRegister(2) == initial);
                    REQUIRE(Load<u32>(setup.arena->base, Writable) == static_cast<u32>(desired));
                }
                {
                    Setup setup{mode};
                    setup.env.code = {Cas(acquire, release, 2, 1, 0, 2), Svc};
                    Store<u32>(setup.arena->base, Writable, static_cast<u32>(initial));
                    setup.jit->SetRegister(0, Writable);
                    setup.jit->SetRegister(1, initial);
                    setup.jit->SetRegister(2, desired);
                    RunToSvc(setup);
                    REQUIRE(setup.jit->GetRegister(1) == initial);
                    REQUIRE(Load<u32>(setup.arena->base, Writable) == static_cast<u32>(desired));
                }
                {
                    Setup setup{mode};
                    setup.env.code = {Cas(acquire, release, 2, 1, 0, 2), Svc};
                    Store<u32>(setup.arena->base, Writable, static_cast<u32>(initial));
                    setup.jit->SetRegister(0, Writable);
                    setup.jit->SetRegister(1, initial ^ 1);
                    setup.jit->SetRegister(2, desired);
                    RunToSvc(setup);
                    REQUIRE(setup.jit->GetRegister(1) == initial);
                    REQUIRE(Load<u32>(setup.arena->base, Writable) == static_cast<u32>(initial));
                }
            }
        }
    }
}

TEST_CASE("LSE non-LDADD operations stay on the exclusive fallback path",
          "[core][dynarmic][lse]") {
    const u64 old_value = 0x8000000000000010ULL;
    const u64 operand = 0x0000000000000020ULL;
    using Builder = u32 (*)(bool, bool, u32, u32, u32, u32);
    const std::array<std::pair<u32, Builder>, 7> operations{{
        {1, Ldclr},
        {2, Ldeor},
        {3, Ldset},
        {4, Ldsmax},
        {5, Ldsmin},
        {6, Ldumax},
        {7, Ldumin},
    }};
    for (const Mode mode : {Mode::FastmemInline, Mode::CallbackMonitor}) {
        for (const auto& [op, builder] : operations) {
            Setup setup{mode};
            setup.env.code = {builder(true, true, 3, 1, 0, 2), Svc};
            Store<u64>(setup.arena->base, Writable, old_value);
            setup.jit->SetRegister(0, Writable);
            setup.jit->SetRegister(1, operand);
            setup.jit->SetRegister(2, 0xDEADBEEF);
            RunToSvc(setup);
            REQUIRE(setup.jit->GetRegister(2) == old_value);
            REQUIRE(Load<u64>(setup.arena->base, Writable) == ResultFor(op, old_value, operand));
        }
    }
}

TEST_CASE("LSE failed exclusive store with a pending halt does not retire",
          "[core][dynarmic][lse]") {
    for (const bool fastmem_abort : {false, true}) {
        for (const u32 kind : {0U, 1U, 2U, 3U}) {
            Setup setup{fastmem_abort ? Mode::FastmemInline : Mode::CallbackMonitor};
            const u64 initial = 100;
            u32 instruction{};
            u64 expected_old = initial;
            u64 expected_new{};
            u64 expected_rs{};
            u64 expected_rt{};
            switch (kind) {
            case 0:
                instruction = Ldadd(true, true, 3, 1, 0, 2);
                expected_new = initial + 9;
                break;
            case 1:
                instruction = Swp(true, true, 3, 1, 0, 2);
                expected_new = 9;
                break;
            case 2:
                instruction = Cas(true, true, 3, 1, 0, 2);
                expected_old = initial;
                expected_new = 555;
                expected_rs = initial;
                expected_rt = 555;
                break;
            default:
                instruction = Cas(true, true, 3, 1, 0, 2);
                expected_old = initial;
                expected_new = initial;
                expected_rs = initial;
                expected_rt = 555;
                break;
            }
            if (fastmem_abort) {
                Dynarmic::A64::UserConfig config{};
                config.callbacks = &setup.env;
                config.code_cache_size = 16 * 1024 * 1024;
                config.enable_cycle_counting = false;
                config.global_monitor = &setup.monitor;
                config.unsafe_optimizations = true;
                config.fastmem_pointer = reinterpret_cast<uintptr_t>(setup.arena->base);
                config.fastmem_address_space_bits = 12;
                config.silently_mirror_fastmem = false;
                config.fastmem_exclusive_access = true;
                config.optimizations |= Dynarmic::OptimizationFlag::Unsafe_IgnoreGlobalMonitor;
                setup.jit = std::make_unique<Dynarmic::A64::Jit>(config);
                setup.env.jit = setup.jit.get();
            }
            setup.env.code = {instruction, Svc};
            setup.env.fail_exclusive_with_halt = true;
            Store<u64>(setup.arena->base, Writable, initial);
            auto& jit = *setup.jit;
            jit.SetRegister(0, Writable);
            jit.SetRegister(1, kind >= 2 ? (kind == 2 ? initial : 5) : 9);
            jit.SetRegister(2, kind >= 2 ? 555 : 0xDEADBEEF);
            if (kind == 1) {
                jit.SetRegister(1, 9);
                jit.SetRegister(2, 0xDEADBEEF);
            }

            const Dynarmic::HaltReason first = RunAt(jit);
            REQUIRE(Has(first, Dynarmic::HaltReason::UserDefined2));
            REQUIRE(jit.GetPC() == 0);
            REQUIRE(setup.env.svc_calls == 0);
            REQUIRE(setup.env.exclusive_calls == 1);
            REQUIRE(Load<u64>(setup.arena->base, Writable) == initial);
            if (kind < 2) {
                REQUIRE(jit.GetRegister(2) == 0xDEADBEEF);
            } else {
                REQUIRE(jit.GetRegister(1) == (kind == 2 ? initial : 5));
                REQUIRE(jit.GetRegister(2) == 555);
            }

            jit.ClearHalt(Dynarmic::HaltReason::UserDefined2);
            const Dynarmic::HaltReason second = jit.Run();
            REQUIRE(Has(second, Dynarmic::HaltReason::UserDefined8));
            REQUIRE(jit.GetPC() == 8);
            REQUIRE(setup.env.svc_calls == 1);
            REQUIRE(setup.env.exclusive_calls == 2);
            REQUIRE(Load<u64>(setup.arena->base, Writable) == expected_new);
            if (kind < 2) {
                REQUIRE(jit.GetRegister(2) == expected_old);
            } else {
                REQUIRE(jit.GetRegister(1) == expected_rs);
                REQUIRE(jit.GetRegister(2) == expected_rt);
            }
        }
    }
}

TEST_CASE("LSE pending memory abort after read does not retire",
          "[core][dynarmic][lse]") {
    for (const bool fastmem_abort : {false, true}) {
        for (const bool use_cas : {false, true}) {
            Setup setup{fastmem_abort ? Mode::FastmemInline : Mode::CallbackMonitor};
            if (fastmem_abort) {
                Dynarmic::A64::UserConfig config{};
                config.callbacks = &setup.env;
                config.code_cache_size = 16 * 1024 * 1024;
                config.enable_cycle_counting = false;
                config.global_monitor = &setup.monitor;
                config.unsafe_optimizations = true;
                config.fastmem_pointer = reinterpret_cast<uintptr_t>(setup.arena->base);
                config.fastmem_address_space_bits = 12;
                config.silently_mirror_fastmem = false;
                config.fastmem_exclusive_access = true;
                config.optimizations |= Dynarmic::OptimizationFlag::Unsafe_IgnoreGlobalMonitor;
                setup.jit = std::make_unique<Dynarmic::A64::Jit>(config);
                setup.env.jit = setup.jit.get();
            }
            setup.env.abort_on_first_read = true;
            const u64 initial = 40;
            setup.env.code = {use_cas ? Cas(true, true, 3, 1, 0, 2) : Ldadd(true, true, 3, 1, 0, 2), Svc};
            Store<u64>(setup.arena->base, Writable, initial);
            auto& jit = *setup.jit;
            jit.SetRegister(0, Writable);
            jit.SetRegister(1, use_cas ? initial : 7);
            jit.SetRegister(2, 0xDEADBEEF);

            const Dynarmic::HaltReason first = RunAt(jit);
            REQUIRE(Has(first, Dynarmic::HaltReason::MemoryAbort));
            REQUIRE(jit.GetPC() == 0);
            REQUIRE(setup.env.svc_calls == 0);
            REQUIRE(setup.env.exclusive_calls == 0);
            REQUIRE(Load<u64>(setup.arena->base, Writable) == initial);
            REQUIRE(jit.GetRegister(2) == 0xDEADBEEF);
            if (use_cas) {
                REQUIRE(jit.GetRegister(1) == initial);
            } else {
                REQUIRE(jit.GetRegister(1) == 7);
            }

            setup.env.abort_on_first_read = false;
            jit.ClearHalt(Dynarmic::HaltReason::MemoryAbort);
            const Dynarmic::HaltReason second = jit.Run();
            REQUIRE(Has(second, Dynarmic::HaltReason::UserDefined8));
            REQUIRE(setup.env.svc_calls == 1);
            if (use_cas) {
                REQUIRE(jit.GetRegister(1) == initial);
                REQUIRE(jit.GetRegister(2) == 0xDEADBEEF);
                REQUIRE(Load<u64>(setup.arena->base, Writable) == 0xDEADBEEF);
            } else {
                REQUIRE(jit.GetRegister(2) == initial);
                REQUIRE(Load<u64>(setup.arena->base, Writable) == initial + 7);
            }
        }
    }
}

TEST_CASE("LSE atomic exit preserves earlier guest register writes",
          "[core][dynarmic][lse]") {
    Setup setup{Mode::CallbackMonitor};
    setup.env.fail_exclusive_with_halt = true;
    setup.env.code = {AddX5ZR1, Ldadd(true, true, 3, 1, 0, 2), AddX5ZR2, Svc};
    Store<u64>(setup.arena->base, Writable, 100);
    auto& jit = *setup.jit;
    jit.SetRegister(0, Writable);
    jit.SetRegister(1, 9);
    jit.SetRegister(2, 0xDEADBEEF);
    jit.SetRegister(5, 0xAA);

    const Dynarmic::HaltReason first = RunAt(jit);
    REQUIRE(Has(first, Dynarmic::HaltReason::UserDefined2));
    REQUIRE(jit.GetPC() == 4);
    REQUIRE(jit.GetRegister(5) == 1);
    REQUIRE(jit.GetRegister(2) == 0xDEADBEEF);
    REQUIRE(Load<u64>(setup.arena->base, Writable) == 100);
    REQUIRE(setup.env.svc_calls == 0);

    jit.ClearHalt(Dynarmic::HaltReason::UserDefined2);
    const Dynarmic::HaltReason second = jit.Run();
    REQUIRE(Has(second, Dynarmic::HaltReason::UserDefined8));
    REQUIRE(jit.GetPC() == 16);
    REQUIRE(jit.GetRegister(5) == 2);
    REQUIRE(jit.GetRegister(2) == 100);
    REQUIRE(Load<u64>(setup.arena->base, Writable) == 109);
    REQUIRE(setup.env.svc_calls == 1);
}

TEST_CASE("LSE atomic fallback retries after a concurrent write",
          "[core][dynarmic][lse]") {
    for (const Mode mode : {Mode::FastmemMonitor, Mode::CallbackNoMonitor}) {
        Setup setup{mode};
        setup.env.inject_concurrent_write = true;
        setup.env.concurrent_value = 1000;
        setup.env.code = {Ldadd(true, true, 3, 1, 0, 2), Svc};
        Store<u64>(setup.arena->base, Writable, 100);
        setup.jit->SetRegister(0, Writable);
        setup.jit->SetRegister(1, 7);
        setup.jit->SetRegister(2, 0xDEADBEEF);
        RunToSvc(setup);
        REQUIRE(setup.env.exclusive_calls == 2);
        REQUIRE(setup.jit->GetRegister(2) == 1000);
        REQUIRE(Load<u64>(setup.arena->base, Writable) == 1007);
    }

    Setup cas_setup{Mode::CallbackMonitor};
    cas_setup.env.code = {Cas(true, true, 3, 1, 0, 2), Svc};
    Store<u64>(cas_setup.arena->base, Writable, 100);
    cas_setup.jit->SetRegister(0, Writable);
    cas_setup.jit->SetRegister(1, 5);
    cas_setup.jit->SetRegister(2, 500);
    RunToSvc(cas_setup);
    REQUIRE(cas_setup.jit->GetRegister(1) == 100);
    REQUIRE(Load<u64>(cas_setup.arena->base, Writable) == 100);
}

TEST_CASE("LSE misaligned atomics match between inline and fallback paths",
          "[core][dynarmic][lse]") {
    for (const Mode mode : {Mode::FastmemInline, Mode::CallbackMonitor}) {
        {
            Setup setup{mode};
            const u32 operand = 0x01020304U;
            const u32 old_value = 0x44556677U;
            Store<u64>(setup.arena->base, Writable, 0x1122334455667788ULL);
            REQUIRE(Load<u32>(setup.arena->base, Writable + 1) == old_value);
            setup.env.code = {Ldadd(true, true, 2, 1, 0, 2), Svc};
            setup.jit->SetRegister(0, Writable + 1);
            setup.jit->SetRegister(1, operand);
            setup.jit->SetRegister(2, 0xDEADBEEF);
            RunToSvc(setup);
            REQUIRE(setup.jit->GetRegister(2) == old_value);
            REQUIRE(Load<u32>(setup.arena->base, Writable + 1) == old_value + operand);
        }
        {
            Setup setup{mode};
            const u64 operand = 0x0102030405060708ULL;
            Store<u64>(setup.arena->base, Writable + 8, 0x1122334455667788ULL);
            const u64 unaligned = Load<u64>(setup.arena->base, Writable + 11);
            setup.env.code = {Swp(true, true, 3, 1, 0, 2), Svc};
            setup.jit->SetRegister(0, Writable + 11);
            setup.jit->SetRegister(1, operand);
            setup.jit->SetRegister(2, 0xDEADBEEF);
            RunToSvc(setup);
            REQUIRE(setup.jit->GetRegister(2) == unaligned);
            REQUIRE(Load<u64>(setup.arena->base, Writable + 11) == operand);
        }
        {
            Setup setup{mode};
            Store<u64>(setup.arena->base, Writable, 0xA1B2C3D4E5F60708ULL);
            const u16 old_value = Load<u16>(setup.arena->base, Writable + 3);
            const u16 expected = old_value;
            const u16 desired = 0xBEEF;
            setup.env.code = {Cas(true, true, 1, 1, 0, 2), Svc};
            setup.jit->SetRegister(0, Writable + 3);
            setup.jit->SetRegister(1, expected);
            setup.jit->SetRegister(2, desired);
            RunToSvc(setup);
            REQUIRE(setup.jit->GetRegister(1) == old_value);
            REQUIRE(Load<u16>(setup.arena->base, Writable + 3) == desired);
        }
    }
}

TEST_CASE("LSE fastmem faults and fastmem range aborts use the atomic fallback",
          "[core][dynarmic][lse]") {
#ifndef _WIN32
    {
        Arena guard;
        guard.ProtectNone(0x1000, 0x1000);
        std::vector<u8> logical(ArenaSize, 0);
        for (const u32 kind : {0U, 1U, 2U}) {
            Environment env;
            env.memory = logical.data();
            env.code = {
                kind == 0 ? Ldadd(true, true, 3, 1, 0, 2)
                : kind == 1 ? Swp(true, true, 3, 1, 0, 2)
                            : Cas(true, true, 3, 1, 0, 2),
                Svc,
            };
            Store<u64>(logical.data(), 0x1000, 10);
            Dynarmic::A64::UserConfig config{};
            config.callbacks = &env;
            config.code_cache_size = 16 * 1024 * 1024;
            config.enable_cycle_counting = false;
            config.unsafe_optimizations = true;
            config.fastmem_pointer = reinterpret_cast<uintptr_t>(guard.base);
            config.fastmem_address_space_bits = AddressSpaceBits;
            config.silently_mirror_fastmem = true;
            config.fastmem_exclusive_access = true;
            config.optimizations |= Dynarmic::OptimizationFlag::Unsafe_IgnoreGlobalMonitor;
            Dynarmic::A64::Jit jit{config};
            env.jit = &jit;
            jit.SetRegister(0, 0x1000);
            jit.SetRegister(1, kind == 2 ? 10 : 5);
            jit.SetRegister(2, kind == 2 ? 20 : 0xDEADBEEF);
            const Dynarmic::HaltReason hr = RunAt(jit);
            REQUIRE(Has(hr, Dynarmic::HaltReason::UserDefined8));
            REQUIRE(env.exclusive_calls == 1);
            if (kind == 0) {
                REQUIRE(jit.GetRegister(2) == 10);
                REQUIRE(Load<u64>(logical.data(), 0x1000) == 15);
            } else if (kind == 1) {
                REQUIRE(jit.GetRegister(2) == 10);
                REQUIRE(Load<u64>(logical.data(), 0x1000) == 5);
            } else {
                REQUIRE(jit.GetRegister(1) == 10);
                REQUIRE(Load<u64>(logical.data(), 0x1000) == 20);
            }
        }
    }
#endif
    for (const bool use_cas : {false, true}) {
        Setup setup{Mode::FastmemInline};
        Dynarmic::A64::UserConfig config{};
        config.callbacks = &setup.env;
        config.code_cache_size = 16 * 1024 * 1024;
        config.enable_cycle_counting = false;
        config.global_monitor = &setup.monitor;
        config.unsafe_optimizations = true;
        config.fastmem_pointer = reinterpret_cast<uintptr_t>(setup.arena->base);
        config.fastmem_address_space_bits = 12;
        config.silently_mirror_fastmem = false;
        config.fastmem_exclusive_access = true;
        config.optimizations |= Dynarmic::OptimizationFlag::Unsafe_IgnoreGlobalMonitor;
        setup.jit = std::make_unique<Dynarmic::A64::Jit>(config);
        setup.env.jit = setup.jit.get();
        setup.env.code = {use_cas ? Cas(true, true, 3, 1, 0, 2) : Ldadd(true, true, 3, 1, 0, 2), Svc};
        Store<u64>(setup.arena->base, Writable, 30);
        setup.jit->SetRegister(0, Writable);
        setup.jit->SetRegister(1, use_cas ? 30 : 4);
        setup.jit->SetRegister(2, use_cas ? 70 : 0xDEADBEEF);
        RunToSvc(setup);
        REQUIRE(setup.env.exclusive_calls == 1);
        if (use_cas) {
            REQUIRE(setup.jit->GetRegister(1) == 30);
            REQUIRE(Load<u64>(setup.arena->base, Writable) == 70);
        } else {
            REQUIRE(setup.jit->GetRegister(2) == 30);
            REQUIRE(Load<u64>(setup.arena->base, Writable) == 34);
        }
    }
}

TEST_CASE("LSE inline fastmem atomics are atomic across two JIT threads",
          "[core][dynarmic][lse]") {
    Arena arena;
    Store<u64>(arena.base, Writable, 0);
    constexpr u32 Iterations = 2000;
    Environment env0;
    Environment env1;
    env0.memory = arena.base;
    env1.memory = arena.base;
    env0.code = {Ldadd(true, true, 3, 1, 0, 2), Svc};
    env1.code = env0.code;
    Dynarmic::ExclusiveMonitor monitor{2};
    auto config = [&](Environment& env) {
        Dynarmic::A64::UserConfig c{};
        c.callbacks = &env;
        c.code_cache_size = 4 * 1024 * 1024;
        c.enable_cycle_counting = false;
        c.global_monitor = &monitor;
        c.processor_id = 0;
        c.unsafe_optimizations = true;
        c.fastmem_address_space_bits = AddressSpaceBits;
        c.silently_mirror_fastmem = true;
        c.fastmem_pointer = reinterpret_cast<uintptr_t>(arena.base);
        c.fastmem_exclusive_access = true;
        c.optimizations |= Dynarmic::OptimizationFlag::Unsafe_IgnoreGlobalMonitor;
        return c;
    };
    Dynarmic::A64::Jit jit0{config(env0)};
    Dynarmic::A64::Jit jit1{config(env1)};
    env0.jit = &jit0;
    env1.jit = &jit1;
    jit0.SetRegister(0, Writable);
    jit0.SetRegister(1, 1);
    jit1.SetRegister(0, Writable);
    jit1.SetRegister(1, 1);
    std::atomic<bool> go{false};
    auto worker = [&](Environment& env, Dynarmic::A64::Jit& jit) {
        while (!go.load(std::memory_order_acquire)) {
            std::this_thread::yield();
        }
        for (u32 i = 0; i < Iterations; ++i) {
            jit.SetPC(0);
            jit.Run();
        }
    };
    std::thread t0{worker, std::ref(env0), std::ref(jit0)};
    std::thread t1{worker, std::ref(env1), std::ref(jit1)};
    go.store(true, std::memory_order_release);
    t0.join();
    t1.join();
    REQUIRE(Load<u64>(arena.base, Writable) == u64(Iterations) * 2);
}

TEST_CASE("LSE fallback atomics are atomic across two JIT threads",
          "[core][dynarmic][lse]") {
    Arena arena;
    Store<u64>(arena.base, Writable, 0);
    constexpr u32 Iterations = 500;
    Environment env0;
    Environment env1;
    env0.memory = arena.base;
    env1.memory = arena.base;
    env0.atomic_shared = true;
    env1.atomic_shared = true;
    env0.code = {Ldadd(true, true, 3, 1, 0, 2), Svc};
    env1.code = env0.code;
    Dynarmic::ExclusiveMonitor monitor{2};
    auto config = [&](Environment& env, u8 processor_id) {
        Dynarmic::A64::UserConfig c{};
        c.callbacks = &env;
        c.code_cache_size = 16 * 1024 * 1024;
        c.enable_cycle_counting = false;
        c.global_monitor = &monitor;
        c.processor_id = processor_id;
        c.unsafe_optimizations = true;
        c.optimizations |= Dynarmic::OptimizationFlag::Unsafe_IgnoreGlobalMonitor;
        return c;
    };
    Dynarmic::A64::Jit jit0{config(env0, 0)};
    Dynarmic::A64::Jit jit1{config(env1, 1)};
    env0.jit = &jit0;
    env1.jit = &jit1;
    jit0.SetRegister(0, Writable);
    jit0.SetRegister(1, 1);
    jit1.SetRegister(0, Writable);
    jit1.SetRegister(1, 1);
    std::atomic<bool> go{false};
    auto worker = [&](Environment& env, Dynarmic::A64::Jit& jit) {
        while (!go.load(std::memory_order_acquire)) {
            std::this_thread::yield();
        }
        for (u32 i = 0; i < Iterations; ++i) {
            jit.SetPC(0);
            jit.Run();
        }
    };
    std::thread t0{worker, std::ref(env0), std::ref(jit0)};
    std::thread t1{worker, std::ref(env1), std::ref(jit1)};
    go.store(true, std::memory_order_release);
    t0.join();
    t1.join();
    REQUIRE(Load<u64>(arena.base, Writable) == u64(Iterations) * 2);
}

TEST_CASE("LSE atomic microbenchmark", "[.lse_benchmark]") {
    constexpr u32 FastIterations = 4'000'000;
    constexpr u32 FallbackIterations = 200'000;
    constexpr u32 Ldaxr = 0xC85FFC05;
    constexpr u32 AddX4X5X3 = 0x8B0300A4;
    constexpr u32 Stlxr = 0xC806FC04;
    constexpr u32 CbnzBack3 = 0x35FFFFA6;
    constexpr u32 BranchNotEqualBack5 = 0x54FFFF61;
    struct Case {
        const char* name;
        Mode mode;
        std::vector<u32> code;
        u32 iterations;
    };
    const std::array<Case, 3> cases{{
        {"LDADDAL fastmem inline", Mode::FastmemInline,
         {Ldadd(true, true, 3, 3, 0, 4), SubsX2X2One, BranchNotEqualBack2, Svc}, FastIterations},
        {"LDADDAL monitor fallback", Mode::FastmemMonitor,
         {Ldadd(true, true, 3, 3, 0, 4), SubsX2X2One, BranchNotEqualBack2, Svc}, FallbackIterations},
        {"LDAXR/ADD/STLXR inline", Mode::FastmemInline,
         {Ldaxr, AddX4X5X3, Stlxr, CbnzBack3, SubsX2X2One, BranchNotEqualBack5, Svc}, FastIterations},
    }};
    for (const Case& c : cases) {
        Setup setup{c.mode};
        setup.env.code = c.code;
        Store<u64>(setup.arena->base, Writable, 0);
        setup.jit->SetRegister(0, Writable);
        setup.jit->SetRegister(2, c.iterations);
        setup.jit->SetRegister(3, 1);
        const auto begin = std::chrono::steady_clock::now();
        RunToSvc(setup);
        const auto elapsed = std::chrono::duration_cast<std::chrono::nanoseconds>(
            std::chrono::steady_clock::now() - begin);
        REQUIRE(Load<u64>(setup.arena->base, Writable) == c.iterations);
        const double ns_per_op = double(elapsed.count()) / double(c.iterations);
        std::printf("LSE benchmark %-28s %7.2f ns/op\n", c.name, ns_per_op);
    }
}
