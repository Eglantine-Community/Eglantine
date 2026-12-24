;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ETHC_C"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ethc:c\"}")
  (register "nn::eth::sf::IEthInterface"))

(defconstructor "ETHC_I"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ethc:i\"}")
  (register "nn::eth::sf::IEthInterfaceGroup"))

(defconstructor "ISfDriverServiceCreator"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"eth:nd\"}")
  (register "nn::anif::detail::ISfDriverServiceCreator"))
