;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IPowerStateRequestHandler"
  :namespace "Service::PSC::Time"
  :parameters ("Core::System& system_" "PowerStateRequestManager& power_state_request_manager")
  :initializers ("ServiceFramework{system_, \"time:p\"}" "m_power_state_request_manager{power_state_request_manager}")
  (register "nn::timesrv::detail::service::IPowerStateRequestHandler"
    (0 (d "GetPowerStateRequestEventReadableHandle"))
    (1 (d "GetAndClearPowerStateRequest"))))
