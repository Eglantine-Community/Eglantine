;;;; audio.lisp - nn::audio's audio ins: the list (the Switch 2's microphone) and the opens, which fail.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;; After ScarletNX's src/nx/nn/audio.c, nnaudio_list_ins and the opens of
;;;; the audio ins, and its audio.hook's nn_audio_in family ([SCARLETNX]).
;;;;
;;;; The SDK's audio ins (its AudioIn type), with no audin:u session. A
;;;; Switch has no microphone of its own, so ListAudioIns names none. The
;;;; Switch 2 has one built in, and the list names it "Microphone" in the
;;;; caller's first AudioInInfo (0x100 bytes, the rest zero), with room for
;;;; one: one game opens its input stream only once the list named an audio
;;;; in, and the name is the game's to show (+AUDIO-IN-MICROPHONE+,
;;;; params.lisp). A game of the Switch 2 records through the input streams,
;;;; not through an AudioIn: each open of an audio in fails with audio's
;;;; NotFound (153-1) and writes nothing into it, on both machines, as the
;;;; service answered. The functions that take an open AudioIn have none to
;;;; be called with.

(in-package :os.horizon.nn)

(defconstant rc-audio-not-found #x299)             ; 153-1 NotFound ([SWITCHBREW] "Error codes")
(defconstant audio-in-info-size #x100)             ; an AudioInInfo: the name

(defmacro audio-put-name (a name)
  "the bytes of NAME (a string, at transpile time) at A"
  `(progn ,@(loop for c across name for i from 0 collect `(ww8 (+ ,a ,i) ,(char-code c))) nil))

(defhook nnaudio-list-ins "_ZN2nn5audio12ListAudioInsEPNS0_11AudioInInfoEi"
  :family nn-audio-in :ret :i32 :args ((infos :addr) (count :i32))
  (if (or (= +audio-in-microphone+ 0) (= infos 0) (< count 1))
      0
      (progn (dotimes (i audio-in-info-size) (ww8 (+ infos i) 0))
             (audio-put-name infos "Microphone")
             1)))

(defhook nnaudio-open-in "_ZN2nn5audio11OpenAudioInEPNS0_7AudioInEPKcRKNS0_16AudioInParameterE"
  :family nn-audio-in :ret :u32 :args ((in :addr) (name :addr) (params :addr))
  rc-audio-not-found)

(defhook nnaudio-open-in-event "_ZN2nn5audio11OpenAudioInEPNS0_7AudioInEPNS_2os11SystemEventEPKcRKNS0_16AudioInParameterE"
  :family nn-audio-in :ret :u32 :args ((in :addr) (event :addr) (name :addr) (params :addr))
  rc-audio-not-found)

(defhook nnaudio-open-default-in-event "_ZN2nn5audio18OpenDefaultAudioInEPNS0_7AudioInEPNS_2os11SystemEventERKNS0_16AudioInParameterE"
  :family nn-audio-in :ret :u32 :args ((in :addr) (event :addr) (params :addr))
  rc-audio-not-found)
