;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IHidTemporaryServer"
  :namespace "Service::HID"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"hid:tmp\"}")
  (register "nn::hid::IHidTemporaryServer"))

(defconstructor "AHID_CD"
  :namespace "Service::HID"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ahid:cd\"}")
  (register "nn::ahid::IServerSession"))

(defconstructor "AHID_HDR"
  :namespace "Service::HID"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"ahid:hdr\"}")
  (register "nn::ahid::hdr::ISession"))
