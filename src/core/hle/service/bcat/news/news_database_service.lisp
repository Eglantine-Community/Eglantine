;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "INewsDatabaseService"
  :namespace "Service::News"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"INewsDatabaseService\"}")
  (register "eglantine::bcat::INewsDatabaseService"
    (0 (d "GetListV1"))
    (1 (d "Count"))
    (2 (d "CountWithKey"))
    (3 (d "UpdateIntegerValue"))
    (4 (d "UpdateIntegerValueWithAddition"))
    (5 (d "UpdateStringValue"))
    (1000 (d "GetList"))))
