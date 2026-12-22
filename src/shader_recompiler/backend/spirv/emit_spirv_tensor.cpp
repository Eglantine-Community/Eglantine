// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <map>
#include <optional>
#include <span>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include "shader_recompiler/backend/spirv/emit_spirv.h"
#include "shader_recompiler/backend/spirv/emit_spirv_instructions.h"
#include "shader_recompiler/backend/spirv/spirv_emit_context.h"
#include "common/common_types.h"
#include "shader_recompiler/frontend/ir/program.h"

namespace Shader::Backend::SPIRV {
namespace {

constexpr u32 GUEST_WARP_LANES = 32;
constexpr u32 LayoutRowMajor = 0;
constexpr u32 LayoutColumnMajor = 1;

bool SupportsCooperativeHmma(const IR::Program& program) {
    return program.stage == Stage::Compute && program.workgroup_size[0] != 0 &&
           program.workgroup_size[0] % GUEST_WARP_LANES == 0 &&
           !program.info.requires_coherent_global_memory &&
           !program.info.requires_coherent_image_memory;
}

CooperativeHmmaTypes DefineCooperativeHmmaTypes(Sirit::Module& module, Id u32_type, u32 columns,
                                                u32 spirv_version) {
    module.AddExtension("SPV_KHR_cooperative_matrix");
    module.AddCapability(spv::Capability::CooperativeMatrixKHR);
    module.AddCapability(spv::Capability::Float16);
    if (spirv_version < 0x00010500) {
        module.AddExtension("SPV_KHR_vulkan_memory_model");
    }
    module.AddCapability(spv::Capability::VulkanMemoryModel);
    module.AddCapability(spv::Capability::VulkanMemoryModelDeviceScope);
    module.SetMemoryModel(spv::AddressingModel::Logical, spv::MemoryModel::Vulkan);
    const Id float16{module.TypeFloat(16)};
    const auto constant{[&](u32 value) { return module.Constant(u32_type, value); }};
    const Id scope{constant(static_cast<u32>(spv::Scope::Subgroup))};
    const auto matrix{[&](u32 columns, spv::CooperativeMatrixUse use) {
        return module.TypeStruct(float16, scope, constant(16), constant(columns),
                                 constant(static_cast<u32>(use)));
    }};
    return CooperativeHmmaTypes{
        .float16 = float16,
        .float16x2 = module.TypeVector(float16, 2),
        .matrix_a = matrix(16, spv::CooperativeMatrixUse::MatrixAKHR),
        .matrix_b = matrix(columns, spv::CooperativeMatrixUse::MatrixBKHR),
        .matrix_c = matrix(columns, spv::CooperativeMatrixUse::MatrixAccumulatorKHR),
    };
}

Id EmitCooperativeHmma(Sirit::Module& module, const CooperativeHmmaTypes& types, Id u32_type,
                       Id u32x2_type, Id a, Id b, Id c) {
    const auto insert_word{[&](Id matrix_type, Id matrix, Id vector, u32 word, u32 slot) {
        const Id halves{module.OpBitcast(types.float16x2,
                                         module.OpCompositeExtract(u32_type, vector, word))};
        for (u32 half = 0; half < 2; ++half) {
            matrix = module.OpCompositeInsert(
                matrix_type, module.OpCompositeExtract(types.float16, halves, half), matrix,
                slot * 2 + half);
        }
        return matrix;
    }};
    constexpr std::array<u32, 4> a_words{0, 2, 1, 3};
    Id matrix_a{module.OpUndef(types.matrix_a)};
    for (u32 slot = 0; slot < a_words.size(); ++slot) {
        matrix_a = insert_word(types.matrix_a, matrix_a, a, a_words[slot], slot);
    }
    Id matrix_b{module.OpUndef(types.matrix_b)};
    Id matrix_c{module.OpUndef(types.matrix_c)};
    for (u32 slot = 0; slot < 2; ++slot) {
        matrix_b = insert_word(types.matrix_b, matrix_b, b, slot, slot);
        matrix_c = insert_word(types.matrix_c, matrix_c, c, slot, slot);
    }
    const Id matrix_d{module.OpSelect(types.matrix_c, matrix_a, matrix_b, matrix_c)};
    const auto extract_word{[&](u32 word) {
        return module.OpBitcast(
            u32_type,
            module.OpCompositeConstruct(
                types.float16x2, module.OpCompositeExtract(types.float16, matrix_d, word * 2),
                module.OpCompositeExtract(types.float16, matrix_d, word * 2 + 1)));
    }};
    return module.OpCompositeConstruct(u32x2_type, extract_word(0), extract_word(1));
}

Id SharedWord(EmitContext& ctx, Id index) {
    if (ctx.uses_explicit_workgroup_layout) {
        return ctx.OpAccessChain(ctx.shared_u32, ctx.shared_memory_u32, ctx.u32_zero_value, index);
    }
    return ctx.OpAccessChain(ctx.shared_u32, ctx.shared_memory_u32, index);
}

void SubgroupBarrier(EmitContext& ctx) {
    const Id scope{ctx.Const(static_cast<u32>(spv::Scope::Subgroup))};
    ctx.OpControlBarrier(scope, scope,
                         ctx.BarrierSemantics(spv::MemorySemanticsMask::AcquireRelease |
                                              spv::MemorySemanticsMask::WorkgroupMemory));
}

const IR::Inst* ExclusiveSource(const IR::Value& value) {
    IR::Value current{value};
    while (current.IsIdentity()) {
        const IR::Inst* const copy{current.Inst()};
        if (copy->UseCount() != 1) {
            return nullptr;
        }
        current = copy->Arg(0);
    }
    return current.IsImmediate() ? nullptr : current.Inst();
}

const IR::Inst* ChainedAccumulatorSource(const IR::Inst& inst) {
    const IR::Value c{inst.Arg(2)};
    if (c.IsImmediate()) {
        return nullptr;
    }
    const IR::Inst* const construct{c.InstRecursive()};
    if (construct->GetOpcode() != IR::Opcode::CompositeConstructU32x2 ||
        construct->UseCount() != 1) {
        return nullptr;
    }
    const IR::Inst* source{};
    for (u32 word = 0; word < 2; ++word) {
        const IR::Value element{construct->Arg(word)};
        if (element.IsImmediate()) {
            return nullptr;
        }
        const IR::Inst* const extract{ExclusiveSource(element)};
        if (!extract || extract->GetOpcode() != IR::Opcode::CompositeExtractU32x2 ||
            extract->UseCount() != 1 || !extract->Arg(1).IsImmediate() ||
            extract->Arg(1).U32() != word || extract->Arg(0).IsImmediate()) {
            return nullptr;
        }
        const IR::Inst* const result{extract->Arg(0).InstRecursive()};
        if (result->GetOpcode() != IR::Opcode::TensorMulAdd || (source && source != result)) {
            return nullptr;
        }
        source = result;
    }
    return source->UseCount() == 2 ? source : nullptr;
}

bool HasZeroAccumulator(const IR::Inst& inst) {
    const IR::Value c{inst.Arg(2)};
    if (c.IsImmediate()) {
        return false;
    }
    const IR::Inst* const construct{c.InstRecursive()};
    if (construct->GetOpcode() != IR::Opcode::CompositeConstructU32x2) {
        return false;
    }
    for (u32 word = 0; word < 2; ++word) {
        const IR::Value element{construct->Arg(word)};
        if (!element.IsImmediate() || element.U32() != 0) {
            return false;
        }
    }
    return true;
}

constexpr u32 HmmaTileStride = 12;

Id EmitCooperativeTensorMulAdd(EmitContext& ctx, const CooperativeHmmaTypes& types,
                               u32 scratch_word, const IR::Inst& inst, Id a, Id b, Id c) {
    const IR::Inst* chained_source{ChainedAccumulatorSource(inst)};
    if (chained_source && !ctx.hmma_chained_results.contains(chained_source)) {
        chained_source = nullptr;
    }
    const bool zero_c{!chained_source && HasZeroAccumulator(inst)};
    const bool keep_d_matrix{ctx.hmma_chained_results.contains(&inst)};
    if (const auto paired = ctx.hmma_paired_results.find(&inst);
        paired != ctx.hmma_paired_results.end()) {
        return paired->second;
    }
    if (ctx.hmma_pair_seconds.contains(&inst)) {
        throw LogicError("Second HMMA of a pair emitted before its first");
    }
    const IR::Inst* partner{};
    if (const auto pair = ctx.hmma_pairs.find(&inst); pair != ctx.hmma_pairs.end()) {
        partner = pair->second;
    }
    const Id u32ty = ctx.U32[1];
    const auto imm = [&](u32 value) { return ctx.Const(value); };
    const auto add = [&](Id lhs, Id rhs) { return ctx.OpIAdd(u32ty, lhs, rhs); };
    const Id lane = ctx.OpBitwiseAnd(u32ty, ctx.OpLoad(u32ty, ctx.subgroup_local_invocation_id),
                                     imm(31));
    const Id subgroup = ctx.OpLoad(u32ty, ctx.tensor_subgroup_id);
    const u32 row = HmmaTileStride;
    const Id base = add(imm(scratch_word), ctx.OpIMul(u32ty, subgroup, imm(48 * row)));
    const Id tile_a = base;
    const Id tile_b = add(base, imm(16 * row));
    const Id tile_c = add(base, imm(32 * row));
    const Id g = ctx.OpShiftRightLogical(u32ty, lane, imm(2));
    const Id t = ctx.OpBitwiseAnd(u32ty, lane, imm(3));
    const Id row_lo = add(ctx.OpIMul(u32ty, g, imm(row)), t);
    const Id row_hi = add(row_lo, imm(8 * row));
    const auto store = [&](Id tile, Id word, Id value) {
        ctx.StoreShared(SharedWord(ctx, add(tile, word)), value);
    };
    std::array<std::optional<Id>, 2> reused{};
    if (const auto found = ctx.hmma_operand_sources.find(&inst);
        found != ctx.hmma_operand_sources.end()) {
        for (size_t operand = 0; operand < 2; ++operand) {
            if (const IR::Inst* const source = found->second[operand]) {
                const auto matrices = ctx.hmma_operand_matrices.find(source);
                if (matrices == ctx.hmma_operand_matrices.end()) {
                    throw LogicError("HMMA operand reused before its source was emitted");
                }
                reused[operand] = matrices->second[operand];
            }
        }
    }
    if (!reused[0]) {
        store(tile_a, row_lo, ctx.OpCompositeExtract(u32ty, a, 0));
        store(tile_a, row_hi, ctx.OpCompositeExtract(u32ty, a, 1));
        store(tile_a, add(row_lo, imm(4)), ctx.OpCompositeExtract(u32ty, a, 2));
        store(tile_a, add(row_hi, imm(4)), ctx.OpCompositeExtract(u32ty, a, 3));
    }
    if (!reused[1]) {
        store(tile_b, row_lo, ctx.OpCompositeExtract(u32ty, b, 0));
        store(tile_b, add(row_lo, imm(4)), ctx.OpCompositeExtract(u32ty, b, 1));
        if (partner) {
            const IR::Inst* const partner_b{partner->Arg(1).InstRecursive()};
            store(tile_b, row_hi, ctx.Def(partner_b->Arg(0)));
            store(tile_b, add(row_hi, imm(4)), ctx.Def(partner_b->Arg(1)));
        } else {
            store(tile_b, row_hi, ctx.u32_zero_value);
            store(tile_b, add(row_hi, imm(4)), ctx.u32_zero_value);
        }
    }
    const bool c_from_tile{!chained_source && !zero_c};
    if (c_from_tile) {
        store(tile_c, row_lo, ctx.OpCompositeExtract(u32ty, c, 0));
        store(tile_c, row_hi, ctx.OpCompositeExtract(u32ty, c, 1));
    }
    SubgroupBarrier(ctx);
    const Id stride = imm(row);
    const auto visible = ctx.SharedMemoryAccess(spv::MemoryAccessMask::MakePointerVisible);
    const auto available = ctx.SharedMemoryAccess(spv::MemoryAccessMask::MakePointerAvailable);
    const auto load = [&](Id type, Id tile, u32 layout) {
        const std::array<Sirit::MemoryAccessLiteral, 4> operands{imm(layout).value, stride.value,
                                                                 visible[0], visible[1]};
        return ctx.OpLoad(type, SharedWord(ctx, tile),
                          std::span<const Sirit::MemoryAccessLiteral>(operands));
    };
    const Id matrix_a = reused[0] ? *reused[0] : load(types.matrix_a, tile_a, LayoutRowMajor);
    const Id matrix_b = reused[1] ? *reused[1] : load(types.matrix_b, tile_b, LayoutColumnMajor);
    ctx.hmma_operand_matrices.insert_or_assign(&inst, std::array<Id, 2>{matrix_a, matrix_b});
    Id matrix_c;
    if (chained_source) {
        const auto found{ctx.hmma_result_matrices.find(chained_source)};
        if (found == ctx.hmma_result_matrices.end()) {
            throw LogicError("Chained HMMA accumulator emitted before its source");
        }
        matrix_c = found->second;
    } else if (zero_c) {
        const Id zero_half{ctx.OpCompositeExtract(
            types.float16, ctx.OpBitcast(types.float16x2, ctx.u32_zero_value), 0U)};
        matrix_c = ctx.OpCompositeConstruct(types.matrix_c, zero_half);
    } else {
        matrix_c = load(types.matrix_c, tile_c, LayoutRowMajor);
    }
    const Id matrix_d = ctx.OpSelect(types.matrix_c, matrix_a, matrix_b, matrix_c);
    if (keep_d_matrix) {
        ctx.hmma_result_matrices.emplace(&inst, matrix_d);
        if (partner) {
            ctx.hmma_paired_results.emplace(partner, ctx.OpUndef(ctx.U32[2]));
        }
        SubgroupBarrier(ctx);
        return ctx.OpUndef(ctx.U32[2]);
    }
    const std::array<Sirit::MemoryAccessLiteral, 4> store_operands{
        imm(LayoutRowMajor).value, stride.value, available[0], available[1]};
    ctx.OpStore(SharedWord(ctx, tile_c), matrix_d,
                std::span<const Sirit::MemoryAccessLiteral>(store_operands));
    SubgroupBarrier(ctx);
    const Id d0 = ctx.LoadShared(u32ty, SharedWord(ctx, add(tile_c, row_lo)));
    const Id d1 = ctx.LoadShared(u32ty, SharedWord(ctx, add(tile_c, row_hi)));
    if (partner) {
        const Id p0 = ctx.LoadShared(u32ty, SharedWord(ctx, add(tile_c, add(row_lo, imm(4)))));
        const Id p1 = ctx.LoadShared(u32ty, SharedWord(ctx, add(tile_c, add(row_hi, imm(4)))));
        ctx.hmma_paired_results.emplace(partner, ctx.OpCompositeConstruct(ctx.U32[2], p0, p1));
    }
    return ctx.OpCompositeConstruct(ctx.U32[2], d0, d1);
}

}

bool UsesCooperativeHmma(const Profile& profile, const IR::Program& program) {
    if (!profile.support_cooperative_hmma || !SupportsCooperativeHmma(program)) {
        return false;
    }
    for (const auto* block : program.blocks) {
        for (const auto& inst : block->Instructions()) {
            if (inst.GetOpcode() == IR::Opcode::TensorMulAdd && inst.Flags<u32>() == 16) {
                return true;
            }
        }
    }
    return false;
}

std::optional<u32> ReserveCooperativeHmmaScratch(const Profile& profile, IR::Program& program) {
    if (!profile.support_cooperative_hmma_16x16x16 || !SupportsCooperativeHmma(program)) {
        return std::nullopt;
    }
    bool has_hmma{};
    for (const auto* block : program.blocks) {
        for (const auto& inst : block->Instructions()) {
            has_hmma |= inst.GetOpcode() == IR::Opcode::TensorMulAdd;
        }
    }
    if (!has_hmma) {
        return std::nullopt;
    }
    const u32 invocations = program.workgroup_size[0] * program.workgroup_size[1] *
                            program.workgroup_size[2];
    const u32 subgroups = invocations / GUEST_WARP_LANES;
    const u32 scratch_offset = (program.shared_memory_size + 15U) & ~15U;
    const u32 total = scratch_offset + subgroups * (48U * HmmaTileStride) * 4U;
    if (profile.max_compute_shared_memory_size != 0 &&
        total > profile.max_compute_shared_memory_size) {
        return std::nullopt;
    }
    program.shared_memory_size = total;
    return scratch_offset / 4U;
}

namespace {
bool WritesSharedMemoryOrSynchronizes(IR::Opcode opcode) {
    switch (opcode) {
    case IR::Opcode::WriteSharedU8:
    case IR::Opcode::WriteSharedU16:
    case IR::Opcode::WriteSharedU32:
    case IR::Opcode::WriteSharedU64:
    case IR::Opcode::WriteSharedU128:
    case IR::Opcode::SharedAtomicIAdd32:
    case IR::Opcode::SharedAtomicSMin32:
    case IR::Opcode::SharedAtomicUMin32:
    case IR::Opcode::SharedAtomicSMax32:
    case IR::Opcode::SharedAtomicUMax32:
    case IR::Opcode::SharedAtomicInc32:
    case IR::Opcode::SharedAtomicDec32:
    case IR::Opcode::SharedAtomicAnd32:
    case IR::Opcode::SharedAtomicOr32:
    case IR::Opcode::SharedAtomicXor32:
    case IR::Opcode::SharedAtomicExchange32:
    case IR::Opcode::SharedAtomicExchange64:
    case IR::Opcode::SharedAtomicExchange32x2:
    case IR::Opcode::Barrier:
    case IR::Opcode::WorkgroupMemoryBarrier:
    case IR::Opcode::DeviceMemoryBarrier:
        return true;
    default:
        return false;
    }
}

using LoadEpochs = std::unordered_map<const IR::Inst*, u64>;

LoadEpochs FindLoadEpochs(const IR::Program& program) {
    LoadEpochs epochs;
    u64 epoch{};
    for (const auto* block : program.blocks) {
        ++epoch;
        for (const auto& inst : block->Instructions()) {
            if (WritesSharedMemoryOrSynchronizes(inst.GetOpcode())) {
                ++epoch;
            } else if (inst.GetOpcode() == IR::Opcode::LoadSharedU32) {
                epochs.emplace(&inst, epoch);
            }
        }
    }
    return epochs;
}

using OperandWordKey = std::array<u64, 4>;

OperandWordKey KeyOfOperandWord(const IR::Value& word, const LoadEpochs& load_epochs) {
    if (word.IsImmediate()) {
        return {0, word.U32(), 0, 0};
    }
    const IR::Inst* const inst{word.InstRecursive()};
    if (inst->GetOpcode() == IR::Opcode::CompositeExtractU32x2 && !inst->Arg(0).IsImmediate() &&
        inst->Arg(1).IsImmediate()) {
        const IR::Inst* const source{inst->Arg(0).InstRecursive()};
        if (source->GetOpcode() == IR::Opcode::TensorMulAdd) {
            return {1, reinterpret_cast<u64>(source), inst->Arg(1).U32(), 0};
        }
    }
    if (inst->GetOpcode() == IR::Opcode::LoadSharedU32) {
        const IR::Value address{inst->Arg(0)};
        const u64 epoch{load_epochs.at(inst)};
        return address.IsImmediate()
                   ? OperandWordKey{2, address.U32(), epoch, 0}
                   : OperandWordKey{3, reinterpret_cast<u64>(address.InstRecursive()), epoch, 0};
    }
    return {4, reinterpret_cast<u64>(inst), 0, 0};
}

std::optional<std::vector<OperandWordKey>> KeyOfOperand(const IR::Value& operand, size_t words,
                                                        const LoadEpochs& load_epochs) {
    if (operand.IsImmediate()) {
        return std::nullopt;
    }
    const IR::Inst* const construct{operand.InstRecursive()};
    const IR::Opcode expected{words == 4 ? IR::Opcode::CompositeConstructU32x4
                                         : IR::Opcode::CompositeConstructU32x2};
    if (construct->GetOpcode() != expected) {
        return std::nullopt;
    }
    std::vector<OperandWordKey> key;
    for (size_t word = 0; word < words; ++word) {
        key.push_back(KeyOfOperandWord(construct->Arg(word), load_epochs));
    }
    return key;
}
}

std::unordered_map<const IR::Inst*, const IR::Inst*> FindHmmaPairs(
    const IR::Program& program, const std::unordered_set<const IR::Inst*>& chained_results) {
    const LoadEpochs load_epochs{FindLoadEpochs(program)};
    std::unordered_map<const IR::Inst*, const IR::Inst*> pairs;
    std::unordered_map<const IR::Inst*, const IR::Inst*> chained_source_of, continuation_of;
    for (const auto* block : program.blocks) {
        for (const auto& inst : block->Instructions()) {
            if (inst.GetOpcode() != IR::Opcode::TensorMulAdd) {
                continue;
            }
            if (const IR::Inst* const source = ChainedAccumulatorSource(inst);
                source && chained_results.contains(source)) {
                chained_source_of.emplace(&inst, source);
                continuation_of.emplace(source, &inst);
            }
        }
    }
    for (const auto* block : program.blocks) {
        std::unordered_map<const IR::Inst*, size_t> position;
        std::map<std::vector<OperandWordKey>, std::vector<const IR::Inst*>> waiting;
        size_t index{};
        for (const auto& inst : block->Instructions()) {
            position.emplace(&inst, index++);
            if (inst.GetOpcode() != IR::Opcode::TensorMulAdd || inst.Flags<u32>() != 16 ||
                inst.Arg(1).IsImmediate()) {
                continue;
            }
            const auto key{KeyOfOperand(inst.Arg(0), 4, load_epochs)};
            if (!key) {
                continue;
            }
            const auto source = chained_source_of.find(&inst);
            const bool zero_c{source == chained_source_of.end() && HasZeroAccumulator(inst)};
            if (source == chained_source_of.end() && !zero_c) {
                continue;
            }
            const bool keeps_d{chained_results.contains(&inst)};
            auto& candidates = waiting[*key];
            const IR::Inst* const b_construct{inst.Arg(1).InstRecursive()};
            for (auto it = candidates.begin(); it != candidates.end(); ++it) {
                const IR::Inst* const first{*it};
                const auto first_source = chained_source_of.find(first);
                if (zero_c != (first_source == chained_source_of.end())) {
                    continue;
                }
                if (!zero_c) {
                    const auto pair = pairs.find(first_source->second);
                    if (pair == pairs.end() || pair->second != source->second) {
                        continue;
                    }
                }
                if (keeps_d != chained_results.contains(first)) {
                    continue;
                }
                const size_t first_position{position.at(first)};
                bool defined_before{b_construct->GetOpcode() ==
                                    IR::Opcode::CompositeConstructU32x2};
                for (u32 word = 0; defined_before && word < 2; ++word) {
                    const IR::Value value{b_construct->Arg(word)};
                    if (value.IsImmediate()) {
                        continue;
                    }
                    const auto at = position.find(value.InstRecursive());
                    defined_before = at == position.end() || at->second < first_position;
                }
                if (!defined_before) {
                    continue;
                }
                pairs.emplace(first, &inst);
                candidates.erase(it);
                goto paired;
            }
            candidates.push_back(&inst);
        paired:;
        }
    }
    for (bool changed = true; changed;) {
        changed = false;
        for (auto it = pairs.begin(); it != pairs.end();) {
            const auto [first, second] = *it;
            bool keep{true};
            if (chained_results.contains(first)) {
                const auto next = pairs.find(continuation_of.at(first));
                keep = next != pairs.end() && next->second == continuation_of.at(second);
            }
            if (const auto source = chained_source_of.find(first);
                keep && source != chained_source_of.end()) {
                const auto previous = pairs.find(source->second);
                keep = previous != pairs.end() && previous->second == chained_source_of.at(second);
            }
            if (keep) {
                ++it;
            } else {
                it = pairs.erase(it);
                changed = true;
            }
        }
    }
    return pairs;
}

std::unordered_map<const IR::Inst*, std::array<const IR::Inst*, 2>> FindHmmaOperandSources(
    const IR::Program& program, const std::unordered_map<const IR::Inst*, const IR::Inst*>& pairs) {
    const LoadEpochs load_epochs{FindLoadEpochs(program)};
    std::unordered_map<const IR::Inst*, std::array<const IR::Inst*, 2>> sources;
    std::unordered_set<const IR::Inst*> seconds;
    for (const auto& [first, second] : pairs) {
        seconds.insert(second);
    }
    for (const auto* block : program.blocks) {
        std::array<std::map<std::vector<OperandWordKey>, const IR::Inst*>, 2> first;
        for (const auto& inst : block->Instructions()) {
            if (inst.GetOpcode() != IR::Opcode::TensorMulAdd) {
                continue;
            }
            if (seconds.contains(&inst)) {
                continue;
            }
            const auto pair = pairs.find(&inst);
            for (size_t operand = 0; operand < 2; ++operand) {
                auto key{KeyOfOperand(inst.Arg(operand), operand == 0 ? 4 : 2, load_epochs)};
                if (!key) {
                    continue;
                }
                if (operand == 1) {
                    if (pair == pairs.end()) {
                        key->push_back({5, 0, 0, 0});
                    } else {
                        const auto partner_key{KeyOfOperand(pair->second->Arg(1), 2, load_epochs)};
                        if (!partner_key) {
                            continue;
                        }
                        key->insert(key->end(), partner_key->begin(), partner_key->end());
                    }
                }
                const auto [it, inserted] = first[operand].try_emplace(*key, &inst);
                if (!inserted && it->second->Flags<u32>() == inst.Flags<u32>()) {
                    auto& entry = sources.try_emplace(&inst, std::array<const IR::Inst*, 2>{})
                                      .first->second;
                    entry[operand] = it->second;
                }
            }
        }
    }
    return sources;
}

bool HmmaEmissionOrderHolds(
    const IR::Program& program, const std::unordered_set<const IR::Inst*>& chained_results,
    const std::unordered_map<const IR::Inst*, const IR::Inst*>& pairs,
    const std::unordered_map<const IR::Inst*, std::array<const IR::Inst*, 2>>& operand_sources) {
    std::unordered_set<const IR::Inst*> seconds;
    for (const auto& [first, second] : pairs) {
        seconds.insert(second);
    }
    std::unordered_set<const IR::Inst*> emitted;
    for (const IR::AbstractSyntaxNode& node : program.syntax_list) {
        if (node.type != IR::AbstractSyntaxNode::Type::Block) {
            continue;
        }
        for (const IR::Inst& inst : node.data.block->Instructions()) {
            if (inst.GetOpcode() != IR::Opcode::TensorMulAdd) {
                continue;
            }
            if (seconds.contains(&inst)) {
                if (!emitted.contains(&inst)) {
                    return false;
                }
                continue;
            }
            if (const IR::Inst* const source = ChainedAccumulatorSource(inst);
                source && chained_results.contains(source) && !emitted.contains(source)) {
                return false;
            }
            if (const auto found = operand_sources.find(&inst); found != operand_sources.end()) {
                for (const IR::Inst* const source : found->second) {
                    if (source && !emitted.contains(source)) {
                        return false;
                    }
                }
            }
            emitted.insert(&inst);
            if (const auto pair = pairs.find(&inst); pair != pairs.end()) {
                emitted.insert(pair->second);
            }
        }
    }
    return true;
}

std::unordered_set<const IR::Inst*> FindChainedHmmaResults(const IR::Program& program) {
    std::unordered_set<const IR::Inst*> results;
    for (const auto* block : program.blocks) {
        for (const auto& inst : block->Instructions()) {
            if (inst.GetOpcode() != IR::Opcode::TensorMulAdd) {
                continue;
            }
            if (const IR::Inst* const source = ChainedAccumulatorSource(inst)) {
                results.insert(source);
            }
        }
    }
    return results;
}

void DefineSoftwareMatrixFunctions(EmitContext& ctx, const IR::Program& program) {
    if (ctx.tensor_scratch_word) {
        ctx.cooperative_hmma =
            DefineCooperativeHmmaTypes(ctx, ctx.U32[1], 16, ctx.profile.supported_spirv);
        ctx.AddCapability(spv::Capability::GroupNonUniform);
        const Id input_u32 = ctx.TypePointer(spv::StorageClass::Input, ctx.U32[1]);
        ctx.tensor_subgroup_id = ctx.AddGlobalVariable(input_u32, spv::StorageClass::Input);
        ctx.Decorate(ctx.tensor_subgroup_id, spv::Decoration::BuiltIn, spv::BuiltIn::SubgroupId);
        ctx.interfaces.push_back(ctx.tensor_subgroup_id);
        return;
    }
    if (UsesCooperativeHmma(ctx.profile, program)) {
        ctx.cooperative_hmma =
            DefineCooperativeHmmaTypes(ctx, ctx.U32[1], 8, ctx.profile.supported_spirv);
    }
    std::array<bool, 2> needed{};
    for (const auto* block : program.blocks) {
        for (const auto& inst : block->Instructions()) {
            if (inst.GetOpcode() != IR::Opcode::TensorMulAdd || inst.Flags<u32>() == 0) continue;
            const u32 depth = inst.Flags<u32>();
            if (depth != 8 && depth != 16) {
                ctx.error.emplace(EmitError::Kind::Logic, "Invalid software HMMA depth");
                return;
            }
            if (depth == 16 && ctx.cooperative_hmma) continue;
            needed[depth == 16] = true;
        }
    }
    for (u32 variant = 0; variant < 2; ++variant) {
        if (!needed[variant]) continue;
        ctx.AddCapability(spv::Capability::GroupNonUniform);
        ctx.AddCapability(spv::Capability::GroupNonUniformShuffle);
        if (!ctx.SupportsSubgroups() || ctx.profile.has_broken_spirv_subgroup_shuffle) {
            ctx.error.emplace(EmitError::Kind::NotImplemented,
                              "Software HMMA requires subgroup shuffle support");
            return;
        }
        const Id u32ty = ctx.U32[1], f32ty = ctx.F32[1];
        const auto imm = [&](u32 v) { return ctx.Const(v); };
        const auto add = [&](Id a, Id b) { return ctx.OpIAdd(u32ty, a, b); };
        const auto and_ = [&](Id a, u32 b) { return ctx.OpBitwiseAnd(u32ty, a, imm(b)); };
        const auto unpack = [&](Id v) { return ctx.OpUnpackHalf2x16(ctx.F32[2], v); };
        const auto round_half = [&](Id value) {
            const Id bits = ctx.OpBitcast(u32ty, value);
            const Id magnitude = and_(bits, 0x7fffffffU);
            const Id tie = and_(ctx.OpShiftRightLogical(u32ty, magnitude, imm(13)), 1);
            const Id rounded = and_(add(add(magnitude, imm(0xfff)), tie), ~0x1fffU);
            const Id normal = ctx.OpSelect(u32ty,
                ctx.OpUGreaterThanEqual(ctx.U1, rounded, imm(0x47800000)), imm(0x7f800000), rounded);
            const Id scaled = ctx.OpFMul(f32ty, ctx.OpBitcast(f32ty, magnitude), ctx.Const(16777216.0f));
            const Id subnormal = ctx.OpBitcast(u32ty,
                ctx.OpFMul(f32ty, ctx.OpRoundEven(f32ty, scaled), ctx.Const(0x1p-24f)));
            const Id finite = ctx.OpSelect(u32ty,
                ctx.OpUGreaterThanEqual(ctx.U1, magnitude, imm(0x38800000)), normal, subnormal);
            const Id result = ctx.OpSelect(u32ty,
                ctx.OpUGreaterThanEqual(ctx.U1, magnitude, imm(0x7f800000)), magnitude, finite);
            return ctx.OpBitcast(f32ty, ctx.OpBitwiseOr(u32ty, result, and_(bits, 0x80000000)));
        };
        const Id type = ctx.TypeFunction(ctx.U32[2], ctx.U32[4], ctx.U32[2], ctx.U32[2]);
        const Id fn = ctx.OpFunction(ctx.U32[2], spv::FunctionControlMask::DontInline, type);
        ctx.software_matrix_functions[variant] = fn;
        const Id matrix_a = ctx.OpFunctionParameter(ctx.U32[4]);
        const Id matrix_b = ctx.OpFunctionParameter(ctx.U32[2]);
        const Id matrix_c = ctx.OpFunctionParameter(ctx.U32[2]);
        ctx.AddLabel();
        const Id counter = ctx.AddLocalVariable(ctx.TypePointer(spv::StorageClass::Function, u32ty),
                                           spv::StorageClass::Function);
        std::array<Id, 4> accumulators;
        for (auto& acc : accumulators)
            acc = ctx.AddLocalVariable(ctx.TypePointer(spv::StorageClass::Function, f32ty),
                                 spv::StorageClass::Function);
        std::array<Id, 8> inputs;
        for (u32 i = 0; i < 4; ++i)
            inputs[i] = ctx.OpCompositeExtract(u32ty, matrix_a, i);
        for (u32 i = 0; i < 2; ++i) {
            inputs[4 + i] = ctx.OpCompositeExtract(u32ty, matrix_b, i);
            inputs[6 + i] = ctx.OpCompositeExtract(u32ty, matrix_c, i);
        }
        for (u32 row = 0; row < 2; ++row) {
            const Id c = unpack(inputs[6 + row]);
            for (u32 col = 0; col < 2; ++col)
                ctx.OpStore(accumulators[row * 2 + col], ctx.OpCompositeExtract(f32ty, c, col));
        }
        ctx.OpStore(counter, imm(0));
        const Id lane = ctx.OpLoad(u32ty, ctx.subgroup_local_invocation_id);
        const Id warp_base = and_(lane, ~31U);
        const Id row_base = and_(lane, 28);
        const Id col_base = ctx.OpShiftLeftLogical(u32ty, and_(lane, 3), imm(3));
        const Id a_base = add(warp_base, row_base);
        const Id b_base = add(warp_base, col_base);
        const auto emit_group = [&](auto pick) {
            for (u32 component = 0; component < 4; ++component) {
                const Id b = pick(inputs[4], inputs[5]);
                std::array<Id, 2> bs;
                for (u32 col = 0; col < 2; ++col)
                    bs[col] = unpack(ctx.OpGroupNonUniformShuffle(
                        u32ty, imm(3), b, add(b_base, imm(component + col * 4))));
                for (u32 row = 0; row < 2; ++row) {
                    const Id as = unpack(ctx.OpGroupNonUniformShuffle(
                        u32ty, imm(3), pick(inputs[row], inputs[row + 2]),
                        add(a_base, imm(component))));
                    for (u32 col = 0; col < 2; ++col) {
                        Id value = ctx.OpLoad(f32ty, accumulators[row * 2 + col]);
                        for (u32 half = 0; half < 2; ++half) {
                            value = ctx.OpFma(f32ty, ctx.OpCompositeExtract(f32ty, as, half),
                                              ctx.OpCompositeExtract(f32ty, bs[col], half), value);
                            ctx.Decorate(value, spv::Decoration::NoContraction);
                        }
                        ctx.OpStore(accumulators[row * 2 + col], value);
                    }
                }
            }
            for (const Id accumulator : accumulators)
                ctx.OpStore(accumulator, round_half(ctx.OpLoad(f32ty, accumulator)));
        };
        if (variant == 0) {
            emit_group([](Id low, Id) { return low; });
        } else {
            const Id header = ctx.OpLabel(), body = ctx.OpLabel(), next = ctx.OpLabel(),
                     end = ctx.OpLabel();
            ctx.OpBranch(header);
            ctx.AddLabel(header);
            const Id group = ctx.OpLoad(u32ty, counter);
            const Id more = ctx.OpULessThan(ctx.U1, group, imm(2));
            ctx.OpLoopMerge(end, next, spv::LoopControlMask::DontUnroll);
            ctx.OpBranchConditional(more, body, end);
            ctx.AddLabel(body);
            const Id upper = ctx.OpIEqual(ctx.U1, group, imm(1));
            emit_group([&](Id low, Id high) { return ctx.OpSelect(u32ty, upper, high, low); });
            ctx.OpBranch(next);
            ctx.AddLabel(next);
            ctx.OpStore(counter, add(group, imm(1)));
            ctx.OpBranch(header);
            ctx.AddLabel(end);
        }
        std::array<Id, 2> packed;
        for (u32 row = 0; row < 2; ++row)
            packed[row] = ctx.OpPackHalf2x16(u32ty, ctx.OpCompositeConstruct(ctx.F32[2],
                ctx.OpLoad(f32ty, accumulators[row * 2]), ctx.OpLoad(f32ty, accumulators[row * 2 + 1])));
        ctx.OpReturnValue(ctx.OpCompositeConstruct(ctx.U32[2], packed[0], packed[1]));
        ctx.OpFunctionEnd();
    }
}

Id EmitTensorMulAdd(EmitContext& ctx, IR::Inst* inst, Id a, Id b, Id c) {
    const u32 depth = inst->Flags<u32>();
    if (depth != 8 && depth != 16) {
        throw NotImplementedException("Unsupported matrix multiply depth");
    }
    if (ctx.tensor_scratch_word) {
        return EmitCooperativeTensorMulAdd(ctx, *ctx.cooperative_hmma, *ctx.tensor_scratch_word,
                                           *inst, a, b, c);
    }
    if (depth == 16 && ctx.cooperative_hmma) {
        return EmitCooperativeHmma(ctx, *ctx.cooperative_hmma, ctx.U32[1], ctx.U32[2], a, b, c);
    }
    return ctx.OpFunctionCall(ctx.U32[2], ctx.software_matrix_functions[depth == 16], a, b, c);
}

void PatchCooperativeHmma(std::vector<u32>& code, const CooperativeHmmaTypes& types) {
    const auto is_matrix{[&](u32 id) {
        return id == types.matrix_a.value || id == types.matrix_b.value ||
               id == types.matrix_c.value;
    }};
    std::vector<u32> products;
    for (size_t offset = 5; offset < code.size();) {
        const u32 word_count{code[offset] >> 16};
        if (word_count == 0) {
            return;
        }
        const auto opcode{static_cast<spv::Op>(code[offset] & 0xFFFFu)};
        std::optional<spv::Op> replacement;
        if (opcode == spv::Op::OpTypeStruct && is_matrix(code[offset + 1])) {
            replacement = spv::Op::OpTypeCooperativeMatrixKHR;
        } else if (opcode == spv::Op::OpSelect && code[offset + 1] == types.matrix_c.value) {
            replacement = spv::Op::OpCooperativeMatrixMulAddKHR;
            products.push_back(code[offset + 2]);
        } else if (opcode == spv::Op::OpLoad && is_matrix(code[offset + 1])) {
            replacement = spv::Op::OpCooperativeMatrixLoadKHR;
        } else if (opcode == spv::Op::OpStore && word_count == 7 &&
                   std::ranges::find(products, code[offset + 2]) != products.end()) {
            replacement = spv::Op::OpCooperativeMatrixStoreKHR;
        }
        if (replacement) {
            code[offset] = (code[offset] & 0xFFFF0000u) | static_cast<u32>(*replacement);
        }
        offset += word_count;
    }
}

std::vector<u32> EmitCooperativeHmmaTest(u32 spirv_version) {
    Sirit::Module module{spirv_version};
    module.AddCapability(spv::Capability::Shader);
    module.AddCapability(spv::Capability::GroupNonUniform);

    const Id void_type{module.TypeVoid()};
    const Id u32_type{module.TypeUInt(32)};
    const Id u32x2_type{module.TypeVector(u32_type, 2)};
    const Id u32x4_type{module.TypeVector(u32_type, 4)};
    const CooperativeHmmaTypes types{
        DefineCooperativeHmmaTypes(module, u32_type, 8, spirv_version)};

    const Id words_type{module.TypeRuntimeArray(u32_type)};
    module.Decorate(words_type, spv::Decoration::ArrayStride, 4U);
    const Id block_type{module.TypeStruct(words_type)};
    module.Decorate(block_type, spv::Decoration::Block);
    module.MemberDecorate(block_type, 0U, spv::Decoration::Offset, 0U);
    const Id buffer{module.AddGlobalVariable(
        module.TypePointer(spv::StorageClass::StorageBuffer, block_type),
        spv::StorageClass::StorageBuffer)};
    module.Decorate(buffer, spv::Decoration::DescriptorSet, 0U);
    module.Decorate(buffer, spv::Decoration::Binding, 0U);
    const Id lane_variable{module.AddGlobalVariable(
        module.TypePointer(spv::StorageClass::Input, u32_type), spv::StorageClass::Input)};
    module.Decorate(lane_variable, spv::Decoration::BuiltIn,
                    spv::BuiltIn::SubgroupLocalInvocationId);
    const Id word_pointer{module.TypePointer(spv::StorageClass::StorageBuffer, u32_type)};
    const Id zero{module.Constant(u32_type, 0U)};

    const Id main{module.OpFunction(void_type, spv::FunctionControlMask::MaskNone,
                                    module.TypeFunction(void_type))};
    module.AddLabel();
    const Id base{module.OpIMul(u32_type, module.OpLoad(u32_type, lane_variable),
                                module.Constant(u32_type, COOPERATIVE_HMMA_TEST_LANE_WORDS))};
    const auto word_at{[&](u32 index) {
        return module.OpAccessChain(word_pointer, buffer, zero,
                                    module.OpIAdd(u32_type, base,
                                                  module.Constant(u32_type, index)));
    }};
    const auto load{[&](u32 index) { return module.OpLoad(u32_type, word_at(index)); }};
    const Id a{module.OpCompositeConstruct(u32x4_type, load(0), load(1), load(2), load(3))};
    const Id b{module.OpCompositeConstruct(u32x2_type, load(4), load(5))};
    const Id c{module.OpCompositeConstruct(u32x2_type, load(6), load(7))};
    const Id d{EmitCooperativeHmma(module, types, u32_type, u32x2_type, a, b, c)};
    module.OpStore(word_at(8), module.OpCompositeExtract(u32_type, d, 0U));
    module.OpStore(word_at(9), module.OpCompositeExtract(u32_type, d, 1U));
    module.OpReturn();
    module.OpFunctionEnd();

    std::vector<Id> interfaces{lane_variable};
    if (spirv_version >= 0x00010400U) {
        interfaces.push_back(buffer);
    }
    module.AddEntryPoint(spv::ExecutionModel::GLCompute, main, "main", interfaces);
    module.AddExecutionMode(main, spv::ExecutionMode::LocalSize, GUEST_WARP_LANES, 1U, 1U);

    std::vector<u32> code{module.Assemble()};
    PatchCooperativeHmma(code, types);
    return code;
}

}
