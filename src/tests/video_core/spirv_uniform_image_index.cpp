// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <span>
#include <vector>

#include <catch2/catch_test_macros.hpp>
#include <spirv/unified1/spirv.hpp11>

#include "shader_recompiler/backend/spirv/emit_spirv.h"
#include "shader_recompiler/frontend/ir/ir_emitter.h"

namespace {
using namespace Shader;

std::vector<std::vector<u32>> Instructions(const std::vector<u32>& code, spv::Op opcode) {
    std::vector<std::vector<u32>> result;
    for (size_t offset = 5; offset < code.size();) {
        const u32 count = code[offset] >> 16;
        REQUIRE(count != 0);
        REQUIRE(offset + count <= code.size());
        if ((code[offset] & 0xffffU) == static_cast<u32>(opcode)) {
            const auto words = std::span{code}.subspan(offset + 1, count - 1);
            result.emplace_back(words.begin(), words.end());
        }
        offset += count;
    }
    return result;
}

bool HasNonUniformDecoration(const std::vector<u32>& code) {
    return std::ranges::any_of(Instructions(code, spv::Op::OpDecorate),
                               [](const auto& words) {
                                   return words.size() >= 2 &&
                                          words[1] == static_cast<u32>(spv::Decoration::NonUniform);
                               });
}

bool HasCapability(const std::vector<u32>& code, spv::Capability capability) {
    const auto capabilities = Instructions(code, spv::Op::OpCapability);
    return std::ranges::any_of(capabilities, [=](const auto& words) {
        return !words.empty() && words[0] == static_cast<u32>(capability);
    });
}

std::vector<u32> Emit(bool uniform_index) {
    ObjectPool<IR::Inst> pool;
    IR::Block block{pool};
    IR::Program program;
    program.stage = Stage::Compute;
    program.workgroup_size = {1, 1, 1};
    program.blocks = {&block};
    program.post_order_blocks = {&block};
    program.syntax_list = {{{.block = &block}, IR::AbstractSyntaxNode::Type::Block},
                           {{}, IR::AbstractSyntaxNode::Type::Return}};
    program.info.constant_buffer_descriptors = {{0, 1}};
    program.info.storage_buffers_descriptors = {{0, 0, 1, true}};
    program.info.used_constant_buffer_types = IR::Type::U32;
    program.info.used_storage_buffer_types = IR::Type::U32;
    program.info.texture_descriptors = {TextureDescriptor{
        .type = TextureType::Color2D,
        .count = 2,
        .bindless = false,
    }};
    Profile profile;
    profile.supported_spirv = 0x00010500;
    profile.support_sampled_image_array_nonuniform_indexing = true;
    profile.support_storage_image_array_nonuniform_indexing = true;
    profile.support_uniform_texel_buffer_array_nonuniform_indexing = true;
    profile.support_storage_texel_buffer_array_nonuniform_indexing = true;

    IR::IREmitter ir{block};
    IR::U32 value;
    if (uniform_index) {
        value = ir.GetCbuf(ir.Imm32(0), ir.Imm32(0x100));
    } else {
        block.AppendNewInst(IR::Opcode::LoadStorage32, {IR::Value{0U}, IR::Value{0U}});
        value = IR::U32{IR::Value{&block.back()}};
    }
    const IR::U32 shifted{ir.ShiftRightLogical(value, ir.Imm32(3))};
    const IR::U32 index{ir.UMin(shifted, ir.Imm32(1))};
    IR::TextureInstInfo flags{};
    flags.type.Assign(TextureType::Color2D);
    flags.descriptor_index.Assign(0);
    const IR::Value coords{ir.CompositeConstruct(ir.Imm32(0.0f), ir.Imm32(0.0f))};
    const IR::Value sample{
        ir.ImageSampleExplicitLod(index, coords, ir.Imm32(0.0f), {}, flags)};
    sample.Inst()->ReplaceOpcode(IR::Opcode::ImageSampleExplicitLod);
    return Backend::SPIRV::EmitSPIRV(profile, program);
}
}

TEST_CASE("Constant-buffer arithmetic image index is dynamically uniform",
          "[video_core][spirv][nonuniform]") {
    const auto code = Emit(true);
    CHECK_FALSE(HasNonUniformDecoration(code));
    CHECK_FALSE(HasCapability(code, spv::Capability::ShaderNonUniform));
    CHECK_FALSE(HasCapability(code, spv::Capability::SampledImageArrayNonUniformIndexing));
}

TEST_CASE("Storage-derived image index keeps NonUniform decoration",
          "[video_core][spirv][nonuniform]") {
    const auto code = Emit(false);
    CHECK(HasNonUniformDecoration(code));
    CHECK(HasCapability(code, spv::Capability::ShaderNonUniform));
    CHECK(HasCapability(code, spv::Capability::SampledImageArrayNonUniformIndexing));
}
