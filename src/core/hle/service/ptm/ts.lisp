;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2022 yuzu Emulator Project

(defconstructor "ISession"
  :namespace "Service::PTM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ISession\"}")
  (register "nn::ts::server::ISession"
    (4 "GetTemperature")))

(defconstructor "TS"
  :namespace "Service::PTM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ts\"}")
  (register "nn::ts::server::IMeasurementServer"
    (1 "GetTemperature")
    (3 "GetTemperatureMilliC")
    (4 "OpenSession")))
