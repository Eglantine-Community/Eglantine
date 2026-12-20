// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

/* This file is part of the dynarmic project.
 * Copyright (c) 2016 MerryMage
 * SPDX-License-Identifier: 0BSD
 */

#include <algorithm>
#include <array>
#include <atomic>
#include <bit>
#include <chrono>
#include <cstring>
#include <memory>
#include <mutex>
#include <optional>
#include <shared_mutex>
#include <thread>
#include <unordered_map>
#include <vector>

#include <boost/icl/interval_set.hpp>
#include "common/assert.h"
#include "common/container/unordered_set.h"
#include "common/logging.h"
#include "dynarmic/backend/x64/a64_emit_x64.h"
#include "dynarmic/backend/x64/a64_jitstate.h"
#include "dynarmic/backend/x64/block_of_code.h"
#include "dynarmic/backend/x64/devirtualize.h"
#include "dynarmic/backend/x64/exclusive_monitor_friend.h"
#include "dynarmic/backend/x64/jitstate_info.h"
#include "dynarmic/common/atomic.h"
#include "dynarmic/common/fp/fpcr.h"
#include "dynarmic/common/llvm_disassemble.h"
#include "dynarmic/frontend/A64/translate/a64_translate.h"
#include "dynarmic/interface/A64/a64.h"
#include "dynarmic/interface/jit_stats.h"
#include "dynarmic/ir/basic_block.h"
#include "dynarmic/ir/opt_passes.h"

namespace Dynarmic::A64 {

namespace {
void NoteCompileOrigin(const A64::LocationDescriptor& descriptor, unsigned instance) {
    constexpr unsigned Slots = 8;
    struct Seen {
        std::uint8_t cores{};
        std::uint64_t descriptors[Slots]{};
    };
    static std::mutex mutex;
    static std::unordered_map<std::uint64_t, Seen> compiled_by;
    static unsigned logged{};
    const unsigned slot = instance % Slots;
    const std::uint8_t bit = static_cast<std::uint8_t>(1U << slot);
    const std::uint64_t value = IR::LocationDescriptor{descriptor}.Value();
    std::uint8_t before;
    std::uint64_t previous;
    bool log = false;
    {
        std::scoped_lock lock{mutex};
        auto& seen = compiled_by[descriptor.PC()];
        before = seen.cores;
        previous = seen.descriptors[slot];
        seen.cores |= bit;
        seen.descriptors[slot] = value;
        if ((before & bit) && previous == value && logged < 60) {
            ++logged;
            log = true;
        }
    }
    if (before & bit) {
        g_jit_stats.compiled_again_same_core.fetch_add(1, std::memory_order_relaxed);
        if (previous == value) {
            g_jit_stats.compiled_again_same_descriptor.fetch_add(1, std::memory_order_relaxed);
        }
        if (log) {
            const A64::LocationDescriptor old_descriptor{IR::LocationDescriptor{previous}};
            LOG_INFO(Core_ARM,
                     "JIT recompile on instance {} at PC {:#x}: fpcr {:#x} -> {:#x}, single step "
                     "{} -> {}",
                     instance, descriptor.PC(), old_descriptor.FPCR().Value(),
                     descriptor.FPCR().Value(), old_descriptor.SingleStepping(),
                     descriptor.SingleStepping());
        }
    } else if (before != 0) {
        g_jit_stats.compiled_on_other_core.fetch_add(1, std::memory_order_relaxed);
    }
}

std::atomic<unsigned> next_instance{};
}

using namespace Backend::X64;

static RunCodeCallbacks GenRunCodeCallbacks(A64::UserCallbacks* cb, CodePtr (*LookupBlock)(void* lookup_block_arg), void* arg, const A64::UserConfig& conf) {
    return RunCodeCallbacks{
        ArgCallback(LookupBlock, reinterpret_cast<u64>(arg)).ArgFromJitState(offsetof(A64JitState, jit_impl), reinterpret_cast<u64>(arg)),
        ArgCallback(Devirtualize<&A64::UserCallbacks::AddTicks>(cb)).ArgFromJitState(offsetof(A64JitState, callbacks), reinterpret_cast<u64>(cb)),
        ArgCallback(Devirtualize<&A64::UserCallbacks::GetTicksRemaining>(cb)).ArgFromJitState(offsetof(A64JitState, callbacks), reinterpret_cast<u64>(cb)),
        conf.enable_cycle_counting,
    };
}

static std::function<void(BlockOfCode&)> GenRCP(const A64::UserConfig& conf) {
    return [conf](BlockOfCode& code) {
        if (conf.page_table) {
            code.mov(code.r14, std::bit_cast<u64>(conf.page_table));
        }
        if (conf.fastmem_pointer) {
            code.mov(code.r13, *conf.fastmem_pointer);
        }
    };
}

static Optimization::PolyfillOptions GenPolyfillOptions(const BlockOfCode& code) {
    return Optimization::PolyfillOptions{
        .sha256 = !code.HasHostFeature(HostFeature::SHA),
        .vector_multiply_widen = true,
    };
}

struct SharedCodeCache final {
    void Attach(A64JitState& jit_state, const std::atomic<bool>& running, const UserConfig& jit_conf, CodePtr (*lookup_block)(void*), void* lookup_block_arg) {
        std::unique_lock lock{mutex};
        if (!block_of_code) {
            conf.emplace(jit_conf);
            conf->shared_code_cache.reset();
            block_of_code.emplace(GenRunCodeCallbacks(conf->callbacks, lookup_block, lookup_block_arg, *conf), JitStateInfo{jit_state}, conf->code_cache_size, GenRCP(*conf));
            emitter.emplace(*block_of_code, *conf, nullptr, jit_conf.shared_code_cache != nullptr);
            polyfill_options = GenPolyfillOptions(*block_of_code);
            if (conf->fastmem_pointer) {
                emitter->exception_handler.SetFastmemCallback([this](u64 rip, u64 jit_state_ptr) {
                    std::unique_lock fault_lock{mutex};
                    const auto result = emitter->FastmemCallback(rip, jit_state_ptr);
                    if (emitter->last_fastmem_invalidated) {
                        DroppedFastmemBlockLocked(*emitter->last_fastmem_invalidated, jit_state_ptr);
                    }
                    return result;
                });
            }
            shared_lookup = std::make_unique<SharedLookupSlot[]>(SharedLookupSize);
        } else {
            ASSERT(jit_conf.page_table == conf->page_table);
            ASSERT(jit_conf.fastmem_pointer == conf->fastmem_pointer);
            ASSERT(jit_conf.global_monitor == conf->global_monitor);
            ASSERT(jit_conf.page_table_address_space_bits == conf->page_table_address_space_bits);
            ASSERT(jit_conf.page_table_pointer_mask == conf->page_table_pointer_mask);
            ASSERT(jit_conf.page_table_log2_stride == conf->page_table_log2_stride);
            ASSERT(jit_conf.page_table_marked_bit == conf->page_table_marked_bit);
            ASSERT(jit_conf.page_table_sign_extension == conf->page_table_sign_extension);
            ASSERT(jit_conf.fastmem_address_space_bits == conf->fastmem_address_space_bits);
            ASSERT(jit_conf.detect_misaligned_access_via_page_table == conf->detect_misaligned_access_via_page_table);
            ASSERT(jit_conf.only_detect_misalignment_via_page_table_on_page_boundary == conf->only_detect_misalignment_via_page_table_on_page_boundary);
            ASSERT(jit_conf.absolute_offset_page_table == conf->absolute_offset_page_table);
            ASSERT(jit_conf.silently_mirror_page_table == conf->silently_mirror_page_table);
            ASSERT(jit_conf.silently_mirror_fastmem == conf->silently_mirror_fastmem);
            ASSERT(jit_conf.recompile_on_fastmem_failure == conf->recompile_on_fastmem_failure);
            ASSERT(jit_conf.fastmem_exclusive_access == conf->fastmem_exclusive_access);
            ASSERT(jit_conf.recompile_on_exclusive_fastmem_failure == conf->recompile_on_exclusive_fastmem_failure);
            ASSERT(jit_conf.enable_cycle_counting == conf->enable_cycle_counting);
            ASSERT(jit_conf.check_halt_on_memory_access == conf->check_halt_on_memory_access);
            ASSERT(jit_conf.wall_clock_cntpct == conf->wall_clock_cntpct);
            ASSERT(jit_conf.inline_cntpct_tsc_base == conf->inline_cntpct_tsc_base);
            ASSERT(jit_conf.inline_cntpct_tsc_base_ptr == conf->inline_cntpct_tsc_base_ptr);
            ASSERT(jit_conf.inline_cntpct_tsc_factor == conf->inline_cntpct_tsc_factor);
            ASSERT(jit_conf.define_unpredictable_behaviour == conf->define_unpredictable_behaviour);
            ASSERT(jit_conf.hook_data_cache_operations == conf->hook_data_cache_operations);
            ASSERT(jit_conf.hook_isb == conf->hook_isb);
            ASSERT(jit_conf.hook_hint_instructions == conf->hook_hint_instructions);
            ASSERT(jit_conf.optimizations == conf->optimizations);
            ASSERT(jit_conf.unsafe_optimizations == conf->unsafe_optimizations);
            ASSERT(jit_conf.cntfrq_el0 == conf->cntfrq_el0);
            ASSERT(jit_conf.ctr_el0 == conf->ctr_el0);
            ASSERT(jit_conf.dczid_el0 == conf->dczid_el0);
            ASSERT(bool(jit_conf.tpidr_el0) == bool(conf->tpidr_el0));
            ASSERT(bool(jit_conf.tpidrro_el0) == bool(conf->tpidrro_el0));
        }
        jit_states.push_back(&jit_state);
        running_flags.push_back(&running);
    }

    void Detach(A64JitState& jit_state, const std::atomic<bool>& running) {
        std::unique_lock lock{mutex};
        std::erase(jit_states, &jit_state);
        std::erase(running_flags, &running);
    }

    void Enter(std::atomic<bool>& running) {
        while (true) {
            running.store(true);
            if (!pending_clear.load()) {
                return;
            }
            running.store(false);
            TryClear();
            if (pending_clear.load()) {
                std::this_thread::yield();
            }
        }
    }

    void Leave(std::atomic<bool>& running) {
        running.store(false);
        if (pending_clear.load()) {
            TryClear();
        }
    }

    void RequestClearLocked(bool is_full_clear = false) {
        if (is_full_clear) {
            pending_full_clear.store(true);
        }
        pending_clear.store(true);
        HaltAllLocked();
    }

    struct SharedLookupSlot {
        std::atomic<u64> seq{0};
        std::atomic<u64> location{UINT64_MAX};
        std::atomic<u64> entrypoint{0};
    };
    static constexpr size_t SharedLookupBits = 16;
    static constexpr size_t SharedLookupSize = size_t{1} << SharedLookupBits;
    static constexpr size_t SharedLookupMask = SharedLookupSize - 1;
    static constexpr size_t DroppedRingSize = 64;

    static size_t SharedLookupIndex(u64 location) noexcept {
        return static_cast<size_t>((location * 0x9E3779B97F4A7C15ULL) >> (64 - SharedLookupBits)) & SharedLookupMask;
    }

    CodePtr TryLookupLockFree(u64 location) const noexcept {
        if (has_pending_ranges.load(std::memory_order_acquire) || pending_clear.load(std::memory_order_acquire)) {
            return nullptr;
        }
        const SharedLookupSlot& slot = shared_lookup[SharedLookupIndex(location)];
        const u64 s1 = slot.seq.load(std::memory_order_acquire);
        if ((s1 & 1) != 0) {
            return nullptr;
        }
        const u64 slot_loc = slot.location.load(std::memory_order_relaxed);
        const u64 slot_ptr = slot.entrypoint.load(std::memory_order_relaxed);
        std::atomic_thread_fence(std::memory_order_acquire);
        const u64 s2 = slot.seq.load(std::memory_order_relaxed);
        if (s1 != s2 || slot_loc != location || slot_ptr == 0) {
            return nullptr;
        }
        return reinterpret_cast<CodePtr>(static_cast<uintptr_t>(slot_ptr));
    }

    void PublishLookupLocked(u64 location, CodePtr entrypoint) noexcept {
        SharedLookupSlot& slot = shared_lookup[SharedLookupIndex(location)];
        const u64 s = slot.seq.load(std::memory_order_relaxed);
        slot.seq.store(s + 1, std::memory_order_relaxed);
        std::atomic_thread_fence(std::memory_order_release);
        slot.location.store(location, std::memory_order_relaxed);
        slot.entrypoint.store(static_cast<u64>(reinterpret_cast<uintptr_t>(entrypoint)), std::memory_order_relaxed);
        slot.seq.store(s + 2, std::memory_order_release);
    }

    void EvictLookupLocked(u64 location) noexcept {
        SharedLookupSlot& slot = shared_lookup[SharedLookupIndex(location)];
        if (slot.location.load(std::memory_order_relaxed) != location ||
            slot.entrypoint.load(std::memory_order_relaxed) == 0) {
            return;
        }
        const u64 s = slot.seq.load(std::memory_order_relaxed);
        slot.seq.store(s + 1, std::memory_order_relaxed);
        std::atomic_thread_fence(std::memory_order_release);
        slot.entrypoint.store(0, std::memory_order_relaxed);
        slot.location.store(UINT64_MAX, std::memory_order_relaxed);
        slot.seq.store(s + 2, std::memory_order_release);
    }

    void ClearLookupLocked() noexcept {
        for (size_t i = 0; i < SharedLookupSize; ++i) {
            SharedLookupSlot& slot = shared_lookup[i];
            if (slot.entrypoint.load(std::memory_order_relaxed) != 0) {
                const u64 s = slot.seq.load(std::memory_order_relaxed);
                slot.seq.store(s + 1, std::memory_order_relaxed);
                std::atomic_thread_fence(std::memory_order_release);
                slot.entrypoint.store(0, std::memory_order_relaxed);
                slot.location.store(UINT64_MAX, std::memory_order_relaxed);
                slot.seq.store(s + 2, std::memory_order_release);
            }
        }
    }

    void DroppedFastmemBlockLocked(IR::LocationDescriptor loc, u64 jit_state_ptr) {
        const u64 value = loc.Value();
        EvictLookupLocked(value);
        if (jit_state_ptr != 0) {
            auto* const state = reinterpret_cast<A64JitState*>(static_cast<uintptr_t>(jit_state_ptr));
            if (emitter->fast_dispatch_table_lookup && state->fast_dispatch_table != 0) {
                auto* const table = reinterpret_cast<A64EmitX64::FastDispatchEntry*>(static_cast<uintptr_t>(state->fast_dispatch_table));
                auto* const set = emitter->fast_dispatch_table_lookup(value, table);
                for (size_t way = 0; way < A64EmitX64::fast_dispatch_set_size; ++way) {
                    if (set[way].location_descriptor == value) {
                        set[way] = {};
                    }
                }
            }
            for (u64& desc : state->rsb_location_descriptors) {
                if (desc == value) {
                    desc = 0xFFFF'FFFF'FFFF'FFFFull;
                }
            }
        }
        const u64 seq = dropped_seq.load(std::memory_order_relaxed);
        dropped_locations[seq & (DroppedRingSize - 1)] = value;
        dropped_seq.store(seq + 1, std::memory_order_release);
    }

    void DroppedBlocksLocked(const A64JitState* entering = nullptr) {
        epoch.fetch_add(1, std::memory_order_release);
        HaltAllLocked(entering);
    }

    int ApplyRangesLocked(const A64JitState* entering = nullptr) {
        if (pending_ranges.empty()) {
            has_pending_ranges.store(false, std::memory_order_release);
            return 0;
        }
        ::Common::unordered_set<IR::LocationDescriptor> dropped;
        const int error = emitter->InvalidateCacheRanges(pending_ranges, &dropped);
        pending_ranges.clear();
        has_pending_ranges.store(false, std::memory_order_release);
        for (const auto& loc : dropped) {
            EvictLookupLocked(loc.Value());
        }
        if (!dropped.empty()) {
            DroppedBlocksLocked(entering);
        }
        return error;
    }

    void HaltAllLocked(const A64JitState* except = nullptr) {
        for (A64JitState* const jit_state : jit_states) {
            if (jit_state == except) {
                continue;
            }
            Atomic::Or(&jit_state->halt_reason, static_cast<u32>(HaltReason::CacheInvalidation));
        }
    }

    std::shared_mutex mutex;
    std::optional<UserConfig> conf;
    std::optional<BlockOfCode> block_of_code;
    std::optional<A64EmitX64> emitter;
    Optimization::PolyfillOptions polyfill_options;
    std::vector<A64JitState*> jit_states;
    std::vector<const std::atomic<bool>*> running_flags;
    std::unique_ptr<SharedLookupSlot[]> shared_lookup;
    std::array<u64, DroppedRingSize> dropped_locations{};
    std::atomic<u64> dropped_seq{0};
    std::atomic<u64> epoch{0};
    std::atomic<u64> invalidations{0};
    std::atomic<bool> has_pending_ranges{false};
    std::atomic<bool> pending_clear{false};
    std::atomic<bool> pending_full_clear{false};
    boost::icl::interval_set<u64> pending_ranges;

private:
    void TryClear() {
        std::unique_lock lock{mutex};
        if (pending_clear.load() && std::none_of(running_flags.begin(), running_flags.end(), [](const std::atomic<bool>* running) { return running->load(); })) {
            ClearLocked();
        }
    }

public:
    void ClearLocked() {
        const bool was_full = pending_full_clear.exchange(false);
        if (was_full) {
            g_jit_stats.code_cache_full.fetch_add(1, std::memory_order_relaxed);
        }
        block_of_code->ClearCache();
        emitter->ClearCache();
        ClearLookupLocked();
        pending_ranges.clear();
        has_pending_ranges.store(false, std::memory_order_release);
        epoch.fetch_add(1, std::memory_order_release);
        pending_clear.store(false);
    }
};

std::shared_ptr<SharedCodeCache> MakeSharedCodeCache() {
#ifdef DYNARMIC_ENABLE_NO_EXECUTE_SUPPORT
    return nullptr;
#else
    return std::make_shared<SharedCodeCache>();
#endif
}

struct Jit::Impl final {
public:
    Impl(Jit* jit, UserConfig config)
        : conf(config)
        , cache(config.shared_code_cache ? config.shared_code_cache : std::make_shared<SharedCodeCache>())
    {
        ASSERT(conf.page_table_address_space_bits >= 12 && conf.page_table_address_space_bits <= 64);
        cache->Attach(jit_state, running, conf, &GetCurrentBlockThunk, this);
        if (cache->emitter->fast_dispatch_table_lookup != nullptr) {
            fast_dispatch_table_entries = A64EmitX64::fast_dispatch_table_size;
            fast_dispatch_table = std::make_unique<A64EmitX64::FastDispatchEntry[]>(fast_dispatch_table_entries);
            ClearFastDispatchTable();
        }
        epoch = cache->epoch.load(std::memory_order_acquire);
        applied_dropped_seq = cache->dropped_seq.load(std::memory_order_acquire);
        InitJitStatePointers();
        (void)jit;
    }

    ~Impl() {
        cache->Detach(jit_state, running);
    }

    HaltReason Run() {
        ASSERT(!is_executing);
        if (!PrepareExecution()) {
            return HaltReason::CodeGenerationFailure;
        }
        const CodePtr current_code_ptr = [this] {
            const u64 location = jit_state.GetUniqueHash();
            const u32 new_rsb_ptr = (jit_state.rsb_ptr - 1) & A64JitState::RSB_PTR_MASK;
            if (location == jit_state.rsb_location_descriptors[new_rsb_ptr]) {
                jit_state.rsb_ptr = new_rsb_ptr;
                return reinterpret_cast<CodePtr>(jit_state.rsb_codeptrs[new_rsb_ptr]);
            }
            const auto lookup = cache->emitter->fast_dispatch_table_lookup;
            if (!lookup) {
                return GetCurrentBlock();
            }
            A64EmitX64::FastDispatchEntry* const set = lookup(location, FastDispatchTableData());
            if (set[0].location_descriptor == location) {
                return set[0].code_ptr;
            }
            const CodePtr code_ptr = GetCurrentBlock();
            if (!code_ptr) {
                return CodePtr{};
            }
            set[0] = {location, code_ptr};
            return code_ptr;
        }();
        if (!current_code_ptr) {
            return FinishExecution(HaltReason::CodeGenerationFailure);
        }
        return FinishExecution(cache->block_of_code->RunCode(&jit_state, current_code_ptr));
    }

    HaltReason Step() {
        ASSERT(!is_executing);
        if (!PrepareExecution()) {
            return HaltReason::CodeGenerationFailure;
        }
        const CodePtr current_code_ptr = GetCurrentSingleStep();
        if (!current_code_ptr) {
            return FinishExecution(HaltReason::CodeGenerationFailure);
        }
        return FinishExecution(cache->block_of_code->StepCode(&jit_state, current_code_ptr));
    }

    void ClearCache() {
        std::unique_lock lock{cache->mutex};
        cache->RequestClearLocked();
    }

    void InvalidateCacheRange(u64 start_address, size_t length) {
        if (length == 0) {
            return;
        }
        std::unique_lock lock{cache->mutex};
        const u64 span = static_cast<u64>(length - 1);
        const u64 end_address = start_address <= ~u64{0} - span ? start_address + span : ~u64{0};
        cache->pending_ranges.add(boost::icl::discrete_interval<u64>::closed(start_address, end_address));
        cache->has_pending_ranges.store(true, std::memory_order_release);
        cache->invalidations.fetch_add(1);
        cache->HaltAllLocked();
    }

    void Reset() {
        ASSERT(!is_executing);
        jit_state = {};
        InitJitStatePointers();
    }

    void HaltExecution(HaltReason hr) {
        Atomic::Or(&jit_state.halt_reason, static_cast<u32>(hr));
    }

    void ClearHalt(HaltReason hr) {
        Atomic::And(&jit_state.halt_reason, ~static_cast<u32>(hr));
    }

    u64 GetSP() const {
        return jit_state.sp;
    }

    void SetSP(u64 value) {
        jit_state.sp = value;
    }

    u64 GetPC() const {
        return jit_state.pc;
    }

    void SetPC(u64 value) {
        jit_state.pc = value;
    }

    u64 GetRegister(size_t index) const {
        if (index == 31)
            return GetSP();
        return jit_state.reg.at(index);
    }

    void SetRegister(size_t index, u64 value) {
        if (index == 31)
            return SetSP(value);
        jit_state.reg.at(index) = value;
    }

    std::array<u64, 31> GetRegisters() const {
        return jit_state.reg;
    }

    void SetRegisters(const std::array<u64, 31>& value) {
        jit_state.reg = value;
    }

    Vector GetVector(size_t index) const {
        return {jit_state.vec.at(index * 2), jit_state.vec.at(index * 2 + 1)};
    }

    void SetVector(size_t index, Vector value) {
        jit_state.vec.at(index * 2) = value[0];
        jit_state.vec.at(index * 2 + 1) = value[1];
    }

    std::array<Vector, 32> GetVectors() const {
        std::array<Vector, 32> ret;
        static_assert(sizeof(ret) == sizeof(jit_state.vec));
        std::memcpy(ret.data(), jit_state.vec.data(), sizeof(jit_state.vec));
        return ret;
    }

    void SetVectors(const std::array<Vector, 32>& value) {
        static_assert(sizeof(value) == sizeof(jit_state.vec));
        std::memcpy(jit_state.vec.data(), value.data(), sizeof(jit_state.vec));
    }

    u32 GetFpcr() const {
        return jit_state.GetFpcr();
    }

    void SetFpcr(u32 value) {
        jit_state.SetFpcr(value);
    }

    u32 GetFpsr() const {
        return jit_state.GetFpsr();
    }

    void SetFpsr(u32 value) {
        jit_state.SetFpsr(value);
    }

    u32 GetPstate() const {
        return jit_state.GetPstate();
    }

    void SetPstate(u32 value) {
        jit_state.SetPstate(value);
    }

    void ClearExclusiveState() {
        jit_state.exclusive_state = 0;
    }

    bool IsExecuting() const {
        return is_executing;
    }

    std::string Disassemble() const {
        std::shared_lock lock{cache->mutex};
        const size_t size = reinterpret_cast<const char*>(cache->block_of_code->getCurr()) - reinterpret_cast<const char*>(cache->block_of_code->GetCodeBegin());
        auto const* p = reinterpret_cast<const char*>(cache->block_of_code->GetCodeBegin());
        return Common::DisassembleX64(p, p + size);
    }

private:
    A64EmitX64::FastDispatchEntry* FastDispatchTableData() {
        return reinterpret_cast<A64EmitX64::FastDispatchEntry*>(fast_dispatch_table.get());
    }

    void ClearFastDispatchTable() {
        if (fast_dispatch_table_entries > 0) {
            auto* const entries = FastDispatchTableData();
            std::fill(entries, entries + fast_dispatch_table_entries, A64EmitX64::FastDispatchEntry{});
        }
    }

    void EvictFastDispatchEntry(u64 location) {
        const auto lookup = cache->emitter->fast_dispatch_table_lookup;
        if (!lookup || fast_dispatch_table_entries == 0) {
            return;
        }
        A64EmitX64::FastDispatchEntry* const set = lookup(location, FastDispatchTableData());
        for (size_t way = 0; way < A64EmitX64::fast_dispatch_set_size; ++way) {
            if (set[way].location_descriptor == location) {
                set[way] = {};
            }
        }
        for (u64& desc : jit_state.rsb_location_descriptors) {
            if (desc == location) {
                desc = 0xFFFF'FFFF'FFFF'FFFFull;
            }
        }
    }

    void ApplyDroppedFastmem() {
        std::array<u64, SharedCodeCache::DroppedRingSize> to_evict{};
        size_t count = 0;
        bool overflow = false;
        u64 cur = 0;
        {
            std::shared_lock lock{cache->mutex};
            cur = cache->dropped_seq.load(std::memory_order_acquire);
            const u64 delta = cur - applied_dropped_seq;
            if (delta > SharedCodeCache::DroppedRingSize) {
                overflow = true;
            } else {
                count = static_cast<size_t>(delta);
                for (size_t i = 0; i < count; ++i) {
                    to_evict[i] = cache->dropped_locations[(applied_dropped_seq + i) & (SharedCodeCache::DroppedRingSize - 1)];
                }
            }
        }
        applied_dropped_seq = cur;
        if (overflow) {
            jit_state.ResetRSB();
            ClearFastDispatchTable();
            return;
        }
        for (size_t i = 0; i < count; ++i) {
            EvictFastDispatchEntry(to_evict[i]);
        }
    }

    bool Enter() {
        ClearHalt(HaltReason::CacheInvalidation);
        cache->Enter(running);
        if (cache->invalidations.load(std::memory_order_acquire) != applied_invalidations) {
            std::unique_lock lock{cache->mutex};
            const int error = cache->ApplyRangesLocked(&jit_state);
            applied_invalidations = cache->invalidations.load(std::memory_order_acquire);
            if (error != 0) {
                cache->Leave(running);
                MarkCodeGenerationFailure(error);
                return false;
            }
        }
        if (const u64 now = cache->epoch.load(std::memory_order_acquire); now != epoch) {
            epoch = now;
            applied_dropped_seq = cache->dropped_seq.load(std::memory_order_acquire);
            jit_state.ResetRSB();
            ClearFastDispatchTable();
        } else if (cache->dropped_seq.load(std::memory_order_acquire) != applied_dropped_seq) {
            ApplyDroppedFastmem();
        }
        return true;
    }

    void InitJitStatePointers() {
        jit_state.callbacks = std::bit_cast<u64>(conf.callbacks);
        jit_state.jit_impl = std::bit_cast<u64>(this);
        jit_state.user_config = std::bit_cast<u64>(&conf);
        jit_state.tpidr_el0 = std::bit_cast<u64>(conf.tpidr_el0);
        jit_state.tpidrro_el0 = std::bit_cast<u64>(conf.tpidrro_el0);
        if (conf.global_monitor) {
            jit_state.exclusive_address = std::bit_cast<u64>(GetExclusiveMonitorAddressPointer(conf.global_monitor, conf.processor_id));
            jit_state.exclusive_value = std::bit_cast<u64>(GetExclusiveMonitorValuePointer(conf.global_monitor, conf.processor_id));
        }
        jit_state.fast_dispatch_table = std::bit_cast<u64>(FastDispatchTableData());
    }

    bool PrepareExecution() {
        if (code_generation_failed) {
            return false;
        }
        ASSERT(!is_executing);
        if (!Enter()) {
            return false;
        }
        is_executing = true;
        return true;
    }

    HaltReason FinishExecution(HaltReason reason) {
        is_executing = false;
        cache->Leave(running);
        if (code_generation_failed) {
            reason |= HaltReason::CodeGenerationFailure;
        }
        return reason;
    }

    static CodePtr GetCurrentBlockThunk(void* state) {
        auto& self = *static_cast<Jit::Impl*>(state);
        if (const CodePtr entrypoint = self.GetCurrentBlock()) {
            return entrypoint;
        }
        self.HaltExecution(HaltReason::CodeGenerationFailure);
        return self.cache->block_of_code->GetForceReturnFromRunCodeAddress();
    }

    void MarkCodeGenerationFailure(int error) {
        code_generation_failed = true;
        LOG_CRITICAL(Core_ARM, "Dynarmic A64 code generation failed at PC {:#x}: {}",
                     jit_state.pc, Xbyak::ConvertErrorToString(error));
    }

    IR::LocationDescriptor GetCurrentLocation() const {
        return IR::LocationDescriptor{jit_state.GetUniqueHash()};
    }

    CodePtr GetCurrentBlock() {
        return GetBlock(GetCurrentLocation());
    }

    CodePtr GetCurrentSingleStep() {
        return GetBlock(A64::LocationDescriptor{GetCurrentLocation()}.SetSingleStepping(true));
    }

    CodePtr GetBlock(IR::LocationDescriptor descriptor) {
        if (const CodePtr ptr = cache->TryLookupLockFree(descriptor.Value())) {
            return ptr;
        }
        {
            std::shared_lock lock{cache->mutex};
            if (cache->pending_ranges.empty()) {
                if (auto block = cache->emitter->GetBasicBlock(descriptor))
                    return block->entrypoint;
            }
        }

        const auto compile_start = std::chrono::steady_clock::now();
        while (true) {
            const u64 invalidations = cache->invalidations.load();
            const auto get_code = [this](u64 vaddr) { return conf.callbacks->MemoryReadCode(vaddr); };
            auto const arch_descriptor = A64::LocationDescriptor{descriptor};
            ir_block.Reset(arch_descriptor);
            A64::Translate(ir_block, arch_descriptor, get_code, {conf.define_unpredictable_behaviour, conf.wall_clock_cntpct});
            Optimization::Optimize(ir_block, conf, cache->polyfill_options);

            if (invalidations == cache->invalidations.load()) {
                if (const CodePtr ptr = cache->TryLookupLockFree(descriptor.Value())) {
                    return ptr;
                }
            }

            std::unique_lock lock{cache->mutex};
            if (const int error = cache->ApplyRangesLocked(nullptr); error != 0) {
                MarkCodeGenerationFailure(error);
                return nullptr;
            }
            if (auto block = cache->emitter->GetBasicBlock(descriptor))
                return block->entrypoint;
            if (invalidations != cache->invalidations.load())
                continue;

            constexpr size_t MINIMUM_REMAINING_CODESIZE = 1 * 1024 * 1024;
            const bool space_low = cache->block_of_code->SpaceRemaining() < MINIMUM_REMAINING_CODESIZE;
            if (cache->pending_clear.load() || space_low) {
                if (cache->jit_states.size() > 1) {
                    cache->RequestClearLocked(space_low);
                    return cache->block_of_code->GetReturnFromRunCodeAddress();
                }
                if (space_low) {
                    cache->pending_full_clear.store(true);
                }
                cache->ClearLocked();
                epoch = cache->epoch.load(std::memory_order_acquire);
                applied_dropped_seq = cache->dropped_seq.load(std::memory_order_acquire);
                applied_invalidations = cache->invalidations.load(std::memory_order_acquire);
                jit_state.ResetRSB();
                ClearFastDispatchTable();
            }
            if (!cache->block_of_code->EnsureMemoryCommitted(MINIMUM_REMAINING_CODESIZE)) {
                MarkCodeGenerationFailure(Xbyak::ERR_CANT_ALLOC);
                return nullptr;
            }

            CodePtr entrypoint{};
            if (const int error = cache->emitter->Emit(ir_block, entrypoint)) {
                MarkCodeGenerationFailure(error);
                return nullptr;
            }
            cache->PublishLookupLocked(descriptor.Value(), entrypoint);
            g_jit_stats.blocks_compiled.fetch_add(1, std::memory_order_relaxed);
            if (conf.compile_origin_diagnostics) {
                NoteCompileOrigin(arch_descriptor, instance_id);
                const std::size_t used_mib =
                    (cache->block_of_code->GetTotalCodeSize() - cache->block_of_code->SpaceRemaining()) >> 20;
                if (used_mib >= next_usage_log_mib) {
                    next_usage_log_mib = used_mib + 16;
                    LOG_INFO(Core_ARM, "JIT instance {} code cache: {} MiB used", instance_id, used_mib);
                }
            }
            g_jit_stats.compile_ns.fetch_add(
                std::uint64_t(std::chrono::duration_cast<std::chrono::nanoseconds>(
                                  std::chrono::steady_clock::now() - compile_start)
                                  .count()),
                std::memory_order_relaxed);
            return entrypoint;
        }
    }

    IR::Block ir_block = {LocationDescriptor(0, FP::FPCR(0), false)};
    const UserConfig conf;
    A64JitState jit_state;
    std::shared_ptr<SharedCodeCache> cache;
    std::unique_ptr<A64EmitX64::FastDispatchEntry[]> fast_dispatch_table;
    size_t fast_dispatch_table_entries = 0;
    const unsigned instance_id = [this] {
        const unsigned id = next_instance.fetch_add(1, std::memory_order_relaxed);
        if (conf.compile_origin_diagnostics) {
            LOG_INFO(Core_ARM, "JIT instance {} created", id);
        }
        return id;
    }();
    std::size_t next_usage_log_mib = 0;
    u64 epoch = 0;
    u64 applied_dropped_seq = 0;
    u64 applied_invalidations = 0;
    bool is_executing = false;
    bool code_generation_failed = false;
    std::atomic<bool> running{false};
};

Jit::Jit(UserConfig conf)
        : impl(std::make_unique<Jit::Impl>(this, conf)) {}

Jit::~Jit() = default;

HaltReason Jit::Run() {
    return impl->Run();
}

HaltReason Jit::Step() {
    return impl->Step();
}

void Jit::ClearCache() {
    impl->ClearCache();
}

void Jit::InvalidateCacheRange(u64 start_address, size_t length) {
    impl->InvalidateCacheRange(start_address, length);
}

void Jit::Reset() {
    impl->Reset();
}

void Jit::HaltExecution(HaltReason hr) {
    impl->HaltExecution(hr);
}

void Jit::ClearHalt(HaltReason hr) {
    impl->ClearHalt(hr);
}

u64 Jit::GetSP() const {
    return impl->GetSP();
}

void Jit::SetSP(u64 value) {
    impl->SetSP(value);
}

u64 Jit::GetPC() const {
    return impl->GetPC();
}

void Jit::SetPC(u64 value) {
    impl->SetPC(value);
}

u64 Jit::GetRegister(size_t index) const {
    return impl->GetRegister(index);
}

void Jit::SetRegister(size_t index, u64 value) {
    impl->SetRegister(index, value);
}

std::array<u64, 31> Jit::GetRegisters() const {
    return impl->GetRegisters();
}

void Jit::SetRegisters(const std::array<u64, 31>& value) {
    impl->SetRegisters(value);
}

Vector Jit::GetVector(size_t index) const {
    return impl->GetVector(index);
}

void Jit::SetVector(size_t index, Vector value) {
    impl->SetVector(index, value);
}

std::array<Vector, 32> Jit::GetVectors() const {
    return impl->GetVectors();
}

void Jit::SetVectors(const std::array<Vector, 32>& value) {
    impl->SetVectors(value);
}

u32 Jit::GetFpcr() const {
    return impl->GetFpcr();
}

void Jit::SetFpcr(u32 value) {
    impl->SetFpcr(value);
}

u32 Jit::GetFpsr() const {
    return impl->GetFpsr();
}

void Jit::SetFpsr(u32 value) {
    impl->SetFpsr(value);
}

u32 Jit::GetPstate() const {
    return impl->GetPstate();
}

void Jit::SetPstate(u32 value) {
    impl->SetPstate(value);
}

void Jit::ClearExclusiveState() {
    impl->ClearExclusiveState();
}

bool Jit::IsExecuting() const {
    return impl->IsExecuting();
}

std::string Jit::Disassemble() const {
    return impl->Disassemble();
}

}
