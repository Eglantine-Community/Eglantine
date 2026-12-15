// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <optional>
#include <vector>

#include "shader_recompiler/backend/spirv/emit_spirv.h"
#include "shader_recompiler/backend/spirv/emit_spirv_instructions.h"
#include "shader_recompiler/backend/spirv/spirv_emit_context.h"
#include "common/common_types.h"
#include "shader_recompiler/frontend/ir/program.h"

namespace Shader::Backend::SPIRV {
namespace {

constexpr u32 GUEST_WARP_LANES = 32;

// A cooperative matrix needs its whole subgroup: every row of the workgroup fills whole warps and
// the pipeline is created with full subgroups. Cooperative matrices also need the Vulkan memory
// model, which has no Coherent decoration, so a program that needs coherent memory keeps the
// emulation.
bool SupportsCooperativeHmma(const IR::Program& program) {
    return program.stage == Stage::Compute && program.workgroup_size[0] != 0 &&
           program.workgroup_size[0] % GUEST_WARP_LANES == 0 &&
           !program.info.requires_coherent_global_memory &&
           !program.info.requires_coherent_image_memory;
}

// Rounds a 32-bit float to half precision, keeping it 32-bit. Used between the K=8 groups of the
// 8x8x16 shape, whose accumulator is 32-bit. The rounding is explicit for the same reason as in
// the software helper: drivers may eliminate unpack(pack(value)).
Id DefineRoundHalfFunction(Sirit::Module& module, Id u32_type, Id f32_type) {
    const Id bool_type{module.TypeBool()};
    const std::array<Id, 1> arguments{f32_type};
    const Id function_type{module.TypeFunction(f32_type, arguments)};
    const Id function{
        module.OpFunction(f32_type, spv::FunctionControlMask::MaskNone, function_type)};
    const Id value{module.OpFunctionParameter(f32_type)};
    module.AddLabel();
    const auto imm{[&](u32 v) { return module.Constant(u32_type, v); }};
    const Id bits{module.OpBitcast(u32_type, value)};
    const Id magnitude{module.OpBitwiseAnd(u32_type, bits, imm(0x7fffffffU))};
    const Id tie{module.OpBitwiseAnd(
        u32_type, module.OpShiftRightLogical(u32_type, magnitude, imm(13)), imm(1))};
    const Id normal_rounded{module.OpBitwiseAnd(
        u32_type,
        module.OpIAdd(u32_type, module.OpIAdd(u32_type, magnitude, imm(0xfff)), tie),
        imm(~0x1fffU))};
    const Id normal{module.OpSelect(
        u32_type, module.OpUGreaterThanEqual(bool_type, normal_rounded, imm(0x47800000)),
        imm(0x7f800000), normal_rounded)};
    const Id scaled{module.OpFMul(f32_type, module.OpBitcast(f32_type, magnitude),
                                  module.Constant(f32_type, 16777216.0f))};
    const Id subnormal{module.OpBitcast(
        u32_type, module.OpFMul(f32_type, module.OpRoundEven(f32_type, scaled),
                                module.Constant(f32_type, 0x1p-24f)))};
    const Id finite{module.OpSelect(
        u32_type, module.OpUGreaterThanEqual(bool_type, magnitude, imm(0x38800000)), normal,
        subnormal)};
    const Id rounded{module.OpSelect(
        u32_type, module.OpUGreaterThanEqual(bool_type, magnitude, imm(0x7f800000)), magnitude,
        finite)};
    module.OpReturnValue(module.OpBitcast(
        f32_type, module.OpBitwiseOr(u32_type, rounded,
                                     module.OpBitwiseAnd(u32_type, bits, imm(0x80000000U)))));
    module.OpFunctionEnd();
    return function;
}

// Sirit lacks the two cooperative matrix instructions. They are emitted as an OpTypeStruct and an
// OpSelect, which have the same word layout, and PatchCooperativeHmma replaces the opcodes after
// assembly. The operands are constants that no real structure has as members.
CooperativeHmmaTypes DefineCooperativeHmmaTypes(Sirit::Module& module, Id u32_type,
                                                u32 spirv_version, bool f32_accumulator) {
    module.AddExtension("SPV_KHR_cooperative_matrix");
    module.AddCapability(spv::Capability::CooperativeMatrixKHR);
    module.AddCapability(spv::Capability::Float16);
    if (spirv_version < 0x00010500) {
        module.AddExtension("SPV_KHR_vulkan_memory_model");
    }
    module.AddCapability(spv::Capability::VulkanMemoryModel);
    module.AddCapability(spv::Capability::VulkanMemoryModelDeviceScope);
    if (f32_accumulator) {
        module.AddCapability(spv::Capability::GroupNonUniform);
        module.AddCapability(spv::Capability::GroupNonUniformShuffle);
    }
    module.SetMemoryModel(spv::AddressingModel::Logical, spv::MemoryModel::Vulkan);
    const Id float16{module.TypeFloat(16)};
    const Id float32{module.TypeFloat(32)};
    const auto constant{[&](u32 value) { return module.Constant(u32_type, value); }};
    const Id scope{constant(static_cast<u32>(spv::Scope::Subgroup))};
    const auto matrix{[&](Id component, u32 rows, u32 columns, spv::CooperativeMatrixUse use) {
        return module.TypeStruct(component, scope, constant(rows), constant(columns),
                                 constant(static_cast<u32>(use)));
    }};
    return CooperativeHmmaTypes{
        .float16 = float16,
        .float16x2 = module.TypeVector(float16, 2),
        .float32 = float32,
        .float32x2 = module.TypeVector(float32, 2),
        .matrix_a = f32_accumulator
                        ? matrix(float16, 8, 16, spv::CooperativeMatrixUse::MatrixAKHR)
                        : matrix(float16, 16, 16, spv::CooperativeMatrixUse::MatrixAKHR),
        .matrix_b = matrix(float16, 16, 8, spv::CooperativeMatrixUse::MatrixBKHR),
        .matrix_c = f32_accumulator
                        ? matrix(float32, 8, 8, spv::CooperativeMatrixUse::MatrixAccumulatorKHR)
                        : matrix(float16, 16, 8, spv::CooperativeMatrixUse::MatrixAccumulatorKHR),
        .round_half =
            f32_accumulator ? DefineRoundHalfFunction(module, u32_type, float32) : Id{},
        .f32_accumulator = f32_accumulator,
    };
}

// HMMA.16816.F16 on a cooperative matrix. Each lane already holds its share of the matrices in
// registers, so no data moves between lanes or through memory: the lane's halves become the
// matrix's local elements. Vulkan leaves their order to the driver; NVIDIA's is the guest's except
// that A's middle registers swap (see the self-test in vk_cooperative_hmma_test.cpp).
Id EmitCooperativeHmmaF16(Sirit::Module& module, const CooperativeHmmaTypes& types, Id u32_type,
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
    // OpCooperativeMatrixMulAddKHR after PatchCooperativeHmma.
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

// HMMA.16816.F16 on the 8x8x16 shape with a 32-bit accumulator (Intel). The hardware gives each
// lane a fixed column and two rows (accumulator) and four rows of one K index (A), while the guest
// gives each lane two columns of one row. Running the product transposed makes each hardware
// accumulator lane hold one guest row's pair of columns, so the fragments are rearranged with
// subgroup shuffles between the guest layout and the hardware layout. The guest rounds to half
// precision after each K=8 group, so each 8-row block runs two multiplies, masking the other half
// of K and rounding between them. The element mapping is the one checked by the self-test.
Id EmitCooperativeHmmaF32(Sirit::Module& module, const CooperativeHmmaTypes& types, Id u32_type,
                          Id u32x2_type, Id lane_variable, Id a, Id b, Id c) {
    const Id bool_type{module.TypeBool()};
    const Id zero{module.Constant(u32_type, 0U)};
    const Id scope{module.Constant(u32_type, static_cast<u32>(spv::Scope::Subgroup))};
    const auto imm{[&](u32 value) { return module.Constant(u32_type, value); }};
    const auto add{[&](Id lhs, Id rhs) { return module.OpIAdd(u32_type, lhs, rhs); }};
    const auto and_{[&](Id value, u32 mask) {
        return module.OpBitwiseAnd(u32_type, value, imm(mask));
    }};
    const auto shift_right{[&](Id value, u32 amount) {
        return module.OpShiftRightLogical(u32_type, value, imm(amount));
    }};
    const auto shift_left{[&](Id value, u32 amount) {
        return module.OpShiftLeftLogical(u32_type, value, imm(amount));
    }};
    const auto select{[&](Id condition, Id if_true, Id if_false) {
        return module.OpSelect(u32_type, condition, if_true, if_false);
    }};
    const auto shuffle{[&](Id value, Id id) {
        return module.OpGroupNonUniformShuffle(u32_type, scope, value, id);
    }};
    const auto extract16{[&](Id vector, u32 index) {
        return module.OpCompositeExtract(u32_type, vector, index);
    }};
    const Id lane{module.OpLoad(u32_type, lane_variable)};

    // Cooperative A is the guest's B transposed. Each hardware lane holds four rows of one K
    // index; the guest's B holds four K values of one column, split across its two words.
    const Id lane_high_bits{and_(lane, 4)};
    const Id lane_high{module.OpIEqual(bool_type, lane_high_bits, imm(4))};
    const Id a_t{add(shift_right(and_(lane, 8), 2), and_(lane, 1))};
    const Id a_lane_base{add(and_(lane, 16), a_t)};
    const Id a_half_shift{shift_left(and_(lane, 2), 3)};
    const auto a_half{[&](Id word) {
        const Id shifted = module.OpShiftRightLogical(u32_type, word, a_half_shift);
        return module.OpCompositeExtract(
            types.float16, module.OpBitcast(types.float16x2, shifted), 0);
    }};
    const Id b0{extract16(b, 0)}, b1{extract16(b, 1)};
    Id a_low{module.OpUndef(types.matrix_a)};
    Id a_high{module.OpUndef(types.matrix_a)};
    constexpr std::array<u32, 4> a_column_offsets{0, 8, 4, 12};
    for (u32 element = 0; element < 4; ++element) {
        const Id src{add(a_lane_base, imm(a_column_offsets[element]))};
        const Id s0{shuffle(b0, src)};
        const Id s1{shuffle(b1, src)};
        const Id low_word{select(lane_high, zero, s0)};
        const Id high_word{select(lane_high, s1, zero)};
        a_low = module.OpCompositeInsert(types.matrix_a, a_half(low_word), a_low, element);
        a_high = module.OpCompositeInsert(types.matrix_a, a_half(high_word), a_high, element);
    }

    // Cooperative B is the guest's A transposed. Each hardware lane holds four K values of one
    // guest A row, so one shuffle of each A register supplies it.
    const Id b_col{shift_right(and_(lane, 15), 1)};
    const Id b_t{add(shift_right(and_(lane, 16), 3), and_(lane, 1))};
    const Id b_src{add(shift_left(b_col, 2), b_t)};
    const Id a0{extract16(a, 0)}, a1{extract16(a, 1)};
    const Id a2{extract16(a, 2)}, a3{extract16(a, 3)};
    const Id a_top_low_halves{shuffle(a0, b_src)};
    const Id a_bottom_low_halves{shuffle(a1, b_src)};
    const Id a_top_high_halves{shuffle(a2, b_src)};
    const Id a_bottom_high_halves{shuffle(a3, b_src)};
    const auto insert_word{[&](Id matrix_type, Id matrix, Id word, u32 slot) {
        const Id halves{module.OpBitcast(types.float16x2, word)};
        for (u32 half = 0; half < 2; ++half) {
            matrix = module.OpCompositeInsert(
                matrix_type, module.OpCompositeExtract(types.float16, halves, half), matrix,
                slot * 2 + half);
        }
        return matrix;
    }};
    Id b_top_low{module.OpUndef(types.matrix_b)};
    b_top_low = insert_word(types.matrix_b, b_top_low, a_top_low_halves, 0);
    b_top_low = insert_word(types.matrix_b, b_top_low, zero, 1);
    Id b_bottom_low{module.OpUndef(types.matrix_b)};
    b_bottom_low = insert_word(types.matrix_b, b_bottom_low, a_bottom_low_halves, 0);
    b_bottom_low = insert_word(types.matrix_b, b_bottom_low, zero, 1);
    Id b_top_high{module.OpUndef(types.matrix_b)};
    b_top_high = insert_word(types.matrix_b, b_top_high, zero, 0);
    b_top_high = insert_word(types.matrix_b, b_top_high, a_top_high_halves, 1);
    Id b_bottom_high{module.OpUndef(types.matrix_b)};
    b_bottom_high = insert_word(types.matrix_b, b_bottom_high, zero, 0);
    b_bottom_high = insert_word(types.matrix_b, b_bottom_high, a_bottom_high_halves, 1);

    // Cooperative C: each hardware lane holds one guest row and one pair of columns.
    const Id c_pair{shift_right(lane, 3)};
    const Id c_row{and_(lane, 7)};
    const Id c_src{add(shift_left(c_row, 2), c_pair)};
    const Id c0{extract16(c, 0)}, c1{extract16(c, 1)};
    const Id c_top_word{shuffle(c0, c_src)};
    const Id c_bottom_word{shuffle(c1, c_src)};
    const auto make_c{[&](Id word) {
        const Id halves{module.OpBitcast(types.float16x2, word)};
        Id matrix{module.OpUndef(types.matrix_c)};
        for (u32 element = 0; element < 2; ++element) {
            const Id value{module.OpFConvert(
                types.float32, module.OpCompositeExtract(types.float16, halves, element))};
            matrix = module.OpCompositeInsert(types.matrix_c, value, matrix, element);
        }
        return matrix;
    }};
    const Id c_top{make_c(c_top_word)};
    const Id c_bottom{make_c(c_bottom_word)};

    // OpCooperativeMatrixMulAddKHR after PatchCooperativeHmma.
    const auto multiply{[&](Id matrix_a, Id matrix_b, Id matrix_c) {
        return module.OpSelect(types.matrix_c, matrix_a, matrix_b, matrix_c);
    }};
    const auto round{[&](Id matrix) {
        Id rounded{module.OpUndef(types.matrix_c)};
        for (u32 element = 0; element < 2; ++element) {
            const Id value{module.OpCompositeExtract(types.float32, matrix, element)};
            const Id rounded_value{
                module.OpFunctionCall(types.float32, types.round_half, value)};
            rounded = module.OpCompositeInsert(types.matrix_c, rounded_value, rounded, element);
        }
        return rounded;
    }};
    const Id top_first{multiply(a_low, b_top_low, c_top)};
    const Id bottom_first{multiply(a_low, b_bottom_low, c_bottom)};
    const Id top_result{multiply(a_high, b_top_high, round(top_first))};
    const Id bottom_result{multiply(a_high, b_bottom_high, round(bottom_first))};

    // Each result lane holds one guest row's column pair; pack each block's pair and move it to
    // the guest lane that owns that row and pair.
    const Id top_packed{module.OpPackHalf2x16(
        u32_type,
        module.OpCompositeConstruct(types.float32x2,
                                    module.OpCompositeExtract(types.float32, top_result, 0),
                                    module.OpCompositeExtract(types.float32, top_result, 1)))};
    const Id bottom_packed{module.OpPackHalf2x16(
        u32_type,
        module.OpCompositeConstruct(types.float32x2,
                                    module.OpCompositeExtract(types.float32, bottom_result, 0),
                                    module.OpCompositeExtract(types.float32, bottom_result, 1)))};
    const Id guest_pair{and_(lane, 3)};
    const Id guest_row{shift_right(lane, 2)};
    const Id out_src{add(shift_left(guest_pair, 3), guest_row)};
    return module.OpCompositeConstruct(u32x2_type, shuffle(top_packed, out_src),
                                       shuffle(bottom_packed, out_src));
}

Id EmitCooperativeHmma(Sirit::Module& module, const CooperativeHmmaTypes& types, Id u32_type,
                       Id u32x2_type, Id lane_variable, Id a, Id b, Id c) {
    if (types.f32_accumulator) {
        return EmitCooperativeHmmaF32(module, types, u32_type, u32x2_type, lane_variable, a, b, c);
    }
    return EmitCooperativeHmmaF16(module, types, u32_type, u32x2_type, a, b, c);
}

} // Anonymous namespace

void DefineSoftwareMatrixFunctions(EmitContext& ctx, const IR::Program& program) {
    const bool cooperative_f32{ctx.profile.support_cooperative_hmma_f32 &&
                               SupportsCooperativeHmma(program)};
    const bool cooperative{cooperative_f32 || (ctx.profile.support_cooperative_hmma &&
                                                SupportsCooperativeHmma(program))};
    std::array<bool, 2> needed{};
    for (const auto* block : program.blocks) {
        for (const auto& inst : block->Instructions()) {
            if (inst.GetOpcode() != IR::Opcode::TensorMulAdd || inst.Flags<u32>() == 0) continue;
            const u32 depth = inst.Flags<u32>();
            if (depth != 8 && depth != 16) {
                ctx.error.emplace(EmitError::Kind::Logic, "Invalid software HMMA depth");
                return;
            }
            if (depth == 16 && cooperative) {
                if (!ctx.cooperative_hmma) {
                    ctx.cooperative_hmma = DefineCooperativeHmmaTypes(
                        ctx, ctx.U32[1], ctx.profile.supported_spirv, cooperative_f32);
                }
                continue;
            }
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
            // Do not express the intermediate rounding as unpack(pack(value)): drivers may
            // eliminate that round trip. Round normal significands explicitly, ties to even;
            // half subnormals lie on the exactly representable 2^-24 grid.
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
        // Unrolling a K=8 group lets its shuffles overlap, which latency-bound small dispatches
        // need; unrolling all of K=16 raises register pressure and slows large dispatches.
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
            // HMMA.F16 rounds after each K=8 group, including the midpoint of K=16.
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
    if (depth == 16 && ctx.cooperative_hmma) {
        return EmitCooperativeHmma(ctx, *ctx.cooperative_hmma, ctx.U32[1], ctx.U32[2],
                                   ctx.subgroup_local_invocation_id, a, b, c);
    }
    return ctx.OpFunctionCall(ctx.U32[2], ctx.software_matrix_functions[depth == 16], a, b, c);
}

void PatchCooperativeHmma(std::vector<u32>& code, const CooperativeHmmaTypes& types) {
    for (size_t offset = 5; offset < code.size();) {
        const u32 word_count{code[offset] >> 16};
        if (word_count == 0) {
            return;
        }
        const auto opcode{static_cast<spv::Op>(code[offset] & 0xFFFFu)};
        std::optional<spv::Op> replacement;
        if (opcode == spv::Op::OpTypeStruct) {
            const u32 result{code[offset + 1]};
            if (result == types.matrix_a.value || result == types.matrix_b.value ||
                result == types.matrix_c.value) {
                replacement = spv::Op::OpTypeCooperativeMatrixKHR;
            }
        } else if (opcode == spv::Op::OpSelect && code[offset + 1] == types.matrix_c.value) {
            replacement = spv::Op::OpCooperativeMatrixMulAddKHR;
        }
        if (replacement) {
            code[offset] = (code[offset] & 0xFFFF0000u) | static_cast<u32>(*replacement);
        }
        offset += word_count;
    }
}

std::vector<u32> EmitCooperativeHmmaTest(u32 spirv_version, bool f32_accumulator) {
    Sirit::Module module{spirv_version};
    module.AddCapability(spv::Capability::Shader);
    module.AddCapability(spv::Capability::GroupNonUniform);

    const Id void_type{module.TypeVoid()};
    const Id u32_type{module.TypeUInt(32)};
    const Id u32x2_type{module.TypeVector(u32_type, 2)};
    const Id u32x4_type{module.TypeVector(u32_type, 4)};
    const CooperativeHmmaTypes types{
        DefineCooperativeHmmaTypes(module, u32_type, spirv_version, f32_accumulator)};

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
    const Id d{EmitCooperativeHmma(module, types, u32_type, u32x2_type, lane_variable, a, b, c)};
    module.OpStore(word_at(8), module.OpCompositeExtract(u32_type, d, 0U));
    module.OpStore(word_at(9), module.OpCompositeExtract(u32_type, d, 1U));
    module.OpReturn();
    module.OpFunctionEnd();

    // Since SPIR-V 1.4 the interface lists every global the entry point uses.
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

} // namespace Shader::Backend::SPIRV
