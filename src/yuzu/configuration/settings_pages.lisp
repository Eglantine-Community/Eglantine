;; SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
;; SPDX-License-Identifier: GPL-3.0-or-later

(defcategory "General" :icon "settings" :pages (general ui updates web))
(defcategory "System" :icon "microchip" :pages (system profiles filesystem network applets))
(defcategory "Graphics" :icon "monitor" :pages (graphics shaders frame-generation graphics-advanced graphics-extensions))
(defcategory "Performance" :icon "sparkles" :pages (cpu gpu))
(defcategory "Audio" :icon "sliders-vertical" :pages (audio))
(defcategory "Controls" :icon "gamepad-2" :pages (controls hotkeys))
(defcategory "Debug" :icon "bug" :separator t :pages (debug mcp))

(defgametab addons :label "Add-Ons")
(defgametab tweaks :label "Tweaks")
(defgametab system :label "System")
(defgametab cpu :label "CPU & Memory")
(defgametab graphics :label "Graphics")
(defgametab graphics-advanced :label "Adv. Graphics")
(defgametab graphics-extensions :label "Hacks & Ext.")
(defgametab frame-generation :label "Frame Gen.")
(defgametab audio :label "Audio")
(defgametab input-profiles :label "Input Profiles")
(defgametab network :label "Network")
(defgametab applets :label "Applets")
