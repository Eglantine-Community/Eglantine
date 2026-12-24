;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project

(defconstructor "INewsService"
  :namespace "Service::News"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"INewsService\"}")
  (register "nn::news::detail::ipc::INewsService"
    (10100 (d "PostLocalNews"))
    (20100 (d "SetPassphrase"))
    (30100 (d "GetSubscriptionStatus"))
    (30101 (d "GetTopicList"))
    (30110 (d "GetTopicList"))
    (30200 (d "IsSystemUpdateRequired"))
    (30201 (d "IsSystemUpdateRequired"))
    (30210 (d "IsSystemUpdateRequired"))
    (40101 (d "RequestAutoSubscription"))
    (40200 (d "ClearStorage"))
    (40201 (d "ClearSubscriptionStatusAll"))
    (90100 (d "GetNewsDatabaseDump"))))
