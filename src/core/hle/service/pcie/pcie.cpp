// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <memory>

#include "core/hle/service/pcie/pcie.h"
#include "core/hle/service/server_manager.h"
#include "core/hle/service/service.h"
#include "core/hle/service/xspe/pcie.h"
#include "frontend_common/firmware_manager.h"

namespace Service::PCIe {

class ISession final : public ServiceFramework<ISession> {
public:
    explicit ISession(Core::System& system_) : ServiceFramework{system_, "ISession"} {
        RegisterHandlers(Xspe::nn::pcie::detail::ISession);
    }
};

class PCIE final : public ServiceFramework<PCIE> {
public:
    explicit PCIE(Core::System& system_) : ServiceFramework{system_, "pcie"} {
        RegisterHandlers(Xspe::nn::pcie::detail::IManager);
    }
};

class PCIE_LOG final : public ServiceFramework<PCIE_LOG> {
public:
    explicit PCIE_LOG(Core::System& system_) : ServiceFramework{system_, "pcie:log"} {
        RegisterHandlers(Xspe::nn::pcie::detail::ILoggedStateManager);
    }
};

void LoopProcess(Core::System& system) {
    auto server_manager = std::make_unique<ServerManager>(system);

    server_manager->RegisterNamedService("pcie", std::make_shared<PCIE>(system));
    if (FirmwareManager::GetFirmwareVersion(system).first.major >= 6) {
        server_manager->RegisterNamedService("pcie:log", std::make_shared<PCIE_LOG>(system));
    }
    ServerManager::RunServer(std::move(server_manager));
}

}
