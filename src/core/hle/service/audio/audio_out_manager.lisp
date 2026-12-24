;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAudioOutManager"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audout:u\"}" "impl(std::make_shared<AudioCore::AudioOut::Manager>(system_))")
  (register "nn::audio::detail::IAudioOutManager"
    (0 (d "ListAudioOuts"))
    (1 (d "OpenAudioOut"))
    (2 (d "ListAudioOutsAuto"))
    (3 (d "OpenAudioOutAuto"))))
