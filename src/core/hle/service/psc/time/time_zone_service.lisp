;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "TimeZoneService"
  :namespace "Service::PSC::Time"
  :parameters ("Core::System& system_" "StandardSteadyClockCore& clock_core" "TimeZone& time_zone" "bool can_write_timezone_device_location")
  :initializers ("ServiceFramework{system_, \"ITimeZoneService\"}" "m_clock_core{clock_core}" "m_time_zone{time_zone}" "m_can_write_timezone_device_location{can_write_timezone_device_location}")
  (register "nn::timesrv::detail::service::ITimeZoneService"
    (0 (d "GetDeviceLocationName"))
    (1 (d "SetDeviceLocationName"))
    (2 (d "GetTotalLocationNameCount"))
    (3 (d "LoadLocationNameList"))
    (4 (d "LoadTimeZoneRule"))
    (5 (d "GetTimeZoneRuleVersion"))
    (6 (d "GetDeviceLocationNameAndUpdatedTime"))
    (7 (d "SetDeviceLocationNameWithTimeZoneRule"))
    (8 (d "ParseTimeZoneBinary"))
    (20 (d "GetDeviceLocationNameOperationEventReadableHandle"))
    (100 (d "ToCalendarTime"))
    (101 (d "ToCalendarTimeWithMyRule"))
    (201 (d "ToPosixTime"))
    (202 (d "ToPosixTimeWithMyRule"))))
