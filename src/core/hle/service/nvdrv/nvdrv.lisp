;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: 2021 yuzu Emulator Project
;; SPDX-FileCopyrightText: 2021 Skyline Team and Contributors

(defconstructor "NVGEM_C"
  :namespace "Service::Nvidia"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"nvgem:c\"}")
  (register "nv::gemcontrol::INvGemControl"))

(defconstructor "NVGEM_CD"
  :namespace "Service::Nvidia"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"nvgem:cd\"}")
  (register "nv::gemcoredump::INvGemCoreDump"))

(defconstructor "NVDBG_D"
  :namespace "Service::Nvidia"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"nvdbg:d\"}")
  (register "nns::nvdrv::INvDrvDebugSvcServices"))
