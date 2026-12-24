;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IFileSystem"
  :namespace "Service::FileSystem"
  :parameters ("Core::System& system_" "FileSys::VirtualDir dir_" "SizeGetter size_getter_")
  :initializers ("ServiceFramework{system_, \"IFileSystem\"}" "backend{std::make_unique<FileSys::Fsa::IFileSystem>( dir_)}" "size_getter{std::move(size_getter_)}")
  (register "nn::fssrv::sf::IFileSystem"
    (0 (d "CreateFile"))
    (1 (d "DeleteFile"))
    (2 (d "CreateDirectory"))
    (3 (d "DeleteDirectory"))
    (4 (d "DeleteDirectoryRecursively"))
    (5 (d "RenameFile"))
    (6 (d "RenameDirectory"))
    (7 (d "GetEntryType"))
    (8 (d "OpenFile"))
    (9 (d "OpenDirectory"))
    (10 (d "Commit"))
    (11 (d "GetFreeSpaceSize"))
    (12 (d "GetTotalSpaceSize"))
    (13 (d "CleanDirectoryRecursively"))
    (14 (d "GetFileTimeStampRaw"))
    (16 (d "GetFileSystemAttribute"))))
