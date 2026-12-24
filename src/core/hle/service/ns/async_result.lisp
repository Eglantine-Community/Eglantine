;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project

(defconstructor "IAsyncResult"
  :namespace "Service::NS"
  :parameters ("Core::System& system_" "Service::Event* event_")
  :initializers ("ServiceFramework{system_, \"nn::ns::detail::IAsyncResult\"}" "event{event_}")
  (register "nn::nim::detail::IAsyncResult"
    (1 (d "Cancel"))))
