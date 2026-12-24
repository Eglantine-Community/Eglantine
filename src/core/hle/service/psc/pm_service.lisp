;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IPmService"
  :namespace "Service::PSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"psc:m\"}")
  (register "nn::psc::sf::IPmService"
    (0 (d "GetPmModule"))))
