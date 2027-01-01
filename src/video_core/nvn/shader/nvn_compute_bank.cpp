// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#include "video_core/nvn/shader/nvn_compute_bank.h"

#include <algorithm>
#include <cstring>

#include "common/alignment.h"

namespace VideoCommon::Nvn {

namespace {

struct BufferEntry {
    u64 address;
    u32 size;
    u32 pad;
};
static_assert(sizeof(BufferEntry) == StorageBufferStride);

}

u32 ComputeBankSize(const ComputeDriverLayout& layout) noexcept {
    u32 size = layout.end_offset;
    for (u32 table = 0; table < PushConstantTables; ++table) {
        size = (std::max)(size, layout.PushConstantTableOffset(table) +
                                    layout.push_constant_words[table] * 4);
    }
    return size;
}

void FillComputeDriverBank(const ComputeDriverLayout& layout, const ComputeBankInputs& inputs,
                           std::span<u8> bank) {
    std::memset(bank.data(), 0, bank.size());

    if (bank.size() >= 4 * sizeof(u32)) {
        const u32 header[4] = {layout.declared_total != 0 ? layout.declared_total : layout.end_offset,
                               inputs.group_counts[0], inputs.group_counts[1],
                               inputs.group_counts[2]};
        std::memcpy(bank.data(), header, sizeof(header));
    }

    u32 table_offset = layout.push_constant_offset;
    for (u32 table = 0; table < PushConstantTables; ++table) {
        const size_t words = layout.push_constant_words[table];
        const size_t source = size_t{table} * PushConstantTableSize;
        if (words != 0 && source < inputs.push_constants.size()) {
            const size_t bytes =
                (std::min)({inputs.push_constants.size() - source, size_t{PushConstantTableSize},
                            words * sizeof(u32)});
            if (table_offset + bytes <= bank.size()) {
                std::memcpy(bank.data() + table_offset, inputs.push_constants.data() + source,
                            bytes);
            }
        }
        table_offset = Common::AlignUp(table_offset + static_cast<u32>(words * sizeof(u32)),
                                       ComputeEntryTableAlign);
    }

    const auto fill_buffers = [&](u32 offset, u32 count, std::span<const BufferRange> ranges) {
        for (u32 slot = 0; slot < count && slot < ranges.size(); ++slot) {
            const BufferEntry entry{ranges[slot].address,
                                    static_cast<u32>((std::min<u64>)(ranges[slot].size, ~0U)), 0};
            const size_t position = offset + size_t{slot} * StorageBufferStride;
            if (position + sizeof(entry) <= bank.size()) {
                std::memcpy(bank.data() + position, &entry, sizeof(entry));
            }
        }
    };
    fill_buffers(layout.uniform_offset, layout.uniform_count, inputs.uniform_buffers);
    fill_buffers(layout.storage_offset, layout.storage_count, inputs.storage_buffers);

    const auto fill_handles = [&](u32 offset, u32 count, std::span<const u64> handles) {
        for (u32 slot = 0; slot < count && slot < handles.size(); ++slot) {
            const size_t position = offset + size_t{slot} * HandleStride;
            const u32 word = static_cast<u32>(handles[slot]);
            if (position + sizeof(u32) <= bank.size()) {
                std::memcpy(bank.data() + position, &word, sizeof(word));
            }
        }
    };
    fill_handles(layout.texture_offset, layout.texture_count, inputs.textures);
    fill_handles(layout.separate_texture_offset, layout.separate_texture_count,
                 inputs.separate_textures);
    fill_handles(layout.separate_sampler_offset, layout.separate_sampler_count,
                 inputs.separate_samplers);
    fill_handles(layout.image_offset, layout.image_count, inputs.images);

    const size_t structures =
        (std::min<size_t>)(layout.acceleration_count, inputs.acceleration_structures.size());
    if (structures != 0 &&
        layout.acceleration_offset + structures * sizeof(u64) <= bank.size()) {
        std::memcpy(bank.data() + layout.acceleration_offset,
                    inputs.acceleration_structures.data(), structures * sizeof(u64));
    }
}

std::vector<u8> BuildComputeDriverBank(const ComputeDriverLayout& layout,
                                       const ComputeBankInputs& inputs) {
    std::vector<u8> bank(ComputeBankSize(layout), 0);
    FillComputeDriverBank(layout, inputs, bank);
    return bank;
}

}
