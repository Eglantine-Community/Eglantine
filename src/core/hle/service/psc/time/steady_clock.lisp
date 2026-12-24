;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "SteadyClock"
  :namespace "Service::PSC::Time"
  :parameters ("Core::System& system_" "std::shared_ptr<TimeManager> manager" "bool can_write_steady_clock" "bool can_write_uninitialized_clock")
  :initializers ("ServiceFramework{system_, \"ISteadyClock\"}" "m_clock_core{manager->m_standard_steady_clock}" "m_can_write_steady_clock{can_write_steady_clock}" "m_can_write_uninitialized_clock{can_write_uninitialized_clock}")
  (register "nn::timesrv::detail::service::ISteadyClock"
    (0 (d "GetCurrentTimePoint"))
    (2 (d "GetTestOffset"))
    (3 (d "SetTestOffset"))
    (100 (d "GetRtcValue"))
    (101 (d "IsRtcResetDetected"))
    (102 (d "GetSetupResultValue"))
    (200 (d "GetInternalOffset"))))
