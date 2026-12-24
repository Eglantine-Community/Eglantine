;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "IAppletResource"
  :namespace "Service::HID"
  :parameters ("Core::System& system_" "std::shared_ptr<ResourceManager> resource" "u64 applet_resource_user_id")
  :initializers ("ServiceFramework{system_, \"IAppletResource\"}" "aruid{applet_resource_user_id}" "resource_manager{resource}")
  (register "nn::hid::IAppletResource"
    (0 (c "GetSharedMemoryHandle"))))
