;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IApplicationDisplayService"
  :namespace "Service::VI"
  :parameters ("Core::System& system_" "std::shared_ptr<Container> container")
  :initializers ("ServiceFramework{system_, \"IApplicationDisplayService\"}" "m_container{std::move(container)}" "m_context{system, \"IApplicationDisplayService\"}")
  (register "nn::visrv::sf::IApplicationDisplayService"
    (100 (c "GetRelayService"))
    (101 (c "GetSystemDisplayService"))
    (102 (c "GetManagerDisplayService"))
    (103 (c "GetIndirectDisplayTransactionService"))
    (1000 (c "ListDisplays"))
    (1010 (c "OpenDisplay"))
    (1011 (c "OpenDefaultDisplay"))
    (1020 (c "CloseDisplay"))
    (1101 (c "SetDisplayEnabled"))
    (1102 (c "GetDisplayResolution"))
    (2020 (c "OpenLayer"))
    (2021 (c "CloseLayer"))
    (2030 (c "CreateStrayLayer"))
    (2031 (c "DestroyStrayLayer"))
    (2101 (c "SetLayerScalingMode"))
    (2102 (c "ConvertScalingMode"))
    (2103 (c "Cmd2103"))
    (2450 (c "GetIndirectLayerImageMap"))
    (2460 (c "GetIndirectLayerImageRequiredMemoryInfo"))
    (5202 (c "GetDisplayVsyncEvent"))))
