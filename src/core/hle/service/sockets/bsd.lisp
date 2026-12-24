;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "BSDCFG"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_" "const char* name")
  :initializers ("ServiceFramework{system_, name}")
  (register "nn::bsdsocket::cfg::ServerInterface"
    (0 "StubReplyZeroed")
    (1 "StubReplyZeroed")
    (2 "StubReplyZeroed")
    (3 "StubReplyZeroed")
    (4 "StubReplyZeroed")
    (5 "StubReplyZeroed")
    (6 "StubReplyZeroed")
    (7 "StubReplyZeroed")
    (8 "StubReplyZeroed")
    (9 "StubReplyZeroed")
    (10 "StubReplyZeroed")
    (11 "StubReplyZeroed")
    (12 "StubReplyZeroed")
    (13 "StubReplyZeroed")
    (14 "StubReplyZeroed")
    (15 "StubReplyZeroed")
    (16 "StubReplyZeroed")
    (100 "StubReplyZeroed")
    (101 "StubReplyZeroed")
    (102 "StubReplyZeroed")
    (103 "StubReplyZeroed")
    (104 "StubReplyZeroed")))

(defconstructor "BSD_NU"
  :namespace "Service::Sockets"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"bsd:nu\"}")
  (register "nn::anif::detail::ISfUserServiceCreator"))
