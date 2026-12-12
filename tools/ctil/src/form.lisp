;;;; form.lisp - the form store of ctil in Lisp: each form read, in arrays
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The static subset has no conses at run time, so the reader (read.lisp) puts each object it reads in
;;;; the arrays of one store, as an object number, data-oriented: what btil's reader makes as conses
;;;; (tools/btil/src/reader.c). Object 0 is NIL, the empty list. An object's fields:
;;;;
;;;;   kind        a          b          iv              mark
;;;;   +f-cons+    car        cdr        -               -
;;;;   +f-sym+     name pos   name len   -               +m-...+ (pkp, pkl: the package as written)
;;;;   +f-int+     -          -          the value       -
;;;;   +f-big+     limb pos   limbs      -               -        (512-bit two's complement, u32 limbs)
;;;;   +f-float+   -          -          IEEE bits       0 single, 1 double
;;;;   +f-str+     pos        len        -               -        (bytes in the pool, as written)
;;;;   +f-char+    -          -          the code        -
;;;;   +f-vec+     elements   -          -               -        (a list: #(...))
;;;;   +f-readeval+ the form  -          -               -        (#.: evaluated later, not here)
;;;;
;;;; A symbol is kept as written, not interned: the packages exist only after the forms before it are
;;;; evaluated, so a later stage resolves it (btil's reader does it as it reads). Each object has the
;;;; line it was read on, as btil gives a cons. A full capacity stops the read with +rd-full+.

(in-package :ctil)

;;; ---- capacities -----------------------------------------------------------------------------

;; The largest file of the tree, src/sys/orbis/gen/nids.lisp, is 2.2 MB of text and 37106 lists.
(defconstant +rd-text+ 4194304 "bytes of one file's text")
(defconstant +rd-objs+ 1048576 "objects read from one file")
(defconstant +rd-pool+ 4194304 "bytes of the names and strings of one file")
(defconstant +rd-limbs+ 65536 "32-bit limbs of the integers above 64 bits")
(defconstant +rd-tops+ 65536 "top-level forms of one file")
(defconstant +rd-feats+ 16 "features (*FEATURES*), each a name")
(defconstant +rd-labels+ 64 "#n= labels in one top-level form")
(defconstant +rd-big+ 16 "limbs of an integer above 64 bits: btil's 512 bits")
(defconstant +rd-fpool+ 1024 "bytes of the features' names")

;;; ---- codes ----------------------------------------------------------------------------------

(defconstant +f-nil+ 0)
(defconstant +f-cons+ 1)
(defconstant +f-sym+ 2)
(defconstant +f-int+ 3)
(defconstant +f-big+ 4)
(defconstant +f-float+ 5)
(defconstant +f-str+ 6)
(defconstant +f-char+ 7)
(defconstant +f-vec+ 8)
(defconstant +f-readeval+ 9)

;; a symbol's prefix, as written
(defconstant +m-here+ 0 "no prefix: the package current when the form is evaluated")
(defconstant +m-external+ 1 "PKG:NAME")
(defconstant +m-internal+ 2 "PKG::NAME")
(defconstant +m-keyword+ 3 ":NAME")
(defconstant +m-uninterned+ 4 "#:NAME")
(defconstant +m-cl+ 5 "a symbol of COMMON-LISP that the reader makes: QUOTE, FUNCTION, QUASIQUOTE, ...")

;; why the read stopped (RD-FAILED), btil's messages; RD-FAIL-ARG gives the detail
(defconstant +rd-err-comment+ 1 "unterminated #| comment")
(defconstant +rd-err-bar+ 2 "unterminated |symbol|")
(defconstant +rd-err-escape+ 3 "\\ at end of input")
(defconstant +rd-err-bits+ 4 "integer literal exceeds 511 bits")
(defconstant +rd-err-dot+ 5 "dot context error")
(defconstant +rd-err-ratio+ 6 "ratios are not supported")
(defconstant +rd-err-feature+ 7 "bad feature expression")
(defconstant +rd-err-list+ 8 "unterminated list")
(defconstant +rd-err-dot-start+ 9 "dot at start of list")
(defconstant +rd-err-dot-more+ 10 "more than one object after dot")
(defconstant +rd-err-char-end+ 11 "#\\ at end of input")
(defconstant +rd-err-char-name+ 12 "unknown character name")
(defconstant +rd-err-radix+ 13 "bad radix")
(defconstant +rd-err-digits+ 14 "bad digits for radix")
(defconstant +rd-err-label-none+ 15 "#= with no label number")
(defconstant +rd-err-label-twice+ 16 "a #n= label defined twice")
(defconstant +rd-err-ref-none+ 17 "## with no label number")
(defconstant +rd-err-ref-unknown+ 18 "#n# with no #n= before it")
(defconstant +rd-err-ref-circular+ 19 "#n# inside its own #n= object")
(defconstant +rd-err-dispatch+ 20 "unknown # dispatch")
(defconstant +rd-err-close+ 21 "unexpected )")
(defconstant +rd-err-string+ 22 "unterminated string")
(defconstant +rd-err-missing+ 23 "missing object after ...: RD-FAIL-ARG is a +rd-after-...+")
(defconstant +rd-full+ 24 "a capacity is full: RD-FAIL-ARG is a +rd-cap-...+")

;; after what an object is missing (+rd-err-missing+)
(defconstant +rd-after-dot+ 1)
(defconstant +rd-after-function+ 2 "#'")
(defconstant +rd-after-quote+ 3 "'")
(defconstant +rd-after-quasi+ 4 "`")
(defconstant +rd-after-splice+ 5 ",@")
(defconstant +rd-after-unquote+ 6 ",")
(defconstant +rd-after-feature-expr+ 7 "#+ or #-: the feature expression")
(defconstant +rd-after-feature+ 8 "#+ or #-: the object")
(defconstant +rd-after-label+ 9 "#n=")
(defconstant +rd-after-eval+ 10 "#.")

;; which capacity is full (+rd-full+)
(defconstant +rd-cap-text+ 1)
(defconstant +rd-cap-objs+ 2)
(defconstant +rd-cap-pool+ 3)
(defconstant +rd-cap-limbs+ 4)
(defconstant +rd-cap-tops+ 5)
(defconstant +rd-cap-feats+ 6)
(defconstant +rd-cap-labels+ 7)
(defconstant +rd-cap-float+ 8 "the digits of a float: the scratch numbers of rdnum.lisp")

;;; ---- the store ------------------------------------------------------------------------------

(defstore rds *rds*
  (failed) (fail-arg) (fail-line)
  ;; the text and where the reader is in it
  (ntext) (pos) (line) (suppress)
  (text +rd-text+ (unsigned-byte 8))
  ;; the objects
  (nobj)
  (kind +rd-objs+ (unsigned-byte 8)) (mark +rd-objs+ (unsigned-byte 8))
  (a +rd-objs+) (b +rd-objs+) (iv +rd-objs+ (signed-byte 64)) (oline +rd-objs+)
  (pkp +rd-objs+) (pkl +rd-objs+)
  ;; names and strings, limbs
  (npool) (pool +rd-pool+ (unsigned-byte 8))
  (nlimb) (limb +rd-limbs+)
  ;; the top-level forms read, and the place in the text after each
  (ntop) (top +rd-tops+) (top-end +rd-tops+)
  ;; the features: each a name (upper case, no colon) in FEAT-POOL
  (nfeat) (feat-pos +rd-feats+) (feat-len +rd-feats+) (nfpool) (fpool +rd-fpool+ (unsigned-byte 8))
  ;; the #n= labels of the top-level form being read: the number, the object (-1 while it is read)
  (nlabel) (label-n +rd-labels+) (label-obj +rd-labels+ (signed-byte 32))
  ;; the object READ1 gave; the token READ-TOKEN read: its bytes in the pool, and 1 when it had | or \\
  (out) (tok-start) (tok-end) (tok-esc))

(defmacro rds (slot &optional (index nil index-p))
  "the store's counter SLOT, or element INDEX of its array SLOT"
  (let ((reader (intern (format nil "RDS-~A" slot) :ctil)))
    (if index-p `(aref (,reader *rds*) ,index) `(,reader *rds*))))

(defun rd-fail (code arg)
  "stop the read with CODE and its detail ARG; the first cause is kept"
  (declare (type u32 code arg))
  (when (= (rds failed) 0)
    (setf (rds failed) code (rds fail-arg) arg (rds fail-line) (rds line)))
  0)

(defun rd-new (kind a b line)
  "a new object: its number, 0 (NIL) when the store is full"
  (declare (type u32 kind a b line))
  (let ((n (rds nobj)))
    (declare (type u32 n))
    (cond ((>= n +rd-objs+) (rd-fail +rd-full+ +rd-cap-objs+))
          (t (setf (rds kind n) kind (rds a n) a (rds b n) b (rds iv n) 0 (rds mark n) 0 (rds oline n) line
                   (rds pkp n) 0 (rds pkl n) 0 (rds nobj) (+ n 1))
             n))))

(defun rd-cons (car cdr line)
  (declare (type u32 car cdr line))
  (rd-new +f-cons+ car cdr line))

(defun rd-pool-add (byte)
  "BYTE at the end of the pool"
  (declare (type u32 byte))
  (let ((n (rds npool)))
    (declare (type u32 n))
    (cond ((>= n +rd-pool+) (rd-fail +rd-full+ +rd-cap-pool+))
          (t (setf (rds pool n) (logand byte 255) (rds npool) (+ n 1)) 0))))

(defconstant +o-quote+ 1)
(defconstant +o-function+ 2)
(defconstant +o-quasi+ 3)
(defconstant +o-unquote+ 4)
(defconstant +o-splice+ 5)

(defmacro rd-cl-symbol (name)
  "a symbol of COMMON-LISP named NAME (a string at build time, its bytes at run time)"
  (let ((at (gensym)))
    `(let ((,at (rds npool)))
       (declare (type u32 ,at))
       ,@(loop for c across name collect `(rd-pool-add ,(char-code c)))
       (let ((o (rd-new +f-sym+ ,at ,(length name) 0)))
         (declare (type u32 o))
         (setf (rds mark o) +m-cl+)
         o))))

;;; ---- the entries ----------------------------------------------------------------------------

(defmacro rd-entry (name c-name lambda-list &body body)
  "an entry of the reader: ctil lowers it into itself as rdc_C-NAME (core's DEFINE-ENGINE-ENTRY)"
  `(define-engine-entry ctilread ,name ,c-name ,lambda-list ,@body))

(rd-entry rd-reset "reset" ()
  "an empty store: no text, no object but NIL, the features kept"
  (setf (rds failed) 0 (rds fail-arg) 0 (rds fail-line) 0 (rds ntext) 0 (rds pos) 0 (rds line) 1
        (rds suppress) 0 (rds nobj) 0 (rds npool) 0 (rds nlimb) 0 (rds ntop) 0 (rds nlabel) 0 (rds out) 0)
  (rd-new +f-nil+ 0 0 0)
  ;; objects 1 to 5: the symbols of COMMON-LISP that the reader makes (+o-quote+ ...)
  (rd-cl-symbol "QUOTE") (rd-cl-symbol "FUNCTION") (rd-cl-symbol "QUASIQUOTE") (rd-cl-symbol "UNQUOTE")
  (rd-cl-symbol "UNQUOTE-SPLICING")
  0)

(rd-entry rd-text-byte "text_byte" (byte)
  "BYTE at the end of the text to read; 1 when the text is full"
  (declare (type u32 byte))
  (let ((n (rds ntext)))
    (declare (type u32 n))
    (cond ((>= n +rd-text+) (rd-fail +rd-full+ +rd-cap-text+) 1)
          (t (setf (rds text n) (logand byte 255) (rds ntext) (+ n 1)) 0))))

(rd-entry rd-feature "feature" (byte)
  "BYTE at the end of the next feature's name (upper case, no colon); 0 ends the name, a feature"
  (declare (type u32 byte))
  (let ((f (rds nfeat)) (p (rds nfpool)))
    (declare (type u32 f p))
    (cond ((or (>= f +rd-feats+) (>= p +rd-fpool+)) (rd-fail +rd-full+ +rd-cap-feats+) 1)
          ((= byte 0)
           ;; the next name starts where this one ends
           (setf (rds feat-len f) (- p (rds feat-pos f)) (rds nfeat) (+ f 1))
           (when (< (+ f 1) +rd-feats+) (setf (rds feat-pos (+ f 1)) p))
           0)
          (t (setf (rds fpool p) (logand byte 255) (rds nfpool) (+ p 1))
             0))))

(rd-entry rd-failed "failed" ()
  "0, or why the read stopped (+rd-err-...+, +rd-full+)"
  (rds failed))

(rd-entry rd-fail-line "fail_line" () "the line the read stopped on" (rds fail-line))
(rd-entry rd-fail-arg "fail_arg" () "the detail of RD-FAILED" (rds fail-arg))
(rd-entry rd-ntop "ntop" () "the top-level forms read" (rds ntop))
(rd-entry rd-top "top" (i) "top-level form I" (declare (type u32 i)) (if (< i +rd-tops+) (rds top i) 0))
(rd-entry rd-top-end "top_end" (i)
  "the place in the text after top-level form I"
  (declare (type u32 i))
  (if (< i +rd-tops+) (rds top-end i) 0))

(defmacro rd-field-entry (name c-name slot type)
  `(rd-entry ,name ,c-name (i)
     ,(format nil "~A of object I" slot)
     (declare (type u32 i))
     (if (< i +rd-objs+) (rds ,slot i) (the ,type 0))))

(rd-field-entry rd-kind "kind" kind u8)
(rd-field-entry rd-a "a" a u32)
(rd-field-entry rd-b "b" b u32)
(rd-field-entry rd-iv "iv" iv s64)
(rd-field-entry rd-mark "mark" mark u8)
(rd-field-entry rd-line "line" oline u32)
(rd-field-entry rd-pkp "pkp" pkp u32)
(rd-field-entry rd-pkl "pkl" pkl u32)

(rd-entry rd-pool-byte "pool_byte" (i)
  "byte I of the names and strings"
  (declare (type u32 i))
  (if (< i +rd-pool+) (rds pool i) 0))

(rd-entry rd-limb "limb" (i)
  "limb I of the integers above 64 bits"
  (declare (type u32 i))
  (if (< i +rd-limbs+) (rds limb i) 0))
