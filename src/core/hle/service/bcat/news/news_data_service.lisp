;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "INewsDataService"
  :namespace "Service::News"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"INewsDataService\"}")
  (register "eglantine::bcat::INewsDataService"
    (0 (d "Open"))
    (1 (d "OpenWithNewsRecordV1"))
    (2 (d "Read"))
    (3 (d "GetSize"))
    (1001 (d "OpenWithNewsRecord"))))
