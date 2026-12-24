;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IDocumentInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IDocumentInterface\"}")
  (register "nn::ns::detail::IDocumentInterface"
    (23 (d "ResolveApplicationContentPath"))
    (92 (d "GetRunningApplicationProgramId"))))
