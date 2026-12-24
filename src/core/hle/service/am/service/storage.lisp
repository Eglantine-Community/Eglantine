;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IStorage"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<LibraryAppletStorage> impl")
  :initializers ("ServiceFramework{system_, \"IStorage\"}" "m_impl{std::move(impl)}")
  (register "nn::am::service::IStorage"
    (0 (d "Open"))
    (1 (d "OpenTransferStorage"))))
