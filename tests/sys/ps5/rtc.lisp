;;;; rtc.lisp - libSceRtc's RFC 3339 text, formatted and parsed, through the HLE.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; sceRtcFormatRFC3339 of the Unix epoch, of a tick with a fraction, with offsets east and west of
;;;; UTC and across a day, a leap day and the calendar's ends; its errors (no buffer, an offset out of
;;;; range, a year past 9999). sceRtcParseRFC3339 of the same texts back to their ticks, a lower-case
;;;; "t" and "z", a leap second, and texts that are not RFC 3339 or name no date. Each line: the call
;;;; and RAX, then the text or the tick. RFC 3339 5.8's examples are among them [RFC3339].

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (label f a0 a1 a2)
  "run the HLE function named F with the arguments in RDI, RSI and RDX; say LABEL and RAX -> RAX"
  `(let ((c *cpu*))
     (setf (gpr 7) ,a0 (gpr 6) ,a1 (gpr 2) ,a2 (gpr 0) #xDEAD)
     (,f c)
     (say 0 ,label " " (hex (gpr 0) 1))
     (gpr 0)))

(defun t-format (tick tz)
  "format TICK with TZ minutes and say the text"
  (declare (type u64 tick tz))
  (let ((out (+ +t-mem+ #x100)) (tp (+ +t-mem+ #x80)))
    (mem-write 64 tp tick :le)
    (when (= (t-call "format" hle/scertcformatrfc3339 out tp tz) 0)
      (say 0 "  " (text out (cstr-len out 64))))))

(defmacro t-parse (s)
  "parse the literal S and say the tick"
  `(let ((in (+ +t-mem+ #x200)) (tp (+ +t-mem+ #x80)))
     (mem-write 8 (+ in (put-literal in ,s)) 0)
     (mem-write 64 tp #x5555 :le)
     (when (= (t-call ,(format nil "parse ~A" s) hle/scertcparserfc3339 tp in 0) 0)
       (say 0 "  tick " (hex (mem-read 64 tp :le) 1)))))

(define-entry main "main" ()
  (stage-reset)
  (let ((epoch #xDCBFFEFF2BC000))
    (t-format epoch 0)
    ;; 1985-04-12T23:20:50.52Z (RFC 3339 5.8): 482196050 s and 520000 us after the epoch
    (t-format (+ epoch (* 482196050 1000000) 520000) 0)
    (t-format (+ epoch (* 482196050 1000000) 520000) 60)
    (t-format (+ epoch (* 482196050 1000000) 520000) (wrap 64 -480))
    ;; 2000-02-29T12:00:00 (a leap day), 951825600 s after the epoch
    (t-format (+ epoch (* 951825600 1000000)) 0)
    ;; the first tick and the last
    (t-format 0 0)
    (t-format (1- (* 3652059 86400000000)) 0)
    ;; errors: no buffer, an offset of a day, a year past 9999, a year before 1
    (t-call "format null" hle/scertcformatrfc3339 0 (+ +t-mem+ #x80) 0)
    (t-format epoch 1440)
    (t-format (1- (* 3652059 86400000000)) 1)
    (t-format 0 (wrap 64 -1)))
  (t-parse "1970-01-01T00:00:00.00Z")
  (t-parse "1985-04-12T23:20:50.52Z")
  (t-parse "1996-12-19T16:39:57-08:00")
  (t-parse "1990-12-31t23:59:60z")
  (t-parse "1990-12-31T15:59:60-08:00")
  (t-parse "1937-01-01T12:00:27.87+00:20")
  (t-parse "2000-02-29T12:00:00.123456789Z")
  (t-parse "0001-01-01T00:00:00Z")
  (t-parse "9999-12-31T23:59:59.999999Z")
  (t-parse "1985-04-12 23:20:50Z")
  (t-parse "1985-04-12T23:20:50")
  (t-parse "85-04-12T23:20:50Z")
  (t-parse "1985-04-12T23:20:50+0100")
  (t-parse "2001-02-29T00:00:00Z")
  (t-parse "2000-13-01T00:00:00Z")
  (t-parse "0000-01-01T00:00:00Z")
  (t-parse "2000-01-01T24:00:00Z")
  (t-parse "2000-01-01T23:60:00Z")
  (t-parse "2000-01-01T23:59:61Z")
  (t-call "parse null" hle/scertcparserfc3339 0 (+ +t-mem+ #x200) 0)
  nil)
#-ctil (main)
