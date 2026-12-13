;;;; feed.lisp - the host's keyboard into the PS/2 keyboard: the paths the build solves (src/lib/hidpath.lisp).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; docs/hid.md, "Paths". The keyboard consumes a byte stream whose encoding is its run-time mode: scan code set 2
;;;; translated by the controller to set 1 (KCC on, set 2: what SeaBIOS, DOS and Linux leave), set 1 untranslated,
;;;; and the rarer others. Its reference consumer is KBC-HID (a usage pressed or released -> the codes, as QEMU's
;;;; ps2.c). KBC-HOST-KEYS is the feed a machine calls once a frame; the build expands it to one of:
;;;;
;;;;   :event   the host's usage events (HOST-KEY-EVENT) into KBC-HID: the host decodes its keyboard first
;;;;   :struct  the abstract state's key array (HOST-HID-KEY) compared with the keys last seen, each change into KBC-HID
;;;;   :decode  the host's raw set-1 bytes (HOST-KBD-BYTE) decoded here (KBC-SET1-BYTE, the host decoder's rules) into
;;;;            KBC-HID: no usage queue, no key array
;;;;   :direct  the raw set-1 bytes straight into the keyboard's queue (KBC-HOST-BYTE): a table composed at build time
;;;;            (*KBC-DIRECT*: the host's decode, then the keyboard's encode in both identity modes) says of each
;;;;            (E0h seen, byte) that the reference gives the same bytes (PASS: put them, with the modifier's bit),
;;;;            nothing (DROP), or something else (SLOW: Pause, Print Screen, Hangul, Hanja, a key with no code:
;;;;            the reference takes it). In the two modes where the composition is the identity the guest gets the
;;;;            host's own bytes; in the others, and while scanning is off, every byte takes the reference.
;;;;
;;;; tests/dev/input/ps2/path.lisp proves the table and KBC-HOST-BYTE's PASS and DROP arms equal to the reference by SAT
;;;; (src/isel/prove.lisp), and runs KBC-HID against the reference expressions for every key, so that the proof's
;;;; reference is the device's own.

(in-package :dev.input.ps2)

(eval-when (:compile-toplevel :load-toplevel :execute)
    (defun slow-usage-p (u)
    (member u (list +key-pause+ +key-print+ #x90 #x91)))

  (defun ref-codes (mode u down)
    "the bytes KBC-HID puts for usage U (an ordinary key: not SLOW-USAGE-P, with a code) in MODE (:t2 translated set
     2, :u1 untranslated set 1), as a list"
    (if (eq mode :u1)
        (let ((code (aref *hid-set1* u)))
          (append (and (logbitp 8 code) (list #xE0)) (list (logior (logand code #xFF) (if down 0 #x80)))))
        (let ((code (aref *hid-set2* u)) (high 0) (out nil))
          (flet ((put (x)
                   (if (= x #xF0)
                       (setq high 1)
                       (let ((y (if (< x #x80) (aref *xlate* x) (case x (#x83 #x41) (#x84 #x54) (t x)))))
                         (push (if (= high 1) (logior y #x80) y) out)
                         (setq high 0)))))
            (when (logbitp 8 code) (put #xE0))
            (unless down (put #xF0))
            (put (logand code #xFF)))
          (reverse out))))

  (defun ref-class (mode e0 b)
    "the reference on the host's byte B after an E0h (E0 1) or not, in MODE -> :drop, :slow, or (:pass modbit)"
    (let* ((u (aref (hid-set1-inverse) (+ (* e0 128) (logand b #x7F)))) (down (not (logbitp 7 b))))
      (cond ((or (= b #xE0) (= b #xE1)) :slow)
            ((member b *hid-set1-replies*) :drop)
            ((= u 0) :drop)
            ((slow-usage-p u) :slow)
            ((= (aref (if (eq mode :u1) *hid-set1* *hid-set2*) u) 0) :slow)   ; refused, said once: the reference's
            ((equal (ref-codes mode u down) (if (= e0 1) (list #xE0 b) (list b))) (list :pass (key-mod-bit u)))
            (t :slow))))

  (defun direct-table ()
    "*KBC-DIRECT*'s contents: E0h seen x 256 + byte -> class (0 DROP, 1 PASS, 2 SLOW) | the modifier's bit << 2; an
     entry is PASS only when it is PASS with the same bit in both identity modes"
    (let ((v (make-array 512 :initial-element 0)))
      (dotimes (e0 2 v)
        (dotimes (b 256)
          (let ((a (ref-class :t2 e0 b)) (c (ref-class :u1 e0 b)))
            (setf (aref v (+ (* e0 256) b))
                  (cond ((and (consp a) (equal a c)) (logior 1 (ash (second a) 2)))
                        ((and (eq a :drop) (eq c :drop)) 0)
                        (t 2))))))))

  (defun direct-counts ()
    "(pass drop slow) over the table's 512 entries"
    (let ((n (list 0 0 0)))
      (loop for k across (direct-table) do (incf (nth (logand k 3) n)))
      n)))

(defmacro define-set1-tables ()
  `(progn
     (declaim (type (simple-array u8 (256)) *set1-usage*) (type (simple-array u8 (512)) *kbc-direct*))
     (defparameter *set1-usage* (make-array 256 :element-type 'u8 :initial-contents ',(coerce (hid-set1-inverse) 'list)))
     (defparameter *kbc-direct* (make-array 512 :element-type 'u8 :initial-contents ',(coerce (direct-table) 'list)))))
(define-set1-tables)

;;; ---- the reference on raw bytes: the host decoder's rules (hiddos.c kb_byte), then KBC-HID ----

(defun kbc-set1-byte (c b)
  "one byte of the host's set-1 stream decoded (E0h, E1h's Pause, the replies dropped) and the key given to KBC-HID"
  (declare (type kbc c) (type u32 b))
  (let ((st (kc-hst c)))
    (declare (type u32 st))
    (cond ((> (ash st -1) 0)                                          ; Pause: E1h 1Dh 45h, E1h 9Dh C5h
           (setf (kc-hst c) (- st 2))
           (when (= st 2) (kbc-hid c +key-pause+ (if (logbitp 7 b) 0 1))))
          ((= b #xE0) (setf (kc-hst c) 1))
          ((= b #xE1) (setf (kc-hst c) 4))
          ((or (= b #x00) (= b #xEE) (= b #xFA) (= b #xFC) (= b #xFD) (= b #xFE) (= b #xFF)) (setf (kc-hst c) 0))
          (t (let ((u (aref *set1-usage* (logior (ash (logand st 1) 7) (logand b #x7F)))))
               (declare (type u32 u))
               (setf (kc-hst c) 0)
               (unless (= u 0) (kbc-hid c u (if (logbitp 7 b) 0 1)))))))
  nil)

(defun kbc-direct-mode-p (c)
  "T in the two modes whose composition is the identity: scanning on, and set 2 translated or set 1 not"
  (declare (type kbc c))
  (and (= (kc-kscan c) 1)
       (if (translating-p c) (= (kc-kset c) 2) (= (kc-kset c) 1))))

(defun kbc-host-byte (c b)
  "one byte of the host's set-1 stream: PASS entries straight into the keyboard's queue, DROP ones dropped, the rest
   (and every byte in another mode or inside a prefix) through KBC-SET1-BYTE"
  (declare (type kbc c) (type u32 b))
  (let* ((st (kc-hst c)) (k (aref *kbc-direct* (logior (ash (logand st 1) 8) b))))
    (declare (type u32 st k))
    (if (or (> st 1) (= (logand k 3) 2) (not (kbc-direct-mode-p c)))
        (kbc-set1-byte c b)
        (progn
          (setf (kc-hst c) 0)
          (when (= (logand k 1) 1)
            (let ((m (ash k -2)))
              (declare (type u32 m))
              (unless (= m 0)
                (setf (kc-kmods c) (if (logbitp 7 b) (logand (kc-kmods c) (wrap 32 (lognot m))) (logior (kc-kmods c) m)))))
            (when (= st 1) (kq-put c #xE0))
            (kq-put c b)
            (setf (kc-keys-sent c) (+ (kc-keys-sent c) 1))
            (ob-fill c)))))
  nil)

;;; ---- the abstract state's key array (the :struct path) ----

(declaim (type (simple-array u8 (232)) *kbc-keys-seen*))
(defparameter *kbc-keys-seen* (make-array 232 :element-type 'u8 :initial-element 0))

(defun kbc-keys-scan (c)
  "each key of the abstract state's array that changed since the last scan, into KBC-HID"
  (declare (type kbc c))
  (host-hid-sample 0)
  (dotimes (u 232)
    (let ((k (host-hid-key u)))
      (declare (type u32 k))
      (unless (or (= k (aref *kbc-keys-seen* u)) (not (kbc-key-room c)))
        (setf (aref *kbc-keys-seen* u) k)
        (kbc-hid c u k))))
  nil)

;;; ---- the feed: the build's choice ----

(eval-when (:compile-toplevel :load-toplevel :execute)
;; each candidate's own work for 10 key events (the guest's side: the conversion, the keyboard's queue and the
  ;; guest's reads at port 60h, which every path pays), traced by tools/hidgen/i486ops/i486ops.py in the i486 code
  ;; of the lowered description (FreeBSD clang 19.1.7 -O2 -march=i486, 2026-12-09); the host's side is
  ;; *HID-SOURCES*'. :struct is not traced: estimated as the scan of 232 keys a frame, one event a frame
  (defparameter *kbc-paths*
    '((:path :event :needs (:events :usage) :script-ok t :mem 0 :hops 1
       :ops ((:alu . 1361) (:br . 168) (:brnt . 233) (:call . 50) (:jmp . 38) (:lea . 23) (:load . 246) (:movx . 54)
             (:pop . 60) (:push . 73) (:ret . 25) (:setcc . 55) (:shift . 67) (:store . 182)))
      (:path :struct :needs (:sample :abstract) :script-ok t :mem 232 :hops 1
       :ops ((:load . 4640) (:alu . 4640) (:brnt . 4640) (:br . 2320) (:call . 70)))
      (:path :decode :needs (:stream :pc-set1) :mem 256 :hops 0
       :ops ((:alu . 1501) (:br . 185) (:brnt . 268) (:call . 28) (:jmp . 42) (:lea . 37) (:load . 246) (:movx . 54)
             (:other . 3) (:pop . 113) (:push . 113) (:ret . 28) (:setcc . 65) (:shift . 67) (:store . 182)))
      (:path :direct :needs (:stream :pc-set1) :mem 512 :hops 0
       :ops ((:alu . 1232) (:br . 95) (:brnt . 203) (:call . 5) (:jmp . 28) (:lea . 18) (:load . 273) (:movx . 27)
             (:other . 3) (:pop . 20) (:push . 20) (:ret . 5) (:setcc . 52) (:shift . 67) (:store . 210)))))

  (defun kbc-feed-form (path c)
    (ecase path
      (:event `(dotimes (k 64)
                 (unless (kbc-key-room ,c) (return))
                 (let ((e (host-key-event)))
                   (declare (type u32 e))
                   (when (= e 0) (return))
                   (kbc-hid ,c (logand e #xFFFF) (ldb (byte 1 16) e)))))
      (:struct `(kbc-keys-scan ,c))
      ((:decode :direct)
       `(dotimes (k 64)
          (unless (kbc-key-room ,c) (return))
          (let ((b (host-kbd-byte)))
            (declare (type u32 b))
            (when (> b #xFF) (return))
            (,(if (eq path :direct) 'kbc-host-byte 'kbc-set1-byte) ,c b)))))))

;; (kbc-host-keys C): the host's keyboard into the keyboard of controller C, by the path this build solved
(defmacro kbc-host-keys (c)
  (kbc-feed-form (getf (hid-path-choose :keyboard :ps2-kbd *kbc-paths*) :path) c))
