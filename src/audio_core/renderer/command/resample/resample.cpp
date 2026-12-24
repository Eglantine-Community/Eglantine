// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2022 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <algorithm>
#include <iterator>

#include "audio_core/renderer/command/resample/resample.h"
#include "audio_core/renderer/dsp/xspe_dsp.h"
#include "common/assert.h"

namespace AudioCore::Renderer {

void Resample(std::span<s32> output, std::span<const s16> input,
              const Common::FixedPoint<49, 15>& sample_rate_ratio,
              Common::FixedPoint<49, 15>& fraction, const u32 samples_to_write,
              const SrcQuality src_quality) {
    constexpr s64 MaxTaps{8};
    const s64 ratio{sample_rate_ratio.to_raw()};
    const s64 consumed{(fraction.to_raw() + samples_to_write * ratio) >> 15};
    ASSERT(samples_to_write <= std::size(xspe_audio_output));
    ASSERT(consumed + MaxTaps <= static_cast<s64>(std::size(xspe_audio_samples)));

    const auto input_count{(std::min)(static_cast<size_t>(consumed + MaxTaps), input.size())};
    std::copy_n(input.data(), input_count, xspe_audio_samples);
    std::fill_n(xspe_audio_samples + input_count, consumed + MaxTaps - input_count, s16{0});

    const u32 quality{src_quality == SrcQuality::Low    ? 2U
                      : src_quality == SrcQuality::High ? 1U
                                                        : 0U};
    xspe_audio_fraction[0] = fraction.to_raw();
    xspe_audio_resample(ratio, samples_to_write, quality);
    fraction = Common::FixedPoint<49, 15>::from_base(xspe_audio_fraction[0]);

    for (u32 i = 0; i < samples_to_write; i++) {
        output[i] = static_cast<s32>(xspe_audio_output[i]);
    }
}

}
