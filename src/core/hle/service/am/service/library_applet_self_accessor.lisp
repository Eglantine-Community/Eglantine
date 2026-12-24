;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ILibraryAppletSelfAccessor"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet")
  :initializers ("ServiceFramework{system_, \"ILibraryAppletSelfAccessor\"}" "m_applet{std::move(applet)}" "m_broker{m_applet->caller_applet_broker}")
  (register "nn::am::service::ILibraryAppletSelfAccessor"
    (0 (d "PopInData"))
    (1 (d "PushOutData"))
    (2 (d "PopInteractiveInData"))
    (3 (d "PushInteractiveOutData"))
    (5 (d "GetPopInDataEvent"))
    (6 (d "GetPopInteractiveInDataEvent"))
    (10 (d "ExitProcessAndReturn"))
    (11 (d "GetLibraryAppletInfo"))
    (12 (d "GetMainAppletIdentityInfo"))
    (13 (d "CanUseApplicationCore"))
    (14 (d "GetCallerAppletIdentityInfo"))
    (15 (d "GetMainAppletApplicationControlProperty"))
    (16 (d "GetMainAppletStorageId"))
    (17 (d "GetCallerAppletIdentityInfoStack"))
    (19 (d "GetDesirableKeyboardLayout"))
    (30 (d "UnpopInData"))
    (50 (d "ReportVisibleError"))
    (51 (d "ReportVisibleErrorWithErrorContext"))
    (60 (d "GetMainAppletApplicationDesiredLanguage"))
    (70 (d "GetCurrentApplicationId"))
    (110 (d "GetMainAppletAvailableUsers"))
    (150 (d "ShouldSetGpuTimeSliceManually"))
    (160 (d "GetLibraryAppletInfoEx"))))
