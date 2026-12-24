// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <cstring>

#include "common/scratch_buffer.h"
#include "common/settings.h"
#include "video_core/host1x/codecs/h264.h"
#include "video_core/host1x/codecs/xspe_nvdec.h"
#include "video_core/host1x/host1x.h"
#include "video_core/memory_manager.h"

namespace Tegra::Decoders {

H264::H264(Host1x::Host1x& host1x_, const Host1x::NvdecCommon::NvdecRegisters& regs_, s32 id_)
    : Decoder{host1x_, id_, regs_}
{
    initialized = decode_api.Initialize(Host1x::NvdecCommon::VideoCodec::H264);
}

H264::~H264() = default;

std::tuple<u64, u64> H264::GetProgressiveOffsets() {
    auto pic_idx{current_context.h264_parameter_set.curr_pic_idx};
    auto luma{regs.surface_luma_offsets[pic_idx].Address() +
              current_context.h264_parameter_set.luma_frame_offset.Address()};
    auto chroma{regs.surface_chroma_offsets[pic_idx].Address() +
                current_context.h264_parameter_set.chroma_frame_offset.Address()};
    return {luma, chroma};
}

std::tuple<u64, u64, u64, u64> H264::GetInterlacedOffsets() {
    auto pic_idx{current_context.h264_parameter_set.curr_pic_idx};
    auto luma_top{regs.surface_luma_offsets[pic_idx].Address() +
                  current_context.h264_parameter_set.luma_top_offset.Address()};
    auto luma_bottom{regs.surface_luma_offsets[pic_idx].Address() +
                     current_context.h264_parameter_set.luma_bot_offset.Address()};
    auto chroma_top{regs.surface_chroma_offsets[pic_idx].Address() +
                    current_context.h264_parameter_set.chroma_top_offset.Address()};
    auto chroma_bottom{regs.surface_chroma_offsets[pic_idx].Address() +
                       current_context.h264_parameter_set.chroma_bot_offset.Address()};
    return {luma_top, luma_bottom, chroma_top, chroma_bottom};
}

bool H264::IsInterlaced() {
    return current_context.h264_parameter_set.luma_top_offset.Address() != 0 ||
           current_context.h264_parameter_set.luma_bot_offset.Address() != 0;
}

std::optional<std::span<const u8>> H264::ComposeFrame() {
    host1x.gmmu_manager.ReadBlock(regs.picture_info_offset.Address(), &current_context, sizeof(H264DecoderContext));
    const auto& params = current_context.h264_parameter_set;
    SetFrameDimensions(static_cast<s32>(params.pic_width_in_mbs) * 16,
                       static_cast<s32>(params.frame_height_in_mbs) * 16);

    static_assert(sizeof(current_context) <= sizeof(xspe_nvdec_pic));
    std::memcpy(xspe_nvdec_pic, &current_context, sizeof(current_context));
    const size_t header_size = xspe_nvdec_h264_parameter_sets();
    if (header_size == 0) {
        return std::nullopt;
    }
    const std::span<const u8> header{xspe_nvdec_header, header_size};
    const bool send_header = params.frame_number.Value() == 0 || !std::ranges::equal(header, last_header);
    if (send_header) {
        last_header.assign(header.begin(), header.end());
    }
    const size_t prefix_size = send_header ? header_size : 0;
    frame_scratch.resize_destructive(prefix_size + current_context.stream_len);
    std::memcpy(frame_scratch.data(), header.data(), prefix_size);
    host1x.gmmu_manager.ReadBlock(regs.frame_bitstream_offset.Address(), frame_scratch.data() + prefix_size, current_context.stream_len);
    return std::span<const u8>{frame_scratch};
}

}
