;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ARP_R"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_" "const ARPManager& manager_")
  :initializers ("ServiceFramework{system_, \"arp:r\"}" "manager{manager_}")
  (register "nn::arp::detail::IReader"
    (0 "GetApplicationLaunchProperty")
    (1 "GetApplicationLaunchPropertyWithApplicationId")
    (2 "GetApplicationControlProperty")
    (3 "GetApplicationControlPropertyWithApplicationId")))

(defconstructor "IRegistrar"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_" "IssuerFn&& issuer")
  :initializers ("ServiceFramework{system_, \"IRegistrar\"}" "issue_process_id{std::move(issuer)}")
  (register "nn::arp::detail::IRegistrar"
    (0 "Issue")
    (1 "SetApplicationLaunchProperty")
    (2 "SetApplicationControlProperty")))

(defconstructor "ARP_W"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_" "ARPManager& manager_")
  :initializers ("ServiceFramework{system_, \"arp:w\"}" "manager{manager_}")
  (register "nn::arp::detail::IWriter"
    (0 "AcquireRegistrar")
    (1 "UnregisterApplicationInstance")))
