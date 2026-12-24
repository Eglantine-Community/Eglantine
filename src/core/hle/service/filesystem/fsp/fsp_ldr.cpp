// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/service/filesystem/fsp/fsp_ldr.h"
#include "core/hle/service/xspe/fssrv.h"

namespace Service::FileSystem {

FSP_LDR::FSP_LDR(Core::System& system_) : ServiceFramework{system_, "fsp:ldr"} {
    RegisterHandlers(Xspe::nn::fssrv::sf::IFileSystemProxyForLoader);
}

FSP_LDR::~FSP_LDR() = default;

}
