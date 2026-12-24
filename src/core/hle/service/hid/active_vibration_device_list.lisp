;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "IActiveVibrationDeviceList"
  :namespace "Service::HID"
  :parameters ("Core::System& system_" "std::shared_ptr<ResourceManager> resource")
  :initializers ("ServiceFramework{system_, \"IActiveVibrationDeviceList\"}" "resource_manager(resource)")
  (register "nn::hid::IActiveVibrationDeviceList"
    (0 (c "ActivateVibrationDevice"))))
