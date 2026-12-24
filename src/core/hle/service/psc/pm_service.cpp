// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/service/cmif_serialization.h"
#include "core/hle/service/psc/pm_module.h"
#include "core/hle/service/psc/pm_service.h"
#include "core/hle/service/xspe/psc.h"

namespace Service::PSC {

IPmService::~IPmService() = default;

Result IPmService::GetPmModule(Out<SharedPointer<IPmModule>> out_module) {
    LOG_DEBUG(Service_PSC, "called");
    *out_module = std::make_shared<IPmModule>(system);
    R_SUCCEED();
}

}

#include "core/hle/service/psc/pm_service_ctors.inc"
