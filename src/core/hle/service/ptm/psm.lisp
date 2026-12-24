;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "PSM"
  :namespace "Service::PTM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"psm\"}")
  (register "nn::psm::IPsmServer"
    (0 "GetBatteryChargePercentage")
    (1 "GetChargerType")
    (7 "OpenSession")
    (12 "GetBatteryVoltageState")
    (15 "GetBatteryAgePercentage")
    (17 "GetBatteryChargeInfoFields")))
