// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <initializer_list>
#include <span>
#include <vector>

#include <spirv/unified1/spirv.hpp11>

#include "common/common_types.h"

namespace Vulkan::Nvn {

constexpr u32 MaterialDrawCapacity = 8;

/// Rewrites a plain set-0 vertex UBO into a descriptor array indexed by the host draw number.
/// The normal module and any guest load of DrawID keep single-draw semantics.
[[nodiscard]] inline std::vector<u32> MaterialVertexModule(std::span<const u32> words,
                                                           u32 binding) {
    using spv::Op;
    constexpr size_t header_size = 5;
    if (words.size() <= header_size || words[0] != spv::MagicNumber || words[1] < 0x00010300) {
        return {};
    }
    std::vector<std::span<const u32>> instructions;
    for (size_t at = header_size; at < words.size();) {
        const size_t count = words[at] >> 16;
        if (count == 0 || count > words.size() - at) {
            return {};
        }
        instructions.push_back(words.subspan(at, count));
        at += count;
    }
    const auto op_of = [](std::span<const u32> inst) { return static_cast<Op>(inst[0] & 0xffff); };
    const auto decoration = [&](u32 id, spv::Decoration kind, u32 value) {
        return std::ranges::any_of(instructions, [&](auto inst) {
            return op_of(inst) == Op::OpDecorate && inst.size() == 4 && inst[1] == id &&
                   inst[2] == static_cast<u32>(kind) && inst[3] == value;
        });
    };
    const auto pointer_target = [&](u32 id, spv::StorageClass storage) -> u32 {
        for (const auto inst : instructions) {
            if (op_of(inst) == Op::OpTypePointer && inst.size() == 4 && inst[1] == id &&
                inst[2] == static_cast<u32>(storage)) {
                return inst[3];
            }
        }
        return 0;
    };
    struct Uniform {
        u32 variable;
        u32 block;
        u32 array;
        u32 pointer;
    };
    std::vector<Uniform> uniforms;
    u32 integer_type = 0;
    u32 input_type = 0;
    u32 guest_draw_index = 0;
    u32 guest_draw_type = 0;
    size_t vertex_entries = 0;
    for (const auto inst : instructions) {
        if (op_of(inst) == Op::OpEntryPoint) {
            if (inst.size() < 4 || inst[1] != static_cast<u32>(spv::ExecutionModel::Vertex)) {
                return {};
            }
            ++vertex_entries;
        } else if (op_of(inst) == Op::OpTypeInt && inst.size() == 4 && inst[2] == 32) {
            integer_type = inst[1];
        } else if (op_of(inst) == Op::OpVariable && inst.size() >= 4) {
            const u32 id = inst[2];
            if (decoration(id, spv::Decoration::Binding, binding) &&
                decoration(id, spv::Decoration::DescriptorSet, 0)) {
                const u32 block = pointer_target(inst[1], spv::StorageClass::Uniform);
                const bool is_block = std::ranges::any_of(instructions, [&](auto candidate) {
                    return op_of(candidate) == Op::OpDecorate && candidate.size() == 3 &&
                           candidate[1] == block &&
                           candidate[2] == static_cast<u32>(spv::Decoration::Block);
                });
                if (!block || !is_block || inst.size() != 4) {
                    return {};
                }
                uniforms.push_back({id, block, 0, 0});
            }
            if (decoration(id, spv::Decoration::BuiltIn, static_cast<u32>(spv::BuiltIn::DrawIndex))) {
                if (guest_draw_index != 0) {
                    return {};
                }
                guest_draw_index = id;
                guest_draw_type = pointer_target(inst[1], spv::StorageClass::Input);
                input_type = inst[1];
            }
        }
    }
    if (guest_draw_index) {
        integer_type = guest_draw_type;
    }
    if (uniforms.empty() || vertex_entries != 1 || integer_type == 0 ||
        std::ranges::none_of(instructions, [&](auto inst) {
            return op_of(inst) == Op::OpTypeInt && inst.size() == 4 && inst[1] == integer_type &&
                   inst[2] == 32;
        })) {
        return {};
    }
    if (input_type == 0) {
        for (const auto inst : instructions) {
            if (op_of(inst) == Op::OpTypePointer && inst.size() == 4 && inst[3] == integer_type &&
                inst[2] == static_cast<u32>(spv::StorageClass::Input)) {
                input_type = inst[1];
            }
        }
    }
    u32 next_id = words[3];
    const u32 selector = guest_draw_index ? guest_draw_index : next_id++;
    const u32 length = next_id++;
    const u32 zero = guest_draw_index ? next_id++ : 0;
    const bool make_input_type = input_type == 0;
    if (make_input_type) {
        input_type = next_id++;
    }
    std::vector<u32> result(words.begin(), words.begin() + header_size);
    result.reserve(words.size() + 48);
    const auto append = [&](Op op, std::initializer_list<u32> operands) {
        result.push_back(static_cast<u32>((operands.size() + 1) << 16) | static_cast<u32>(op));
        result.insert(result.end(), operands);
    };
    const auto capability = [&](spv::Capability cap) {
        const u32 value = static_cast<u32>(cap);
        if (std::ranges::none_of(instructions, [&](auto inst) {
                return op_of(inst) == Op::OpCapability && inst.size() == 2 && inst[1] == value;
            })) {
            append(Op::OpCapability, {value});
        }
    };
    capability(spv::Capability::DrawParameters);
    capability(spv::Capability::UniformBufferArrayDynamicIndexing);
    bool declared_integer = false;
    bool declared_selector = false;
    bool in_functions = false;
    bool changed_access = false;
    for (const auto inst : instructions) {
        const Op op = op_of(inst);
        if (op == Op::OpEntryPoint && !guest_draw_index) {
            result.push_back(static_cast<u32>(inst[0] + (1u << 16)));
            result.insert(result.end(), inst.begin() + 1, inst.end());
            result.push_back(selector);
            continue;
        }
        if (!guest_draw_index && !declared_selector &&
            (op == Op::OpDecorate || op == Op::OpMemberDecorate)) {
            append(Op::OpDecorate, {selector, static_cast<u32>(spv::Decoration::BuiltIn),
                                    static_cast<u32>(spv::BuiltIn::DrawIndex)});
            declared_selector = true;
        }
        if (op == Op::OpTypeInt && inst[1] == integer_type) {
            declared_integer = true;
            result.insert(result.end(), inst.begin(), inst.end());
            append(Op::OpConstant, {integer_type, length, MaterialDrawCapacity});
            if (zero) {
                append(Op::OpConstant, {integer_type, zero, 0});
            }
            continue;
        }
        if (op == Op::OpFunction && !in_functions) {
            if (!declared_integer || (!guest_draw_index && !declared_selector)) {
                return {};
            }
            in_functions = true;
            if (!guest_draw_index) {
                if (make_input_type) {
                    append(Op::OpTypePointer, {input_type, static_cast<u32>(spv::StorageClass::Input),
                                               integer_type});
                }
                append(Op::OpVariable, {input_type, selector, static_cast<u32>(spv::StorageClass::Input)});
            }
        }
        if (!in_functions && op == Op::OpVariable) {
            const auto found = std::ranges::find(uniforms, inst[2], &Uniform::variable);
            if (found != uniforms.end()) {
                if (!declared_integer) {
                    return {};
                }
                const auto earlier = std::ranges::find_if(uniforms.begin(), found, [&](const Uniform& u) {
                    return u.block == found->block && u.pointer != 0;
                });
                if (earlier != found) {
                    found->array = earlier->array;
                    found->pointer = earlier->pointer;
                } else {
                    found->array = next_id++;
                    found->pointer = next_id++;
                    append(Op::OpTypeArray, {found->array, found->block, length});
                    append(Op::OpTypePointer, {found->pointer, static_cast<u32>(spv::StorageClass::Uniform),
                                               found->array});
                }
                append(op, {found->pointer, found->variable, static_cast<u32>(spv::StorageClass::Uniform)});
                continue;
            }
        }
        if (in_functions) {
            if (guest_draw_index && op == Op::OpLoad && inst.size() == 4 && inst[1] == integer_type &&
                inst[3] == guest_draw_index) {
                append(Op::OpCopyObject, {inst[1], inst[2], zero});
                continue;
            }
            const bool access = (op == Op::OpAccessChain || op == Op::OpInBoundsAccessChain) &&
                                inst.size() >= 5 &&
                                std::ranges::find(uniforms, inst[3], &Uniform::variable) != uniforms.end();
            if (access) {
                const u32 draw_index = next_id++;
                append(Op::OpLoad, {integer_type, draw_index, selector});
                result.push_back(static_cast<u32>(inst[0] + (1u << 16)));
                result.insert(result.end(), inst.begin() + 1, inst.begin() + 4);
                result.push_back(draw_index);
                result.insert(result.end(), inst.begin() + 4, inst.end());
                changed_access = true;
                continue;
            }
            // This path handles only ordinary buffer access chains. Decline opaque uses of
            // the uniform pointer or the stock draw-index variable.
            const auto operands = inst.subspan(1);
            if ((guest_draw_index && std::ranges::find(operands, guest_draw_index) != operands.end()) ||
                std::ranges::any_of(uniforms, [&](const Uniform& u) {
                    return std::ranges::find(operands, u.variable) != operands.end();
                })) {
                return {};
            }
        }
        result.insert(result.end(), inst.begin(), inst.end());
    }
    if (!changed_access) {
        return {};
    }
    result[3] = next_id;
    return result;
}

} // namespace Vulkan::Nvn
