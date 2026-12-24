// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/service/psc/pm_module.h"
#include "core/hle/service/xspe/psc.h"

namespace Service::PSC {

IPmModule::~IPmModule() = default;

}

#include "core/hle/service/psc/pm_module_ctors.inc"
