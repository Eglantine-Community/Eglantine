;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IMultiCommitManager"
  :namespace "Service::FileSystem"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IMultiCommitManager\"}")
  (register "nn::fssrv::sf::IMultiCommitManager"
    (1 (d "Add"))
    (2 (d "Commit"))))
