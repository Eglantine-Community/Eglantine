;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAlarmService"
  :namespace "Service::PSC::Time"
  :parameters ("Core::System& system_" "std::shared_ptr<TimeManager> manager")
  :initializers ("ServiceFramework{system_, \"time:al\"}" "m_alarms{manager->m_alarms}")
  (register "nn::timesrv::detail::service::IAlarmService"
    (0 "CreateWakeupAlarm")
    (1 "CreateBackgroundTaskAlarm")))

(defconstructor "ISteadyClockAlarm"
  :namespace "Service::PSC::Time"
  :parameters ("Core::System& system_" "Alarms& alarms" "AlarmType type")
  :initializers ("ServiceFramework{system_, \"ISteadyClockAlarm\"}" "m_ctx{system, \"Psc:ISteadyClockAlarm\"}" "m_alarms{alarms}" "m_alarm{system, m_ctx, type}")
  (register "nn::timesrv::detail::service::ISteadyClockAlarm"
    (0 "GetAlarmEvent")
    (1 "Enable")
    (2 "Disable")
    (3 "IsEnabled")))
