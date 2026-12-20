// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

/* This file is part of the dynarmic project.
 * Copyright (c) 2016 MerryMage
 * SPDX-License-Identifier: 0BSD
 */

#pragma once

#include <array>
#include <functional>
#include <memory>
#include <optional>
#include <string>
#include <type_traits>
#include <utility>
#include <vector>

#include "common/container/unordered_map.h"
#include "common/container/unordered_set.h"
#include <boost/container/small_vector.hpp>

#include "dynarmic/backend/x64/xbyak.h"
#include "dynarmic/mcl/bit.hpp"
#include "dynarmic/backend/exception_handler.h"
#include "dynarmic/backend/x64/reg_alloc.h"
#include "dynarmic/common/fp/fpcr.h"
#include "dynarmic/ir/location_descriptor.h"
#include "dynarmic/ir/terminal.h"

namespace Dynarmic::IR {
class Block;
class Inst;
}

namespace Dynarmic {
enum class OptimizationFlag : u32;
}

namespace Dynarmic::Backend::X64 {

class A64EmitX64;
class BlockOfCode;

using A64FullVectorWidth = std::integral_constant<size_t, 128>;

template<typename T>
using VectorArray = std::array<T, A64FullVectorWidth::value / mcl::bitsizeof<T>>;

template<typename T>
using HalfVectorArray = std::array<T, A64FullVectorWidth::value / mcl::bitsizeof<T> / 2>;

using SharedLabel = Xbyak::Label*;

// Ported from https://github.com/zortos293/Lichii/commit/8ff6f228486bffa0d403e05dd47365e0b6a60da0
class LabelPool {
public:
    static constexpr size_t ChunkSize = 64;
    static constexpr size_t MaxRetainedChunks = 8;

    [[nodiscard]] Xbyak::Label* Allocate() {
        const size_t chunk_idx = count / ChunkSize;
        const size_t elem_idx = count % ChunkSize;
        if (chunk_idx == chunks.size()) {
            chunks.push_back(std::make_unique<std::array<Xbyak::Label, ChunkSize>>());
        }
        ++count;
        return &(*chunks[chunk_idx])[elem_idx];
    }

    void Clear() noexcept {
        for (size_t i = 0; i < count; ++i) {
            Xbyak::Label& label = (*chunks[i / ChunkSize])[i % ChunkSize];
            std::destroy_at(&label);
            std::construct_at(&label);
        }
        count = 0;
        if (chunks.size() > MaxRetainedChunks) {
            chunks.resize(MaxRetainedChunks);
        }
    }

private:
    std::vector<std::unique_ptr<std::array<Xbyak::Label, ChunkSize>>> chunks;
    size_t count = 0;
};

struct EmitContext {
    EmitContext(RegAlloc& reg_alloc, IR::Block& block, LabelPool& shared_labels);
    virtual ~EmitContext();
    virtual FP::FPCR FPCR(bool fpcr_controlled = true) const = 0;
    virtual bool HasOptimization(OptimizationFlag flag) const = 0;

    [[nodiscard]] inline Xbyak::Label* GenSharedLabel() {
        return shared_labels.Allocate();
    }

    std::vector<std::function<void()>> deferred_emits;
    RegAlloc& reg_alloc;
    IR::Block& block;
    LabelPool& shared_labels;
};

class EmitX64 {
public:
    struct BlockDescriptor {
        CodePtr entrypoint;
        size_t size;
    };
    static_assert(sizeof(BlockDescriptor) == 16);

    explicit EmitX64(BlockOfCode& code);
    virtual ~EmitX64();

    std::optional<BlockDescriptor> GetBasicBlock(IR::LocationDescriptor descriptor) const;

    virtual void ClearCache();

    [[nodiscard]] int InvalidateBasicBlocks(const ::Common::unordered_set<IR::LocationDescriptor>& locations);

#define OPCODE(name, type, ...) void Emit##name(EmitContext& ctx, IR::Inst* inst);
#define A32OPC(...)
#define A64OPC(...)
#include "dynarmic/ir/opcodes.inc"
#undef OPCODE
#undef A32OPC
#undef A64OPC
    void EmitInvalid(EmitContext& ctx, IR::Inst* inst);

    virtual std::string LocationDescriptorToFriendlyName(const IR::LocationDescriptor&) const = 0;
    void EmitAddCycles(size_t cycles);
    Xbyak::Label EmitCond(IR::Cond cond);
    BlockDescriptor RegisterBlock(const IR::LocationDescriptor& location_descriptor, CodePtr entrypoint, size_t size);
    void PushRSBHelper(Xbyak::Reg64 loc_desc_reg, Xbyak::Reg64 index_reg, IR::LocationDescriptor target);

#ifndef NDEBUG
    void EmitVerboseDebuggingOutput(RegAlloc& reg_alloc);
#endif
    virtual bool EmitLeafTerminal(IR::Term::LeafTerminal const& terminal, IR::LocationDescriptor initial_location, bool is_single_step) = 0;
    virtual bool EmitTerminal(IR::Term::Terminal const& terminal, IR::LocationDescriptor initial_location, bool is_single_step) = 0;

    enum class PatchKind : u32 { Jg, Jz, Jmp, MovRcx };
    struct PatchInformation {
        std::array<u32, 2> first{};
        std::unique_ptr<std::vector<u32>> rest;
    };
    void AddPatchLocation(const IR::LocationDescriptor& target_desc, PatchKind kind);
    void Patch(const IR::LocationDescriptor& target_desc, CodePtr target_code_ptr);
    virtual void Unpatch(const IR::LocationDescriptor& target_desc);
    virtual void EmitPatchJg(const IR::LocationDescriptor& target_desc, CodePtr target_code_ptr = nullptr) = 0;
    virtual void EmitPatchJz(const IR::LocationDescriptor& target_desc, CodePtr target_code_ptr = nullptr) = 0;
    virtual void EmitPatchJmp(const IR::LocationDescriptor& target_desc, CodePtr target_code_ptr = nullptr) = 0;
    virtual void EmitPatchMovRcx(CodePtr target_code_ptr = nullptr) = 0;

    BlockOfCode& code;
    ExceptionHandler exception_handler;
    ::Common::unordered_map<IR::LocationDescriptor, BlockDescriptor> block_descriptors;
    ::Common::unordered_map<IR::LocationDescriptor, PatchInformation> patch_information;

    friend class A64EmitX64;
};

}
