;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ILibraryAppletAccessor"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<AppletDataBroker> broker" "std::shared_ptr<Applet> applet")
  :initializers ("ServiceFramework{system_, \"ILibraryAppletAccessor\"}" "m_broker{std::move(broker)}" "m_applet{std::move(applet)}")
  (register "nn::am::service::ILibraryAppletAccessor"
    (0 (d "GetAppletStateChangedEvent"))
    (1 (d "IsCompleted"))
    (10 (d "Start"))
    (20 (d "RequestExit"))
    (25 (d "Terminate"))
    (30 (d "GetResult"))
    (50 "StubReplyZeroed")
    (60 (d "PresetLibraryAppletGpuTimeSliceZero"))
    (70 "StubReplyZeroed")
    (80 "StubReplyZeroed")
    (81 "StubReplyInterface")
    (90 (d "Unknown90"))
    (100 (d "PushInData"))
    (101 (d "PopOutData"))
    (102 "StubReplyZeroed")
    (103 (d "PushInteractiveInData"))
    (104 (d "PopInteractiveOutData"))
    (105 (d "GetPopOutDataEvent"))
    (106 (d "GetPopInteractiveOutDataEvent"))
    (110 "StubReplyZeroed")
    (120 (d "GetLibraryAppletInfo"))
    (150 "StubReplyZeroed")
    (160 (d "GetIndirectLayerConsumerHandle"))
    (170 (d "Unknown170"))))
