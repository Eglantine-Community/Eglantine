;; the image the devirtualisation tests (tests/rec/devirt*.lisp) read: a hand-built Itanium image of the classes of
;; tests/core/rtti.lisp (Base; Derived : Base; Leaf : Derived; Other; Mix : Base, Other), in either byte order and
;; with 4- or 8-byte pointers, its functions 16 bytes apart in the code from #x100000 (FN-ADDR, FN-NAME)

(in-package :core)

(declaim (type (simple-array u8 (16384)) *img*) (type u8 *img-be*))
(defparameter *img* (make-array 16384 :element-type '(unsigned-byte 8) :initial-element 0))
(defparameter *img-be* 0 "1: the image is big-endian")
(defconstant +img-org+ #x100000)

(defun img-read (n a)
  "the N-byte value at guest address A of the image, in its byte order (0 outside it)"
  (declare (type u64 n a))
  (let ((v 0))
    (declare (type u64 v))
    (dotimes (k n)
      (let* ((i (if (= *img-be* 1) k (- n 1 k)))
             (o (- (+ a i) +img-org+)))
        (setq v (wrap 64 (logior (ash v 8) (if (and (>= o 0) (< o 16384)) (aref *img* o) 0))))))
    v))

(defun img-put (n a v)
  (dotimes (k n)
    (let ((i (if (= *img-be* 1) (- n 1 k) k)))
      (setf (aref *img* (+ (- a +img-org+) i)) (ldb (byte 8 (* 8 k)) v)))))

(defun img-str (a s)
  (loop for ch across s for k from 0 do (setf (aref *img* (+ (- a +img-org+) k)) (char-code ch)))
  (setf (aref *img* (+ (- a +img-org+) (length s))) 0))

(defun img-clear (be) (dotimes (k 16384) (setf (aref *img* k) 0)) (setq *img-be* be))

;;; ---- Itanium: Base; Derived : Base; Leaf : Derived; Other; Mix : Base, Other ---------------------------
;; W the pointer's bytes; CODE (a function's address in the code range: F's), the code at #x100000-#x101000,
;; the read-only data at #x101000-#x104000
(defun itanium-image (w code)
  (let* ((ro #x101000) (x1 #x103F00) (x2 #x103F40) (x3 #x103F80)
         (names '(("4Base" . #x101800) ("7Derived" . #x101810) ("4Leaf" . #x101820) ("5Other" . #x101830)
                  ("3Mix" . #x101840)))
         (tb ro) (td (+ ro (* 2 w))) (tl (+ ro (* 5 w))) (to (+ ro (* 8 w))) (tm (+ ro (* 10 w)))
         (p (+ ro #x200)))
    (dolist (n names) (img-str (cdr n) (car n)))
    (flet ((word (a v) (img-put w a v))
           (name (s) (cdr (assoc s names :test #'string=))))
      ;; the type_infos: __class (x1), __si (x2), __vmi (x3) [ITANIUMCXX] 2.9.4
      (word tb x1) (word (+ tb w) (name "4Base"))
      (word td x2) (word (+ td w) (name "7Derived")) (word (+ td (* 2 w)) tb)
      (word tl x2) (word (+ tl w) (name "4Leaf")) (word (+ tl (* 2 w)) td)
      (word to x1) (word (+ to w) (name "5Other"))
      (word tm x3) (word (+ tm w) (name "3Mix"))
      (img-put 4 (+ tm (* 2 w)) 0) (img-put 4 (+ tm (* 2 w) 4) 2)
      (word (+ tm (* 2 w) 8) tb) (word (+ tm (* 3 w) 8) (logior (ash 0 8) 2))
      (word (+ tm (* 4 w) 8) to) (word (+ tm (* 5 w) 8) (logior (ash w 8) 2))
      ;; the vtables, each [offset to top][type_info][slots], a 0 word after each group [ITANIUMCXX] 2.5.2
      (let ((groups (list (list tb 0 '(:base-d0 :base-foo :base-bar))
                          (list td 0 '(:der-d0 :base-foo :der-bar))
                          (list tl 0 '(:leaf-d0 :base-foo :leaf-bar))
                          (list to 0 '(:other-a))
                          (list tm 0 '(:mix-d0 :base-foo :base-bar :mix-extra))
                          (list tm (- w) '(:mix-other-a))
                          ;; a vtable of a class built with no RTTI: the type_info slot 0 (:untyped-vtables)
                          (list 0 0 '(:other-a :base-foo))))
            (aps nil))
        (dolist (g groups)
          (word p (ldb (byte (* 8 w) 0) (second g))) (word (+ p w) (first g))
          (push (+ p (* 2 w)) aps)
          (loop for f in (third g) for k from 0 do (word (+ p (* 2 w) (* k w)) (funcall code f)))
          (setq p (+ p (* 2 w) (* w (length (third g))) w)))
        (list :tiv (list x1 x2 x3) :aps (reverse aps) :tis (list tb td tl to tm))))))

(defparameter *fns* '(:base-d0 :base-foo :base-bar :der-d0 :der-bar :leaf-d0 :leaf-bar :other-a :mix-d0
                      :mix-extra :mix-other-a))
(defun fn-addr (f) (+ #x100000 (* 16 (1+ (position f *fns*)))))
(defun fn-name (a)
  (let ((k (and (> a #x100000) (zerop (mod (- a #x100000) 16)) (1- (/ (- a #x100000) 16)))))
    (if (and k (< k (length *fns*))) (string-downcase (symbol-name (nth k *fns*))) (format nil "#x~X" a))))
