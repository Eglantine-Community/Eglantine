;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IDisplayController"
  :namespace "Service::AM"
  :parameters ("Core::System& system_" "std::shared_ptr<Applet> applet_")
  :initializers ("ServiceFramework{system_, \"IDisplayController\"}" "applet(std::move(applet_))")
  (register "nn::am::service::IDisplayController"
    (0 "StubReplyZeroed")
    (1 "StubReplyZeroed")
    (2 "StubReplyZeroed")
    (3 "StubReplyZeroed")
    (4 "StubReplyZeroed")
    (5 (d "GetLastForegroundCaptureImageEx"))
    (6 "StubReplyZeroed")
    (7 (d "GetCallerAppletCaptureImageEx"))
    (8 (d "TakeScreenShotOfOwnLayer"))
    (9 "StubReplyZeroed")
    (10 "StubReplyEvent")
    (11 "StubReplyZeroed")
    (12 "StubReplyEvent")
    (13 "StubReplyZeroed")
    (14 "StubReplyEvent")
    (15 "StubReplyZeroed")
    (16 "StubReplyEvent")
    (17 "StubReplyEvent")
    (18 "StubReplyEvent")
    (19 "StubReplyZeroed")
    (20 (d "ClearCaptureBuffer"))
    (21 "StubReplyZeroed")
    (22 (d "AcquireLastApplicationCaptureSharedBuffer"))
    (23 (d "ReleaseLastApplicationCaptureSharedBuffer"))
    (24 (d "AcquireLastForegroundCaptureSharedBuffer"))
    (25 (d "ReleaseLastForegroundCaptureSharedBuffer"))
    (26 (d "AcquireCallerAppletCaptureSharedBuffer"))
    (27 (d "ReleaseCallerAppletCaptureSharedBuffer"))
    (28 "StubReplyZeroed")))
