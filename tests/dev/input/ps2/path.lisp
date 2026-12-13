;;;; path.lisp - the PS/2 keyboard's input paths (src/dev/input/ps2/feed.lisp): the direct table proved, the code run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Loaded after src/isel/prove.lisp (dev_ps2_path). Three parts:
;;;;
;;;;   reference  KBC-HID itself, for every usage with a code pressed and released in both identity modes (KCC on
;;;;              with set 2, KCC off with set 1), against REF-CODES, the solver's reference: the same bytes.
;;;;   proof      for each identity mode, by SAT over E0h seen (1 bit), the host's byte (8 bits) and the modifiers
;;;;              held (6 bits), where the table's class is not SLOW: the direct path's output (the bytes put,
;;;;              packed with their count) and its modifiers equal the reference's, the host's decode (the inverse
;;;;              of *HID-SET1*) then the keyboard's encode (*HID-SET2* or *HID-SET1*, the translation *XLATE*, F0h
;;;;              the next byte's bit 7). The reference expressions are written from the tables alone.
;;;;   run        KBC-HOST-BYTE against KBC-SET1-BYTE (the reference on raw bytes) on two fresh controllers, for
;;;;              every byte after and without E0h, in four modes (the two identity modes, KCC on with set 1,
;;;;              scanning off): the same queue, the same modifiers.
;;;; Then the table's counts and the build's choice of path for each input host, priced on intel486.

(in-package :dev.input.ps2)

(defun mode-set (c mode)
  "controller C in MODE: :t2 (KCC on, set 2), :u1 (KCC off, set 1), :t1 (KCC on, set 1), :off (scanning off)"
  (kbc-reset c)
  (kbc-write c #x64 #x60)
  (kbc-write c #x60 (if (member mode '(:u1)) #x05 #x45))
  (unless (member mode '(:t2 :off))
    (kbc-write c #x60 #xF0) (kbc-write c #x60 1))
  (when (eq mode :off) (kbc-write c #x60 #xF5))
  (loop while (logbitp 0 (kbc-read c #x64)) do (kbc-read c #x60))
  c)

(defun drain (c)
  (let ((out nil))
    (loop while (logbitp 0 (kbc-read c #x64)) do (push (kbc-read c #x60) out))
    (reverse out)))

;;; ---- reference: KBC-HID against REF-CODES ----
(let ((bad 0) (n 0) (c (make-kbc)))
  (dolist (mode '(:t2 :u1))
    (dotimes (u 232)
      (unless (or (slow-usage-p u) (= (aref (if (eq mode :u1) *hid-set1* *hid-set2*) u) 0))
        (dolist (down '(1 0))
          (mode-set c mode)
          (kbc-hid c u down)
          (incf n)
          (unless (equal (drain c) (ref-codes mode u (= down 1))) (incf bad))))))
  (format t "reference: ~d key events, ~d differ from KBC-HID~%" n bad))

;;; ---- proof ----
(defun reply-expr (b) `(or ,@(mapcar (lambda (r) `(= ,b ,r)) *hid-set1-replies*)))

(defun mod-bit-expr (u)
  `(if (= ,u #xE0) 1 (if (= ,u #xE1) 2 (if (= ,u #xE2) 4 (if (= ,u #xE4) 8 (if (= ,u #xE5) 16 (if (= ,u #xE6) 32 0)))))))

(defun ref-exprs (mode)
  "the reference's output (bytes packed: count, then the bytes from bit 8) and modifiers, as expressions of E0 B M"
  (let* ((tab (if (eq mode :u1) *hid-set1* *hid-set2*))
         (bind `((c7 (logand b 127))
                 (u (aref ,(hid-set1-inverse) (logior (ash e0 7) c7)))
                 (dn (if (logbitp 7 b) 0 1))
                 (code (aref ,(coerce tab 'simple-vector) u))
                 (x (logand code 255))
                 (last ,(if (eq mode :u1)
                            `(logior x (ash (- 1 dn) 7))
                            `(logior (if (< x 128) (aref ,(coerce *xlate* 'simple-vector) (logand x 127))
                                         (if (= x #x83) #x41 (if (= x #x84) #x54 x)))
                                     (ash (- 1 dn) 7))))
                 (none (if (or ,(reply-expr 'b) (= u 0)) 1 0))
                 (mb ,(mod-bit-expr 'u)))))
    (values `(let* ,bind (if (= none 1) 0 (if (logbitp 8 code) (logior 2 (ash #xE0 8) (ash last 16)) (logior 1 (ash last 8)))))
            `(let* ,bind (if (= none 1) m (if (= dn 1) (logior m mb) (logand m (logxor mb 63))))))))

(defparameter *k-expr* `(aref ,(coerce *kbc-direct* 'simple-vector) (logior (ash e0 8) b)))

(defun direct-exprs ()
  "KBC-HOST-BYTE's PASS and DROP arms as expressions of E0 B M"
  (values `(let ((k ,*k-expr*))
             (if (= (logand k 3) 1) (if (= e0 1) (logior 2 (ash #xE0 8) (ash b 16)) (logior 1 (ash b 8))) 0))
          `(let ((k ,*k-expr*))
             (if (= (logand k 3) 1)
                 (let ((mm (ash k -2))) (if (logbitp 7 b) (logand m (logxor mm 63)) (logior m mm)))
                 m))))

(dolist (mode '(:t2 :u1))
  (multiple-value-bind (ro rm) (ref-exprs mode)
    (multiple-value-bind (do dm) (direct-exprs)
      (let ((fields '((e0 . 1) (b . 8) (m . 6)))
            (assume `(and (/= b #xE0) (/= b #xE1) (/= (logand ,*k-expr* 3) 2))))
        (format t "proof ~(~a~): bytes ~(~a~), modifiers ~(~a~)~%" mode
                (isel:prove-same ro do :fields fields :assume assume)
                (isel:prove-same rm dm :fields fields :assume assume))))))

;; the proof is not vacuous: a table that passes the keyboard's reply FAh (which the reference drops) is refuted
(let* ((bad (let ((v (copy-seq (coerce *kbc-direct* 'simple-vector)))) (setf (aref v #xFA) 1) v))
       (k `(aref ,bad (logior (ash e0 8) b))))
  (multiple-value-bind (ro rm) (ref-exprs :t2)
    (declare (ignore rm))
    (format t "proof t2, FAh passed: ~(~a~)~%"
            (car (isel:prove-same ro `(let ((k ,k)) (if (= (logand k 3) 1) (if (= e0 1) (logior 2 (ash #xE0 8) (ash b 16))
                                                                                 (logior 1 (ash b 8))) 0))
                                  :fields '((e0 . 1) (b . 8) (m . 6))
                                  :assume `(and (/= b #xE0) (/= b #xE1) (/= (logand ,k 3) 2)))))))

;;; ---- run ----
(let ((bad 0) (n 0) (a (make-kbc)) (r (make-kbc)))
  (dolist (mode '(:t2 :u1 :t1 :off))
    (dotimes (e0 2)
      (dotimes (b 256)
        (dolist (mods '(0 2))                   ; nothing held, left Shift held
          (unless (or (= b #xE1) (and (= e0 1) (= b #xE0)))
            (dolist (c (list a r))
              (mode-set c mode)
              (when (= mods 2) (kbc-set1-byte c #x2A) (drain c))
              (when (= e0 1) (kbc-set1-byte c #xE0)))
            (kbc-host-byte a b)
            (kbc-set1-byte r b)
            (incf n)
            (unless (and (equal (drain a) (drain r)) (= (kc-kmods a) (kc-kmods r)) (= (kc-hst a) (kc-hst r)))
              (incf bad)))))))
  (format t "run: ~d bytes, ~d where the direct path and the reference differ~%" n bad))

(let ((n (direct-counts)))
  (format t "table: ~d pass, ~d drop, ~d slow of 512~%" (first n) (second n) (third n)))

;;; ---- the choice on each host (intel486's prices) ----
(dolist (host '(:dos :sdl3 :none))
  (let ((*hid-path-decisions* nil))
    (hid-path-choose :keyboard :ps2-kbd *kbc-paths* :host host :model 'isa.i386::intel486 :script (not (eq host :dos)))
    (hid-path-report)))
