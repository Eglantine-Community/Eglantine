// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-FileCopyrightText: Copyright 2022 yuzu Emulator Project
// SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later AND GPL-3.0-or-later

#include "common/logging.h"
#include "core/core.h"
#include "core/hle/kernel/k_code_memory.h"
#include "core/hle/kernel/k_process.h"
#include "core/hle/result.h"
#include "core/hle/service/cmif_serialization.h"
#include "core/hle/service/jit.h"
#include "core/hle/service/server_manager.h"
#include "core/hle/service/xspe/jitsrv.h"

namespace Service::JIT {

class JITU final : public ServiceFramework<JITU> {
public:
    explicit JITU(Core::System& system_);

private:
    Result CreateJitEnvironment(u64 rx_size, u64 ro_size, InCopyHandle<Kernel::KProcess>,
                                InCopyHandle<Kernel::KCodeMemory>,
                                InCopyHandle<Kernel::KCodeMemory>) {
        LOG_ERROR(Service_JIT, "JIT plugins are not supported, rx_size={:#x}, ro_size={:#x}",
                  rx_size, ro_size);
        R_THROW(ResultUnknown);
    }
};

void LoopProcess(Core::System& system) {
    auto server_manager = std::make_unique<ServerManager>(system);

    server_manager->RegisterNamedService("jit:u", std::make_shared<JITU>(system));
    ServerManager::RunServer(std::move(server_manager));
}

}

#include "core/hle/service/jit_ctors.inc"
