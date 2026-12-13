;;;; t210gen.lisp - a Tegra X1 block's register resets and writable bits as src/dev/soc/tegra/gen/<block>.lisp (was tools/t210gen)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Settings: trm ([T210TRM], docs/refs.md, as `pdftotext -layout` gives it), block (the table to write: xusb).
;;;; It writes a Lisp table that a device of src/dev/soc/tegra loads: the registers of the TRM's sections the block
;;;; names, each as four words
;;;;
;;;;     block offset reset writable
;;;;
;;;; BLOCK the window's index (t210-blocks), OFFSET the register's byte offset in it, RESET its value at reset (the
;;;; "Reset: 0x... (0b...)" pattern with each unknown bit, x, read as 0; else the field table's Reset column),
;;;; WRITABLE the bits a write changes (the field table's R/W column: RW, R/W, W; a register whose table gives no
;;;; column is writable whole, one marked "Read/Write: R" with no table read-only). A range ("0x18-0x28") is a word
;;;; each; an array ("+ (n * 0x04)") is left out. What the TRM leaves unknown (a status bit, a counter) is the
;;;; device's to model. UNVERIFIED: the TRM's text was not on the machine of the port; a made-up text gave the
;;;; bytes of tools/t210gen/t210gen.py.

(in-package :isagen)

(defparameter *t210-blocks*
  ;; the XUSB complex ([T210TRM] 22.16): section, block, its name, its window
  '(("xusb"
     ("22.16.7" 0 "XUSB_PADCTL" #x7009F000)
     ("22.16.8" 1 "XUSB host IPFS" #x70099000)
     ("22.16.9" 2 "XUSB host PCI config" #x70098000)
     ("22.16.10" 2 "XUSB host mailbox (PCI config)" #x70098000)
     ("22.16.11" 3 "XUSB host xHCI" #x70090000)
     ("22.16.13" 4 "XUSB device IPFS" #x700D9000)
     ("22.16.14" 5 "XUSB device PCI config" #x700D8000)
     ("22.16.15" 6 "XUSB device controller" #x700D0000))))

(defparameter *t210-access* '("RW" "R/W" "RO" "R" "W" "WO" "W1C" "R/W1C" "RWC"))

;;; ---- the patterns of the script, as cursors over one line: each returns the end of its part or NIL

(defun t210-space-p (c) (and c (scan-space-p c)))

(defun t210-at (line p) (and (< p (length line)) (char line p)))

(defun t210-run (line p test)
  "the end of the run of characters at P that pass TEST, or NIL for an empty run"
  (let ((e p))
    (loop while (and (< e (length line)) (funcall test (char line e))) do (incf e))
    (and (> e p) e)))

(defun t210-digit-p (c) (digit-char-p c 10))
(defun t210-hex-p (c) (digit-char-p c 16))
(defun t210-nonspace-p (c) (not (scan-space-p c)))
(defun t210-word-p (c)
  (let ((k (char-code c)))
    (or (and (>= k 97) (<= k 122)) (and (>= k 65) (<= k 90)) (and (>= k 48) (<= k 57)) (= k 95))))

(defun t210-skip (line p)
  (or (t210-run line p #'scan-space-p) p))

(defun t210-lit (line p key)
  "the end of KEY at P, or NIL"
  (let ((e (+ p (length key))))
    (and (<= e (length line)) (string= key line :start2 p :end2 e) e)))

(defun t210-search (line key fn)
  "FN on the end of each KEY in LINE, left to right, until one gives a value: that value, or NIL"
  (let ((at 0))
    (loop
      (let ((k (search key line :start2 at)))
        (unless k (return nil))
        (let ((v (funcall fn (+ k (length key)))))
          (when v (return v)))
        (setq at (1+ k))))))

(defun t210-head (line)
  "^(22\\.\\d+\\.\\d+)\\.(\\d+)\\s+(\\S+): (section name), or NIL"
  (let ((p (t210-lit line 0 "22.")))
    (when p
      (let* ((a (t210-run line p #'t210-digit-p))
             (b (and a (t210-lit line a ".") (t210-run line (1+ a) #'t210-digit-p)))
             (c (and b (t210-lit line b ".") (t210-run line (1+ b) #'t210-digit-p)))
             (d (and c (t210-run line c #'scan-space-p)))
             (e (and d (t210-run line d #'t210-nonspace-p))))
        (and e (list (subseq line 0 b) (subseq line d e)))))))

(defun t210-hex0x (line p)
  "0x[0-9a-fA-F]+ at P: (start end) of the digits, or NIL"
  (let ((q (t210-lit line p "0x")))
    (let ((e (and q (t210-run line q #'t210-hex-p))))
      (and e (list q e)))))

(defun t210-offset (line)
  "Offset:\\s*(0x...)(?:\\s*(?:-|\\.\\.)\\s*(0x...))?(\\s*\\+\\s*\\(n)?: (offset end array), or NIL"
  (t210-search line "Offset:"
    (lambda (p)
      (let ((h (t210-hex0x line (t210-skip line p))))
        (when h
          (let* ((off (parse-integer line :start (first h) :end (second h) :radix 16))
                 (p (second h)) (end nil) (array nil))
            (let* ((q (t210-skip line p))
                   (r (or (t210-lit line q "-") (t210-lit line q "..")))
                   (h2 (and r (t210-hex0x line (t210-skip line r)))))
              (when h2
                (setq end (parse-integer line :start (first h2) :end (second h2) :radix 16) p (second h2))))
            (let* ((q (t210-lit line (t210-skip line p) "+"))
                   (r (and q (t210-lit line (t210-skip line q) "(n"))))
              (setq array (and r t)))
            (list off end array)))))))

(defun t210-rw (line)
  "Read/Write:\\s*([A-Za-z/0-9]+), or NIL"
  (t210-search line "Read/Write:"
    (lambda (p)
      (let* ((s (t210-skip line p))
             (e (t210-run line s (lambda (c) (or (alpha-char-p c) (digit-char-p c 10) (char= c #\/))))))
        (and e (subseq line s e))))))

(defun t210-pattern (line)
  "\\(0b([01xX]{32})\\), the x read as 0, or NIL"
  (t210-search line "(0b"
    (lambda (p)
      (let ((e (+ p 32)))
        (when (and (<= e (length line)) (every (lambda (c) (find c "01xX")) (subseq line p e))
                   (eql (t210-at line e) #\)))
          (parse-integer (substitute #\0 #\X (substitute #\0 #\x (subseq line p e))) :radix 2))))))

(defun t210-whole (line)
  "Reset:\\s*0x([0-9a-fA-F]{8})\\b, or NIL"
  (t210-search line "Reset:"
    (lambda (p)
      (let ((q (t210-lit line (t210-skip line p) "0x")))
        (when (and q (<= (+ q 8) (length line)) (every #'t210-hex-p (subseq line q (+ q 8)))
                   (not (and (t210-at line (+ q 8)) (t210-word-p (t210-at line (+ q 8))))))
          (parse-integer line :start q :end (+ q 8) :radix 16))))))

(defun t210-field (line)
  "^\\s*(\\d+)(?::(\\d+))?\\s+(?:(ACCESS)\\s+(\\S+)|(\\S+)\\s+(ACCESS))\\s: (hi lo access reset), or NIL"
  (let* ((p (t210-skip line 0))
         (a (t210-run line p #'t210-digit-p)))
    (when a
      (let* ((hi (parse-integer line :start p :end a)) (lo hi) (q a))
        (when (t210-lit line q ":")
          (let ((b (t210-run line (1+ q) #'t210-digit-p)))
            (when b (setq lo (parse-integer line :start (1+ q) :end b) q b))))
        (let ((s (t210-run line q #'scan-space-p)))
          (when s
            (let* ((e1 (t210-run line s #'t210-nonspace-p))
                   (tok1 (subseq line s e1))
                   (s2 (t210-run line e1 #'scan-space-p))
                   (e2 (and s2 (t210-run line s2 #'t210-nonspace-p)))
                   (tok2 (and e2 (subseq line s2 e2)))
                   (after (and e2 (t210-space-p (t210-at line e2)))))
              (when after
                (cond ((member tok1 *t210-access* :test #'string=) (list hi lo tok1 tok2))
                      ((member tok2 *t210-access* :test #'string=) (list hi lo tok2 tok1)))))))))))

;;; ---- the registers

(defstruct t210-reg sec name off end array reset (fr 0) (wm 0) (fields 0) rw)

(defun t210-value (s)
  "[0-9a-fA-F]+h, 0x[0-9a-fA-F]+ or \\d+ as an integer, else NIL"
  (let ((n (length s)))
    (flet ((all (test start end) (and (< start end) (every test (subseq s start end)))))
      (cond ((and (> n 1) (char= (char s (1- n)) #\h) (all #'t210-hex-p 0 (1- n)))
             (parse-integer s :end (1- n) :radix 16))
            ((and (> n 2) (string= "0x" s :end2 2) (all #'t210-hex-p 2 n))
             (parse-integer s :start 2 :radix 16))
            ((all #'t210-digit-p 0 n) (parse-integer s))))))

(defun t210-registers (lines sections)
  (let ((regs nil) (cur nil))
    (dolist (line lines (nreverse regs))
      (let ((h (t210-head line)))
        (cond (h
               (setq cur nil)
               (when (assoc (first h) sections :test #'string=)
                 (setq cur (make-t210-reg :sec (first h) :name (second h)))
                 (push cur regs)))
              ((null cur))
              ((null (t210-reg-off cur))
               (let ((o (t210-offset line)))
                 (when o
                   (setf (t210-reg-off cur) (first o) (t210-reg-end cur) (second o) (t210-reg-array cur) (third o)
                         (t210-reg-rw cur) (t210-rw line))
                   (let ((p (t210-pattern line)) (w (t210-whole line)))
                     (cond (p (setf (t210-reg-reset cur) p))
                           (w (setf (t210-reg-reset cur) w)))))))
              (t
               (let ((f (t210-field line)))
                 (when f
                   (destructuring-bind (hi lo access reset) f
                     (unless (or (> hi 31) (> lo hi))
                       (let ((mask (ash (1- (ash 1 (1+ (- hi lo)))) lo))
                             (v (t210-value reset)))
                         (incf (t210-reg-fields cur))
                         (when v
                           (setf (t210-reg-fr cur) (logior (t210-reg-fr cur) (logand (ash v lo) mask))))
                         (when (find #\W access)
                           (setf (t210-reg-wm cur) (logior (t210-reg-wm cur) mask))))))))))))))

(defun t210gen ()
  (let* ((which (need-setting "block"))
         (spec (or (cdr (assoc which *t210-blocks* :test #'string=)) (die "no block ~A" which)))
         ;; the text's lines, empty ones kept: Python's split('\n')
         (lines (split (file-string (need-setting "trm")) (string #\Newline) :keep-empty t))
         (rows nil) (seen (make-hash-table :test #'equal)))
    (dolist (r (t210-registers lines spec))
      (when (and (t210-reg-off r) (not (t210-reg-array r)))
        (let* ((b (second (assoc (t210-reg-sec r) spec :test #'string=)))
               (reset (or (t210-reg-reset r) (if (plusp (t210-reg-fields r)) (t210-reg-fr r) 0)))
               (wm (cond ((plusp (t210-reg-fields r)) (t210-reg-wm r))
                         ((equal (t210-reg-rw r) "R") 0)
                         (t #xFFFFFFFF)))
               (last (or (t210-reg-end r) (t210-reg-off r))))
          (loop for off from (t210-reg-off r) to last by 4
                do (let ((key (+ (* b #x100000000) off)))
                     (unless (or (gethash key seen) (>= off #x4000))
                       (setf (gethash key seen) t)
                       (push (list b off reset wm (t210-reg-name r)) rows)))))))
    (setq rows (nreverse rows))
    (emit ";;;; ~A.lisp - GENERATED by tools/isagen (t210gen.lisp) from [T210TRM]: do not edit.~%" which)
    (emit-line ";;;; SPDX-License-Identifier: GPL-3.0-or-later")
    (emit-line ";;;;")
    (emit-line ";;;; The registers' reset values and writable bits (tools/isagen/t210gen.lisp), four words each: block,")
    (emit-line ";;;; byte offset, reset value, writable bits. The blocks:")
    (dolist (s spec)
      (emit ";;;;   ~D  ~A at ~8,'0Xh ([T210TRM] ~A)~%" (second s) (third s) (fourth s) (first s)))
    (emit-line)
    (emit-line "(in-package :dev.soc.tegra)")
    (emit-line)
    (let ((n (* 4 (length rows))) (var (format nil "*~A-regs*" which)))
      (emit "(defconstant +~A-rows+ ~D)~%" which (length rows))
      (emit "(declaim (type (simple-array u32 (~D)) ~A))~%" n var)
      (emit "(defparameter ~A (make-array ~D :element-type 'u32 :initial-contents '(~%" var n))
    (dolist (r rows)
      (destructuring-bind (b off reset wm name) r
        (emit "  ~D #x~3,'0X #x~8,'0X #x~8,'0X  ; ~A~%" b off reset wm name)))
    (emit-line ")))")))

(t210gen)
