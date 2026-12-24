// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "common/logging.h"
#include "core/hle/service/ipc_helpers.h"
#include "core/hle/service/nfp/nfp.h"
#include "core/hle/service/nfp/nfp_interface.h"
#include "core/hle/service/server_manager.h"
#include "core/hle/service/xspe/nfp.h"

namespace Service::NFP {

class IUser final : public Interface {
public:
    explicit IUser(Core::System& system_) : Interface(system_, "NFP:IUser") {
        // clang-format off
        static const HandlerBindingTyped<IUser> functions[] = {
            {0, &IUser::Initialize},
            {1, &IUser::Finalize},
            {2, &IUser::ListDevices},
            {3, &IUser::StartDetection},
            {4, &IUser::StopDetection},
            {5, &IUser::Mount},
            {6, &IUser::Unmount},
            {7, &IUser::OpenApplicationArea},
            {8, &IUser::GetApplicationArea},
            {9, &IUser::SetApplicationArea},
            {10, &IUser::Flush},
            {11, &IUser::Restore},
            {12, &IUser::CreateApplicationArea},
            {13, &IUser::GetTagInfo},
            {14, &IUser::GetRegisterInfo},
            {15, &IUser::GetCommonInfo},
            {16, &IUser::GetModelInfo},
            {17, &IUser::AttachActivateEvent},
            {18, &IUser::AttachDeactivateEvent},
            {19, &IUser::GetState},
            {20, &IUser::GetDeviceState},
            {21, &IUser::GetNpadId},
            {22, &IUser::GetApplicationAreaSize},
            {23, &IUser::AttachAvailabilityChangeEvent},
            {24, &IUser::RecreateApplicationArea},
            {25, &IUser::StartDetection},
        };
        // clang-format on

        RegisterHandlers(Xspe::nn::nfp::detail::IUser, functions);
    }
};

class ISystem final : public Interface {
public:
    explicit ISystem(Core::System& system_) : Interface(system_, "NFP:ISystem") {
        // clang-format off
        static const HandlerBindingTyped<ISystem> functions[] = {
            {0, &ISystem::InitializeSystem},
            {1, &ISystem::FinalizeSystem},
            {2, &ISystem::ListDevices},
            {3, &ISystem::StartDetection},
            {4, &ISystem::StopDetection},
            {5, &ISystem::Mount},
            {6, &ISystem::Unmount},
            {10, &ISystem::Flush},
            {11, &ISystem::Restore},
            {12, &ISystem::CreateApplicationArea},
            {13, &ISystem::GetTagInfo},
            {14, &ISystem::GetRegisterInfo},
            {15, &ISystem::GetCommonInfo},
            {16, &ISystem::GetModelInfo},
            {17, &ISystem::AttachActivateEvent},
            {18, &ISystem::AttachDeactivateEvent},
            {19, &ISystem::GetState},
            {20, &ISystem::GetDeviceState},
            {21, &ISystem::GetNpadId},
            {23, &ISystem::AttachAvailabilityChangeEvent},
            {25, &ISystem::StartDetection},
            {100, &ISystem::Format},
            {101, &ISystem::GetAdminInfo},
            {102, &ISystem::GetRegisterInfoPrivate},
            {103, &ISystem::SetRegisterInfoPrivate},
            {104, &ISystem::DeleteRegisterInfo},
            {105, &ISystem::DeleteApplicationArea},
            {106, &ISystem::ExistsApplicationArea},
        };
        // clang-format on

        RegisterHandlers(Xspe::nn::nfp::detail::ISystem, functions);
    }
};

class IDebug final : public Interface {
public:
    explicit IDebug(Core::System& system_) : Interface(system_, "NFP:IDebug") {
        // clang-format off
        static const HandlerBindingTyped<IDebug> functions[] = {
            {0, &IDebug::InitializeDebug},
            {1, &IDebug::FinalizeDebug},
            {2, &IDebug::ListDevices},
            {3, &IDebug::StartDetection},
            {4, &IDebug::StopDetection},
            {5, &IDebug::Mount},
            {6, &IDebug::Unmount},
            {7, &IDebug::OpenApplicationArea},
            {8, &IDebug::GetApplicationArea},
            {9, &IDebug::SetApplicationArea},
            {10, &IDebug::Flush},
            {11, &IDebug::Restore},
            {12, &IDebug::CreateApplicationArea},
            {13, &IDebug::GetTagInfo},
            {14, &IDebug::GetRegisterInfo},
            {15, &IDebug::GetCommonInfo},
            {16, &IDebug::GetModelInfo},
            {17, &IDebug::AttachActivateEvent},
            {18, &IDebug::AttachDeactivateEvent},
            {19, &IDebug::GetState},
            {20, &IDebug::GetDeviceState},
            {21, &IDebug::GetNpadId},
            {22, &IDebug::GetApplicationAreaSize},
            {23, &IDebug::AttachAvailabilityChangeEvent},
            {24, &IDebug::RecreateApplicationArea},
            {25, &IDebug::StartDetection},
            {100, &IDebug::Format},
            {101, &IDebug::GetAdminInfo},
            {102, &IDebug::GetRegisterInfoPrivate},
            {103, &IDebug::SetRegisterInfoPrivate},
            {104, &IDebug::DeleteRegisterInfo},
            {105, &IDebug::DeleteApplicationArea},
            {106, &IDebug::ExistsApplicationArea},
            {200, &IDebug::GetAll},
            {201, &IDebug::SetAll},
            {202, &IDebug::FlushDebug},
            {203, &IDebug::BreakTag},
            {204, &IDebug::ReadBackupData},
            {205, &IDebug::WriteBackupData},
            {206, &IDebug::WriteNtf},
        };
        // clang-format on

        RegisterHandlers(Xspe::nn::nfp::detail::IDebug, functions);
    }
};

class IUserManager final : public ServiceFramework<IUserManager> {
public:
    explicit IUserManager(Core::System& system_) : ServiceFramework{system_, "nfp:user"} {
        // clang-format off
        static const HandlerBinding functions[] = {
            {0, &IUserManager::CreateUserInterface},
        };
        // clang-format on

        RegisterHandlers(Xspe::nn::nfp::detail::IUserManager, functions);
    }

private:
    void CreateUserInterface(HLERequestContext& ctx) {
        LOG_DEBUG(Service_NFP, "called");

        IPC::ResponseBuilder rb{ctx, 2, 0, 1};
        rb.Push(ResultSuccess);
        rb.PushIpcInterface<IUser>(ctx, system);
    }
};

class ISystemManager final : public ServiceFramework<ISystemManager> {
public:
    explicit ISystemManager(Core::System& system_) : ServiceFramework{system_, "nfp:sys"} {
        // clang-format off
        static const HandlerBinding functions[] = {
            {0, &ISystemManager::CreateSystemInterface},
        };
        // clang-format on

        RegisterHandlers(Xspe::nn::nfp::detail::ISystemManager, functions);
    }

private:
    void CreateSystemInterface(HLERequestContext& ctx) {
        LOG_DEBUG(Service_NFP, "called");

        IPC::ResponseBuilder rb{ctx, 2, 0, 1};
        rb.Push(ResultSuccess);
        rb.PushIpcInterface<ISystem>(ctx, system);
    }
};

class IDebugManager final : public ServiceFramework<IDebugManager> {
public:
    explicit IDebugManager(Core::System& system_) : ServiceFramework{system_, "nfp:dbg"} {
        // clang-format off
        static const HandlerBinding functions[] = {
            {0, &IDebugManager::CreateDebugInterface},
        };
        // clang-format on

        RegisterHandlers(Xspe::nn::nfp::detail::IDebugManager, functions);
    }

private:
    void CreateDebugInterface(HLERequestContext& ctx) {
        LOG_DEBUG(Service_NFP, "called");

        IPC::ResponseBuilder rb{ctx, 2, 0, 1};
        rb.Push(ResultSuccess);
        rb.PushIpcInterface<IDebug>(ctx, system);
    }
};

void LoopProcess(Core::System& system) {
    auto server_manager = std::make_unique<ServerManager>(system);

    server_manager->RegisterNamedService("nfp:user", std::make_shared<IUserManager>(system));
    server_manager->RegisterNamedService("nfp:sys", std::make_shared<ISystemManager>(system));
    server_manager->RegisterNamedService("nfp:dbg", std::make_shared<IDebugManager>(system));
    ServerManager::RunServer(std::move(server_manager));
}

}
