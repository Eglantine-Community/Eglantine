;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "ISystemDisplayService"
  :namespace "Service::VI"
  :parameters ("Core::System& system_" "std::shared_ptr<Container> container")
  :initializers ("ServiceFramework{system_, \"ISystemDisplayService\"}" "m_container{std::move(container)}")
  (register "nn::visrv::sf::ISystemDisplayService"
    (2204 (c "GetLayerZ"))
    (2205 (c "SetLayerZ"))
    (2207 (c "SetLayerVisibility"))
    (3000 (c "ListDisplayModes"))
    (3200 (c "GetDisplayMode"))
    (8225 (c "GetSharedBufferMemoryHandleId"))
    (8250 (c "OpenSharedLayer"))
    (8252 (c "ConnectSharedLayer"))
    (8254 (c "AcquireSharedFrameBuffer"))
    (8255 (c "PresentSharedFrameBuffer"))
    (8256 (c "GetSharedFrameBufferAcquirableEvent"))
    (8258 (c "CancelSharedFrameBuffer"))))
