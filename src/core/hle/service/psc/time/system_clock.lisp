;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "SystemClock"
  :namespace "Service::PSC::Time"
  :parameters ("Core::System& system_" "SystemClockCore& clock_core" "bool can_write_clock" "bool can_write_uninitialized_clock")
  :initializers ("ServiceFramework{system_, \"ISystemClock\"}" "m_clock_core{clock_core}" "m_can_write_clock{can_write_clock}" "m_can_write_uninitialized_clock{can_write_uninitialized_clock}")
  (register "nn::timesrv::detail::service::ISystemClock"
    (0 (d "GetCurrentTime"))
    (1 (d "SetCurrentTime"))
    (2 (d "GetSystemClockContext"))
    (3 (d "SetSystemClockContext"))
    (4 (d "GetOperationEventReadableHandle"))))
