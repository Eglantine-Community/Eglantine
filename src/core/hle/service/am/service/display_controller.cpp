// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/result.h"
#include "core/hle/service/am/applet.h"
#include "core/hle/service/am/service/display_controller.h"
#include "core/hle/service/cmif_serialization.h"
#include "core/hle/service/vi/shared_buffer_manager.h"
#include "core/hle/service/xspe/am.h"

namespace Service::AM {

IDisplayController::IDisplayController(Core::System& system_, std::shared_ptr<Applet> applet_)
    : ServiceFramework{system_, "IDisplayController"}, applet(std::move(applet_)) {
    // clang-format off
    static const HandlerBinding functions[] = {
        {0, &IDisplayController::StubReplyZeroed},
        {1, &IDisplayController::StubReplyZeroed},
        {2, &IDisplayController::StubReplyZeroed},
        {3, &IDisplayController::StubReplyZeroed},
        {4, &IDisplayController::StubReplyZeroed},
        {5, D<&IDisplayController::GetLastForegroundCaptureImageEx>},
        {6, &IDisplayController::StubReplyZeroed},
        {7, D<&IDisplayController::GetCallerAppletCaptureImageEx>},
        {8, D<&IDisplayController::TakeScreenShotOfOwnLayer>},
        {9, &IDisplayController::StubReplyZeroed},
        {10, &IDisplayController::StubReplyEvent},
        {11, &IDisplayController::StubReplyZeroed},
        {12, &IDisplayController::StubReplyEvent},
        {13, &IDisplayController::StubReplyZeroed},
        {14, &IDisplayController::StubReplyEvent},
        {15, &IDisplayController::StubReplyZeroed},
        {16, &IDisplayController::StubReplyEvent},
        {17, &IDisplayController::StubReplyEvent},
        {18, &IDisplayController::StubReplyEvent},
        {19, &IDisplayController::StubReplyZeroed},
        {20, D<&IDisplayController::ClearCaptureBuffer>},
        {21, &IDisplayController::StubReplyZeroed},
        {22, D<&IDisplayController::AcquireLastApplicationCaptureSharedBuffer>},
        {23, D<&IDisplayController::ReleaseLastApplicationCaptureSharedBuffer>},
        {24, D<&IDisplayController::AcquireLastForegroundCaptureSharedBuffer>},
        {25, D<&IDisplayController::ReleaseLastForegroundCaptureSharedBuffer>},
        {26, D<&IDisplayController::AcquireCallerAppletCaptureSharedBuffer>},
        {27, D<&IDisplayController::ReleaseCallerAppletCaptureSharedBuffer>},
        {28, &IDisplayController::StubReplyZeroed},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::am::service::IDisplayController, functions);
}

IDisplayController::~IDisplayController() = default;

Result IDisplayController::GetLastForegroundCaptureImageEx(
    Out<bool> out_was_written, OutBuffer<BufferAttr_HipcMapAlias> out_image_data) {
    LOG_WARNING(Service_AM, "(STUBBED) called");
    *out_was_written = true;
    R_SUCCEED();
}

Result IDisplayController::GetCallerAppletCaptureImageEx(
    Out<bool> out_was_written, OutBuffer<BufferAttr_HipcMapAlias> out_image_data) {
    LOG_WARNING(Service_AM, "(STUBBED) called");
    *out_was_written = true;
    R_SUCCEED();
}

Result IDisplayController::TakeScreenShotOfOwnLayer(bool unknown0, s32 fbshare_layer_index) {
    LOG_WARNING(Service_AM, "(STUBBED) called");
    R_SUCCEED();
}

Result IDisplayController::ClearCaptureBuffer(bool unknown0, s32 fbshare_layer_index, u32 color) {
    LOG_DEBUG(Service_AM, "called, unknown0={} fbshare_layer_index={} color={:#x}", unknown0,
              fbshare_layer_index, color);
    R_RETURN(applet->display_layer_manager.ClearAppletCaptureBuffer(fbshare_layer_index, color));
}

Result IDisplayController::AcquireLastForegroundCaptureSharedBuffer(
    Out<bool> out_was_written, Out<s32> out_fbshare_layer_index) {
    LOG_DEBUG(Service_AM, "called");
    R_RETURN(applet->display_layer_manager.WriteAppletCaptureBuffer(
        out_was_written, out_fbshare_layer_index, VI::CaptureKind::LastForeground));
}

Result IDisplayController::ReleaseLastForegroundCaptureSharedBuffer() {
    LOG_WARNING(Service_AM, "(STUBBED) called");
    R_SUCCEED();
}

Result IDisplayController::AcquireCallerAppletCaptureSharedBuffer(
    Out<bool> out_was_written, Out<s32> out_fbshare_layer_index) {
    LOG_DEBUG(Service_AM, "called");
    R_RETURN(applet->display_layer_manager.WriteAppletCaptureBuffer(
        out_was_written, out_fbshare_layer_index, VI::CaptureKind::CallerApplet));
}

Result IDisplayController::ReleaseCallerAppletCaptureSharedBuffer() {
    LOG_WARNING(Service_AM, "(STUBBED) called");
    R_SUCCEED();
}

Result IDisplayController::AcquireLastApplicationCaptureSharedBuffer(
    Out<bool> out_was_written, Out<s32> out_fbshare_layer_index) {
    LOG_DEBUG(Service_AM, "called");
    R_RETURN(applet->display_layer_manager.WriteAppletCaptureBuffer(
        out_was_written, out_fbshare_layer_index, VI::CaptureKind::LastApplication));
}

Result IDisplayController::ReleaseLastApplicationCaptureSharedBuffer() {
    LOG_WARNING(Service_AM, "(STUBBED) called");
    R_SUCCEED();
}

}
