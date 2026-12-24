;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2022 yuzu Emulator Project

(defconstructor "PSM_MANU"
  :namespace "Service::PTM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"psm:manu\"}")
  (register "nn::psm::IPsmManufactureServer"))

(defconstructor "POWCTL"
  :namespace "Service::PTM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"powctl\"}")
  (register "eglantine::ptm::POWCTL"))
