;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IManagerDisplayService"
  :namespace "Service::VI"
  :parameters ("Core::System& system_" "std::shared_ptr<Container> container")
  :initializers ("ServiceFramework{system_, \"IManagerDisplayService\"}" "m_container{std::move(container)}")
  (register "nn::visrv::sf::IManagerDisplayService"
    (2010 (c "CreateManagedLayer"))
    (2011 (c "DestroyManagedLayer"))
    (6000 (c "AddToLayerStack"))
    (6002 (c "SetLayerVisibility"))))
