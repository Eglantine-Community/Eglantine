;;;; tts.lisp - libSceTextToSpeech: the system's speech synthesis, which no game reaches here.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The library's functions talk to a speech server, which an offline console without one does
;;;; not have: each checks its id (0..2 a port; a speech id for pause and resume) and answers
;;;; INVALID_ID or NOT_INITIALIZED; Init answers the server unreachable (#x814900FF, the same code
;;;; as INVALID_ID). Facts from [ANYPS5] core/libs/prx/libSceTextToSpeech/Export.cpp (its error
;;;; codes and checks). No code taken.

(in-package :os.orbis)

(defconstant +tts-error-invalid-id+ #x814900FF)
(defconstant +tts-error-not-initialized+ #x81490020)

(defun tts-check (id)
  (declare (type u64 id))
  (if (> (wrap 32 id) 2) +tts-error-invalid-id+ +tts-error-not-initialized+))
;; a speech's id: 1, 2 or #xFFFFFFFF.. are not ids of one (id - 3 wraps below #xFFFFFFFE)
(defun tts-check-playing (id)
  (declare (type u64 id))
  (if (< (wrap 32 (- (wrap 32 id) 3)) #xFFFFFFFE) +tts-error-invalid-id+ +tts-error-not-initialized+))

(defhle "libSceTextToSpeech" "sceTextToSpeechCancelImpl" :ret :i32 :args ((id :u32)) (tts-check id))
(defhle "libSceTextToSpeech" "sceTextToSpeechCloseImpl" :ret :i32 :args ((id :u32)) (tts-check id))
(defhle "libSceTextToSpeech" "sceTextToSpeechOpenImpl" :ret :i32 :args ((id :u32)) (tts-check id))
(defhle "libSceTextToSpeech" "sceTextToSpeechSpeakImpl" :ret :i32 :args ((id :u32)) (tts-check id))
(defhle "libSceTextToSpeech" "sceTextToSpeechTermImpl" :ret :i32 :args ((id :u32)) (tts-check id))
(defhle "libSceTextToSpeech" "sceTextToSpeechPauseImpl" :ret :i32 :args ((id :u32)) (tts-check-playing id))
(defhle "libSceTextToSpeech" "sceTextToSpeechResumeImpl" :ret :i32 :args ((id :u32)) (tts-check-playing id))

;; (id, parameter)
(defhle "libSceTextToSpeech" "sceTextToSpeechInitImpl" :ret :i32 :args ((id :u32) (param :addr))
  (cond ((> (wrap 32 id) 2) +tts-error-invalid-id+)
        ((= param 0) #x81490010)
        (t #x814900FF)))

;; (int id)
(defhle "libSceTextToSpeech" "sceTextToSpeechSpeakContinuousImpl" :ret :i32 :args ((id :i32))
  (if (or (= (wrap 32 id) 0) (logbitp 31 id)) +tts-error-invalid-id+ +tts-error-not-initialized+))
