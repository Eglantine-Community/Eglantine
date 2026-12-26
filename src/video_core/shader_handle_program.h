// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <algorithm>
#include <array>
#include <cstdlib>
#include <cstring>
#include <type_traits>
#include <vector>

#include "common/common_types.h"
#include "shader_recompiler/shader_info.h"
#include "video_core/memory_manager.h"

namespace VideoCommon {

struct CbufBinding {
    GPUVAddr address{};
    u32 size{};
    const u8* inline_data{};
};

template <typename T, typename CbufAddress, typename ReadMem>
T ReadCbufValue(CbufAddress&& cbuf_address, u32 index, u32 offset, ReadMem&& read_mem) {
    const auto binding{cbuf_address(index)};
    if constexpr (std::is_same_v<std::decay_t<decltype(binding)>, CbufBinding>) {
        if (offset > binding.size || binding.size - offset < sizeof(T)) {
            return T{};
        }
        if (binding.inline_data != nullptr) {
            T value{};
            std::memcpy(&value, binding.inline_data + offset, sizeof(T));
            return value;
        }
        if (binding.address == 0) {
            return T{};
        }
        return read_mem(binding.address + offset);
    } else {
        return binding != 0 ? read_mem(binding + offset) : T{};
    }
}

template <typename Memory, typename CbufAddress>
GPUVAddr StorageBufferBase(const Shader::Info& info, u32 binding, Memory& gpu_memory,
                           CbufAddress& cbuf_address, u64 storage_alignment) {
    if (binding >= info.storage_buffers_descriptors.size()) {
        return 0;
    }
    const auto& descriptor{info.storage_buffers_descriptors[binding]};
    GPUVAddr base{ReadCbufValue<u64>(
        cbuf_address, descriptor.cbuf_index, descriptor.cbuf_offset,
        [&](GPUVAddr addr) { return gpu_memory.template Read<u64>(addr); })};
    if (descriptor.is_bindless_cbuf) {
        base = (base & 0x00001fffffffffffULL) << 4;
    }
    if (base == 0) {
        return 0;
    }
    if (descriptor.indirect_offset != ~0U) {
        base = gpu_memory.template Read<u64>(base + descriptor.indirect_offset);
    }
    return base & ~(GPUVAddr{(std::max)(storage_alignment, u64{1})} - 1);
}

template <typename Memory, typename CbufAddress>
u32 EvaluateTextureHandle(const Shader::Info& info, u32 program, Memory& gpu_memory,
                          CbufAddress&& cbuf_address, u64 storage_alignment, u32 element = 0) {
    return Shader::EvaluateHandleProgram(
               info.handle_programs[program],
               [&](u32 index, u32 offset) -> u32 {
                   return ReadCbufValue<u32>(
                       cbuf_address, index, offset,
                       [&](GPUVAddr addr) { return gpu_memory.template Read<u32>(addr); });
               },
               [&](u32 binding, u32 offset) -> u32 {
                   const GPUVAddr base{StorageBufferBase(info, binding, gpu_memory, cbuf_address,
                                                         storage_alignment)};
                   return base != 0 ? gpu_memory.template Read<u32>(base + offset) : 0U;
               },
               element)
        .value_or(0U);
}

template <typename Memory, typename CbufAddress, typename Output>
void EvaluateTextureHandles(const Shader::Info& info, u32 program, Memory& gpu_memory,
                            CbufAddress&& cbuf_address, u64 storage_alignment, u32 count,
                            Output&& output) {
    struct CbufWord {
        u32 index;
        u32 offset;
        u32 value;
    };
    std::array<CbufWord, 16> words;
    size_t num_words{};
    std::array<GPUVAddr, Shader::Info::MAX_SSBOS> bases{};
    u64 known_bases{};
    const auto read_cbuf = [&](u32 index, u32 offset) -> u32 {
        for (size_t word = 0; word < num_words; ++word) {
            if (words[word].index == index && words[word].offset == offset) {
                return words[word].value;
            }
        }
        const u32 value{ReadCbufValue<u32>(
            cbuf_address, index, offset,
            [&](GPUVAddr addr) { return gpu_memory.template Read<u32>(addr); })};
        if (num_words < words.size()) {
            words[num_words++] = {index, offset, value};
        }
        return value;
    };
    const auto read_storage = [&](u32 binding, u32 offset) -> u32 {
        if (binding >= bases.size()) {
            return 0U;
        }
        if ((known_bases & (u64{1} << binding)) == 0) {
            bases[binding] =
                StorageBufferBase(info, binding, gpu_memory, cbuf_address, storage_alignment);
            known_bases |= u64{1} << binding;
        }
        return bases[binding] != 0 ? gpu_memory.template Read<u32>(bases[binding] + offset) : 0U;
    };
    for (u32 element = 0; element < count; ++element) {
        output(element, Shader::EvaluateHandleProgram(info.handle_programs[program], read_cbuf,
                                                      read_storage, element)
                            .value_or(0U));
    }
}

class TextureHandleCache {
public:
    static bool Enabled() {
        static constexpr bool enabled = true;
        return enabled;
    }

    template <typename Memory, typename CbufAddress>
    u32 Evaluate(const Shader::Info& info, u32 program, Memory& memory,
                 CbufAddress&& cbuf_address, u64 storage_alignment, u32 element = 0) {
        if (!Enabled()) {
            return EvaluateTextureHandle(info, program, memory, cbuf_address, storage_alignment,
                                         element);
        }
        bool unchanged = valid && last_info == &info && last_program == program &&
                         last_alignment == storage_alignment && last_element == element;
        if (unchanged) {
            for (const auto& input : cbuf_inputs) {
                const auto current = cbuf_address(input.index);
                if constexpr (std::is_same_v<std::decay_t<decltype(current)>, CbufBinding>) {
                    if (current.inline_data != nullptr || current.address != input.address) {
                        unchanged = false;
                        break;
                    }
                } else {
                    if (current != input.address) {
                        unchanged = false;
                        break;
                    }
                }
            }
        }
        if (unchanged) {
            for (const auto& input : memory_inputs) {
                const u64 value = input.size == sizeof(u32)
                                      ? memory.template Read<u32>(input.address)
                                      : memory.template Read<u64>(input.address);
                if (value != input.value) {
                    unchanged = false;
                    break;
                }
            }
        }
        if (unchanged) {
            return result;
        }
        valid = false;
        cbuf_inputs.clear();
        memory_inputs.clear();
        bool uses_inline = false;
        RecordingMemory<Memory> recording{memory, memory_inputs};
        result = EvaluateTextureHandle(
            info, program, recording,
            [&](u32 index) {
                const auto binding = cbuf_address(index);
                if constexpr (std::is_same_v<std::decay_t<decltype(binding)>, CbufBinding>) {
                    if (binding.inline_data != nullptr) {
                        uses_inline = true;
                    } else {
                        cbuf_inputs.push_back({index, binding.address});
                    }
                    return binding;
                } else {
                    cbuf_inputs.push_back({index, binding});
                    return binding;
                }
            },
            storage_alignment, element);
        last_info = &info;
        last_program = program;
        last_alignment = storage_alignment;
        last_element = element;
        valid = !uses_inline;
        return result;
    }

private:
    struct CbufInput {
        u32 index;
        GPUVAddr address;
    };
    struct MemoryInput {
        GPUVAddr address;
        u64 value;
        size_t size;
    };
    template <typename Memory>
    struct RecordingMemory {
        Memory& memory;
        std::vector<MemoryInput>& inputs;

        template <typename T>
        T Read(GPUVAddr address) const {
            const T value = memory.template Read<T>(address);
            inputs.push_back({address, value, sizeof(T)});
            return value;
        }
    };
    std::vector<CbufInput> cbuf_inputs;
    std::vector<MemoryInput> memory_inputs;
    const Shader::Info* last_info{};
    u64 last_alignment{};
    u32 last_program{};
    u32 last_element{};
    u32 result{};
    bool valid{};
};

}
