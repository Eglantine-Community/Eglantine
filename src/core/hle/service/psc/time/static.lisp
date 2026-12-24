;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "StaticService"
  :namespace "Service::PSC::Time"
  :parameters ("Core::System& system_" "StaticServiceSetupInfo setup_info" "std::shared_ptr<TimeManager> time" "const char* name")
  :initializers ("ServiceFramework{system_, name}" "m_setup_info{setup_info}" "m_time{time}" "m_local_system_clock{m_time->m_standard_local_system_clock}" "m_user_system_clock{m_time->m_standard_user_system_clock}" "m_network_system_clock{m_time->m_standard_network_system_clock}" "m_time_zone{m_time->m_time_zone}" "m_ephemeral_network_clock{m_time->m_ephemeral_network_clock}" "m_shared_memory{ m_time->m_shared_memory}")
  (register "nn::timesrv::detail::service::IStaticService"
    (0 (d "GetStandardUserSystemClock"))
    (1 (d "GetStandardNetworkSystemClock"))
    (2 (d "GetStandardSteadyClock"))
    (3 (d "GetTimeZoneService"))
    (4 (d "GetStandardLocalSystemClock"))
    (5 (d "GetEphemeralNetworkSystemClock"))
    (20 (d "GetSharedMemoryNativeHandle"))
    (50 (d "SetStandardSteadyClockInternalOffset"))
    (51 (d "GetStandardSteadyClockRtcValue"))
    (100 (d "IsStandardUserSystemClockAutomaticCorrectionEnabled"))
    (101 (d "SetStandardUserSystemClockAutomaticCorrectionEnabled"))
    (102 (d "GetStandardUserSystemClockInitialYear"))
    (200 (d "IsStandardNetworkSystemClockAccuracySufficient"))
    (201 (d "GetStandardUserSystemClockAutomaticCorrectionUpdatedTime"))
    (300 (d "CalculateMonotonicSystemClockBaseTimePoint"))
    (400 (d "GetClockSnapshot"))
    (401 (d "GetClockSnapshotFromSystemClockContext"))
    (500 (d "CalculateStandardUserSystemClockDifferenceByUser"))
    (501 (d "CalculateSpanBetween"))))
