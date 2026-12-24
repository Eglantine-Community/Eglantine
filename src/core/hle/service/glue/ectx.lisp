;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2021 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IContextRegistrar"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IContextRegistrar\"}")
  (register "nn::err::context::IContextRegistrar"
    (0 "Complete")))

(defconstructor "ECTX_W"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ectx:w\"}")
  (register "nn::err::context::IWriterForSystem"))

(defconstructor "ECTX_R"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ectx:r\"}")
  (register "nn::err::context::IReaderForSystem"))

(defconstructor "ECTX_AW"
  :namespace "Service::Glue"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ectx:aw\"}")
  (register "nn::err::context::IWriterForApplication"
    (0 "CreateContextRegistrar")))
