;;;; vnidgen.lisp - the PS Vita's system functions by NID as src/sys/vita/gen/nid.lisp (was tools/vnidgen)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Settings: hooks (the .hook specs of ScarletNX's src/vita/hle/, [SCARLETNX] in docs/refs.md, apart by commas,
;;;; in order). A spec's lines, in the language of ScarletNX's tools/hookgen --vita:
;;;;
;;;;   # a comment
;;;;   family kernel
;;;;   [0x2dcc4afa] hook sceKernelLoadStartModule(addr address, u32 args, ...) -> u32 = vita_kernel_load_start_module
;;;;
;;;; The types are u32, i32, u64, i64, f32, f64 and addr (a 4-byte guest address); "..." ends a variadic
;;;; function's arguments. Each argument's place is laid out here, by the procedure call standard for the Arm
;;;; architecture [AAPCS32] 6.1.2 (the VFP variant, 6.5: core registers r0-r3, a 64-bit value in an even pair or
;;;; 8-aligned on the stack, f32 and f64 in s0-s15 and d0-d7 with back-filling, the rest on the stack). A variadic
;;;; function uses the base standard (5.5: floats in core registers) for all of its arguments and its result.
;;;;
;;;; It writes a DEFVNID form for each function, sorted by NID (src/sys/vita/hle/hledef.lisp reads them):
;;;;
;;;;   (defvnid #x2DCC4AFA "sceKernelLoadStartModule" "kernel" :u32 (:r 0)
;;;;     (("address" :addr (:r 0)) ("args" :u32 (:r 1)) ...) :variadic nil)
;;;;
;;;; a place being (:r N), (:rr N) (rN and rN+1, low first), (:s N), (:d N) or (:stack OFFSET) (bytes above the
;;;; stack pointer at the call). Two declarations of one NID are refused. UNVERIFIED: the ScarletNX tree of the
;;;; port had no src/vita/hle/*.hook; specs made from the committed file gave its bytes again.

(in-package :isagen)

(defparameter *vn-types* '("u32" "i32" "u64" "i64" "f32" "f64" "addr"))

(defvar *vn-where* "-")

(defun vn-fail (fmt &rest args)
  (die "vnidgen: ~A: ~?" *vn-where* fmt args))

(defun vn-word-p (c)
  (let ((k (char-code c)))
    (or (and (>= k 97) (<= k 122)) (and (>= k 65) (<= k 90)) (and (>= k 48) (<= k 57)) (= k 95))))

(defun vn-skip (s p)
  (loop while (and (< p (length s)) (find (char s p) '(#\Space #\Tab))) do (incf p))
  p)

(defun vn-ident (s p)
  "the identifier after spaces at P: (values name end)"
  (let* ((p (vn-skip s p)) (e p))
    (loop while (and (< e (length s)) (vn-word-p (char s e))) do (incf e))
    (when (= e p) (vn-fail "expected a name at \"~A\"" (subseq s p (min (length s) (+ p 20)))))
    (values (subseq s p e) e)))

(defun vn-at (s p) (and (< p (length s)) (char s p)))

(defun vn-type (name)
  (or (find name *vn-types* :test #'string=) (vn-fail "unknown type \"~A\"" name)))

(defun vn-wide-p (ty) (member ty '("u64" "i64" "f64") :test #'string=))
(defun vn-float-p (ty) (member ty '("f32" "f64") :test #'string=))

(defun vn-layout (args variadic ret)
  "[AAPCS32] 6.1.2's allocation of ARGS (a list of (name type)): (values places ret-place), a place (kind n)"
  (let ((ncrn 0) (nsaa 0) (vfp-on-stack nil) (s-free (make-array 16 :initial-element t)) (places nil))
    (flet ((stack (ty)
             (when (vn-wide-p ty) (setq nsaa (logand (+ nsaa 7) -8)))
             (push (list ":stack" nsaa) places)
             (incf nsaa (if (vn-wide-p ty) 8 4))))
      (dolist (a args)
        (let ((ty (second a)))
          (cond
            ((and (vn-float-p ty) (not variadic) (not vfp-on-stack))
             (let ((found nil))
               (if (string= ty "f32")
                   (dotimes (k 16) (when (and (not found) (aref s-free k)) (setq found k)))
                   (loop for k from 0 below 16 by 2
                         do (when (and (not found) (aref s-free k) (aref s-free (1+ k))) (setq found k))))
               (cond ((and found (string= ty "f32"))
                      (setf (aref s-free found) nil)
                      (push (list ":s" found) places))
                     (found
                      (setf (aref s-free found) nil (aref s-free (1+ found)) nil)
                      (push (list ":d" (floor found 2)) places))
                     (t
                      ;; C.2: no register left: every VFP register is taken, and it goes on the stack
                      (dotimes (k 16) (setf (aref s-free k) nil))
                      (setq vfp-on-stack t)
                      (stack ty)))))
            ((and (vn-float-p ty) (not variadic))
             (stack ty))
            ((vn-wide-p ty)
             ;; C.3: an 8-byte value starts at an even register; C.4: in the core registers when it fits
             (setq ncrn (logand (+ ncrn 1) -2))
             (if (<= (+ ncrn 2) 4)
                 (progn (push (list ":rr" ncrn) places) (incf ncrn 2))
                 (progn (setq ncrn 4) (stack ty))))
            ((< ncrn 4)
             (push (list ":r" ncrn) places)
             (incf ncrn))
            (t (stack ty))))))
    (values (nreverse places)
            ;; the result: r0 (r0 and r1 for 64 bits), s0 or d0 in the VFP variant
            (cond ((and (vn-float-p ret) (not variadic)) (list (if (string= ret "f32") ":s" ":d") 0))
                  (t (list (if (vn-wide-p ret) ":rr" ":r") 0))))))

(defun vn-hook (s family funcs)
  "the function of the hook line S (at its [): (nid name family ret ret-place args variadic), ARGS (name type place)"
  (let* ((p (vn-skip s 1))
         ;; strtoul base 16: an optional 0x, then hexadecimal digits
         (q (if (and (< (1+ p) (length s)) (char= (char s p) #\0) (char-equal (char s (1+ p)) #\x)
                     (vn-at s (+ p 2)) (digit-char-p (char s (+ p 2)) 16))
                (+ p 2) p))
         (e (let ((e q)) (loop while (and (< e (length s)) (digit-char-p (char s e) 16)) do (incf e)) e)))
    (unless (and (> e q) (eql (vn-at s e) #\])) (vn-fail "expected [0xNID]"))
    (let ((nid (parse-integer s :start q :end e :radix 16)) (args nil) (variadic nil))
      (multiple-value-bind (w p) (vn-ident s (1+ e))
        (unless (string= w "hook") (vn-fail "expected hook after the NID"))
        (let ((old (find nid funcs :key #'first)))
          (when old (vn-fail "NID 0x~8,'0x declared twice (~A)" nid (car (last old)))))
        (multiple-value-bind (name p) (vn-ident s p)
          (setq p (vn-skip s p))
          (unless (eql (vn-at s p) #\() (vn-fail "expected ( after ~A" name))
          (setq p (vn-skip s (1+ p)))
          (loop until (eql (vn-at s p) #\))
                do (when (and (<= (+ p 3) (length s)) (string= "..." s :start2 p :end2 (+ p 3)))
                     (setq variadic t p (vn-skip s (+ p 3)))
                     (unless (eql (vn-at s p) #\)) (vn-fail "... ends the arguments"))
                     (return))
                   (multiple-value-bind (tn p2) (vn-ident s p)
                     (multiple-value-bind (an p3) (vn-ident s p2)
                       (push (list an (vn-type tn)) args)
                       (setq p (vn-skip s p3))
                       (cond ((eql (vn-at s p) #\,) (setq p (vn-skip s (1+ p))))
                             ((not (eql (vn-at s p) #\))) (vn-fail "expected , or ) in ~A's arguments" name))))))
          (setq p (vn-skip s (1+ p)))
          (unless (and (<= (+ p 2) (length s)) (string= "->" s :start2 p :end2 (+ p 2)))
            (vn-fail "expected -> after ~A's arguments" name))
          (multiple-value-bind (rn p) (vn-ident s (+ p 2))
            (let ((ret (vn-type rn)))
              (unless (eql (vn-at s (vn-skip s p)) #\=)
                (vn-fail "expected = and a handler after ~A's result" name))
              (setq args (nreverse args))
              (multiple-value-bind (places ret-place) (vn-layout args variadic ret)
                (list nid name family ret ret-place
                      (mapcar (lambda (a pl) (list (first a) (second a) pl)) args places)
                      variadic *vn-where*)))))))))

(defun vn-read (path funcs)
  "FUNCS with the hooks of the spec PATH before them"
  (let ((family "") (n 0))
    (dolist (line (split (file-string path) (string #\Newline) :keep-empty t) funcs)
      (incf n)
      (let* ((*vn-where* (format nil "~A:~D" path n))
             (p (vn-skip line 0))
             (c (vn-at line p)))
        (cond ((or (null c) (char= c #\#) (char= c #\Return)))
              ((and (<= (+ p 6) (length line)) (string= "family" line :start2 p :end2 (+ p 6))
                    (vn-at line (+ p 6)) (scan-space-p (char line (+ p 6))))
               (setq family (vn-ident line (+ p 6))))
              ((char= c #\[) (push (vn-hook line family funcs) funcs))
              (t (vn-fail "expected a family, a [NID] hook or a comment")))))))

(defun vn-place (pl) (format nil "(~A ~D)" (first pl) (second pl)))

(defun vnidgen ()
  (let ((funcs nil))
    (dolist (path (split (need-setting "hooks") ","))
      (setq funcs (vn-read path funcs)))
    (setq funcs (sort funcs #'< :key #'first))
    (emit-line ";;;; nid.lisp - the PS Vita's system functions by NID, with their arguments' places (AAPCS32).")
    (emit-line ";;;; GENERATED by tools/isagen (vnidgen.lisp) from ScarletNX's src/vita/hle/*.hook: do not edit. Committed; made again")
    (emit-line ";;;; only with -DXSPE_REGEN=ON and XSPE_SCARLETNX_DIR (the target vita_nid_gen, the test vita_nid_regen,")
    (emit-line ";;;; tools/isagen/sources.cmake).")
    (emit-line)
    (emit-line "(in-package :sys.vita)")
    (emit-line)
    (dolist (f funcs)
      (destructuring-bind (nid name family ret ret-place args variadic where) f
        (declare (ignore where))
        (emit "(defvnid #x~8,'0X \"~A\" \"~A\" :~A ~A~%  (" nid name family ret (vn-place ret-place))
        (loop for a in args for j from 0
              do (emit "~A(\"~A\" :~A ~A)" (if (plusp j) " " "") (first a) (second a) (vn-place (third a))))
        (emit ") :variadic ~A)~%" (if variadic "t" "nil"))))
    (emit "~%(defconstant +vnid-count+ ~D)~%" (length funcs))))

(vnidgen)
