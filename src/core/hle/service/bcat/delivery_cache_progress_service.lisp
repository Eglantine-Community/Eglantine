;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "IDeliveryCacheProgressService"
  :namespace "Service::BCAT"
  :parameters ("Core::System& system_" "Kernel::KReadableEvent& event_" "const DeliveryCacheProgressImpl& impl_")
  :initializers ("ServiceFramework{system_, \"IDeliveryCacheProgressService\"}" "event{event_}" "impl{impl_}")
  (register "nn::bcat::detail::ipc::IDeliveryCacheProgressService"
    (0 (d "GetEvent"))
    (1 (d "GetImpl"))))
