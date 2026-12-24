;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "IServiceCreator"
  :namespace "Service::News"
  :parameters ("Core::System& system_" "u32 permissions_" "const char* name_")
  :initializers ("ServiceFramework{system_, name_}" "permissions{permissions_}")
  (register "eglantine::bcat::INewsServiceCreator"
    (0 (d "CreateNewsService"))
    (1 (d "CreateNewlyArrivedEventHolder"))
    (2 (d "CreateNewsDataService"))
    (3 (d "CreateNewsDatabaseService"))
    (4 (d "CreateOverwriteEventHolder"))))
