;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IDebugFunctions"
  :namespace "Service::AM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IDebugFunctions\"}")
  (register "nn::am::service::IDebugFunctions"))
