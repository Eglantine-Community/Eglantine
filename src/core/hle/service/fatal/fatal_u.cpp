// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/service/fatal/fatal_u.h"
#include "core/hle/service/xspe/fatalsrv.h"

namespace Service::Fatal {

Fatal_U::Fatal_U(std::shared_ptr<Module> module_, Core::System& system_)
    : Interface(std::move(module_), system_, "fatal:u") {
    static const HandlerBinding functions[] = {
        {0, &Fatal_U::ThrowFatal},
        {1, &Fatal_U::ThrowFatalWithPolicy},
        {2, &Fatal_U::ThrowFatalWithCpuContext},
    };
    RegisterHandlers(Xspe::nn::fatalsrv::IService, functions);
}

Fatal_U::~Fatal_U() = default;

}
