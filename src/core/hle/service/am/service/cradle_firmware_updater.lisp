;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ICradleFirmwareUpdater"
  :namespace "Service::AM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ICradleFirmwareUpdater\"}" "m_context{system, \"ICradleFirmwareUpdater\"}" "m_cradle_device_info_event{m_context}")
  (register "nn::am::service::ICradleFirmwareUpdater"
    (0 (d "StartUpdate"))
    (1 (d "FinishUpdate"))
    (2 (d "GetCradleDeviceInfo"))
    (3 (d "GetCradleDeviceInfoChangeEvent"))))
