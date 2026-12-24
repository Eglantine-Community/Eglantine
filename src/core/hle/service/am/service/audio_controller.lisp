;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAudioController"
  :namespace "Service::AM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IAudioController\"}")
  (register "nn::am::service::IAudioController"
    (0 (d "SetExpectedMasterVolume"))
    (1 (d "GetMainAppletExpectedMasterVolume"))
    (2 (d "GetLibraryAppletExpectedMasterVolume"))
    (3 (d "ChangeMainAppletMasterVolume"))
    (4 (d "SetTransparentVolumeRate"))
    (5 "StubReplyZeroed")))
