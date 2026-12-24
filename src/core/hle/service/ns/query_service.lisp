;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2021 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IQueryService"
  :namespace "Service::NS"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"pdm:qry\"}" "play_time_manager{std::make_unique<PlayTime::PlayTimeManager>()}")
  (register "nn::pdm::detail::IQueryService"
    (5 (d "QueryPlayStatisticsByApplicationIdAndUserAccountId"))
    (17 (d "QueryLastPlayTime"))
    (18 (d "QueryApplicationPlayStatisticsForSystem"))
    (19 (d "QueryApplicationPlayStatisticsByUserAccountIdForSystem"))))
