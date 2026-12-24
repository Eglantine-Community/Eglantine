;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IFile"
  :namespace "Service::FileSystem"
  :parameters ("Core::System& system_" "FileSys::VirtualFile file_")
  :initializers ("ServiceFramework{system_, \"IFile\"}" "backend{std::make_unique<FileSys::Fsa::IFile>(file_)}")
  (register "nn::fssrv::sf::IFile"
    (0 (d "Read"))
    (1 (d "Write"))
    (2 (d "Flush"))
    (3 (d "SetSize"))
    (4 (d "GetSize"))))
