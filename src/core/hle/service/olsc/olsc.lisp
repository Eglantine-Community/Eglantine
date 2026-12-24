;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ISProfileBgAgentForSystemProcess"
  :namespace "Service::OLSC"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"spbg:sp\"}")
  (register "nn::sprofile::srv::ISProfileBgAgentForSystemProcess"))
