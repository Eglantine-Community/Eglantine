;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project

(defconstructor "IHidDebugServer"
  :namespace "Service::HID"
  :parameters ("Core::System& system_" "std::shared_ptr<ResourceManager> resource" "std::shared_ptr<HidFirmwareSettings> settings")
  :initializers ("ServiceFramework{system_, \"hid:dbg\"}" "resource_manager{resource}" "firmware_settings{ settings}")
  (register "nn::hid::IHidDebugServer"
    (10 (c "DeactivateTouchScreen"))
    (11 (c "SetTouchScreenAutoPilotState"))
    (12 (c "UnsetTouchScreenAutoPilotState"))
    (13 (c "GetTouchScreenConfiguration"))
    (14 (c "ProcessTouchScreenAutoTune"))
    (15 (c "ForceStopTouchScreenManagement"))
    (16 (c "ForceRestartTouchScreenManagement"))
    (17 (c "IsTouchScreenManaged"))
    (91 (c "DeactivateGesture"))))
