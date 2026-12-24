// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/service/ns/application_version_interface.h"
#include "core/hle/service/xspe/ns.h"

namespace Service::NS {

IApplicationVersionInterface::IApplicationVersionInterface(Core::System& system_)
    : ServiceFramework{system_, "IApplicationVersionInterface"} {
    RegisterHandlers(Xspe::nn::ns::detail::IApplicationVersionInterface);
}

IApplicationVersionInterface::~IApplicationVersionInterface() = default;

}
