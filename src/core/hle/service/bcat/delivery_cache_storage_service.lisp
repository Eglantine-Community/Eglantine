;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "IDeliveryCacheStorageService"
  :namespace "Service::BCAT"
  :parameters ("Core::System& system_" "FileSys::VirtualDir root_")
  :initializers ("ServiceFramework{system_, \"IDeliveryCacheStorageService\"}" "root(std::move(root_))")
  (register "nn::bcat::detail::ipc::IDeliveryCacheStorageService"
    (0 (d "CreateFileService"))
    (1 (d "CreateDirectoryService"))
    (10 (d "EnumerateDeliveryCacheDirectory"))))
