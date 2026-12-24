;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "Controller"
  :namespace "Service::SM"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"IpcController\"}")
  (register "nn::sf::hipc::detail::IHipcManager"
    (0 "ConvertCurrentObjectToDomain")
    (2 "CloneCurrentObject")
    (3 "QueryPointerBufferSize")
    (4 "CloneCurrentObjectEx")
    (5 "SetPointerBufferSize")))
