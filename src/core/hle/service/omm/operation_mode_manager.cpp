// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/service/omm/operation_mode_manager.h"
#include "core/hle/service/xspe/omm.h"

namespace Service::OMM {

IOperationModeManager::IOperationModeManager(Core::System& system_)
    : ServiceFramework{system_, "omm"} {
    RegisterHandlers(Xspe::nn::omm::detail::IOperationModeManager);
}

IOperationModeManager::~IOperationModeManager() = default;

}
