;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAlbumControlService"
  :namespace "Service::Capture"
  :parameters ("Core::System& system_" "std::shared_ptr<AlbumManager> album_manager")
  :initializers ("ServiceFramework{system_, \"caps:c\"}" "manager{album_manager}")
  (register "nn::capsrv::sf::ICaptureControllerService"
    (33 (c "SetShimLibraryVersion"))))
