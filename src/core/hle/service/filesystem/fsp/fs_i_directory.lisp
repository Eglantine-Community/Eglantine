;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IDirectory"
  :namespace "Service::FileSystem"
  :parameters ("Core::System& system_" "FileSys::VirtualDir directory_" "FileSys::OpenDirectoryMode mode")
  :initializers ("ServiceFramework{system_, \"IDirectory\"}" "backend(std::make_unique<FileSys::Fsa::IDirectory>(directory_, mode))")
  (register "nn::fssrv::sf::IDirectory"
    (0 (d "Read"))
    (1 (d "GetEntryCount"))))
