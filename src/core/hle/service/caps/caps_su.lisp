;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IScreenShotApplicationService"
  :namespace "Service::Capture"
  :parameters ("Core::System& system_" "std::shared_ptr<AlbumManager> album_manager")
  :initializers ("ServiceFramework{system_, \"caps:su\"}" "manager{album_manager}")
  (register "nn::capsrv::sf::IScreenShotApplicationService"
    (32 (c "SetShimLibraryVersion"))
    (201 "StubReplyZeroed")
    (203 (c "SaveScreenShotEx0"))
    (205 (c "SaveScreenShotEx1"))
    (210 "StubReplyZeroed")))
