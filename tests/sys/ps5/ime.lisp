;;;; ime.lisp - the input method (ime.lisp of the Orbis HLE) as a game's code calls it.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; A SceImeParam initialized, its panel size; the open checks; a session opened with text, its open
;;;; event delivered by sceImeUpdate (to the handler only), its text and caret set, its panel's position
;;;; and form, then closed; the text filter; the USB keyboard opened, its event, resource ids, mode,
;;;; closed. Each line: what was done, then what came.

(in-package :os.orbis)

(defconstant +t-mem+ #x00100000)

(defmacro t-call (f &optional (a0 0) (a1 0) (a2 0) (a3 0) (a4 0) (a5 0))
  "run the HLE function F with the arguments in RDI, RSI, RDX, RCX, R8 and R9 -> RAX"
  `(let ((c *cpu*) (x0 ,a0) (x1 ,a1) (x2 ,a2) (x3 ,a3) (x4 ,a4) (x5 ,a5))
     (declare (type u64 x0 x1 x2 x3 x4 x5))
     (setf (gpr 7) x0 (gpr 6) x1 (gpr 2) x2 (gpr 1) x3 (gpr 8) x4 (gpr 9) x5 (gpr 0) #xDEAD)
     (,f c)
     (gpr 0)))

(defmacro t-say (label value) `(let ((v ,value)) (say 0 ,label " " (hex (wrap 64 v) 1))))

;; no guest code here: a handler's call is said, with its event
(defun guest-call (addr a0 a1 a2 a3)
  (declare (type u64 addr a0 a1 a2 a3) (ignorable a2 a3))
  (say 0 "  handler " (hex addr 1) " (arg " (hex a0 1) "): event " (udec (mem-read 32 a1 :le)) ", "
       (hex (mem-read 32 (+ a1 8) :le) 1) " " (hex (mem-read 32 (+ a1 12) :le) 1) " "
       (udec (mem-read 32 (+ a1 16) :le)) " " (udec (mem-read 32 (+ a1 20) :le)))
  0)

(defun t-text (ea)
  "the ASCII of the UTF-16 text at EA, said"
  (declare (type u64 ea))
  (let ((n 0))
    (declare (type u64 n))
    (loop while (and (< n 60) (/= (mem-read 16 (+ ea (* 2 n)) :le) 0)) do (setq n (+ n 1)))
    (say 0 "  text \"" (text (let ((b (+ +t-mem+ #x9000))) (dotimes (k n) (mem-write 8 (+ b k) (mem-read 16 (+ ea (* 2 k)) :le))) (wrap 32 b)) n) "\"")))

(defun t-widen (ea n)
  "the N ASCII bytes at the scratch made UTF-16 at EA, NUL-ended -> EA"
  (declare (type u64 ea n))
  (dotimes (k n) (mem-write 16 (+ ea (* 2 k)) (mem-read 8 (+ +t-mem+ #x9100 k)) :le))
  (mem-write 16 (+ ea (* 2 n)) 0 :le)
  ea)
(defmacro t-utf16 (ea s)
  "the ASCII string S as UTF-16 at EA, NUL-ended -> EA"
  `(t-widen ,ea (put-literal (+ +t-mem+ #x9100) ,s)))

(define-entry main "main" ()
  (stage-reset)
  (let ((p (+ +t-mem+ #x100)) (w (+ +t-mem+ #x200)) (h (+ +t-mem+ #x208)) (input (+ +t-mem+ #x400))
        (work (+ +t-mem+ #x2000)) (buf (+ +t-mem+ #x8000)) (form (+ +t-mem+ #x300)) (fp (+ +t-mem+ #x340))
        (kp (+ +t-mem+ #x380)))
    (t-say "param init" (t-call hle/sceimeparaminit p))
    (t-say "  user id" (mem-read 32 p :le))
    (mem-write 32 (+ p 4) 4 :le)
    (t-say "panel size, number" (t-call hle/sceimegetpanelsize p w h))
    (say 0 "  " (udec (mem-read 32 w :le)) " x " (udec (mem-read 32 h :le)))
    (mem-write 32 (+ p 4) 0 :le) (mem-write 32 (+ p 32) #x4000 :le)
    (t-say "panel size, over 2K" (t-call hle/sceimegetpanelsize p w h))
    (say 0 "  " (udec (mem-read 32 w :le)) " x " (udec (mem-read 32 h :le)))
    (mem-write 32 (+ p 32) 0 :le)
    ;; the checks
    (t-say "open, user -1" (t-call hle/sceimeopen p 0))
    (mem-write 32 p 1 :le)
    (t-say "open, no length" (t-call hle/sceimeopen p 0))
    (mem-write 32 (+ p 36) 16 :le)
    (t-say "open, no input buffer" (t-call hle/sceimeopen p 0))
    (mem-write 64 (+ p 40) input :le)
    (mem-write 32 (+ p 48) #x44F00000 :le)
    (t-say "open, x 1920.0" (t-call hle/sceimeopen p 0))
    (mem-write 32 (+ p 48) #x42C80000 :le) (mem-write 32 (+ p 52) #x43480000 :le)   ; 100.0, 200.0
    (t-say "open, no work" (t-call hle/sceimeopen p 0))
    (mem-write 64 (+ p 64) work :le) (mem-write 64 (+ p 72) #xA11 :le)
    (t-say "open, no handler" (t-call hle/sceimeopen p 0))
    (mem-write 64 (+ p 80) #xC0DE :le)
    (t-utf16 input "two lines")
    (mem-write 16 (+ input 6) 10 :le)
    (t-say "open, a line break" (t-call hle/sceimeopen p 0))
    (t-utf16 input "Player")
    (t-say "open" (t-call hle/sceimeopen p 0))
    (t-text work)
    (t-say "open again" (t-call hle/sceimeopen p 0))
    (t-say "update, another handler" (t-call hle/sceimeupdate #xBAD))
    (t-say "update" (t-call hle/sceimeupdate #xC0DE))
    (t-say "update again" (t-call hle/sceimeupdate #xC0DE))
    (t-say "set text" (t-call hle/sceimesettext (t-utf16 buf "A much longer name") 100))
    (t-text work)
    (t-text input)
    (mem-write 32 (+ buf 12) 17 :le)
    (t-say "caret at 17" (t-call hle/sceimesetcaret buf))
    (mem-write 32 (+ buf 12) 16 :le)
    (t-say "caret at 16" (t-call hle/sceimesetcaret buf))
    (t-say "panel position and form" (t-call hle/sceimegetpanelpositionandform form))
    (say 0 "  type " (udec (mem-read 32 form :le)) ", x " (hex (mem-read 32 (+ form 4) :le) 1) ", "
         (udec (mem-read 32 (+ form 20) :le)) " x " (udec (mem-read 32 (+ form 24) :le)))
    (guest-zero (wrap 32 buf) 16)
    (t-say "text geometry, mode 1" (t-call hle/sceimesettextgeometry 1 buf))
    (t-say "text geometry, mode 2" (t-call hle/sceimesettextgeometry 2 buf))
    (t-say "close" (t-call hle/sceimeclose))
    (t-say "close again" (t-call hle/sceimeclose))
    (t-say "update, closed" (t-call hle/sceimeupdate #xC0DE))
    ;; the filter
    (guest-zero (wrap 32 fp) 24)
    (mem-write 32 (+ fp 8) 4 :le)
    (t-utf16 buf "a1,2.3-b")
    (t-say "filter, number" (t-call hle/sceimefiltertext work h 32 fp buf 8))
    (say 0 "  length " (udec (mem-read 32 h :le))) (t-text work)
    (mem-write 32 (+ fp 8) 1 :le)
    (mem-write 16 (+ buf 2) #xE9 :le)
    (t-say "filter, basic latin" (t-call hle/sceimefiltertext work h 4 fp buf 8))
    (say 0 "  length " (udec (mem-read 32 h :le))) (t-text work)
    (mem-write 32 (+ fp 8) 7 :le)
    (t-say "filter, type 7" (t-call hle/sceimefiltertext work h 32 fp buf 8))
    ;; the USB keyboard
    (guest-zero (wrap 32 kp) 32)
    (mem-write 64 (+ kp 8) #xB0B :le)
    (t-say "keyboard open, no handler" (t-call hle/sceimekeyboardopen 1 kp))
    (mem-write 64 (+ kp 16) #xCAFE :le)
    (t-say "keyboard open" (t-call hle/sceimekeyboardopen 1 kp))
    (t-say "keyboard open again" (t-call hle/sceimekeyboardopen 1 kp))
    (t-say "update" (t-call hle/sceimeupdate #xCAFE))
    (t-say "resource ids" (t-call hle/sceimekeyboardgetresourceid 1 buf))
    (t-say "mode #x80" (t-call hle/sceimekeyboardsetmode 1 #x80))
    (t-say "mode 1" (t-call hle/sceimekeyboardsetmode 1 1))
    (t-say "keyboard close" (t-call hle/sceimekeyboardclose 1))
    (t-say "test function" (t-call hle/sceimefortestfunction)))
  nil)
#-ctil (main)
