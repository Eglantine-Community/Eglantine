;;;; help_settings.lisp - declarative host settings generate --help per build model (core/host.lisp, core/model.lisp, run/machine.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :run)

(defun active-setting-names ()
  (mapcar #'third (active-host-settings)))

(defun assert-has (label names want)
  (dolist (w want)
    (unless (member w names :test #'string=)
      (error "FAIL ~A: expected KIT_~A in active settings, got ~S" label w names))))

(defun assert-lacks (label names forbid)
  (dolist (f forbid)
    (when (member f names :test #'string=)
      (error "FAIL ~A: unexpected inactive/dead KIT_~A in active settings ~S" label f names))))

(defun check-build-settings (label props want forbid)
  (core::register-model 'core::build (append '(:family build :role :build) props))
  (let ((names (active-setting-names)))
    (assert-has label names want)
    (assert-lacks label names forbid)))

(eval-when (:compile-toplevel :load-toplevel :execute)
  ;; Verify declarative filtering across distinct host/OS build models.
  (let ((saved (core:find-model 'core::build nil)))
    (unwind-protect
        (progn
          (check-build-settings "linux-pipewire-x11"
            '(:platform :unix :os :unix :features (:window-x11-raw :input-x11-raw-xi2 :audio-pipewire))
            '("PAR_WORKERS" "VK_DEVICE" "VK_UPLOAD_HOST" "SHADE_DEBUG" "AUDIO_OUT" "AUDIO" "AUDIO_DEV"
              "AUDIO_MIX" "AUDIO_STRETCH" "PAD_LIVE" "FRAME_TABLE" "FRAME_CRTC" "FRAME_STATS")
            '("INPUT" "DX12_ADAPTER" "MTL_DEVICE" "AMDGPU_DEVICE" "HSA_RUNTIME" "D3DKMT_ADAPTER"
              "WL_LEASE" "DRM_DEV" "FB_DEV" "ASIO_DRIVER" "AUDIO_QUEUE" "INPUT_DEV" "INPUT_GRAB"
              "JOY" "JOY_MS" "JOY_CAL"))
          (check-build-settings "linux-wl-lease-evdev-sdl3"
            '(:platform :unix :os :unix :features (:window-wayland-lease :input-evdev :audio-sdl3))
            '("WL_LEASE" "INPUT_DEV" "INPUT_GRAB" "AUDIO_QUEUE" "AUDIO_MIX" "AUDIO_STRETCH")
            '("INPUT" "AUDIO_DEV" "ASIO_DRIVER" "DRM_DEV" "FB_DEV" "JOY"))
          (check-build-settings "android-kms-aaudio"
            '(:platform :android :os :unix :features (:window-android-kms :input-evdev :audio-aaudio))
            '("DRM_DEV" "INPUT_DEV" "AUDIO_DEV" "AUDIO_STRETCH" "FRAME_TABLE")
            '("INPUT" "FB_DEV" "WL_LEASE" "ASIO_DRIVER" "AUDIO_QUEUE" "JOY"))
          (check-build-settings "win32-asio"
            '(:platform :unix :os :win32 :features (:window-win-raw :input-rawinput :audio-asio))
            '("PAR_WORKERS" "AUDIO_OUT" "AUDIO" "AUDIO_RATE" "AUDIO_PERIOD" "ASIO_DRIVER" "PAD_LIVE"
              "FRAME_TABLE" "FRAME_CRTC" "FRAME_STATS")
            '("INPUT" "AUDIO_DEV" "AUDIO_QUEUE" "AUDIO_STRETCH"
              "AUDIO_RESAMPLE" "WL_LEASE" "DRM_DEV" "JOY"))
          (check-build-settings "dos-gameport"
            '(:platform :dos :os :dos :features (:window-none :input-dos))
            '("JOY" "JOY_MS" "JOY_CAL")
            '("INPUT" "PAR_WORKERS" "AUDIO_OUT" "AUDIO" "PAD_LIVE" "FRAME_TABLE" "WL_LEASE")))
      (when saved
        (core::register-model 'core::build saved)))))

;; Expand DEFINE-MACHINE-OPTIONS under a Linux PipeWire + X11 build model and verify USAGE text.
(eval-when (:compile-toplevel :load-toplevel :execute)
  (core::register-model 'core::build
    '(:family build :role :build :machine :test :mode :hle :modes (:hle)
      :platform :unix :os :unix :features (:window-x11-raw :input-x11-raw-xi2 :audio-pipewire))))

(define-machine-options "IMAGE: test"
  (:setting "--help-test-own" "HELP_TEST_OWN" "FILE" "a test machine setting"))

(defun check-usage ()
  (let ((text (with-output-to-string (*standard-output*) (usage))))
    (dolist (want '("--vk-device N" "--audio-dev NAME" "--audio-stretch MODE" "--frame-table 0" "--help-test-own FILE"
                    "KIT_VK_DEVICE" "KIT_AUDIO_DEV" "KIT_AUDIO_STRETCH" "KIT_FRAME_TABLE" "KIT_HELP_TEST_OWN"))
      (unless (search want text)
        (error "FAIL usage: missing ~A in:~%~A" want text)))
    (dolist (forbid '("KIT_INPUT " "KIT_DX12_ADAPTER" "KIT_MTL_DEVICE" "KIT_ASIO_DRIVER" "KIT_WL_LEASE" "KIT_JOY "))
      (when (search forbid text)
        (error "FAIL usage: unexpected ~A in:~%~A" forbid text))))
  (host-write-string "ok: declarative host settings")
  (host-newline)
  nil)

(check-usage)
