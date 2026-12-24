;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IApplicationRootService"
  :namespace "Service::VI"
  :parameters ("Core::System& system_" "std::shared_ptr<Container> container")
  :initializers ("ServiceFramework{system_, \"vi:u\"}" "m_container{std::move(container)}")
  (register "nn::visrv::sf::IApplicationRootService"
    (0 (c "GetDisplayService"))))
