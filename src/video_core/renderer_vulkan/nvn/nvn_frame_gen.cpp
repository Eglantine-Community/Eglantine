// SPDX-FileCopyrightText: Copyright 2026 Vortex727 (FUKKO)
// SPDX-License-Identifier: GPL-3.0-or-later

#include "common/logging.h"
#include "common/settings.h"
#include "video_core/renderer_vulkan/nvn/nvn_frame_gen.h"
#ifdef HAS_LSFG
#include "video_core/renderer_vulkan/present/frame_gen.h"
#include "video_core/renderer_vulkan/present/pass_recorder.h"
#include "video_core/renderer_vulkan/vk_present_manager.h"
#endif

namespace Vulkan::Nvn {

PresentFrameGen::PresentFrameGen() = default;

PresentFrameGen::~PresentFrameGen() = default;

void PresentFrameGen::Attach(MemoryAllocator& replay_allocator, PassRecorder& recorder_) {
#ifdef HAS_LSFG
    recorder = &recorder_;
    frame_gen = std::make_unique<FrameGen>(replay_allocator, recorder_);
#else
    static_cast<void>(replay_allocator);
    static_cast<void>(recorder_);
#endif
}

size_t PresentFrameGen::Process(const Device& device, Frame& frame, VkFormat swapchain_format,
                                VkExtent2D guest_extent, bool present_thread,
                                const PresentRecording& recording, size_t max_extra_frames) {
    static_cast<void>(present_thread);
    const Settings::FrameGenType type = Settings::values.frame_gen_type.GetValue();
    const PresentFrameGenAction action =
        ClassifyPresentFrameGen(Settings::values.frame_gen.GetValue(), type);
    if (action == PresentFrameGenAction::NotApplied && not_applied_warning.ShouldWarn(type)) {
        LOG_WARNING(Render_Vulkan,
                    "[nvn] frame generation ({}) is not available on VTX-HLE; the frames are "
                    "presented as they are",
                    FrameGenTypeName(type));
    }
#ifdef HAS_LSFG
    if (!frame_gen) {
        return 0;
    }
    if (recorder != nullptr) {
        recorder->Bind(recording.cmdbuf, recording.seq, recording.keepalive);
    }
    static_cast<void>(frame_gen->WantedGenerations(max_extra_frames));
    frame_gen->Process(device, &frame, swapchain_format, guest_extent);
    return frame_gen->GeneratedFrameCount();
#else
    static_cast<void>(device);
    static_cast<void>(frame);
    static_cast<void>(swapchain_format);
    static_cast<void>(guest_extent);
    static_cast<void>(recording);
    static_cast<void>(max_extra_frames);
    return 0;
#endif
}

void PresentFrameGen::GenerateInto(const Device& device, Frame& destination, size_t generation) {
#ifdef HAS_LSFG
    if (!frame_gen || !destination.image) {
        return;
    }
    frame_gen->GenerateInto(device, &destination, generation);
#else
    static_cast<void>(device);
    static_cast<void>(destination);
    static_cast<void>(generation);
#endif
}

}
