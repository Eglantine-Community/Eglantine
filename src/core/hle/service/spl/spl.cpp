// SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

// SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
// SPDX-License-Identifier: GPL-2.0-or-later

#include "core/hle/service/spl/spl.h"
#include "core/hle/service/xspe/spl.h"

namespace Service::SPL {

SPL::SPL(Core::System& system_, std::shared_ptr<Module> module_)
    : Interface(system_, std::move(module_), "spl:") {
    // clang-format off
    static const HandlerBinding functions[] = {
        {0, &SPL::GetConfig},
        {1, &SPL::ModularExponentiate},
        {5, &SPL::SetConfig},
        {7, &SPL::GenerateRandomBytes},
        {11, &SPL::IsDevelopment},
        {24, &SPL::SetBootReason},
        {25, &SPL::GetBootReason},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::spl::detail::IGeneralInterface, functions);
}

SPL::~SPL() = default;

SPL_MIG::SPL_MIG(Core::System& system_, std::shared_ptr<Module> module_)
    : Interface(system_, std::move(module_), "spl:mig") {
    // clang-format off
    static const HandlerBinding functions[] = {
        {0, &SPL::GetConfig},
        {1, &SPL::ModularExponentiate},
        {2, &SPL::GenerateAesKek},
        {4, &SPL::GenerateAesKey},
        {5, &SPL::SetConfig},
        {7, &SPL::GenerateRandomBytes},
        {11, &SPL::IsDevelopment},
        {24, &SPL::SetBootReason},
        {25, &SPL::GetBootReason},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::spl::detail::ICryptoInterface, functions);
}

SPL_MIG::~SPL_MIG() = default;

SPL_FS::SPL_FS(Core::System& system_, std::shared_ptr<Module> module_)
    : Interface(system_, std::move(module_), "spl:fs") {
    // clang-format off
    static const HandlerBinding functions[] = {
        {0, &SPL::GetConfig},
        {1, &SPL::ModularExponentiate},
        {5, &SPL::SetConfig},
        {7, &SPL::GenerateRandomBytes},
        {11, &SPL::IsDevelopment},
        {24, &SPL::SetBootReason},
        {25, &SPL::GetBootReason},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::spl::detail::IFsInterface, functions);
}

SPL_FS::~SPL_FS() = default;

SPL_SSL::SPL_SSL(Core::System& system_, std::shared_ptr<Module> module_)
    : Interface(system_, std::move(module_), "spl:ssl") {
    // clang-format off
    static const HandlerBinding functions[] = {
        {0, &SPL::GetConfig},
        {1, &SPL::ModularExponentiate},
        {5, &SPL::SetConfig},
        {7, &SPL::GenerateRandomBytes},
        {11, &SPL::IsDevelopment},
        {24, &SPL::SetBootReason},
        {25, &SPL::GetBootReason},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::spl::detail::ISslInterface, functions);
}

SPL_SSL::~SPL_SSL() = default;

SPL_ES::SPL_ES(Core::System& system_, std::shared_ptr<Module> module_)
    : Interface(system_, std::move(module_), "spl:es") {
    // clang-format off
    static const HandlerBinding functions[] = {
        {0, &SPL::GetConfig},
        {1, &SPL::ModularExponentiate},
        {5, &SPL::SetConfig},
        {7, &SPL::GenerateRandomBytes},
        {11, &SPL::IsDevelopment},
        {24, &SPL::SetBootReason},
        {25, &SPL::GetBootReason},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::spl::detail::IEsInterface, functions);
}

SPL_ES::~SPL_ES() = default;

SPL_MANU::SPL_MANU(Core::System& system_, std::shared_ptr<Module> module_)
    : Interface(system_, std::move(module_), "spl:manu") {
    // clang-format off
    static const HandlerBinding functions[] = {
        {0, &SPL::GetConfig},
        {1, &SPL::ModularExponentiate},
        {5, &SPL::SetConfig},
        {7, &SPL::GenerateRandomBytes},
        {11, &SPL::IsDevelopment},
        {24, &SPL::SetBootReason},
        {25, &SPL::GetBootReason},
    };
    // clang-format on

    RegisterHandlers(Xspe::nn::spl::detail::IManuInterface, functions);
}

SPL_MANU::~SPL_MANU() = default;

}
