;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "IDeliveryCacheFileService"
  :namespace "Service::BCAT"
  :parameters ("Core::System& system_" "FileSys::VirtualDir root_")
  :initializers ("ServiceFramework{system_, \"IDeliveryCacheFileService\"}" "root(std::move(root_))")
  (register "nn::bcat::detail::ipc::IDeliveryCacheFileService"
    (0 (d "Open"))
    (1 (d "Read"))
    (2 (d "GetSize"))
    (3 (d "GetDigest"))))
