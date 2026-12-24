// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include <memory>

#include "common/logging.h"
#include "common/settings.h"
#include "core/hle/service/ipc_helpers.h"
#include "core/hle/service/nfc/nfc.h"
#include "core/hle/service/nfc/nfc_interface.h"
#include "core/hle/service/server_manager.h"
#include "core/hle/service/service.h"
#include "core/hle/service/xspe/eglantine.h"
#include "core/hle/service/xspe/nfc.h"

namespace Service::NFC {

class IUser final : public NfcInterface {
public:
    explicit IUser(Core::System& system_) : NfcInterface(system_, "NFC::IUser", BackendType::Nfc) {
        // clang-format off
        static const HandlerBinding functions[] = {
            {0, &NfcInterface::Initialize},
            {1, &NfcInterface::Finalize},
            {2, &NfcInterface::GetState},
            {3, &NfcInterface::IsNfcEnabled},
            {400, &NfcInterface::Initialize},
            {401, &NfcInterface::Finalize},
            {402, &NfcInterface::GetState},
            {403, &NfcInterface::IsNfcEnabled},
            {404, &NfcInterface::ListDevices},
            {405, &NfcInterface::GetDeviceState},
            {406, &NfcInterface::GetNpadId},
            {407, &NfcInterface::AttachAvailabilityChangeEvent},
            {408, &NfcInterface::StartDetection},
            {409, &NfcInterface::StopDetection},
            {410, &NfcInterface::GetTagInfo},
            {411, &NfcInterface::AttachActivateEvent},
            {412, &NfcInterface::AttachDeactivateEvent},
            {1000, &NfcInterface::ReadMifare},
            {1001, &NfcInterface::WriteMifare},
            {1300, &NfcInterface::SendCommandByPassThrough},
        };
        // clang-format on

        RegisterHandlers(Xspe::nn::nfc::detail::IUser, functions);
    }
};

class ISystem final : public NfcInterface {
public:
    explicit ISystem(Core::System& system_);
};

using MFInterface = NfcInterface;
class MFIUser final : public MFInterface {
public:
    explicit MFIUser(Core::System& system_);
};

class IAm final : public ServiceFramework<IAm> {
public:
    explicit IAm(Core::System& system_);
};

class NFC_AM final : public ServiceFramework<NFC_AM> {
public:
    explicit NFC_AM(Core::System& system_);

private:
    void CreateAmNfcInterface(HLERequestContext& ctx) {
        LOG_DEBUG(Service_NFC, "called");

        IPC::ResponseBuilder rb{ctx, 2, 0, 1};
        rb.Push(ResultSuccess);
        rb.PushIpcInterface<IAm>(ctx, system);
    }
};

class NFC_MF_U final : public ServiceFramework<NFC_MF_U> {
public:
    explicit NFC_MF_U(Core::System& system_);

private:
    void CreateUserNfcInterface(HLERequestContext& ctx) {
        LOG_DEBUG(Service_NFC, "called");

        IPC::ResponseBuilder rb{ctx, 2, 0, 1};
        rb.Push(ResultSuccess);
        rb.PushIpcInterface<MFIUser>(ctx, system);
    }
};

class NFC_U final : public ServiceFramework<NFC_U> {
public:
    explicit NFC_U(Core::System& system_);

private:
    void CreateUserNfcInterface(HLERequestContext& ctx) {
        LOG_DEBUG(Service_NFC, "called");

        IPC::ResponseBuilder rb{ctx, 2, 0, 1};
        rb.Push(ResultSuccess);
        rb.PushIpcInterface<IUser>(ctx, system);
    }
};

class NFC_SYS final : public ServiceFramework<NFC_SYS> {
public:
    explicit NFC_SYS(Core::System& system_);

private:
    void CreateSystemNfcInterface(HLERequestContext& ctx) {
        LOG_DEBUG(Service_NFC, "called");

        IPC::ResponseBuilder rb{ctx, 2, 0, 1};
        rb.Push(ResultSuccess);
        rb.PushIpcInterface<ISystem>(ctx, system);
    }
};

void LoopProcess(Core::System& system) {
    auto server_manager = std::make_unique<ServerManager>(system);

    server_manager->RegisterNamedService("nfc:am", std::make_shared<NFC_AM>(system));
    server_manager->RegisterNamedService("nfc:mf:u", std::make_shared<NFC_MF_U>(system));
    server_manager->RegisterNamedService("nfc:user", std::make_shared<NFC_U>(system));
    server_manager->RegisterNamedService("nfc:sys", std::make_shared<NFC_SYS>(system));

    ServerManager::RunServer(std::move(server_manager));
}

}

#include "core/hle/service/nfc/nfc_ctors.inc"
