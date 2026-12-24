;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAlbumAccessorService"
  :namespace "Service::Capture"
  :parameters ("Core::System& system_" "std::shared_ptr<AlbumManager> album_manager")
  :initializers ("ServiceFramework{system_, \"caps:a\"}" "manager{album_manager}")
  (register "nn::capsrv::sf::IAlbumAccessorService"
    (1 (c "GetAlbumFileList"))
    (3 (c "DeleteAlbumFile"))
    (5 (c "IsAlbumMounted"))
    (18 (c "Unknown18"))
    (101 (c "GetAlbumFileListEx0"))
    (401 (c "GetAutoSavingStorage"))
    (1002 (c "LoadAlbumScreenShotImageEx1"))
    (1003 (c "LoadAlbumScreenShotThumbnailImageEx1"))
    (50011 (c "GetAlbumAccessResultForDebug"))))
