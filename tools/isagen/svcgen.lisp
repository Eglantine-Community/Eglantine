;;;; svcgen.lisp - Horizon's SVC table as src/os/horizon/gen/svc.lisp (was tools/svcgen)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;; Copyright 2026 the ScarletNX contributors
;;;; Ported from Eden (tools/svc_generator.py: the declarations' parsing and the register allocation):
;;;; SPDX-FileCopyrightText: Copyright 2026 Eden Emulator Project
;;;; SPDX-FileCopyrightText: Copyright 2023 yuzu Emulator Project
;;;; From ScarletNX's tools/svcgen/svcgen.c ([SCARLETNX] in docs/refs.md) through xspe's tools/svcgen: its parser
;;;; of hos.svc and its register allocation (Eden's RegisterAllocator), and a writer of Lisp.
;;;;
;;;; Settings: in (ScarletNX's src/nx/hle/svc/hos.svc), and layout (optional: with layout=1 it writes each SVC's
;;;; registers as "inputs>outputs", each x:r, the 64-bit ABI's register and the 32-bit one's (lo+hi for a value in
;;;; two), as ScarletNX's svcgen prints them, for a check against Switchbrew's SVC page, in place of the Lisp).
;;;; Each SVC's registers follow from its declaration as Eden's generator lays them out, for the 64-bit ABI
;;;; (AAPCS64: eight 8-byte registers, all of them parameters) and the 32-bit one (AAPCS32: eight 4-byte registers,
;;;; four of them parameters, the rest taken from the first free one):
;;;; - an output passed by pointer (out or out_* with a *) has no input register but takes the parameter's place in
;;;;   the count. Outputs go out in their own count after the return value, unaligned
;;;; - an input wider than a register takes several, starting at an even one while they are parameters
;;;; - an output without a * (out_* by value) is an address the SVC writes through, so it is an input
;;;; It writes a DEFSVC-DECL form for each SVC (src/os/horizon/svc.lisp reads them): its number, its name, its
;;;; flags, its return type and registers, and each argument with its type, its direction and its registers in each
;;;; ABI.

(in-package :isagen)

(defstruct svc-type name s32 s64 ctype)
(defstruct svc-arg type name output outptr (regs (vector nil nil)))
(defstruct svc-decl id line flags ret name args (ret-regs (vector nil nil)))

(defvar *svc-line* 0)

(defun svc-fail (fmt &rest args)
  (die "~A:~D: ~?" (need-setting "in") *svc-line* fmt args))

(defun svc-skip (s p)
  (loop while (and (< p (length s)) (find (char s p) '(#\Space #\Tab))) do (incf p))
  p)

(defun svc-alnum-p (c)
  (let ((k (char-code c)))
    (or (and (>= k 97) (<= k 122)) (and (>= k 65) (<= k 90)) (and (>= k 48) (<= k 57)))))

(defun svc-word (s p what)
  "an identifier (letters, digits, _ and ::) after spaces at P: (values it end)"
  (let* ((p (svc-skip s p)) (e p))
    (loop while (and (< e (length s)) (let ((c (char s e))) (or (svc-alnum-p c) (char= c #\_) (char= c #\:))))
          do (incf e))
    (when (= e p) (svc-fail "expected the ~A" what))
    (when (>= (- e p) 64) (svc-fail "the ~A is too long" what))
    (values (subseq s p e) e)))

(defun svc-number (s p what)
  "strtol in base 0 after spaces at P, 0 to #xFFFF: (values it end)"
  (let* ((p (svc-skip s p)) (q p) (neg nil) (radix 10) (n (length s)))
    (when (and (< q n) (find (char s q) "+-")) (setq neg (char= (char s q) #\-)) (incf q))
    (cond ((and (< (+ q 2) n) (char= (char s q) #\0) (char-equal (char s (1+ q)) #\x) (digit-char-p (char s (+ q 2)) 16))
           (setq radix 16 q (+ q 2)))
          ((and (< q n) (char= (char s q) #\0)) (setq radix 8)))
    (let ((e q))
      (loop while (and (< e n) (digit-char-p (char s e) radix)) do (incf e))
      (when (= e q) (svc-fail "expected the ~A" what))
      (let ((v (parse-integer s :start q :end e :radix radix)))
        (when neg (setq v (- v)))
        (when (or (< v 0) (> v #xFFFF)) (svc-fail "expected the ~A" what))
        (values v e)))))

(defun svc-find-type (types name)
  (or (find name types :key #'svc-type-name :test #'string=) (svc-fail "unknown type '~A'" name)))

(defun svc-parse-type (s p types)
  "type NAME SIZE32 SIZE64 CTYPE: the type"
  (multiple-value-bind (name p) (svc-word s p "type's name")
    (multiple-value-bind (s32 p) (svc-number s p "type's 32-bit size")
      (multiple-value-bind (s64 p) (svc-number s p "type's 64-bit size")
        (let ((p (svc-skip s p)) (ctype nil))
          (if (and (< p (length s)) (char= (char s p) #\-))
              (setq ctype "-" p (1+ p))
              (multiple-value-setq (ctype p) (svc-word s p "type's C type")))
          (when (< (svc-skip s p) (length s)) (svc-fail "unexpected text after the type"))
          (when (or (> s32 32) (> s64 64)) (svc-fail "a type larger than the eight registers"))
          (when (find name types :key #'svc-type-name :test #'string=) (svc-fail "type ~A defined twice" name))
          (make-svc-type :name name :s32 s32 :s64 s64 :ctype ctype))))))

(defun svc-parse (s p types svcs)
  "NUMBER [stub|quiet|nowarn]... RET NAME(TYPE[*] NAME, ...); into SVCS (a vector of 256)"
  (multiple-value-bind (id p) (svc-number s p "SVC's number")
    (when (>= id 256) (svc-fail "SVC 0x~(~x~) is past the table's 0x100" id))
    (let ((old (aref svcs id)))
      (when old (svc-fail "SVC 0x~(~2,'0x~) declared again (line ~D)" id (svc-decl-line old))))
    (let ((d (make-svc-decl :id id :line *svc-line* :flags nil :args nil)) (w nil))
      (loop
        (multiple-value-setq (w p) (svc-word s p "return type"))
        (cond ((string= w "stub") (pushnew :stub (svc-decl-flags d)))
              ((string= w "quiet") (pushnew :quiet (svc-decl-flags d)))
              ((string= w "nowarn") (pushnew :nowarn (svc-decl-flags d)))
              (t (return))))
      (setf (svc-decl-ret d) (svc-find-type types w))
      (unless (string= (svc-type-name (svc-decl-ret d)) "Result")
        (pushnew :nowarn (svc-decl-flags d)))
      (multiple-value-bind (name p) (svc-word s p "SVC's name")
        (setf (svc-decl-name d) name)
        (setq p (svc-skip s p))
        (unless (and (< p (length s)) (char= (char s p) #\()) (svc-fail "expected ( after the name"))
        (setq p (svc-skip s (1+ p)))
        (loop until (and (< p (length s)) (char= (char s p) #\)))
              do (when (= (length (svc-decl-args d)) 8) (svc-fail "more than 8 arguments"))
                 (let ((a (make-svc-arg)) (star nil) (tn nil) (an nil))
                   (multiple-value-setq (tn p) (svc-word s p "argument's type"))
                   (setf (svc-arg-type a) (svc-find-type types tn))
                   (setq p (svc-skip s p))
                   (when (and (< p (length s)) (char= (char s p) #\*)) (setq star t p (1+ p)))
                   (multiple-value-setq (an p) (svc-word s p "argument's name"))
                   (setf (svc-arg-name a) an)
                   ;; Eden: every output is named out or out_*; one not passed by pointer is a user pointer, an input
                   (setf (svc-arg-output a) (or (string= an "out") (and (search "out_" an) t)))
                   (setf (svc-arg-outptr a) (and (svc-arg-output a) (not star)))
                   (when (and star (not (svc-arg-output a)))
                     (svc-fail "~A is passed by pointer, but isn't named as an output" an))
                   (setf (svc-decl-args d) (append (svc-decl-args d) (list a)))
                   (setq p (svc-skip s p))
                   (cond ((and (< p (length s)) (char= (char s p) #\,)) (setq p (svc-skip s (1+ p))))
                         ((not (and (< p (length s)) (char= (char s p) #\))))
                          (svc-fail "expected , or ) after ~A" an)))))
        (setq p (svc-skip s (1+ p)))
        (unless (and (< p (length s)) (char= (char s p) #\;) (= (svc-skip s (1+ p)) (length s)))
          (svc-fail "expected ; at the end of the declaration"))
        (setf (aref svcs id) d)))))

;;; ---- registers (Eden's RegisterAllocator): an allocator is (used bytes params), USED a vector of 8

(defun svc-take (al r)
  (when (aref (first al) r) (svc-fail "register ~D allocated twice" r))
  (setf (aref (first al) r) t)
  r)

(defun svc-add-single (al ngrn)
  "one register at NGRN, or the first free one once NGRN is past the parameters: (values register step)"
  (if (< ngrn (third al))
      (values (svc-take al ngrn) 1)
      (dotimes (i 8 (svc-fail "no registers left"))
        (unless (aref (first al) i) (return (values (svc-take al i) 0))))))

(defun svc-add (al ngrn size align)
  "the registers of a value of SIZE bytes at NGRN: (values registers step)"
  (if (<= size (second al))
      (multiple-value-bind (r inc) (svc-add-single al ngrn) (values (list r) inc))
      (let ((inc (if align (mod ngrn 2) 0)) (regs nil) (left size))
        (loop while (> left 0)
              do (multiple-value-bind (r i) (svc-add-single al (+ ngrn inc))
                   (push r regs)
                   (incf inc i)
                   (decf left (second al))))
        (values (nreverse regs) inc))))

(defun svc-layout (d abi)
  "ABI 0 for 32-bit, 1 for 64-bit"
  (let* ((bytes (if (= abi 1) 8 4)) (params (if (= abi 1) 8 4))
         (in (list (make-array 8 :initial-element nil) bytes params))
         (outs (list (make-array 8 :initial-element nil) bytes params))
         (ngrn 0))
    (flet ((size (ty) (if (= abi 1) (svc-type-s64 ty) (svc-type-s32 ty))))
      (dolist (a (svc-decl-args d))
        (if (and (svc-arg-output a) (not (svc-arg-outptr a)))
            (incf ngrn)
            (multiple-value-bind (regs inc) (svc-add in ngrn (size (svc-arg-type a)) t)
              (setf (aref (svc-arg-regs a) abi) regs)
              (incf ngrn inc))))
      (setq ngrn 0)
      (when (plusp (size (svc-decl-ret d)))
        (multiple-value-bind (regs inc) (svc-add outs ngrn (size (svc-decl-ret d)) nil)
          (setf (aref (svc-decl-ret-regs d) abi) regs)
          (incf ngrn inc)))
      (dolist (a (svc-decl-args d))
        (when (and (svc-arg-output a) (not (svc-arg-outptr a)))
          (multiple-value-bind (regs inc) (svc-add outs ngrn (size (svc-arg-type a)) nil)
            (setf (aref (svc-arg-regs a) abi) regs)
            (incf ngrn inc)))))))

;;; ---- the output

(defun svc-upper-p (c) (and (char<= #\A c) (char<= c #\Z)))
(defun svc-lower-p (c) (and (char<= #\a c) (char<= c #\z)))
(defun svc-digit-p (c) (and (char<= #\0 c) (char<= c #\9)))

(defun svc-lisp-name (name)
  "NAME in Lisp's spelling: SetHeapSize set-heap-size, out_address out-address"
  (let ((out nil) (n (length name)))
    ;; OUT the characters so far, the last first (ctil has no VECTOR-PUSH-EXTEND)
    (dotimes (i n (coerce (reverse out) 'string))
      (let ((c (char name i)))
        (cond ((or (char= c #\_) (char= c #\:)) (setq c #\-))
              ((svc-upper-p c)
               (when (and (/= i 0) out (char/= (first out) #\-)
                          (or (svc-lower-p (char name (1- i))) (svc-digit-p (char name (1- i)))
                              (and (< (1+ i) n) (svc-lower-p (char name (1+ i))))))
                 (push #\- out))
               (setq c (char-downcase c))))
        (unless (and (char= c #\-) out (char= (first out) #\-))
          (push c out))))))

(defun svc-output-p (a) (and (svc-arg-output a) (not (svc-arg-outptr a))))

(defun svc-regs (regs) (format nil "(~{~D~^ ~})" regs))

(defun svc-write (types svcs)
  (emit-line ";;;; svc.lisp - Horizon's SVCs, GENERATED by tools/isagen (svcgen.lisp) from ScarletNX's hos.svc: do not edit.")
  (emit-line ";;;; SPDX-License-Identifier: GPL-3.0-or-later")
  (emit-line ";;;;")
  (emit-line ";;;; Committed; made again only with -DXSPE_REGEN=ON and XSPE_SCARLETNX_DIR (the target horizon_svc_gen,")
  (emit-line ";;;; the test horizon_svc_regen, cmake/horizon.cmake).")
  (emit-line ";;;;")
  (emit-line ";;;; The declarations are Eden's (tools/svc_generator.py, GPL-3.0-or-later and GPL-2.0-or-later), as ScarletNX's")
  (emit-line ";;;; hos.svc carries them; the registers are Eden's allocation. src/os/horizon/svc.lisp reads each form:")
  (emit-line ";;;;   (defsvc-decl NUMBER lisp-name \"Name\" :flags (...) :ret \"Type\" :ret64 (r) :ret32 (r)")
  (emit-line ";;;;     :args ((lisp-name \"Type\" :in|:out|:out-address (64-bit registers) (32-bit registers)) ...))")
  (emit-line)
  (emit-line "(in-package :os.horizon)")
  (emit-line)
  (emit "(defsvc-types")
  (dolist (ty types) (emit " (\"~A\" ~D ~D)" (svc-type-name ty) (svc-type-s32 ty) (svc-type-s64 ty)))
  (emit-line ")")
  (emit-line)
  (dotimes (id 256)
    (let ((d (aref svcs id)))
      (when d
        (let ((f (svc-decl-flags d)))
          (emit "(defsvc-decl #x~2,'0X ~A \"~A\" :flags (~A~A~A) :ret \"~A\" :ret64 ~A :ret32 ~A~%  :args ("
                id (svc-lisp-name (svc-decl-name d)) (svc-decl-name d)
                (if (member :stub f) ":stub " "") (if (member :quiet f) ":quiet " "") (if (member :nowarn f) ":nowarn" "")
                (svc-type-name (svc-decl-ret d))
                (svc-regs (aref (svc-decl-ret-regs d) 1)) (svc-regs (aref (svc-decl-ret-regs d) 0))))
        (loop for a in (svc-decl-args d) for i from 0
              do (emit "~A(~A \"~A\" ~A ~A ~A)" (if (plusp i) (format nil "~%          ") "")
                       (svc-lisp-name (svc-arg-name a)) (svc-type-name (svc-arg-type a))
                       (cond ((svc-output-p a) ":out") ((svc-arg-outptr a) ":out-address") (t ":in"))
                       (svc-regs (aref (svc-arg-regs a) 1)) (svc-regs (aref (svc-arg-regs a) 0))))
        (emit-line "))")))))

(defun svc-print-layout (svcs)
  (flet ((regs (a32 a64) (format nil "~{~D~^+~}:~{~D~^+~}" a64 a32)))
    (dotimes (id 256)
      (let ((d (aref svcs id)) (sep nil))
        (when d
          (emit "~(~2,'0x~) " id)
          (dolist (a (svc-decl-args d))
            (unless (svc-output-p a)
              (emit "~A~A" (if sep " " "") (regs (aref (svc-arg-regs a) 0) (aref (svc-arg-regs a) 1)))
              (setq sep t)))
          (emit ">")
          (setq sep nil)
          (when (aref (svc-decl-ret-regs d) 1)
            (setq sep t)
            (emit "~A" (regs (aref (svc-decl-ret-regs d) 0) (aref (svc-decl-ret-regs d) 1))))
          (dolist (a (svc-decl-args d))
            (when (svc-output-p a)
              (emit "~A~A" (if sep " " "") (regs (aref (svc-arg-regs a) 0) (aref (svc-arg-regs a) 1)))
              (setq sep t)))
          (emit " ~A~A~%" (svc-decl-name d) (if (member :stub (svc-decl-flags d)) " (stub)" "")))))))

(defun svcgen ()
  (let ((types nil) (svcs (make-array 256 :initial-element nil)) (*svc-line* 0))
    (dolist (raw (split (file-string (need-setting "in")) (string #\Newline) :keep-empty t))
      (incf *svc-line*)
      (let* ((line (string-right-trim '(#\Return) raw))
             (p (svc-skip line 0)))
        (cond ((or (= p (length line)) (char= (char line p) #\#)))
              ((and (<= (+ p 5) (length line)) (string= "type " line :start2 p :end2 (+ p 5)))
               (setq types (append types (list (svc-parse-type line (+ p 5) types)))))
              ((digit-char-p (char line p)) (svc-parse line p types svcs))
              (t (svc-fail "expected a type, an SVC or a comment")))))
    (dotimes (id 256)
      (let ((d (aref svcs id)))
        (when d
          (let ((*svc-line* (svc-decl-line d)))
            (svc-layout d 1)
            (svc-layout d 0)))))
    (if (equal (setting "layout") "1")
        (svc-print-layout svcs)
        (svc-write types svcs))))

(svcgen)
