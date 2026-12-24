;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "PSC_L"
  :namespace "Service::PSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"psc:l\"}")
  (register "nn::psc::sf::IPmStateLock"))

(defconstructor "INS_R"
  :namespace "Service::PSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ins:r\"}")
  (register "nn::ins::IReceiverManager"))

(defconstructor "INS_S"
  :namespace "Service::PSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ins:s\"}")
  (register "nn::ins::ISenderManager"))

(defconstructor "HSHL_SYS"
  :namespace "Service::PSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"hshl:sys\"}")
  (register "nn::hshl::IManager"))

(defconstructor "HSHL_SET"
  :namespace "Service::PSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"hshl:set\"}")
  (register "nn::hshl::ISetterManager"))
