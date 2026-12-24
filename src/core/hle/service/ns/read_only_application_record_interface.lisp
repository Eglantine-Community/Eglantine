;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IReadOnlyApplicationRecordInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IReadOnlyApplicationRecordInterface\"}")
  (register "nn::ns::detail::IReadOnlyApplicationRecordInterface"
    (0 (d "HasApplicationRecord"))
    (2 (d "IsDataCorruptedResult"))
    (3 (d "ListApplicationRecord"))))
