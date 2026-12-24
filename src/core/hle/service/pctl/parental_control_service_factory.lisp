;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IParentalControlServiceFactory"
  :namespace "Service::PCTL"
  :parameters ("Core::System& system_" "const char* name_" "Capability capability_")
  :initializers ("ServiceFramework{system_, name_}" "capability{capability_}")
  (register "nn::pctl::detail::ipc::IParentalControlServiceFactory"
    (0 (d "CreateService"))
    (1 (d "CreateServiceWithoutInitialize"))))
