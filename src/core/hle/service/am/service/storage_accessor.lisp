;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IStorageAccessor"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<LibraryAppletStorage> impl")
  :initializers ("ServiceFramework{system_, \"IStorageAccessor\"}" "m_impl{std::move(impl)}")
  (register "nn::am::service::IStorageAccessor"
    (0 (d "GetSize"))
    (10 (d "Write"))
    (11 (d "Read"))))

(defconstructor "ITransferStorageAccessor"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<LibraryAppletStorage> impl")
  :initializers ("ServiceFramework{system_, \"ITransferStorageAccessor\"}" "m_impl{std::move(impl)}")
  (register "nn::am::service::ITransferStorageAccessor"
    (0 (d "GetSize"))
    (1 (d "GetHandle"))))
