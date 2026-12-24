;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IOperationModeManager"
  :namespace "Service::OMM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"omm\"}")
  (register "nn::omm::detail::IOperationModeManager"))
