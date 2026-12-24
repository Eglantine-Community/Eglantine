;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ILibraryAppletCreator"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet" "WindowSystem& window_system")
  :initializers ("ServiceFramework{system_, \"ILibraryAppletCreator\"}" "m_window_system{window_system}" "m_applet{std::move(applet)}")
  (register "nn::am::service::ILibraryAppletCreator"
    (0 (d "CreateLibraryApplet"))
    (1 "StubReplyZeroed")
    (2 "StubReplyZeroed")
    (3 (d "CreateLibraryAppletEx"))
    (10 (d "CreateStorage"))
    (11 (d "CreateTransferMemoryStorage"))
    (12 (d "CreateHandleStorage"))))
