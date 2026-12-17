;;;; asiomod.lisp - the build model of a kit on the ASIO host (XSPE_AUDIO_HOST=asio), for asiokit.py's win32 kit.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The ring kept by the host (audio-store, as tests/lib/audstore.lisp's) and the ASIO host's settings, whose options
;;;; the kit's entry then takes (--asio-driver, src/lib/audout.lisp; src/core/setting.lisp).
(in-package :core)
(defmodel build :family build :role :build :features (:audio-store :audio-asio))
