;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "ISfService"
  :namespace "Service::LDN"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ISfService\"}")
  (register "nn::lp2p::detail::ISfService"))
