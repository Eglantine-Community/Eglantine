// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later


#pragma once

#include <algorithm>
#include <array>
#include <optional>
#include <span>

#include "common/common_types.h"
#include "shader_recompiler/shader_info.h"
#include "video_core/nvn/shader/nvn_driver_layout.h"

namespace VideoCommon::Nvn {

[[nodiscard]] constexpr u32 GuestSamplerWord(u32 word, u32 base) noexcept {
    const u32 id = word >> 20;
    if (id == 0) {
        return word;
    }
    return id > base ? SeparateSamplerWord(id - base) : 0;
}

[[nodiscard]] inline std::optional<u32> FixedComputeSamplerHandle(
    std::span<const u32> code, const ComputeHandleTables& tables,
    std::span<const u64> separate_textures, u32 sampler_base) {
    using Op = Shader::HandleOp;
    if (code.size() != 6 || code[0] != static_cast<u32>(Op::Cbuf) || code[1] != DriverBank ||
        code[3] != static_cast<u32>(Op::Immediate) || code[5] != static_cast<u32>(Op::Or) ||
        code[4] == 0 || TextureIdOf(code[4]) != 0 || code[2] < tables.separate_texture_offset) {
        return std::nullopt;
    }
    const u32 delta = code[2] - tables.separate_texture_offset;
    const u32 slot = delta / HandleStride;
    if (delta % HandleStride != 0 || slot >= tables.separate_texture_count ||
        slot >= separate_textures.size()) {
        return std::nullopt;
    }
    const u32 word = static_cast<u32>(separate_textures[slot]);
    if (SamplerIdOf(word) != 0 || sampler_base > 0xfffU - SamplerIdOf(code[4])) {
        return word;
    }
    return word | static_cast<u32>(RebaseHandleWord(code[4], HandleWordKind::SeparateSampler,
                                                  0, sampler_base));
}

struct HandleProgramBuffer {
    u64 address{};
    u64 size{};
};

[[nodiscard]] constexpr std::array<u32, 4> StorageTableEntry(u64 address, u64 size) {
    return {static_cast<u32>(address), static_cast<u32>(address >> 32),
            static_cast<u32>((std::min<u64>)(size, 0xFFFFFFFFull)), 0};
}

template <typename Bindings>
[[nodiscard]] u32 ReadStorageTableWord(ShaderStage stage, const Bindings& storage, u32 offset) {
    const u32 base = StorageBufferBase(stage);
    if (offset < base || offset % sizeof(u32) != 0) {
        return 0;
    }
    const u32 slot = (offset - base) / StorageBufferStride;
    if (slot >= StorageBufferSlots || slot >= storage.size()) {
        return 0;
    }
    const auto& binding = storage[slot];
    const auto entry = StorageTableEntry(binding.address, binding.size);
    return entry[((offset - base) % StorageBufferStride) / sizeof(u32)];
}

template <typename ReadUniform, typename Storage, typename ReadMemory>
[[nodiscard]] std::optional<u32> EvaluateHandleProgram(std::span<const u32> code,
                                                       u64 storage_alignment,
                                                       ReadUniform&& read_uniform, Storage&& storage,
                                                       ReadMemory&& read_memory,
                                                       u32 element = 0) {
    const u64 alignment = (std::max)(storage_alignment, u64{1});
    return Shader::EvaluateHandleProgram(
        code,
        [&](u32 bank, u32 offset) -> u32 { return read_uniform(bank, offset); },
        [&](u32 index, u32 offset) -> u32 {
            const HandleProgramBuffer buffer = storage(index);
            if (buffer.address == 0) {
                return 0;
            }
            const u64 base = buffer.address & ~(alignment - 1);
            const u64 end = buffer.address - base + buffer.size;
            if (u64{offset} + sizeof(u32) > end) {
                return 0;
            }
            return read_memory(base + offset).value_or(0);
        },
        element, [&](u64 address) -> std::optional<u32> {
            if (address == 0 || address > ~u64{0} - (sizeof(u32) - 1)) {
                return std::nullopt;
            }
            return read_memory(address);
        });
}

}
