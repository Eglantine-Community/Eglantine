;;;; rtti_many.lisp - thousands of vtables read, each found again by its address through the reader's indexes.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;; The reader (src/core/rtti.lisp, "Bounds and lookups") on a hand-built Itanium image (sysv-x86-64: 8-byte
;; pointers, little-endian) of 4096 classes, four to a hierarchy (a __class root, then each a __si of the one
;; before), each with one primary vtable [offset to top 0][type_info][its own function][its hierarchy's
;; function] and a 0 word after it ([ITANIUMCXX] 2.5.2, 2.9.4). Every vtable is found by its address point and
;; every class by its type_info and by its name's hash, each answer the one a walk over the reader's arrays
;; gives; an address that is no address point (a slot, a type_info, a name, below the read-only data, its end,
;; past the image, 0, all ones) finds none. A reader of smaller capacities keeps what fits and counts each
;; addition it refused, beside its capacity; on MSVC x64 ([MSVCRTTI]) too, whose bases had no bound.

(in-package :core)

(defconstant +many+ 4096)
(defconstant +morg+ #x100000)
(defconstant +msize+ #x74000)
;; the code #x100000-#x120000, the read-only data #x120000-#x172000, the image to #x174000
(defconstant +mro+ #x120000)
(defconstant +mro-hi+ #x172000)
(defconstant +mimg-hi+ #x174000)

(declaim (type (simple-array u8 (#x74000)) *mimg*))
(defparameter *mimg* (make-array #x74000 :element-type '(unsigned-byte 8) :initial-element 0))

(defun many-read (n a)
  "the little-endian N-byte value at guest address A of the image (0 outside it)"
  (declare (type u64 n a))
  (let ((v 0))
    (declare (type u64 v))
    (dotimes (k n)
      (let ((o (- (+ a k) +morg+)))
        (when (and (>= o 0) (< o +msize+))
          (setq v (logior v (ash (aref *mimg* o) (* 8 k)))))))
    v))

(defun many-put (n a v)
  (dotimes (k n) (setf (aref *mimg* (+ (- a +morg+) k)) (ldb (byte 8 (* 8 k)) v))))

(defun many-str (a s)
  (loop for ch across s for k from 0 do (setf (aref *mimg* (+ (- a +morg+) k)) (char-code ch)))
  (setf (aref *mimg* (+ (- a +morg+) (length s))) 0))

;; class K: its type_info, its name (a mangled name: its length, then K and five digits), its vtable's address
;; point, its own function and its hierarchy's (K / 4)
(defun m-ti (k) (+ +mro+ (* 24 k)))
(defun m-name-at (k) (+ +mro+ #x18000 (* 16 k)))
(defun m-name (k) (format nil "6K~5,'0D" k))
(defun m-ap (k) (+ +mro+ #x29000 (* 40 k) 16))
(defun m-own (k) (+ +morg+ (* 16 (1+ k))))
(defun m-hier (k) (+ +morg+ #x18000 (* 16 (floor k 4))))
;; the vptrs of the __class and __si type_infos (the type_info classes' vtables), learnt by the reader
(defconstant +m-class-tiv+ #x148000)
(defconstant +m-si-tiv+ #x148040)

(dotimes (k +many+)
  (many-str (m-name-at k) (m-name k))
  (if (zerop (mod k 4))
      (progn (many-put 8 (m-ti k) +m-class-tiv+) (many-put 8 (+ (m-ti k) 8) (m-name-at k)))
      (progn (many-put 8 (m-ti k) +m-si-tiv+) (many-put 8 (+ (m-ti k) 8) (m-name-at k))
             (many-put 8 (+ (m-ti k) 16) (m-ti (1- k)))))
  (many-put 8 (- (m-ap k) 16) 0) (many-put 8 (- (m-ap k) 8) (m-ti k))
  (many-put 8 (m-ap k) (m-own k)) (many-put 8 (+ (m-ap k) 8) (m-hier k)))

(define-rtti rk :abi sysv-x86-64 :read many-read :classes 8192 :vtables 8192 :bases 8192 :sites 16)

(rk-reset)
(rk-ranges +morg+ +mimg-hi+ +mro+ +mro-hi+ +morg+ +mro+)
(format t "sysv-x86-64, ~D classes: learnt ~D of 3 (the image has no __vmi); ~D vtables~%" +many+ (rk-learn) (rk-scan))
(rk-finish)
(format t "  ~D classes, ~D vtables, ~D bases; refused~{ ~D~}~%" rk-ncls rk-nvt rk-nbase
        (loop for k below 4 collect (aref rk-refused k)))

;; the walk's answers: each address point's first vtable, each type_info's and name hash's first class
(defun walk-first (n keys)
  (let ((h (make-hash-table)))
    (dotimes (i n) (unless (gethash (aref keys i) h) (setf (gethash (aref keys i) h) i)))
    h))

(let ((vts (walk-first rk-nvt rk-vt-ap)) (tis (walk-first rk-ncls rk-cls-ti)) (hs (walk-first rk-ncls rk-cls-hash))
      (laid 0) (back 0) (cls 0) (named 0) (probes 0) (same 0))
  ;; each vtable where the image put it, of the class whose type_info it names, found again by its address
  (dotimes (k +many+)
    (let ((v (rk-vtable-of (m-ap k))) (c (rk-class (m-ti k) 0)))
      (when (and (/= v #xFFFFFFFF) (= (aref rk-vt-ap v) (m-ap k)) (= (aref rk-vt-class v) c)
                 (= (aref rk-vt-nslots v) 2) (= (rk-slot (m-ap k) 0) (m-own k)) (= (rk-slot (m-ap k) 1) (m-hier k)))
        (incf laid))
      (when (= (rk-vtable-of (aref rk-vt-ap k)) k) (incf back))
      (when (and (/= c #xFFFFFFFF) (= (aref rk-cls-ti c) (m-ti k))) (incf cls))
      (when (= (rk-class-by-hash (rtti-name-hash (m-name k))) c) (incf named))))
  (format t "  the image's vtables found where laid, their class and slots: ~D of ~D~%" laid +many+)
  (format t "  each vtable found again by its address point: ~D of ~D~%" back rk-nvt)
  (format t "  each class by its type_info: ~D, by its name's hash: ~D; still ~D classes~%" cls named rk-ncls)
  ;; every lookup the walk's answer, on address points and on addresses that are none
  (flet ((same (got want)
           (incf probes)
           (when (= got want) (incf same))))
    (dotimes (k +many+)
      (dolist (a (list (m-ap k) (+ (m-ap k) 8) (- (m-ap k) 8) (m-ti k) (m-name-at k)))
        (same (rk-vtable-of a) (gethash a vts #xFFFFFFFF)))
      (same (rk-class (m-ti k) 0) (gethash (m-ti k) tis #xFFFFFFFF))
      (let ((h (rtti-name-hash (m-name k)))) (same (rk-class-by-hash h) (gethash h hs #xFFFFFFFF)))))
  (format t "  lookups that answer as the walk: ~D of ~D~%" same probes))

;; addresses that are no address point, each named
(dolist (x (list (list "a vtable's second slot" (+ (m-ap 7) 8)) (list "a vtable's type_info word" (- (m-ap 7) 8))
                 (list "a type_info" (m-ti 7)) (list "a class name" (m-name-at 7))
                 (list "below the read-only data" (- +mro+ 8)) (list "the read-only data's end" +mro-hi+)
                 (list "past the image" +mimg-hi+) (list "0" 0) (list "all ones" #xFFFFFFFFFFFFFFFF)))
  (let ((v (rk-vtable-of (second x))))
    (format t "  ~A, #x~X: ~:[vtable ~D~;none~]~%" (first x) (second x) (= v #xFFFFFFFF) v)))

;; the index of the address points: its slots, and the longest run of filled ones a probe may cross
(let ((run 0) (best 0) (filled 0))
  (dotimes (s (length rk-vt-index))
    (if (/= (aref rk-vt-index s) 0) (progn (incf filled) (incf run) (setq best (max best run))) (setq run 0)))
  (format t "  the vtables' index: ~D of ~D slots filled, the longest run ~D~%" filled (length rk-vt-index) best))

;; the decisions and a hook, through the indexes
(flet ((dv (what fact vptr off)
         (let ((k (rk-devirt fact vptr off)))
           (format t "  ~A: ~[none~;direct~;guarded on the vptr~;guarded on the slot~]~@[, target #x~X~], why ~D~%"
                   what k (and (/= k 0) rk-target) rk-why))))
  (dv "class 2049's vptr proven, slot 0" 1 (m-ap 2049) 0)
  (dv "class 4095's vptr seen (a leaf), slot 1" 2 (m-ap 4095) 8)
  (dv "class 1's vptr seen, slot 1 (one function in its hierarchy)" 2 (m-ap 1) 8)
  (dv "vptr unknown, slot 0 (every vtable's, all different)" 0 0 0)
  (dv "a vptr past the image" 1 +mimg-hi+ 0))
(let* ((c (rk-class-by-hash (rtti-name-hash (m-name 4)))) (n (rk-hook-slots c 1)))
  (format t "  hook on class 4's slot 1: class ~D, ~D slot(s):~{ #x~X~}~%" c n
          (loop for j below n collect (aref rk-sites j))))

;; a reader of smaller capacities on the same image: what fits kept, each addition past a capacity refused and
;; counted beside it
(define-rtti rs :abi sysv-x86-64 :read many-read :classes 1500 :vtables 1000 :bases 600 :sites 2)
(rs-reset)
(rs-ranges +morg+ +mimg-hi+ +mro+ +mro-hi+ +morg+ +mro+)
(rs-learn) (rs-scan) (rs-finish)
(format t "a reader of ~D vtables, ~D classes, ~D bases, ~D sites: ~D vtables, ~D classes, ~D bases~%"
        rs-max-vtables rs-max-classes rs-max-bases rs-max-sites rs-nvt rs-ncls rs-nbase)
(format t "  refused: ~D vtables, ~D classes, ~D bases~%" (aref rs-refused 0) (aref rs-refused 1) (aref rs-refused 2))
(let ((kept 0) (none 0))
  (dotimes (k +many+)
    (let ((v (rs-vtable-of (m-ap k))))
      (if (< k rs-max-vtables) (when (= v k) (incf kept)) (when (= v #xFFFFFFFF) (incf none)))))
  (format t "  the kept vtables found by address: ~D; the refused ones none: ~D~%" kept none))
(let* ((c (rs-class-by-hash (rtti-name-hash (m-name 4)))) (n (rs-hook-slots c 1)))
  (format t "  hook on class 4's slot 1: ~D slot(s) of ~D, ~D refused~%" n rs-max-sites (aref rs-refused 3)))
(rs-reset)
(format t "  reset: ~D vtables, ~D classes, refused~{ ~D~}; class 4's vtable by address: ~D~%" rs-nvt rs-ncls
        (loop for k below 4 collect (aref rs-refused k)) (rs-vtable-of (m-ap 4)))

;;; ---- MSVC x64: A; B : A; C : B, read by a reader of one base ---------------------------------------
;; the image base #x100000 (the code range above, empty), read-only data #x102000-#x104000; every reference a
;; 32-bit offset from the base, the locator's pSelf its own. C's BaseClassArray is C, B, A: two bases
(define-rtti rm1 :abi win64 :read many-read :classes 8 :vtables 8 :bases 1 :sites 4)
(let* ((b +morg+) (ro #x102000)
       (td-a (+ ro #x100)) (td-b (+ ro #x140)) (td-c (+ ro #x180))
       (chd-a (+ ro #x200)) (bca-a (+ ro #x220)) (bcd-a (+ ro #x240))
       (chd-b (+ ro #x280)) (bca-b (+ ro #x2A0)) (bcd-b (+ ro #x2C0))
       (chd-c (+ ro #x300)) (bca-c (+ ro #x320)) (bcd-c (+ ro #x340))
       (col-a (+ ro #x380)) (col-b (+ ro #x3A0)) (col-c (+ ro #x3C0))
       (vt-c (+ ro #x400)) (vt-b (+ ro #x420)) (vt-a (+ ro #x440)))
  (flet ((rva (a v) (many-put 4 a (- v b)))
         (f (k) (+ #x101000 (* 16 k)))
         (bcd (at td contained chd)
           (many-put 4 at (- td b)) (many-put 4 (+ at 4) contained) (many-put 4 (+ at 12) #xFFFFFFFF)
           (many-put 4 (+ at 20) #x40) (many-put 4 (+ at 24) (- chd b))))
    (many-put 8 td-a (+ ro #xF00)) (many-str (+ td-a 16) ".?AVA@@")
    (many-put 8 td-b (+ ro #xF00)) (many-str (+ td-b 16) ".?AVB@@")
    (many-put 8 td-c (+ ro #xF00)) (many-str (+ td-c 16) ".?AVC@@")
    (bcd bcd-a td-a 0 chd-a) (bcd bcd-b td-b 1 chd-b) (bcd bcd-c td-c 2 chd-c)
    (many-put 4 (+ chd-a 8) 1) (rva (+ chd-a 12) bca-a) (rva bca-a bcd-a)
    (many-put 4 (+ chd-b 8) 2) (rva (+ chd-b 12) bca-b) (rva bca-b bcd-b) (rva (+ bca-b 4) bcd-a)
    (many-put 4 (+ chd-c 8) 3) (rva (+ chd-c 12) bca-c) (rva bca-c bcd-c) (rva (+ bca-c 4) bcd-b)
    (rva (+ bca-c 8) bcd-a)
    (dolist (c (list (list col-a td-a chd-a) (list col-b td-b chd-b) (list col-c td-c chd-c)))
      (many-put 4 (first c) 1) (rva (+ (first c) 12) (second c)) (rva (+ (first c) 16) (third c))
      (rva (+ (first c) 20) (first c)))
    (many-put 8 vt-c col-c) (many-put 8 (+ vt-c 8) (f 1))
    (many-put 8 vt-b col-b) (many-put 8 (+ vt-b 8) (f 2))
    (many-put 8 vt-a col-a) (many-put 8 (+ vt-a 8) (f 3)))
  (rm1-reset)
  (rm1-ranges #x100000 #x104000 #x102000 #x104000 #x101000 #x102000)
  (format t "win64, a reader of ~D base: ~D vftables~%" rm1-max-bases (rm1-scan))
  (rm1-finish)
  (dotimes (c rm1-ncls)
    (format t "  class ~D: ~D base(s)~{ ~D~}, ~D derived, vftable at #x~X~%" c (aref rm1-cls-nbase c)
            (loop for j below (aref rm1-cls-nbase c) collect (aref rm1-base-cls (+ (aref rm1-cls-base0 c) j)))
            (aref rm1-cls-derived c) (aref rm1-vt-ap (aref rm1-cls-vt c))))
  (format t "  ~D base(s) kept, ~D refused; C by its name's hash: class ~D~%" rm1-nbase (aref rm1-refused 2)
          (rm1-class-by-hash (rtti-name-hash ".?AVC@@"))))
