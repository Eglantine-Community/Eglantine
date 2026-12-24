;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAudioRendererManager"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audren:u\"}" "impl(std::make_shared<AudioCore::Renderer::Manager>(system_))")
  (register "nn::audio::detail::IAudioRendererManager"
    (0 (d "OpenAudioRenderer"))
    (1 (d "GetWorkBufferSize"))
    (2 (d "GetAudioDeviceService"))
    (3 "StubReplyInterface")
    (4 (d "GetAudioDeviceServiceWithRevisionInfo"))))
