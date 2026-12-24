;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IReadOnlyApplicationControlDataInterface"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IReadOnlyApplicationControlDataInterface\"}")
  (register "nn::ns::detail::IReadOnlyApplicationControlDataInterface"
    (0 (d "GetApplicationControlData"))
    (1 (d "GetApplicationDesiredLanguage"))
    (2 (d "ConvertApplicationLanguageToLanguageCode"))
    (5 (d "GetApplicationControlData2"))
    (10 "ListApplicationIcon")
    (13 "ListApplicationTitle")
    (19 (d "GetApplicationControlData3"))
    (23 (d "GetApplicationControlData3"))))
