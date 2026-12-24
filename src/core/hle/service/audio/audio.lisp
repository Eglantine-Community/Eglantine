;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;; SPDX-FileCopyrightText: Copyright 2018 yuzu Emulator Project
;; SPDX-License-Identifier: GPL-2.0-or-later

(defconstructor "IAudioOutManagerForApplet"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audout:a\"}")
  (register "nn::audio::detail::IAudioOutManagerForApplet"))

(defconstructor "IAudioSnoopManager"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"auddev\"}")
  (register "nn::audio::detail::IAudioSnoopManager"))

(defconstructor "IAudioInManagerForApplet"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audin:a\"}")
  (register "nn::audio::detail::IAudioInManagerForApplet"))

(defconstructor "IAudioRendererManagerForApplet"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audren:a\"}")
  (register "nn::audio::detail::IAudioRendererManagerForApplet"))

(defconstructor "IAudioOutManagerForDebugger"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audout:d\"}")
  (register "nn::audio::detail::IAudioOutManagerForDebugger"))

(defconstructor "IAudioInManagerForDebugger"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audin:d\"}")
  (register "eglantine::audio::IAudioInManagerForDebugger"))

(defconstructor "IFinalOutputRecorderManagerForDebugger"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audrec:d\"}")
  (register "eglantine::audio::IFinalOutputRecorderManagerForDebugger"))

(defconstructor "IAudioRendererManagerForDebugger"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"audren:d\"}")
  (register "eglantine::audio::IAudioRendererManagerForDebugger"))

(defconstructor "IAudioSystemManagerForApplet"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"aud:a\"}")
  (register "nn::audio::detail::IAudioSystemManagerForApplet"))

(defconstructor "IAudioSystemManagerForDebugger"
  :namespace "Service::Audio"
  :parameters ("Core::System& system_")
  :initializers ("ServiceFramework{system_, \"aud:d\"}")
  (register "nn::audio::detail::IAudioSystemManagerForDebugger"))
