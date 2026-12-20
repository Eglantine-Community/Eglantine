// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <set>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

#include "shader_recompiler/backend/spirv/emit_spirv.h"
#include "shader_recompiler/environment.h"
#include "shader_recompiler/frontend/ir/basic_block.h"
#include "shader_recompiler/frontend/ir/ir_emitter.h"
#include "shader_recompiler/frontend/ir/program.h"
#include "shader_recompiler/host_translate_info.h"
#include "shader_recompiler/ir_opt/passes.h"
#include "shader_recompiler/profile.h"
#include "video_core/renderer_vulkan/pipeline_shader_emission.h"

namespace {
using namespace Shader;

class NativeEnvironment final : public Environment {
public:
    NativeEnvironment() {
        stage = Stage::Compute;
    }
    bool IsNativeProgram() const override { return true; }
    bool IsCbufStorageBufferPointer(u32, u32 offset) override { return offset < 0x200; }
    u64 ReadInstruction(u32) override { return 0; }
    u32 ReadCbufValue(u32, u32) override { return 0; }
    TextureType ReadTextureType(u32) override { return {}; }
    TexturePixelFormat ReadTexturePixelFormat(u32) override { return {}; }
    bool IsTexturePixelFormatInteger(u32) override { return false; }
    u32 ReadViewportTransformState() override { return 0; }
    u32 TextureBoundBuffer() const override { return 0; }
    u32 LocalMemorySize() const override { return 0; }
    u32 SharedMemorySize() const override { return 0; }
    std::array<u32, 3> WorkgroupSize() const override { return {1, 1, 1}; }
    bool HasHLEMacroState() const override { return false; }
    std::optional<ReplaceConstant> GetReplaceConstBuffer(u32, u32) override {
        return std::nullopt;
    }
    void Dump(u64, u64) override {}
};

std::vector<std::vector<u32>> Instructions(const std::vector<u32>& code, u32 opcode) {
    std::vector<std::vector<u32>> result;
    for (size_t i = 5; i < code.size();) {
        const u32 count = code[i] >> 16;
        REQUIRE(count > 0);
        REQUIRE(i + count <= code.size());
        if ((code[i] & 0xffff) == opcode) {
            result.emplace_back(code.begin() + i + 1, code.begin() + i + count);
        }
        i += count;
    }
    return result;
}

std::vector<size_t> SelectionsPerFunction(const std::vector<u32>& code) {
    static constexpr u32 op_function{54};
    static constexpr u32 op_selection_merge{247};
    std::vector<size_t> result;
    for (size_t i = 5; i < code.size();) {
        const u32 count{code[i] >> 16};
        REQUIRE(count > 0);
        const u32 opcode{code[i] & 0xffff};
        if (opcode == op_function) {
            result.push_back(0);
        } else if (opcode == op_selection_merge && !result.empty()) {
            ++result.back();
        }
        i += count;
    }
    return result;
}

std::vector<std::vector<u32>> SwitchLiteralsPerFunction(const std::vector<u32>& code) {
    static constexpr u32 op_switch{251};
    std::vector<std::vector<u32>> result;
    for (size_t i = 5; i < code.size();) {
        const u32 count{code[i] >> 16};
        REQUIRE(count > 0);
        if ((code[i] & 0xffff) == op_switch) {
            std::vector<u32> literals;
            for (size_t operand = 2; operand + 1 < count; operand += 2) {
                literals.push_back(code[i + 1 + operand]);
            }
            result.push_back(std::move(literals));
        }
        i += count;
    }
    return result;
}

u32 SearchFunction(const std::vector<u32>& code) {
    static constexpr u32 op_type_vector{23};
    static constexpr u32 op_function{54};
    static constexpr u32 op_function_call{57};
    static constexpr u32 dont_inline{2};
    std::set<u32> vector3_types;
    for (const auto& ops : Instructions(code, op_type_vector)) {
        if (ops[2] == 3) {
            vector3_types.insert(ops[0]);
        }
    }
    for (const auto& ops : Instructions(code, op_function)) {
        if (vector3_types.contains(ops[0]) && (ops[2] & dont_inline) != 0) {
            return ops[1];
        }
    }
    return 0;
}

size_t SearchCallers(const std::vector<u32>& code, u32 search_id) {
    if (search_id == 0) {
        return 0;
    }
    static constexpr u32 op_function{54};
    static constexpr u32 op_function_call{57};
    std::set<u32> callers;
    u32 function{};
    for (size_t i = 5; i < code.size();) {
        const u32 count{code[i] >> 16};
        REQUIRE(count > 0);
        const u32 opcode{code[i] & 0xffff};
        if (opcode == op_function) {
            function = code[i + 2];
        } else if (opcode == op_function_call && code[i + 3] == search_id) {
            callers.insert(function);
        }
        i += count;
    }
    return callers.size();
}

void Dump(const std::vector<u32>& code, std::string_view name) {
    const char* const directory{std::getenv("EDEN_GLOBAL_MEMORY_ROUTES_TEST_OUTPUT")};
    if (!directory) {
        return;
    }
    std::filesystem::create_directories(directory);
    std::ofstream file{std::filesystem::path{directory} / (std::string{name} + ".spv"),
                       std::ios::binary};
    file.write(reinterpret_cast<const char*>(code.data()),
               static_cast<std::streamsize>(code.size() * sizeof(u32)));
    REQUIRE(file.good());
}

Profile BaseProfile() {
    Profile profile{};
    profile.supported_spirv = 0x00010300;
    profile.support_int64 = true;
    profile.support_descriptor_aliasing = true;
    profile.unified_descriptor_binding = true;
    profile.min_ssbo_alignment = 16;
    return profile;
}

struct Fixture {
    ObjectPool<IR::Inst> pool;
    IR::Block block{pool};
    IR::Program program;
    IR::Inst* routed{};
    IR::Inst* fallback{};

    Fixture() {
        IR::IREmitter ir{block};
        const auto word = [&](u32 offset) { return ir.GetCbuf(ir.Imm32(0), ir.Imm32(offset)); };
        const auto address = [&](const IR::U32& low, const IR::U32& high) {
            return ir.PackUint2x32(ir.CompositeConstruct(low, high));
        };
        const IR::U1 first{ir.INotEqual(word(0x200), ir.Imm32(0))};
        const IR::U1 second{ir.INotEqual(word(0x204), ir.Imm32(0))};
        const IR::U32 low{ir.Select(first, word(0x100), word(0x108))};
        const IR::U32 high{ir.Select(first, word(0x104), word(0x10c))};
        const IR::U32 value{ir.LoadGlobal32(address(low, high))};
        routed = value.InstRecursive();
        const IR::U32 other{ir.IMul(word(0x208), ir.Imm32(3))};
        const IR::U32 any_low{ir.Select(second, low, other)};
        ir.WriteGlobal32(address(any_low, high), value);
        fallback = &block.Instructions().back();
        ir.WriteGlobal32(address(word(0x110), word(0x114)), value);

        program.stage = Stage::Compute;
        program.workgroup_size = {1, 1, 1};
        program.blocks = {&block};
        program.post_order_blocks = {&block};
        program.syntax_list = {{{.block = &block}, IR::AbstractSyntaxNode::Type::Block},
                               {{}, IR::AbstractSyntaxNode::Type::Return}};
        HostTranslateInfo host{};
        host.min_ssbo_alignment = 16;
        host.support_int64 = true;
        NativeEnvironment env;
        Optimization::GlobalMemoryToStorageBufferPass(env, program, host);
        Optimization::CollectShaderInfoPass(env, program);
        program.info.constant_buffer_descriptors = {{0, 1}};
    }
};
}

TEST_CASE("A native access built from its own candidates is routed among them alone",
          "[shader_recompiler][spirv][global_memory_routes]") {
    Fixture fixture;
    const auto& info{fixture.program.info};
    REQUIRE(info.native_global_bounds);
    REQUIRE(info.storage_buffers_descriptors.size() == 3);
    REQUIRE(fixture.routed->GetOpcode() == IR::Opcode::LoadGlobal32);
    REQUIRE(fixture.fallback->GetOpcode() == IR::Opcode::WriteGlobal32);

    const auto offset_of = [&](u32 descriptor) {
        return info.storage_buffers_descriptors[descriptor].cbuf_offset;
    };
    REQUIRE(fixture.program.global_memory_routes.size() == 1);
    std::vector<u32> offsets;
    for (const u32 descriptor : fixture.program.global_memory_routes.front()) {
        offsets.push_back(offset_of(descriptor));
    }
    CHECK(offsets == std::vector<u32>{0x100, 0x108});
    CHECK(fixture.program.global_memory_route.at(fixture.routed) == 0);
    CHECK_FALSE(fixture.program.global_memory_route.contains(fixture.fallback));

    const Profile profile{BaseProfile()};
    const auto code{Backend::SPIRV::EmitSPIRV(profile, fixture.program)};
    Dump(code, "routed_sets");
    const auto literals{SwitchLiteralsPerFunction(code)};
    CHECK(std::ranges::count(literals, std::vector<u32>{0, 1}) == 2);
    CHECK(std::ranges::count_if(literals, [](const auto& l) { return l.size() == 3; }) == 6);
}

TEST_CASE("A route through a pointer array keeps the bound slots past those searched",
          "[shader_recompiler][spirv][global_memory_routes]") {
    ObjectPool<IR::Inst> pool;
    IR::Block block{pool};
    IR::IREmitter ir{block};
    const auto address = [&](const IR::U32& low, const IR::U32& high) {
        return ir.PackUint2x32(ir.CompositeConstruct(low, high));
    };
    const IR::U32 index{ir.GetCbuf(ir.Imm32(0), ir.Imm32(0x300))};
    const IR::U32 slot{ir.IAdd(ir.ShiftLeftLogical(index, ir.Imm32(3)), ir.Imm32(0x100))};
    const IR::U32 high{ir.GetCbuf(ir.Imm32(0), ir.IAdd(slot, ir.Imm32(4)))};
    const IR::U32 value{ir.LoadGlobal32(address(ir.GetCbuf(ir.Imm32(0), slot), high))};
    IR::Inst* const dynamic{value.InstRecursive()};
    ir.WriteGlobal32(address(ir.GetCbuf(ir.Imm32(0), ir.Imm32(0x180)),
                             ir.GetCbuf(ir.Imm32(0), ir.Imm32(0x184))),
                     value);
    ir.WriteGlobal32(
        address(ir.GetCbuf(ir.Imm32(1), ir.Imm32(0)), ir.GetCbuf(ir.Imm32(1), ir.Imm32(4))), value);

    IR::Program program;
    program.stage = Stage::Compute;
    program.workgroup_size = {1, 1, 1};
    program.blocks = {&block};
    program.post_order_blocks = {&block};
    program.syntax_list = {{{.block = &block}, IR::AbstractSyntaxNode::Type::Block},
                           {{}, IR::AbstractSyntaxNode::Type::Return}};
    HostTranslateInfo host{};
    host.min_ssbo_alignment = 16;
    host.support_int64 = true;
    NativeEnvironment env;
    Optimization::GlobalMemoryToStorageBufferPass(env, program, host);

    REQUIRE(dynamic->GetOpcode() == IR::Opcode::LoadGlobal32);
    const auto& descriptors{program.info.storage_buffers_descriptors};
    REQUIRE(descriptors.size() == 18);
    REQUIRE(program.global_memory_route.contains(dynamic));
    std::vector<std::pair<u32, u32>> route;
    const u32 route_index{program.global_memory_route.at(dynamic)};
    for (const u32 descriptor : program.global_memory_routes.at(route_index)) {
        route.emplace_back(descriptors[descriptor].cbuf_index, descriptors[descriptor].cbuf_offset);
    }
    CHECK(route.size() == 17);
    CHECK(std::ranges::find(route, std::pair{0U, 0x180U}) != route.end());
    CHECK(std::ranges::find(route, std::pair{1U, 0U}) == route.end());
}

TEST_CASE("An unsupported dynamic pointer array keeps the all-buffer fallback",
          "[shader_recompiler][spirv][global_memory_routes]") {
    ObjectPool<IR::Inst> pool;
    IR::Block block{pool};
    IR::IREmitter ir{block};
    const auto word = [&](u32 offset) { return ir.GetCbuf(ir.Imm32(0), ir.Imm32(offset)); };
    const auto address = [&](const IR::U32& low, const IR::U32& high) {
        return ir.PackUint2x32(ir.CompositeConstruct(low, high));
    };
    const IR::U1 cond{ir.INotEqual(word(0x200), ir.Imm32(0))};
    const IR::U32 routed_low{ir.Select(cond, word(0x100), word(0x108))};
    const IR::U32 routed_high{ir.Select(cond, word(0x104), word(0x10c))};
    const IR::U32 index{word(0x300)};
    const IR::U32 slot{ir.IAdd(ir.IMul(index, ir.Imm32(12)), ir.Imm32(0x120))};
    const IR::U32 dynamic_high{ir.GetCbuf(ir.Imm32(0), ir.IAdd(slot, ir.Imm32(4)))};
    const IR::U32 value{
        ir.LoadGlobal32(address(ir.GetCbuf(ir.Imm32(0), slot), dynamic_high))};
    IR::Inst* const dynamic{value.InstRecursive()};
    const IR::U32 routed_value{ir.LoadGlobal32(address(routed_low, routed_high))};
    ir.WriteGlobal32(address(word(0x110), word(0x114)), routed_value);
    ir.WriteGlobal32(address(routed_low, routed_high), value);

    IR::Program program;
    program.stage = Stage::Compute;
    program.workgroup_size = {1, 1, 1};
    program.blocks = {&block};
    program.post_order_blocks = {&block};
    program.syntax_list = {{{.block = &block}, IR::AbstractSyntaxNode::Type::Block},
                           {{}, IR::AbstractSyntaxNode::Type::Return}};
    HostTranslateInfo host{};
    host.min_ssbo_alignment = 16;
    host.support_int64 = true;
    NativeEnvironment env;
    Optimization::GlobalMemoryToStorageBufferPass(env, program, host);
    Optimization::CollectShaderInfoPass(env, program);
    program.info.constant_buffer_descriptors = {{0, 1}};

    REQUIRE(dynamic->GetOpcode() == IR::Opcode::LoadGlobal32);
    CHECK_FALSE(program.global_memory_route.contains(dynamic));
    REQUIRE(program.global_memory_routes.size() == 1);
    CHECK(program.global_memory_routes.front().size() == 2);
    const Profile profile{BaseProfile()};
    const auto code{Backend::SPIRV::EmitSPIRV(profile, program)};
    Dump(code, "dynamic_fallback");
    const auto literals{SwitchLiteralsPerFunction(code)};
    CHECK(std::ranges::count_if(literals, [](const auto& l) { return l.size() == 3; }) >= 1);
    CHECK(std::ranges::count_if(literals, [](const auto& l) { return l.size() == 2; }) >= 1);
}

TEST_CASE("Selecting the buffer dispatches with OpSwitch without variable pointers",
          "[shader_recompiler][spirv][global_memory_routes]") {
    Fixture fixture;
    REQUIRE(fixture.program.global_memory_routes.size() == 1);
    Profile profile{BaseProfile()};
    const auto routed{Backend::SPIRV::EmitSPIRV(profile, fixture.program)};
    CHECK(std::ranges::count(SwitchLiteralsPerFunction(routed), std::vector<u32>{0, 1}) == 2);
    CHECK(SearchFunction(routed) == 0);

    profile.select_global_memory_buffer = true;
    const auto code{Backend::SPIRV::EmitSPIRV(profile, fixture.program)};
    Dump(code, "select_opswitch");
    CHECK(Instructions(code, 4441).empty());
    CHECK(Instructions(code, 4442).empty());
    const auto literals{SwitchLiteralsPerFunction(code)};
    CHECK(std::ranges::count_if(literals, [](const auto& l) { return l.size() == 3; }) == 6);
    CHECK(std::ranges::count_if(literals, [](const auto& l) { return l.size() == 2; }) == 0);
    const u32 search{SearchFunction(code)};
    REQUIRE(search != 0);
    CHECK(SearchCallers(code, search) == 6);
    CHECK(SelectionsPerFunction(code).size() == 8);
}

TEST_CASE("Selecting the buffer searches the bound buffers in one function that is not inlined",
          "[shader_recompiler][spirv][global_memory_routes]") {
    Fixture fixture;
    Profile profile{BaseProfile()};
    profile.supported_spirv = 0x00010600;
    CHECK(SearchFunction(Backend::SPIRV::EmitSPIRV(profile, fixture.program)) == 0);
    profile.select_global_memory_buffer = true;
    const auto code{Backend::SPIRV::EmitSPIRV(profile, fixture.program)};
    Dump(code, "select_call");
    const u32 search{SearchFunction(code)};
    REQUIRE(search != 0);
    CHECK(SearchCallers(code, search) == 6);
}

TEST_CASE("NVIDIA compute uses single-candidate routes except for the #619 shaders",
          "[shader_recompiler][spirv][global_memory_routes]") {
    constexpr u64 ordinary{0x1234};
    Profile profile{BaseProfile()};
    profile.supported_spirv = 0x00010600;
    profile.select_global_memory_buffer = true;
    const auto emit = [&](Stage stage, u64 hash, bool single, bool use_policy) {
        Fixture fixture;
        fixture.program.stage = stage;
        fixture.program.info.is_task = stage == Stage::Task;
        fixture.program.info.is_mesh = stage == Stage::Mesh;
        if (single) {
            auto& routes = fixture.program.global_memory_routes;
            REQUIRE(routes.size() == 1);
            const u32 first_candidate{routes.front().front()};
            routes.push_back({first_candidate});
            fixture.program.global_memory_route.at(fixture.routed) = 1;
        }
        Backend::Bindings bindings;
        if (use_policy) {
            return Vulkan::EmitPipelineShader(profile, {}, fixture.program, bindings, hash);
        }
        return Backend::SPIRV::EmitSPIRV(profile, {}, fixture.program, bindings);
    };

    const auto all_buffers{emit(Stage::Compute, ordinary, true, false)};
    CHECK(emit(Stage::Compute, 0xf98012dc9a4465ffULL, true, true) == all_buffers);
    CHECK(emit(Stage::Compute, 0xe78efceda31f97a8ULL, true, true) == all_buffers);
    CHECK(emit(Stage::Compute, ordinary, false, true) == all_buffers);
    for (const Stage stage : {Stage::Task, Stage::Mesh}) {
        CHECK(emit(stage, ordinary, true, true) == emit(stage, ordinary, true, false));
    }
    const auto single{emit(Stage::Compute, ordinary, true, true)};
    REQUIRE(single != all_buffers);
    Dump(all_buffers, "single_candidate_all_buffers");
    Dump(single, "single_candidate_routed");
    const auto literals{SwitchLiteralsPerFunction(single)};
    CHECK(std::ranges::count_if(literals, [](const auto& l) { return l.size() == 1; }) == 2);
    CHECK(std::ranges::count_if(literals, [](const auto& l) { return l.size() == 3; }) == 6);
    const auto all_literals{SwitchLiteralsPerFunction(all_buffers)};
    CHECK(std::ranges::count_if(all_literals, [](const auto& l) { return l.size() == 1; }) == 0);
}

TEST_CASE("Task and mesh programs search the bound buffers inline",
          "[shader_recompiler][spirv][global_memory_routes]") {
    const Stage stage{GENERATE(Stage::Task, Stage::Mesh)};
    Fixture fixture;
    fixture.program.stage = stage;
    fixture.program.info.is_task = stage == Stage::Task;
    fixture.program.info.is_mesh = stage == Stage::Mesh;
    fixture.program.mesh.payload_words = 32;
    fixture.program.mesh.max_vertices = 3;
    fixture.program.mesh.max_primitives = 1;
    fixture.program.mesh.topology = 4;
    for (const IR::Attribute attribute : {IR::Attribute::PositionX, IR::Attribute::PositionY,
                                          IR::Attribute::PositionZ, IR::Attribute::PositionW}) {
        fixture.program.mesh.vertex_lines.push_back(static_cast<u32>(attribute));
    }
    Profile profile{BaseProfile()};
    profile.supported_spirv = 0x00010600;
    profile.select_global_memory_buffer = true;
    std::vector<u32> code;
    if (stage == Stage::Mesh) {
        RuntimeInfo runtime;
        runtime.mesh_as_compute = true;
        runtime.mesh_output_binding = 7;
        Backend::Bindings bindings;
        code = Backend::SPIRV::EmitSPIRV(profile, runtime, fixture.program, bindings);
    } else {
        code = Backend::SPIRV::EmitSPIRV(profile, fixture.program);
    }
    Dump(code, stage == Stage::Task ? "select_task" : "select_mesh");
    CHECK(SearchFunction(code) == 0);
}

TEST_CASE("Pascal and older search the bound buffers inline in every stage",
          "[shader_recompiler][spirv][global_memory_routes]") {
    Fixture fixture;
    Profile profile{BaseProfile()};
    profile.supported_spirv = 0x00010600;
    profile.select_global_memory_buffer = true;
    const auto code{Backend::SPIRV::EmitSPIRV(profile, fixture.program)};
    REQUIRE(SearchFunction(code) != 0);
    profile.has_broken_global_memory_search_call = true;
    const auto inline_code{Backend::SPIRV::EmitSPIRV(profile, fixture.program)};
    Dump(inline_code, "select_inline_pascal");
    CHECK(SearchFunction(inline_code) == 0);
}

TEST_CASE("A table pointer assigned under the access's predicate routes among its own buffer",
          "[shader_recompiler][global_memory_routes]") {
    const bool same = GENERATE(true, false);
    const bool broadcast = GENERATE(false, true);
    ObjectPool<IR::Inst> pool{256};
    IR::Block entry{pool};
    IR::Block definition{pool};
    IR::Block merge{pool};
    IR::Block access{pool};
    IR::Block exit{pool};
    IR::Program program;
    program.stage = Stage::Compute;
    program.workgroup_size = {1, 1, 1};
    program.blocks = {&entry, &definition, &merge, &access, &exit};
    program.post_order_blocks = {&exit, &access, &merge, &definition, &entry};
    for (u32 index = 0; index < program.blocks.size(); ++index) {
        program.blocks[index]->SetOrder(index);
    }
    entry.AddBranch(&definition);
    entry.AddBranch(&merge);
    definition.AddBranch(&merge);
    merge.AddBranch(&access);
    merge.AddBranch(&exit);
    access.AddBranch(&exit);
    const auto word = [](IR::IREmitter& ir, u32 offset) {
        return ir.GetCbuf(ir.Imm32(0), ir.Imm32(offset));
    };
    IR::IREmitter start{entry};
    start.WriteGlobal32(
        start.PackUint2x32(start.CompositeConstruct(word(start, 0x110), word(start, 0x114))),
        start.Imm32(1));
    const IR::U1 predicate{start.ILessThan(start.LocalInvocationIdX(), start.Imm32(16), false)};
    const IR::U1 update_guard{start.ConditionRef(predicate)};
    IR::IREmitter update{definition};
    const IR::U32 table_low{word(update, 0x180)};
    const IR::U32 table_high{word(update, 0x184)};
    merge.AppendNewInst(IR::Opcode::Phi, {});
    IR::Inst* const low{&merge.back()};
    low->SetFlags(IR::Type::U32);
    merge.AppendNewInst(IR::Opcode::Phi, {});
    IR::Inst* const high{&merge.back()};
    high->SetFlags(IR::Type::U32);
    low->AddPhiOperand(&entry, start.Imm32(0x3f000000));
    low->AddPhiOperand(&definition, table_low);
    high->AddPhiOperand(&entry, start.Imm32(0));
    high->AddPhiOperand(&definition, table_high);
    IR::IREmitter select{merge};
    const IR::U1 access_predicate{
        same ? predicate : select.ILessThan(select.LocalInvocationIdY(), select.Imm32(4), false)};
    const IR::U1 access_guard{select.ConditionRef(access_predicate)};
    IR::IREmitter load{access};
    const IR::Value entry_words{load.LoadGlobal64(IR::U64{load.IAdd(
        load.PackUint2x32(load.CompositeConstruct(IR::U32{IR::Value{low}},
                                                  IR::U32{IR::Value{high}})),
        load.Imm64(u64{0x20}))})};
    const IR::U32 loaded_low{load.CompositeExtract(entry_words, 0)};
    const IR::U32 pointer_low{
        broadcast ? load.ShuffleIndex(loaded_low, load.Imm32(0), load.Imm32(31), load.Imm32(0))
                  : loaded_low};
    const IR::U32 pointer_high{load.CompositeExtract(entry_words, 1)};
    load.WriteGlobal32(load.PackUint2x32(load.CompositeConstruct(
                           load.IAdd(pointer_low, load.Imm32(16)), pointer_high)),
                       load.Imm32(7));
    IR::Inst* const routed{&access.Instructions().back()};
    program.syntax_list = {
        {.data{.block = &entry}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.if_node{update_guard, &definition, &merge}},
         .type = IR::AbstractSyntaxNode::Type::If},
        {.data{.block = &definition}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.end_if{&merge}}, .type = IR::AbstractSyntaxNode::Type::EndIf},
        {.data{.block = &merge}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.if_node{access_guard, &access, &exit}}, .type = IR::AbstractSyntaxNode::Type::If},
        {.data{.block = &access}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.end_if{&exit}}, .type = IR::AbstractSyntaxNode::Type::EndIf},
        {.data{.block = &exit}, .type = IR::AbstractSyntaxNode::Type::Block},
        {{}, IR::AbstractSyntaxNode::Type::Return},
    };
    HostTranslateInfo host{};
    host.min_ssbo_alignment = 16;
    host.support_int64 = true;
    NativeEnvironment env;
    Optimization::GlobalMemoryToStorageBufferPass(env, program, host);

    REQUIRE(routed->GetOpcode() == IR::Opcode::WriteGlobal32);
    if (!same || broadcast) {
        CHECK_FALSE(program.global_memory_route.contains(routed));
        return;
    }
    REQUIRE(program.global_memory_route.contains(routed));
    const auto& descriptors{program.info.storage_buffers_descriptors};
    const auto& route{program.global_memory_routes.at(program.global_memory_route.at(routed))};
    REQUIRE(route.size() == 1);
    CHECK(descriptors[route.front()].cbuf_offset == 0x180);
    CHECK(descriptors[route.front()].indirect_offset == 0x20);
    Optimization::CollectShaderInfoPass(env, program);
    program.info.constant_buffer_descriptors = {{0, 1}};
    const Profile profile{BaseProfile()};
    Dump(Backend::SPIRV::EmitSPIRV(profile, program), "predicated_table");
}

TEST_CASE("A table pointer carried from the previous iteration keeps its unpredicated input",
          "[shader_recompiler][global_memory_routes]") {
    const bool carried = GENERATE(true, false);
    ObjectPool<IR::Inst> pool{256};
    IR::Block entry{pool};
    IR::Block loop{pool};
    IR::Block definition{pool};
    IR::Block merge{pool};
    IR::Block access{pool};
    IR::Block back{pool};
    IR::Block exit{pool};
    IR::Program program;
    program.stage = Stage::Compute;
    program.workgroup_size = {1, 1, 1};
    program.blocks = {&entry, &loop, &definition, &merge, &access, &back, &exit};
    program.post_order_blocks = {&exit, &back, &access, &merge, &definition, &loop, &entry};
    for (u32 index = 0; index < program.blocks.size(); ++index) {
        program.blocks[index]->SetOrder(index);
    }
    entry.AddBranch(&loop);
    loop.AddBranch(&definition);
    loop.AddBranch(&merge);
    definition.AddBranch(&merge);
    merge.AddBranch(&access);
    merge.AddBranch(&back);
    access.AddBranch(&back);
    back.AddBranch(&loop);
    back.AddBranch(&exit);
    const auto word = [](IR::IREmitter& ir, u32 offset) {
        return ir.GetCbuf(ir.Imm32(0), ir.Imm32(offset));
    };
    IR::IREmitter start{entry};
    start.WriteGlobal32(
        start.PackUint2x32(start.CompositeConstruct(word(start, 0x110), word(start, 0x114))),
        start.Imm32(1));
    const IR::U32 first_low{word(start, 0x1a0)};
    const IR::U32 first_high{word(start, 0x1a4)};
    loop.AppendNewInst(IR::Opcode::Phi, {});
    IR::Inst* const iteration{&loop.back()};
    iteration->SetFlags(IR::Type::U32);
    loop.AppendNewInst(IR::Opcode::Phi, {});
    IR::Inst* const previous_low{&loop.back()};
    previous_low->SetFlags(IR::Type::U32);
    loop.AppendNewInst(IR::Opcode::Phi, {});
    IR::Inst* const previous_high{&loop.back()};
    previous_high->SetFlags(IR::Type::U32);
    IR::IREmitter body{loop};
    const IR::U1 predicate{body.IEqual(IR::U32{IR::Value{iteration}}, body.Imm32(1))};
    const IR::U1 update_guard{body.ConditionRef(predicate)};
    IR::IREmitter update{definition};
    const IR::U32 table_low{word(update, 0x180)};
    const IR::U32 table_high{word(update, 0x184)};
    merge.AppendNewInst(IR::Opcode::Phi, {});
    IR::Inst* const next_low{&merge.back()};
    next_low->SetFlags(IR::Type::U32);
    merge.AppendNewInst(IR::Opcode::Phi, {});
    IR::Inst* const next_high{&merge.back()};
    next_high->SetFlags(IR::Type::U32);
    next_low->AddPhiOperand(&loop, start.Imm32(0x3f000000));
    next_low->AddPhiOperand(&definition, table_low);
    next_high->AddPhiOperand(&loop, start.Imm32(0));
    next_high->AddPhiOperand(&definition, table_high);
    IR::IREmitter joined{merge};
    const IR::U1 access_guard{joined.ConditionRef(predicate)};
    IR::IREmitter load{access};
    IR::Inst* const low{carried ? previous_low : next_low};
    IR::Inst* const high{carried ? previous_high : next_high};
    const IR::Value entry_words{load.LoadGlobal64(IR::U64{load.IAdd(
        load.PackUint2x32(load.CompositeConstruct(IR::U32{IR::Value{low}},
                                                  IR::U32{IR::Value{high}})),
        load.Imm64(u64{0x20}))})};
    const IR::U32 pointer_low{load.CompositeExtract(entry_words, 0)};
    const IR::U32 pointer_high{load.CompositeExtract(entry_words, 1)};
    load.WriteGlobal32(load.PackUint2x32(load.CompositeConstruct(
                           load.IAdd(pointer_low, load.Imm32(16)), pointer_high)),
                       load.Imm32(7));
    IR::Inst* const routed{&access.Instructions().back()};
    IR::IREmitter advance{back};
    const IR::U32 next_iteration{advance.IAdd(IR::U32{IR::Value{iteration}}, advance.Imm32(1))};
    iteration->AddPhiOperand(&entry, start.Imm32(0));
    iteration->AddPhiOperand(&back, next_iteration);
    previous_low->AddPhiOperand(&entry, first_low);
    previous_low->AddPhiOperand(&back, IR::Value{next_low});
    previous_high->AddPhiOperand(&entry, first_high);
    previous_high->AddPhiOperand(&back, IR::Value{next_high});
    program.syntax_list = {
        {.data{.block = &entry}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.loop{&loop, &back, &exit}}, .type = IR::AbstractSyntaxNode::Type::Loop},
        {.data{.block = &loop}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.if_node{update_guard, &definition, &merge}},
         .type = IR::AbstractSyntaxNode::Type::If},
        {.data{.block = &definition}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.end_if{&merge}}, .type = IR::AbstractSyntaxNode::Type::EndIf},
        {.data{.block = &merge}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.if_node{access_guard, &access, &back}}, .type = IR::AbstractSyntaxNode::Type::If},
        {.data{.block = &access}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.end_if{&back}}, .type = IR::AbstractSyntaxNode::Type::EndIf},
        {.data{.block = &back}, .type = IR::AbstractSyntaxNode::Type::Block},
        {.data{.repeat{advance.Imm1(true), &loop, &exit}},
         .type = IR::AbstractSyntaxNode::Type::Repeat},
        {.data{.block = &exit}, .type = IR::AbstractSyntaxNode::Type::Block},
        {{}, IR::AbstractSyntaxNode::Type::Return},
    };
    HostTranslateInfo host{};
    host.min_ssbo_alignment = 16;
    host.support_int64 = true;
    NativeEnvironment env;
    Optimization::GlobalMemoryToStorageBufferPass(env, program, host);

    REQUIRE(routed->GetOpcode() == IR::Opcode::WriteGlobal32);
    if (carried) {
        CHECK_FALSE(program.global_memory_route.contains(routed));
        return;
    }
    REQUIRE(program.global_memory_route.contains(routed));
    const auto& descriptors{program.info.storage_buffers_descriptors};
    const auto& route{program.global_memory_routes.at(program.global_memory_route.at(routed))};
    REQUIRE(route.size() == 1);
    CHECK(descriptors[route.front()].cbuf_offset == 0x180);
    CHECK(descriptors[route.front()].indirect_offset == 0x20);
}
