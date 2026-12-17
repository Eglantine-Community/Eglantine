;;;; target.lisp - the targets: what the C standard leaves to an implementation (util.c's struct cc_target)
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; util.c's table, in its order (the first is the default): the sizes of short, int, long, long long, a
;;;; pointer and long double, the greatest alignment, whether char is signed and the byte order, the macros
;;;; the target defines, and its x86 width (0 for another). The sources are util.c's: [X8664ABI],
;;;; [AAPCS64], [SYSVMIPS], [AAPCS32] and [GCC16]. A target is its index here.

(in-package :xcc)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *targets*
    ;; name short int long llong ptr ldouble max-align char-signed big-endian x86 (predef ...)
    '(("x86_64-sysv" 2 4 8 8 8 16 16 1 0 64 ("__x86_64__" "1" "__x86_64" "1" "__amd64__" "1"))
      ("aarch64-aapcs" 2 4 8 8 8 16 16 0 0 0 ("__aarch64__" "1"))
      ("mipsel-o32" 2 4 4 8 4 8 8 1 0 0 ("__mips__" "1" "__mips" "1" "_MIPSEL" "1" "__MIPSEL__" "1"))
      ("arm-aapcs" 2 4 4 8 4 8 8 0 0 0 ("__arm__" "1" "__ARMEL__" "1"))
      ("i386-sysv" 2 4 4 8 4 12 4 1 0 32 ("__i386__" "1" "__i386" "1")))))

(defconstant +ntargets+ #.(length *targets*))

(macrolet ((field (fn k doc)
             `(defun ,fn (tg)
                ,doc
                (declare (type (unsigned-byte 32) tg))
                (case tg
                  ,@(loop for e in *targets* for i from 0 collect `((,i) ,(nth k e)))
                  (t 0)))))
  (field tg-size-short 1 "bytes of short")
  (field tg-size-int 2 "bytes of int")
  (field tg-size-long 3 "bytes of long")
  (field tg-size-llong 4 "bytes of long long")
  (field tg-size-ptr 5 "bytes of a pointer")
  (field tg-size-ldouble 6 "bytes of long double")
  (field tg-max-align 7 "the greatest alignment: each type's is its size, up to this")
  (field tg-char-signed 8 "1: plain char is signed")
  (field tg-big-endian 9 "1: big-endian")
  (field tg-x86 10 "an x86 target's width, 64 or 32; 0 for another"))

(defmacro tg-name-to (tg emit)
  "the target's name, a byte at a time, each by (EMIT byte)"
  `(case ,tg
     ,@(loop for e in *targets* for i from 0
             collect `((,i) ,@(loop for c across (first e) collect `(,emit ,(char-code c)))))))

(defun scr-target-name (tg) (declare (type (unsigned-byte 32) tg)) (tg-name-to tg scr-byte))
(defun out-target-name (tg) (declare (type (unsigned-byte 32) tg)) (tg-name-to tg out-byte))
(defun msg-target-name (tg) (declare (type (unsigned-byte 32) tg)) (tg-name-to tg msg-byte))

(defun target-find-scr (off len)
  "the target named by the scratch's LEN bytes at OFF, or #xFFFFFFFF"
  (declare (type (unsigned-byte 32) off len))
  (let ((r #xFFFFFFFF))
    (declare (type (unsigned-byte 32) r))
    (macrolet ((tries ()
                 `(progn
                    ,@(loop for e in *targets* for i from 0
                            collect `(when (and (= r #xFFFFFFFF) (= len ,(length (first e)))
                                                ,@(loop for c across (first e) for j from 0
                                                        collect `(= (tx scr (+ off ,j)) ,(char-code c))))
                                       (setq r ,i))))))
      (tries))
    r))
