;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IGlobalStateController"
  :namespace "Service::AM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IGlobalStateController\"}" "m_context{system_, \"IGlobalStateController\"}" "m_hdcp_authentication_failed_event{m_context}")
  (register "nn::am::service::IGlobalStateController"
    (3 (d "StartShutdownSequence"))
    (4 (d "StartRebootSequence"))
    (10 (d "LoadAndApplyIdlePolicySettings"))
    (14 (d "ShouldSleepOnBoot"))
    (15 (d "GetHdcpAuthenticationFailedEvent"))
    (30 (d "OpenCradleFirmwareUpdater"))))
