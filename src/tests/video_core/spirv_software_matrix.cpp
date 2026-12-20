// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include <algorithm>
#include <array>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <map>
#include <set>
#include <span>
#include <string>
#include <unordered_map>
#include <vector>
#include <catch2/catch_test_macros.hpp>

#include "shader_recompiler/backend/spirv/emit_spirv.h"
#include "shader_recompiler/backend/spirv/emit_spirv_instructions.h"
#include "shader_recompiler/environment.h"
#include "shader_recompiler/exception.h"
#include "shader_recompiler/frontend/ampere/control_flow.h"
#include "shader_recompiler/frontend/ampere/instruction.h"
#include "shader_recompiler/frontend/ampere/translate_program.h"
#include "shader_recompiler/frontend/ir/ir_emitter.h"
#include "shader_recompiler/frontend/maxwell/control_flow.h"
#include "shader_recompiler/frontend/maxwell/decode.h"
#include "shader_recompiler/host_translate_info.h"
#include "shader_recompiler/program_header.h"

namespace {
using namespace Shader;

struct TensorProgram {
    ObjectPool<IR::Inst> pool;
    IR::Block block{pool};
    IR::Program program;
    Profile profile;

    struct Blank {};

    void Initialize() {
        program.stage = Stage::Compute;
        program.workgroup_size = {64, 1, 1};
        program.blocks = {&block};
        program.post_order_blocks = {&block};
        program.syntax_list = {{{.block = &block}, IR::AbstractSyntaxNode::Type::Block},
                               {{}, IR::AbstractSyntaxNode::Type::Return}};
        profile.supported_spirv = 0x00010500;
        profile.supported_subgroup_stages = 1U << static_cast<u32>(Stage::Compute);
        profile.max_subgroup_size = 32;
    }

    explicit TensorProgram(Blank) {
        Initialize();
        program.info.uses_subgroup_invocation_id = true;
    }

    explicit TensorProgram(u32 count = 1, u32 software_depth = 0) {
        Initialize();
        program.info.uses_subgroup_shuffles = count != 0 && software_depth != 0;
        program.info.uses_subgroup_invocation_id = count != 0;
        IR::IREmitter ir{block};
        if (count == 0) {
            return;
        }
        const auto lane = ir.LaneId();
        std::array<IR::U32, 8> inputs;
        for (u32 i = 0; i < inputs.size(); ++i) {
            inputs[i] = software_depth ? ir.IAdd(ir.Imm32(0x3c003c00U + i * 0x01000100U),
                                                 ir.ShiftLeftLogical(lane, ir.Imm32(3)))
                                       : ir.IAdd(ir.Imm32((i + 1) * 0x01000100U), lane);
        }
        for (u32 i = 0; i < count; ++i) {
            const auto result =
                ir.TensorMulAdd(ir.CompositeConstruct(inputs[0], inputs[1], inputs[2], inputs[3]),
                                ir.CompositeConstruct(inputs[4], inputs[5]),
                                ir.CompositeConstruct(inputs[6], inputs[7]), software_depth);
            inputs[6] = IR::U32{ir.CompositeExtract(result, 0)};
            inputs[7] = IR::U32{ir.CompositeExtract(result, 1)};
        }
        if (software_depth) {
            program.info.used_storage_buffer_types = IR::Type::U32;
            program.info.storage_buffers_descriptors = {{0, 0, 1, true}};
            program.info.uses_local_invocation_id = true;
            const auto offset = ir.ShiftLeftLogical(ir.LocalInvocationIdX(), ir.Imm32(3));
            block.AppendNewInst(IR::Opcode::WriteStorage32, {ir.Imm32(0), offset, inputs[6]});
            block.AppendNewInst(IR::Opcode::WriteStorage32,
                                {ir.Imm32(0), ir.IAdd(offset, ir.Imm32(4)), inputs[7]});
        }
    }

    std::vector<u32> Emit(std::string_view name = {}) {
        auto code = Backend::SPIRV::EmitSPIRV(profile, program);
        if (const char* directory = std::getenv("EDEN_TENSOR_TEST_OUTPUT");
            directory && !name.empty()) {
            std::filesystem::create_directories(directory);
            std::ofstream file{std::filesystem::path{directory} / (std::string{name} + ".spv"),
                               std::ios::binary};
            file.write(reinterpret_cast<const char*>(code.data()),
                       static_cast<std::streamsize>(code.size() * sizeof(u32)));
            REQUIRE(file.good());
        }
        return code;
    }
};

std::vector<std::vector<u32>> Instructions(const std::vector<u32>& code, u32 opcode) {
    std::vector<std::vector<u32>> result;
    for (size_t offset = 5; offset < code.size();) {
        const u32 size = code[offset] >> 16;
        REQUIRE(size != 0);
        REQUIRE(offset + size <= code.size());
        if ((code[offset] & 0xffffU) == opcode) {
            result.emplace_back(code.begin() + offset + 1, code.begin() + offset + size);
        }
        offset += size;
    }
    return result;
}

bool HasCapability(const std::vector<u32>& code, u32 capability) {
    const auto capabilities = Instructions(code, 17);
    return std::ranges::any_of(capabilities,
                               [=](const auto& words) { return words[0] == capability; });
}

}

TEST_CASE("Software HMMA shares one helper per depth without tensor extensions",
          "[video_core][tensor][ampere]") {
    for (const u32 depth : {8U, 16U}) {
        TensorProgram single{1, depth};
        const auto first = single.Emit(depth == 8 ? "software-k8" : "software-k16");
        REQUIRE_FALSE(HasCapability(first, 5357));
        REQUIRE(Instructions(first, 57).size() == 1);
        TensorProgram repeated{64, depth};
        const auto many = repeated.Emit(depth == 8 ? "software-k8-many" : "software-k16-many");
        REQUIRE(Instructions(many, 57).size() == 64);
        REQUIRE(many.size() < first.size() + 64 * 40);
    }
}

TEST_CASE("Software HMMA rounds once per uniform K8 group", "[video_core][tensor][ampere]") {
    for (const u32 depth : {8U, 16U}) {
        TensorProgram fixture{1, depth};
        const auto code = fixture.Emit();
        std::map<u32, u32> constants;
        for (const auto& words : Instructions(code, 43)) {
            constants.emplace(words[1], words[2]);
        }
        const auto loops = Instructions(code, 246);
        if (depth == 8) {
            REQUIRE(loops.empty());
        } else {
            REQUIRE(loops.size() == 1);
            const auto limits = Instructions(code, 176);
            REQUIRE(limits.size() == 1);
            REQUIRE(constants.at(limits.front()[3]) == 2);
            const auto loads = Instructions(code, 61);
            const auto counter_load = std::ranges::find_if(
                loads, [&](const auto& words) { return words[1] == limits.front()[2]; });
            REQUIRE(counter_load != loads.end());
            const u32 counter = (*counter_load)[2];
            u32 counter_stores = 0;
            for (const auto& store : Instructions(code, 62)) {
                if (store[0] != counter) {
                    continue;
                }
                ++counter_stores;
                if (constants.contains(store[1])) {
                    REQUIRE(constants.at(store[1]) == 0);
                }
            }
            REQUIRE(counter_stores == 2);
        }
        u32 rounding_operations = 0;
        u32 fma_operations = 0;
        for (const auto& words : Instructions(code, 12)) {
            rounding_operations += words[3] == 2;
            fma_operations += words[3] == 50;
        }
        REQUIRE(rounding_operations == 4);
        REQUIRE(fma_operations == 32);
        REQUIRE(Instructions(code, 345).size() == 16);
        REQUIRE(Instructions(code, 247).empty());
    }
}

TEST_CASE("Software matrix helpers also emit for 64-lane host subgroups",
          "[video_core][tensor][ampere]") {
    for (const u32 depth : {8U, 16U}) {
        TensorProgram fixture{1, depth};
        fixture.profile.max_subgroup_size = 64;
        const auto code = fixture.Emit(depth == 8 ? "software-k8-wave64" : "software-k16-wave64");
        REQUIRE_FALSE(HasCapability(code, 5357));
        REQUIRE(Instructions(code, 345).size() == 16);
    }
}

namespace {

constexpr u32 OP_COMPOSITE_EXTRACT = 81;
constexpr u32 OP_COMPOSITE_INSERT = 82;
constexpr u32 OP_BITCAST = 124;
constexpr u32 OP_TYPE_COOPERATIVE_MATRIX = 4456;
constexpr u32 OP_COOPERATIVE_MATRIX_LOAD = 4457;
constexpr u32 OP_COOPERATIVE_MATRIX_STORE = 4458;
constexpr u32 OP_COOPERATIVE_MATRIX_MUL_ADD = 4459;
constexpr u32 CAPABILITY_COOPERATIVE_MATRIX = 6022;
constexpr u32 CAPABILITY_FLOAT16 = 9;
constexpr u32 CAPABILITY_VULKAN_MEMORY_MODEL = 5345;
constexpr u32 CAPABILITY_VULKAN_MEMORY_MODEL_DEVICE_SCOPE = 5346;

std::map<u32, u32> Constants(const std::vector<u32>& code) {
    std::map<u32, u32> constants;
    for (const auto& words : Instructions(code, 43)) {
        constants.emplace(words[1], words[2]);
    }
    return constants;
}

void RequireHmmaMatrixTypes(const std::vector<u32>& code, u32 columns = 8) {
    const auto constants = Constants(code);
    const auto types = Instructions(code, OP_TYPE_COOPERATIVE_MATRIX);
    REQUIRE(types.size() == 3);
    std::array<u32, 3> columns_by_use{};
    for (const auto& words : types) {
        REQUIRE(words.size() == 6);
        REQUIRE(constants.at(words[2]) == 3);
        REQUIRE(constants.at(words[3]) == 16);
        columns_by_use.at(constants.at(words[5])) = constants.at(words[4]);
    }
    REQUIRE(columns_by_use == std::array<u32, 3>{16, columns, columns});
}

void RequireVulkanMemoryModel(const std::vector<u32>& code) {
    REQUIRE(HasCapability(code, CAPABILITY_VULKAN_MEMORY_MODEL));
    REQUIRE(HasCapability(code, CAPABILITY_VULKAN_MEMORY_MODEL_DEVICE_SCOPE));
    const auto models = Instructions(code, 14);
    REQUIRE(models.size() == 1);
    REQUIRE(models[0][1] == 3);
    bool extension = false;
    for (const auto& words : Instructions(code, 10)) {
        extension |= std::string{reinterpret_cast<const char*>(words.data())} ==
                     "SPV_KHR_vulkan_memory_model";
    }
    REQUIRE(extension == (code[1] < 0x00010500));
}

struct WorkgroupMemoryOperands {
    u32 loads{};
    u32 stores{};
    u32 cooperative_loads{};
    u32 cooperative_stores{};
    u32 barriers{};
};

WorkgroupMemoryOperands RequireWorkgroupMemoryOperands(const std::vector<u32>& code,
                                                       bool vulkan_memory_model) {
    constexpr u32 STORAGE_CLASS_WORKGROUP = 4;
    constexpr u32 SCOPE_WORKGROUP = 2;
    constexpr u32 MAKE_POINTER_AVAILABLE = 0x8, MAKE_POINTER_VISIBLE = 0x10,
                  NON_PRIVATE_POINTER = 0x20;
    constexpr u32 MAKE_AVAILABLE = 0x2000, MAKE_VISIBLE = 0x4000;
    const auto constants = Constants(code);
    std::set<u32> pointer_types;
    for (const auto& words : Instructions(code, 32)) {
        if (words[1] == STORAGE_CLASS_WORKGROUP) {
            pointer_types.insert(words[0]);
        }
    }
    std::set<u32> pointers;
    for (const u32 opcode : {59U, 65U}) {
        for (const auto& words : Instructions(code, opcode)) {
            if (pointer_types.contains(words[0])) {
                pointers.insert(words[1]);
            }
        }
    }
    WorkgroupMemoryOperands result;
    struct Access {
        u32 opcode;
        size_t pointer;
        size_t operands;
        u32 availability;
        u32 WorkgroupMemoryOperands::*count;
    };
    for (const Access& access : {
             Access{61, 2, 3, MAKE_POINTER_VISIBLE, &WorkgroupMemoryOperands::loads},
             Access{62, 0, 2, MAKE_POINTER_AVAILABLE, &WorkgroupMemoryOperands::stores},
             Access{OP_COOPERATIVE_MATRIX_LOAD, 2, 5, MAKE_POINTER_VISIBLE,
                    &WorkgroupMemoryOperands::cooperative_loads},
             Access{OP_COOPERATIVE_MATRIX_STORE, 0, 4, MAKE_POINTER_AVAILABLE,
                    &WorkgroupMemoryOperands::cooperative_stores}}) {
        for (const auto& words : Instructions(code, access.opcode)) {
            if (!pointers.contains(words[access.pointer])) {
                continue;
            }
            ++(result.*access.count);
            if (!vulkan_memory_model) {
                REQUIRE(words.size() == access.operands);
                continue;
            }
            REQUIRE(words.size() == access.operands + 2);
            REQUIRE(words[access.operands] == (access.availability | NON_PRIVATE_POINTER));
            REQUIRE(constants.at(words[access.operands + 1]) == SCOPE_WORKGROUP);
        }
    }
    const u32 expected_semantics = vulkan_memory_model ? MAKE_AVAILABLE | MAKE_VISIBLE : 0;
    for (const auto& [opcode, semantics] : {std::pair{224U, 2U}, std::pair{225U, 1U}}) {
        for (const auto& words : Instructions(code, opcode)) {
            REQUIRE((constants.at(words[semantics]) & (MAKE_AVAILABLE | MAKE_VISIBLE)) ==
                    expected_semantics);
            ++result.barriers;
        }
    }
    return result;
}

}

TEST_CASE("Cooperative HMMA replaces the K16 software helper", "[video_core][tensor][ampere]") {
    TensorProgram fixture{3, 16};
    fixture.profile.support_cooperative_hmma = true;
    const auto code = fixture.Emit("cooperative-k16");
    REQUIRE(HasCapability(code, CAPABILITY_COOPERATIVE_MATRIX));
    REQUIRE(HasCapability(code, CAPABILITY_FLOAT16));
    RequireVulkanMemoryModel(code);
    REQUIRE(fixture.program.info.uses_cooperative_matrix);
    RequireHmmaMatrixTypes(code);
    REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_MUL_ADD).size() == 3);
    REQUIRE(Instructions(code, 246).empty());
    REQUIRE(Instructions(code, 57).empty());
    REQUIRE(Instructions(code, 345).empty());
    for (const auto& words : Instructions(code, 169)) {
        for (const auto& type : Instructions(code, OP_TYPE_COOPERATIVE_MATRIX)) {
            REQUIRE(words[0] != type[0]);
        }
    }
}

TEST_CASE("Cooperative HMMA keeps barriers valid under the Vulkan memory model",
          "[video_core][tensor][ampere]") {
    for (const u32 version : {0x00010400U, 0x00010600U}) {
        TensorProgram fixture{1, 16};
        fixture.profile.supported_spirv = version;
        fixture.profile.support_cooperative_hmma = true;
        IR::IREmitter ir{fixture.block};
        ir.Barrier();
        ir.WorkgroupMemoryBarrier();
        ir.DeviceMemoryBarrier();
        const auto code = fixture.Emit("cooperative-k16-barriers-" + std::to_string(version));
        REQUIRE(code[1] == version);
        RequireVulkanMemoryModel(code);
        REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_MUL_ADD).size() == 1);
    }
}

TEST_CASE("Cooperative HMMA keeps the driver's order of A's registers",
          "[video_core][tensor][ampere]") {
    TensorProgram fixture{1, 16};
    fixture.profile.support_cooperative_hmma = true;
    const auto code = fixture.Emit();
    const auto extracts = Instructions(code, OP_COMPOSITE_EXTRACT);
    const auto bitcasts = Instructions(code, OP_BITCAST);
    const auto by_result = [](const auto& instructions, u32 result) {
        const auto it = std::ranges::find_if(
            instructions, [=](const auto& words) { return words[1] == result; });
        REQUIRE(it != instructions.end());
        return *it;
    };
    const auto types = Instructions(code, OP_TYPE_COOPERATIVE_MATRIX);
    const auto constants = Constants(code);
    const auto matrix_a = std::ranges::find_if(
        types, [&](const auto& words) { return constants.at(words[5]) == 0; });
    REQUIRE(matrix_a != types.end());

    std::array<u32, 8> register_of_element{};
    u32 inserts = 0;
    for (const auto& words : Instructions(code, OP_COMPOSITE_INSERT)) {
        if (words[0] != (*matrix_a)[0]) {
            continue;
        }
        const auto half = by_result(extracts, words[2]);
        const auto halves = by_result(bitcasts, half[2]);
        const auto guest_register = by_result(extracts, halves[2]);
        REQUIRE(half[3] == (words[4] & 1));
        register_of_element.at(words[4]) = guest_register[3];
        ++inserts;
    }
    REQUIRE(inserts == 8);
    REQUIRE(register_of_element == std::array<u32, 8>{0, 0, 2, 2, 1, 1, 3, 3});
}

TEST_CASE("Cooperative HMMA falls back to the software helper", "[video_core][tensor][ampere]") {
    const auto require_software = [](TensorProgram& fixture) {
        const auto code = fixture.Emit();
        REQUIRE_FALSE(HasCapability(code, CAPABILITY_COOPERATIVE_MATRIX));
        REQUIRE(Instructions(code, OP_TYPE_COOPERATIVE_MATRIX).empty());
        REQUIRE(Instructions(code, 57).size() == 1);
        REQUIRE_FALSE(fixture.program.info.uses_cooperative_matrix);
    };
    SECTION("unsupported by the device") {
        TensorProgram fixture{1, 16};
        require_software(fixture);
    }
    SECTION("the K8 form") {
        TensorProgram fixture{1, 8};
        fixture.profile.support_cooperative_hmma = true;
        require_software(fixture);
    }
    SECTION("a workgroup that leaves a warp unfilled") {
        TensorProgram fixture{1, 16};
        fixture.profile.support_cooperative_hmma = true;
        fixture.program.workgroup_size = {48, 1, 1};
        require_software(fixture);
    }
    SECTION("a workgroup row that leaves a warp unfilled") {
        TensorProgram fixture{1, 16};
        fixture.profile.support_cooperative_hmma = true;
        fixture.program.workgroup_size = {16, 2, 1};
        require_software(fixture);
    }
    SECTION("coherent memory, which the Vulkan memory model has no decoration for") {
        TensorProgram fixture{1, 16};
        fixture.profile.support_cooperative_hmma = true;
        fixture.program.info.requires_coherent_global_memory = true;
        require_software(fixture);
    }
}

TEST_CASE("Cooperative HMMA self-test shader runs one lowering on one warp",
          "[video_core][tensor][ampere]") {
    for (const u32 version : {0x00010300U, 0x00010600U}) {
        const auto code = Backend::SPIRV::EmitCooperativeHmmaTest(version);
        REQUIRE(code[1] == version);
        REQUIRE(HasCapability(code, CAPABILITY_COOPERATIVE_MATRIX));
        RequireVulkanMemoryModel(code);
        RequireHmmaMatrixTypes(code);
        REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_MUL_ADD).size() == 1);
        const auto modes = Instructions(code, 16);
        REQUIRE(modes.size() == 1);
        REQUIRE(modes[0][1] == 17);
        REQUIRE(modes[0][2] == 32);
        if (const char* directory = std::getenv("EDEN_TENSOR_TEST_OUTPUT")) {
            std::filesystem::create_directories(directory);
            std::ofstream file{std::filesystem::path{directory} /
                                   ("cooperative-self-test-" + std::to_string(version) + ".spv"),
                               std::ios::binary};
            file.write(reinterpret_cast<const char*>(code.data()),
                       static_cast<std::streamsize>(code.size() * sizeof(u32)));
        }
    }
}


TEST_CASE("16x16x16 cooperative HMMA runs both depths through shared memory",
          "[video_core][tensor][ampere]") {
    for (const auto& [depth, version] : {std::pair{16U, 0x00010500U}, std::pair{16U, 0x00010600U},
                                        std::pair{8U, 0x00010600U}}) {
        TensorProgram fixture{3, depth};
        fixture.profile.supported_spirv = version;
        fixture.profile.support_cooperative_hmma_16x16x16 = true;
        const auto code = fixture.Emit("cooperative-16x16x16-k" + std::to_string(depth) + "-" +
                                       std::to_string(version));
        REQUIRE(code[1] == version);
        REQUIRE(HasCapability(code, CAPABILITY_COOPERATIVE_MATRIX));
        REQUIRE(HasCapability(code, CAPABILITY_FLOAT16));
        RequireVulkanMemoryModel(code);
        RequireHmmaMatrixTypes(code, 16);
        REQUIRE(fixture.program.info.uses_cooperative_matrix);
        REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_LOAD).size() == 3);
        REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_MUL_ADD).size() == 3);
        REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_STORE).size() == 1);
        REQUIRE(Instructions(code, 202).empty());
        REQUIRE(Instructions(code, 57).empty());
        REQUIRE(Instructions(code, 345).empty());
        REQUIRE(fixture.program.shared_memory_size == 2 * 576 * 4);
        const auto constants = Constants(code);
        for (const auto& words : Instructions(code, OP_COOPERATIVE_MATRIX_LOAD)) {
            REQUIRE(words.size() == 7);
            REQUIRE(constants.at(words[3]) <= 1);
            REQUIRE(constants.at(words[4]) == 12);
            REQUIRE(words[5] == (0x10U | 0x20U));
            REQUIRE(constants.at(words[6]) == 2);
        }
        for (const auto& words : Instructions(code, OP_COOPERATIVE_MATRIX_STORE)) {
            REQUIRE(words.size() == 6);
            REQUIRE(constants.at(words[2]) == 0);
            REQUIRE(constants.at(words[3]) == 12);
            REQUIRE(words[4] == (0x8U | 0x20U));
            REQUIRE(constants.at(words[5]) == 2);
        }
        const auto operands = RequireWorkgroupMemoryOperands(code, true);
        REQUIRE(operands.cooperative_loads == 3);
        REQUIRE(operands.cooperative_stores == 1);
        REQUIRE(operands.stores == 10);
        REQUIRE(operands.loads == 2);
        REQUIRE(operands.barriers == 6);
    }
}

TEST_CASE("16x16x16 cooperative HMMA aligns scratch past guest shared memory",
          "[video_core][tensor][ampere]") {
    TensorProgram fixture{1, 16};
    fixture.profile.support_cooperative_hmma_16x16x16 = true;
    fixture.program.shared_memory_size = 8;
    const auto code = fixture.Emit("cooperative-16x16x16-aligned");
    REQUIRE(HasCapability(code, CAPABILITY_COOPERATIVE_MATRIX));
    REQUIRE(fixture.program.shared_memory_size == 16 + 2 * 576 * 4);
}

TEST_CASE("16x16x16 cooperative HMMA falls back to the software helper",
          "[video_core][tensor][ampere]") {
    TensorProgram fixture{1, 16};
    fixture.profile.support_cooperative_hmma_16x16x16 = true;
    SECTION("a workgroup that leaves a warp unfilled") {
        fixture.program.workgroup_size = {48, 1, 1};
    }
    SECTION("a workgroup row that leaves a warp unfilled") {
        fixture.program.workgroup_size = {16, 2, 1};
    }
    SECTION("coherent memory, which the Vulkan memory model has no decoration for") {
        fixture.program.info.requires_coherent_image_memory = true;
    }
    SECTION("scratch past the shared memory limit") {
        fixture.profile.max_compute_shared_memory_size = 2 * 576 * 4 - 4;
    }
    const auto code = fixture.Emit();
    REQUIRE_FALSE(HasCapability(code, CAPABILITY_COOPERATIVE_MATRIX));
    REQUIRE(Instructions(code, 57).size() == 1);
    REQUIRE(fixture.program.shared_memory_size == 0);
    REQUIRE_FALSE(fixture.program.info.uses_cooperative_matrix);
}

TEST_CASE("Cooperative HMMA keeps workgroup memory coherent under the Vulkan memory model",
          "[video_core][tensor][ampere]") {
    const auto emit = [](std::string_view variant, auto configure) {
        TensorProgram fixture{1, 16};
        fixture.profile.supported_spirv = 0x00010600;
        fixture.program.shared_memory_size = 64;
        configure(fixture.profile);
        IR::IREmitter ir{fixture.block};
        ir.WriteShared(32, ir.Imm32(4), ir.LaneId());
        ir.Barrier();
        static_cast<void>(ir.LoadShared(32, false, ir.Imm32(8)));
        ir.WorkgroupMemoryBarrier();
        ir.DeviceMemoryBarrier();
        return fixture.Emit("workgroup-memory-" + std::string{variant});
    };
    SECTION("16x8x16") {
        const auto code = emit("16x8x16", [](Profile& profile) {
            profile.support_cooperative_hmma = true;
        });
        RequireVulkanMemoryModel(code);
        const auto operands = RequireWorkgroupMemoryOperands(code, true);
        REQUIRE(operands.loads == 1);
        REQUIRE(operands.stores == 1);
        REQUIRE(operands.barriers == 3);
    }
    SECTION("16x16x16") {
        const auto code = emit("16x16x16", [](Profile& profile) {
            profile.support_cooperative_hmma_16x16x16 = true;
        });
        RequireVulkanMemoryModel(code);
        const auto operands = RequireWorkgroupMemoryOperands(code, true);
        REQUIRE(operands.loads == 3);
        REQUIRE(operands.stores == 11);
        REQUIRE(operands.cooperative_loads == 3);
        REQUIRE(operands.cooperative_stores == 1);
        REQUIRE(operands.barriers == 5);
    }
    SECTION("software HMMA on GLSL450") {
        const auto code = emit("software", [](Profile&) {});
        REQUIRE_FALSE(HasCapability(code, CAPABILITY_VULKAN_MEMORY_MODEL));
        const auto operands = RequireWorkgroupMemoryOperands(code, false);
        REQUIRE(operands.loads == 1);
        REQUIRE(operands.stores == 1);
        REQUIRE(operands.barriers == 3);
    }
}

TEST_CASE("16x16x16 cooperative HMMA reuses unchanged operand matrices",
          "[video_core][tensor][ampere]") {
    TensorProgram fixture{TensorProgram::Blank{}};
    fixture.profile.support_cooperative_hmma_16x16x16 = true;
    fixture.program.shared_memory_size = 64;
    IR::IREmitter ir{fixture.block};
    const auto a = ir.CompositeConstruct(ir.Imm32(0x3c003c00U), ir.Imm32(0x3c013c01U),
                                         ir.Imm32(0x3c023c02U), ir.Imm32(0x3c033c03U));
    const auto b = ir.CompositeConstruct(ir.Imm32(0x3c043c04U), ir.Imm32(0x3c053c05U));
    const auto c = ir.CompositeConstruct(ir.Imm32(1U), ir.Imm32(2U));
    static_cast<void>(ir.TensorMulAdd(a, b, c, 16));
    static_cast<void>(ir.TensorMulAdd(a, b, c, 16));
    const auto chained = Backend::SPIRV::FindChainedHmmaResults(fixture.program);
    REQUIRE(chained.empty());
    const auto pairs = Backend::SPIRV::FindHmmaPairs(fixture.program, chained);
    REQUIRE(pairs.empty());
    std::vector<const IR::Inst*> hmma;
    for (const auto& inst : fixture.block.Instructions()) {
        if (inst.GetOpcode() == IR::Opcode::TensorMulAdd) {
            hmma.push_back(&inst);
        }
    }
    REQUIRE(hmma.size() == 2);
    const auto sources = Backend::SPIRV::FindHmmaOperandSources(fixture.program, pairs);
    REQUIRE(sources.size() == 1);
    REQUIRE(sources.at(hmma[1])[0] == hmma[0]);
    REQUIRE(sources.at(hmma[1])[1] == hmma[0]);
    const auto code = fixture.Emit("cooperative-16x16x16-reuse");
    REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_LOAD).size() == 4);
    REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_STORE).size() == 2);
    REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_MUL_ADD).size() == 2);
    const auto operands = RequireWorkgroupMemoryOperands(code, true);
    REQUIRE(operands.stores == 12);
    REQUIRE(operands.barriers == 4);
}

TEST_CASE("16x16x16 cooperative HMMA fuses a zero-accumulator pair",
          "[video_core][tensor][ampere]") {
    TensorProgram fixture{TensorProgram::Blank{}};
    fixture.profile.support_cooperative_hmma_16x16x16 = true;
    IR::IREmitter ir{fixture.block};
    const auto a = ir.CompositeConstruct(ir.Imm32(0x3c003c00U), ir.Imm32(0x3c013c01U),
                                         ir.Imm32(0x3c023c02U), ir.Imm32(0x3c033c03U));
    const auto b0 = ir.CompositeConstruct(ir.Imm32(0x3c043c04U), ir.Imm32(0x3c053c05U));
    const auto b1 = ir.CompositeConstruct(ir.Imm32(0x3c063c06U), ir.Imm32(0x3c073c07U));
    const auto zero = ir.CompositeConstruct(ir.Imm32(0U), ir.Imm32(0U));
    static_cast<void>(ir.TensorMulAdd(a, b0, zero, 16));
    static_cast<void>(ir.TensorMulAdd(a, b1, zero, 16));
    const auto chained = Backend::SPIRV::FindChainedHmmaResults(fixture.program);
    REQUIRE(chained.empty());
    const auto pairs = Backend::SPIRV::FindHmmaPairs(fixture.program, chained);
    REQUIRE(pairs.size() == 1);
    std::vector<const IR::Inst*> hmma;
    for (const auto& inst : fixture.block.Instructions()) {
        if (inst.GetOpcode() == IR::Opcode::TensorMulAdd) {
            hmma.push_back(&inst);
        }
    }
    REQUIRE(hmma.size() == 2);
    REQUIRE(pairs.at(hmma[0]) == hmma[1]);
    const auto sources = Backend::SPIRV::FindHmmaOperandSources(fixture.program, pairs);
    REQUIRE(sources.empty());
    const auto code = fixture.Emit("cooperative-16x16x16-pair");
    REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_MUL_ADD).size() == 1);
    REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_LOAD).size() == 2);
    REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_STORE).size() == 1);
    const auto operands = RequireWorkgroupMemoryOperands(code, true);
    REQUIRE(operands.stores == 8);
    REQUIRE(operands.loads == 4);
    REQUIRE(operands.barriers == 2);
}

TEST_CASE("16x16x16 cooperative HMMA checks shared load epochs for operand reuse",
          "[video_core][tensor][ampere]") {
    enum class Mode { SameEpoch, AfterWrite, AfterBarrier, OtherAddress };
    for (const Mode mode : {Mode::SameEpoch, Mode::AfterWrite, Mode::AfterBarrier,
                            Mode::OtherAddress}) {
        CAPTURE(static_cast<int>(mode));
        TensorProgram fixture{TensorProgram::Blank{}};
        fixture.profile.support_cooperative_hmma_16x16x16 = true;
        fixture.program.shared_memory_size = 64;
        IR::IREmitter ir{fixture.block};
        const auto load = [&](u32 offset) {
            return IR::Value{ir.LoadShared(32, false, ir.Imm32(offset * 4U))};
        };
        const auto construct_a = [&](u32 base) {
            return ir.CompositeConstruct(load(base), load(base + 1), load(base + 2),
                                         load(base + 3));
        };
        const auto c = ir.CompositeConstruct(ir.Imm32(1U), ir.Imm32(2U));
        const auto a1 = construct_a(0);
        const auto b1 = ir.CompositeConstruct(ir.Imm32(3U), ir.Imm32(4U));
        static_cast<void>(ir.TensorMulAdd(a1, b1, c, 16));
        if (mode == Mode::AfterWrite) {
            ir.WriteShared(32, ir.Imm32(0), ir.Imm32(9U));
        } else if (mode == Mode::AfterBarrier) {
            ir.Barrier();
        }
        const auto a2 = construct_a(mode == Mode::OtherAddress ? 4U : 0U);
        const auto b2 = ir.CompositeConstruct(ir.Imm32(5U), ir.Imm32(6U));
        static_cast<void>(ir.TensorMulAdd(a2, b2, c, 16));
        std::vector<const IR::Inst*> hmma;
        for (const auto& inst : fixture.block.Instructions()) {
            if (inst.GetOpcode() == IR::Opcode::TensorMulAdd) {
                hmma.push_back(&inst);
            }
        }
        REQUIRE(hmma.size() == 2);
        const std::unordered_map<const IR::Inst*, const IR::Inst*> no_pairs;
        const auto sources =
            Backend::SPIRV::FindHmmaOperandSources(fixture.program, no_pairs);
        const bool reused =
            sources.contains(hmma[1]) && sources.at(hmma[1])[0] == hmma[0];
        REQUIRE(reused == (mode == Mode::SameEpoch));
    }
}

TEST_CASE("16x16x16 cooperative HMMA keeps a shared copy in the accumulator chain",
          "[video_core][tensor][ampere]") {
    const auto build_chain = [](TensorProgram& fixture, bool shared_copy) {
        fixture.profile.support_cooperative_hmma_16x16x16 = true;
        fixture.program.shared_memory_size = 64;
        IR::IREmitter ir{fixture.block};
        const auto a = ir.CompositeConstruct(ir.Imm32(0x3c003c00U), ir.Imm32(0x3c013c01U),
                                             ir.Imm32(0x3c023c02U), ir.Imm32(0x3c033c03U));
        const auto b = ir.CompositeConstruct(ir.Imm32(0x3c043c04U), ir.Imm32(0x3c053c05U));
        const auto c = ir.CompositeConstruct(ir.Imm32(1U), ir.Imm32(2U));
        const auto first = ir.TensorMulAdd(a, b, c, 16);
        const auto e0 = IR::Value{ir.CompositeExtract(first, 0)};
        const auto e1 = IR::Value{ir.CompositeExtract(first, 1)};
        IR::Value c0{e0};
        IR::Value c1{e1};
        if (shared_copy) {
            const auto it0 = fixture.block.PrependNewInst(
                fixture.block.Instructions().end(), IR::Opcode::Identity, {e0});
            const auto it1 = fixture.block.PrependNewInst(
                fixture.block.Instructions().end(), IR::Opcode::Identity, {e1});
            c0 = IR::Value{&*it0};
            c1 = IR::Value{&*it1};
            const auto extra = ir.IAdd(IR::U32{c0}, ir.Imm32(1U));
            static_cast<void>(extra);
        }
        static_cast<void>(ir.TensorMulAdd(a, b, ir.CompositeConstruct(c0, c1), 16));
    };
    {
        TensorProgram fixture{TensorProgram::Blank{}};
        build_chain(fixture, false);
        REQUIRE(Backend::SPIRV::FindChainedHmmaResults(fixture.program).size() == 1);
        const auto code = fixture.Emit();
        REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_STORE).size() == 1);
    }
    {
        TensorProgram fixture{TensorProgram::Blank{}};
        build_chain(fixture, true);
        REQUIRE(Backend::SPIRV::FindChainedHmmaResults(fixture.program).empty());
        const auto code = fixture.Emit();
        REQUIRE(Instructions(code, OP_COOPERATIVE_MATRIX_STORE).size() == 2);
    }
}

TEST_CASE("16x16x16 cooperative HMMA rejects reuse that precedes its source",
          "[video_core][tensor][ampere]") {
    TensorProgram fixture{TensorProgram::Blank{}};
    fixture.profile.support_cooperative_hmma_16x16x16 = true;
    fixture.program.shared_memory_size = 64;
    IR::Block second_block{fixture.pool};
    fixture.program.blocks = {&fixture.block, &second_block};
    fixture.program.post_order_blocks = {&second_block, &fixture.block};
    fixture.program.syntax_list = {
        {{.block = &second_block}, IR::AbstractSyntaxNode::Type::Block},
        {{.block = &fixture.block}, IR::AbstractSyntaxNode::Type::Block},
        {{}, IR::AbstractSyntaxNode::Type::Return}};
    IR::IREmitter first_ir{fixture.block};
    const auto a1 = first_ir.CompositeConstruct(first_ir.Imm32(0x3c003c00U),
                                                first_ir.Imm32(0x3c013c01U),
                                                first_ir.Imm32(0x3c023c02U),
                                                first_ir.Imm32(0x3c033c03U));
    const auto b1 = first_ir.CompositeConstruct(first_ir.Imm32(0x3c043c04U),
                                                first_ir.Imm32(0x3c053c05U));
    const auto c1 = first_ir.CompositeConstruct(first_ir.Imm32(1U), first_ir.Imm32(2U));
    const auto first = first_ir.TensorMulAdd(a1, b1, c1, 16);
    IR::IREmitter second_ir{second_block};
    const auto a2 = second_ir.CompositeConstruct(second_ir.Imm32(0x3c103c10U),
                                                 second_ir.Imm32(0x3c113c11U),
                                                 second_ir.Imm32(0x3c123c12U),
                                                 second_ir.Imm32(0x3c133c13U));
    const auto b2 = second_ir.CompositeConstruct(second_ir.Imm32(0x3c143c14U),
                                                 second_ir.Imm32(0x3c153c15U));
    const auto c2 = second_ir.CompositeConstruct(second_ir.CompositeExtract(first, 0),
                                                 second_ir.CompositeExtract(first, 1));
    static_cast<void>(second_ir.TensorMulAdd(a2, b2, c2, 16));
    REQUIRE_FALSE(Backend::SPIRV::HmmaEmissionOrderHolds(
        fixture.program, Backend::SPIRV::FindChainedHmmaResults(fixture.program), {}, {}));
    TensorProgram ordered{3, 16};
    ordered.profile.support_cooperative_hmma_16x16x16 = true;
    const auto ordered_chained = Backend::SPIRV::FindChainedHmmaResults(ordered.program);
    const auto ordered_pairs = Backend::SPIRV::FindHmmaPairs(ordered.program, ordered_chained);
    const auto ordered_sources =
        Backend::SPIRV::FindHmmaOperandSources(ordered.program, ordered_pairs);
    REQUIRE(Backend::SPIRV::HmmaEmissionOrderHolds(ordered.program, ordered_chained,
                                                   ordered_pairs, ordered_sources));
}

TEST_CASE("Compact HMMA lowering emits one helper call per matrix multiply",
          "[video_core][tensor][ampere]") {
    class MatrixEnv final : public Environment {
    public:
        MatrixEnv() {
            stage = Stage::Compute;
            is_proprietary_driver = true;
            start_address = sizeof(ProgramHeader);
        }
        u64 ReadInstruction(u32) override { return 0; }
        bool IsNativeProgram() const override { return true; }
        u32 ReadCbufValue(u32 cbuf_index, u32 cbuf_offset) override {
            return 0x101 + cbuf_index * 16 + cbuf_offset;
        }
        TextureType ReadTextureType(u32) override { return TextureType::Color2D; }
        TexturePixelFormat ReadTexturePixelFormat(u32) override {
            return TexturePixelFormat::A8B8G8R8_UNORM;
        }
        bool IsTexturePixelFormatInteger(u32) override { return false; }
        u32 ReadViewportTransformState() override { return 1; }
        u32 TextureBoundBuffer() const override { return 2; }
        u32 LocalMemorySize() const override { return 0; }
        u32 SharedMemorySize() const override { return 4096; }
        std::array<u32, 3> WorkgroupSize() const override { return {32, 1, 1}; }
        bool HasHLEMacroState() const override { return false; }
        std::optional<ReplaceConstant> GetReplaceConstBuffer(u32, u32) override {
            return std::nullopt;
        }
        void Dump(u64, u64) override {}
    };

    constexpr Ampere::Instruction LoadPtrLo{{0xff027624, 0x20U << 6, 0x078e00ff, 0x000fe200}};
    constexpr Ampere::Instruction LoadPtrHi{{0xff037624, 0x24U << 6, 0x078e00ff, 0x000fe200}};
    constexpr Ampere::Instruction Hmma{{0x102c723c, 0x30, 0x8ff, 0x04aff000}};
    constexpr Ampere::Instruction Store{{0x02007386, 44, 0x0010a900, 0x000fe200}};
    constexpr Ampere::Instruction Exit{{0x0000794d, 0, 0x03800000, 0}};
    const std::array code{LoadPtrLo, LoadPtrHi, Hmma, Store, Exit};

    struct IrPools {
        ObjectPool<IR::Inst> inst;
        ObjectPool<IR::Block> block;
    };
    const auto translate = [&](IrPools& pools, const Ampere::LoweringOptions& opts,
                               std::span<const Ampere::Instruction> src) {
        const auto analysis = Ampere::AnalyzeProgram(src, opts);
        INFO(analysis.error);
        REQUIRE(static_cast<bool>(analysis));
        MatrixEnv env;
        ObjectPool<Maxwell::Flow::Block> flow_pool;
        HostTranslateInfo host{};
        host.support_float16 = true;
        host.support_int64 = true;
        host.support_float64 = true;
        host.min_ssbo_alignment = 16;
        return Ampere::TranslateProgram(pools.inst, pools.block, flow_pool, env, src, opts,
                                        analysis.uses_async_copy, &analysis.branch_targets, host);
    };
    const auto count_opcode = [](const IR::Program& program, IR::Opcode op) {
        size_t n = 0;
        for (const IR::Block* b : program.blocks) {
            for (const IR::Inst& i : b->Instructions()) {
                n += i.GetOpcode() == op ? 1 : 0;
            }
        }
        return n;
    };
    const auto total_insts = [](const IR::Program& program) {
        size_t n = 0;
        for (const IR::Block* b : program.blocks) {
            n += b->Instructions().size();
        }
        return n;
    };

    IrPools expanded_pools;
    const auto expanded = translate(expanded_pools, {.tensor = true}, code);
    CHECK(count_opcode(expanded, IR::Opcode::TensorMulAdd) == 0);
    CHECK(count_opcode(expanded, IR::Opcode::FPFma32) > 0);

    IrPools compact_pools;
    const auto compact = translate(compact_pools, {.tensor = true, .compact_tensor = true}, code);
    CHECK(count_opcode(compact, IR::Opcode::TensorMulAdd) == 1);
    CHECK(total_insts(compact) < total_insts(expanded));

    auto guarded = code;
    guarded[2].words[0] = (guarded[2].words[0] & ~0xf000U) | (1U << 12);
    IrPools guarded_pools;
    const auto guarded_ir = translate(guarded_pools, {.tensor = true, .compact_tensor = true}, guarded);
    CHECK(count_opcode(guarded_ir, IR::Opcode::TensorMulAdd) == 0);
}
