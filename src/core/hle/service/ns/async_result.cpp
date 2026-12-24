// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#include "core/hle/service/cmif_serialization.h"
#include "core/hle/service/ns/async_result.h"
#include "core/hle/service/xspe/nim.h"

#include <cstring>

namespace Service::NS {

IAsyncResult::IAsyncResult(Core::System& system_, Service::Event* event_)
    : ServiceFramework{system_, "nn::ns::detail::IAsyncResult"}, event{event_} {
    // clang-format off
    static const HandlerBinding functions[] = {
        {1, D<&IAsyncResult::Cancel>},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::nim::detail::IAsyncResult, functions);
}

IAsyncResult::~IAsyncResult() = default;

Result IAsyncResult::Cancel() {
    LOG_DEBUG(Service_NS, "called");
    if (event != nullptr) {
        event->Signal(system.Kernel());
    }

    R_SUCCEED();
}

}
