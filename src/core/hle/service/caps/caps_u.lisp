;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2020 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAlbumApplicationService"
  :namespace "Service::Capture"
  :parameters ("Core::System& system_" "std::shared_ptr<AlbumManager> album_manager")
  :initializers ("ServiceFramework{system_, \"caps:u\"}" "manager{album_manager}")
  (register "nn::capsrv::sf::IAlbumApplicationService"
    (32 (c "SetShimLibraryVersion"))
    (102 (c "GetAlbumFileList0AafeAruidDeprecated"))
    (103 "StubReplyZeroed")
    (104 "StubReplyZeroed")
    (105 "StubReplyZeroed")
    (110 "StubReplyZeroed")
    (120 "StubReplyZeroed")
    (130 "StubReplyZeroed")
    (140 "StubReplyZeroed")
    (141 "StubReplyZeroed")
    (142 (c "GetAlbumFileList3AaeAruid"))
    (143 "StubReplyZeroed")
    (144 "StubReplyZeroed")
    (145 "StubReplyZeroed")
    (146 "StubReplyZeroed")
    (147 "StubReplyZeroed")
    (148 "StubReplyZeroed")))
