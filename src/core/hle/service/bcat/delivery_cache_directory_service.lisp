;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "IDeliveryCacheDirectoryService"
  :namespace "Service::BCAT"
  :parameters ("Core::System& system_" "FileSys::VirtualDir root_")
  :initializers ("ServiceFramework{system_, \"IDeliveryCacheDirectoryService\"}" "root(std::move(root_))")
  (register "nn::bcat::detail::ipc::IDeliveryCacheDirectoryService"
    (0 (d "Open"))
    (1 (d "Read"))
    (2 (d "GetCount"))))
