;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2024 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAudioInManager"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audin:u\"}" "impl{std::make_shared<AudioCore::AudioIn::Manager>( system_)}")
  (register "nn::audio::detail::IAudioInManager"
    (0 (d "ListAudioIns"))
    (1 (d "OpenAudioIn"))
    (2 (d "ListAudioIns"))
    (3 (d "OpenAudioIn"))
    (4 (d "ListAudioInsAutoFiltered"))
    (5 (d "OpenAudioInProtocolSpecified"))))
