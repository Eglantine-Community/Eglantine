;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IStorage"
  :namespace "Service::FileSystem"
  :parameters ("Core::System& system_" "FileSys::VirtualFile backend_")
  :initializers ("ServiceFramework{system_, \"IStorage\"}" "backend(std::move(backend_))")
  (register "nn::fssrv::sf::IStorage"
    (0 (d "Read"))
    (4 (d "GetSize"))))
