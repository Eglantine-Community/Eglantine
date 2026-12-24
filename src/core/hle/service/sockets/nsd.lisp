;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "NSD"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_" "const char* name")
  :initializers ("ServiceFramework{system_, name}")
  (register "nn::nsd::detail::IManager"
    (11 "GetEnvironmentIdentifier")
    (15 "SetChangeEnvironmentIdentifierDisabled")
    (20 "Resolve")
    (21 "ResolveEx")
    (100 "GetApplicationServerEnvironmentType")))
