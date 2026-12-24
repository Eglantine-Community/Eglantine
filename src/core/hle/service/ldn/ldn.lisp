;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IClientProcessMonitor"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IClientProcessMonitor\"}")
  (register "nn::ldn::detail::IClientProcessMonitor"
    (0 (d "RegisterClient"))))

(defconstructor "IMonitorServiceCreator"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ldn:m\"}")
  (register "nn::ldn::detail::IMonitorServiceCreator"
    (0 (c "CreateMonitorService"))))

(defconstructor "ISystemServiceCreator"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ldn:s\"}")
  (register "nn::ldn::detail::ISystemServiceCreator"
    (0 (c "CreateSystemLocalCommunicationService"))
    (1 (c "CreateClientProcessMonitor"))))

(defconstructor "IUserServiceCreator"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ldn:u\"}")
  (register "nn::ldn::detail::IUserServiceCreator"
    (0 (d "CreateUserLocalCommunicationService"))
    (1 (d "CreateClientProcessMonitor"))))

(defconstructor "ISfServiceCreator"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_" "bool is_system_" "const char* name_")
  :initializers ("ServiceFramework{system_, name_}" "is_system{is_system_}")
  (register "nn::lp2p::detail::ISfServiceCreator"
    (0 (c "CreateNetworkService"))
    (8 (c "CreateNetworkServiceMonitor"))))

(defconstructor "ISfMonitorServiceCreator"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"lp2p:m\"}")
  (register "nn::lp2p::monitor::detail::ISfMonitorServiceCreator"
    (0 (c "CreateMonitorService"))))
