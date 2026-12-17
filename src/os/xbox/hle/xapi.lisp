;;;; xapi.lisp - QueryApiImpl's body, made from the areas the files before it define (xcom.lisp's defxarea).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; The last body file: the area's numbers are the order of their definition. An object is made at its first
;;;; query (xcom.lisp's layout) and kept; a state reset forgets them (the title's heap is its own).

(in-package :os.xbox)

(defconstant +area-max+ 24)
(declaim (type (simple-array u64 (24)) *com-objects*))
(defparameter *com-objects* (make-array 24 :element-type 'u64 :initial-element 0))

(defun xapi-reset ()
  (dotimes (i +area-max+) (setf (aref *com-objects* i) 0))
  nil)

(defmacro define-xareas ()
  (let* ((areas *xareas*) (n (length areas))
         (groups (remove-duplicates (mapcar #'xarea-api areas) :test #'string= :from-end t)))
    (when (> n 24) (error "~D API areas: more than 24" n))
    `(progn
       ;; the API (a group of areas: one id, several interfaces) an id is (255: none)
       (defun com-group-of (w0 w1 w2 w3)
         (declare (type u64 w0 w1 w2 w3))
         (cond
           ,@(loop for g in groups for i from 0
                   collect (destructuring-bind (a b c d) (guid-words g)
                             `((and (= w0 ,a) (= w1 ,b) (= w2 ,c) (= w3 ,d)) ,i)))
           (t 255)))
       (defun com-group (area)
         (declare (type u64 area))
         (case area
           ,@(loop for a in areas for i from 0
                   collect `(,i ,(position (xarea-api a) groups :test #'string=)))
           (otherwise 255)))
       ;; 1 when AREA's interface is the id, or IUnknown
       (defun com-accepts (area w0 w1 w2 w3)
         (declare (type u64 area w0 w1 w2 w3))
         (if (or (and (= w0 0) (= w1 0) (= w2 192) (= w3 #x46000000))
                 (case area
                   ,@(loop for a in areas for i from 0
                           collect `(,i (or ,@(mapcar (lambda (g) (destructuring-bind (a b c d) (guid-words g)
                                                                   `(and (= w0 ,a) (= w1 ,b) (= w2 ,c) (= w3 ,d))))
                                                      (xarea-ids a)))))
                   (otherwise nil)))
             1 0))
       ;; the area of the API GROUP that has the interface (255: none)
       (defun com-interface (group w0 w1 w2 w3)
         (declare (type u64 group w0 w1 w2 w3))
         (let ((r 255))
           (declare (type u64 r))
           (dotimes (a ,n)
             (when (and (= r 255) (= (com-group a) group) (= (com-accepts a w0 w1 w2 w3) 1)) (setq r a)))
           r))
       (defun com-slots (area)
         (declare (type u64 area))
         (case area
           ,@(loop for a in areas for i from 0 collect `(,i ,(+ 3 (length (third a)))))
           (otherwise 0)))
       (defun com-fill (area vt)
         (declare (type u64 area vt))
         (mem-write 64 vt (+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of "xgameruntime.dll" "$com$IUnknown$QueryInterface")))) :le)
         (mem-write 64 (+ vt 8) (+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of "xgameruntime.dll" "$com$IUnknown$AddRef")))) :le)
         (mem-write 64 (+ vt 16) (+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of "xgameruntime.dll" "$com$IUnknown$Release")))) :le)
         (case area
           ,@(loop for a in areas for i from 0
                   collect `(,i ,@(loop for k in (third a) for j from 3
                                        collect `(mem-write 64 (+ vt ,(* 8 j))
                                                            (+ +thunk-base+ (* 16 (hle-resolve ,(import-key-of "xgameruntime.dll" k))))
                                                            :le))))
           (otherwise nil))
         nil))))

(define-xareas)

(defun com-object (area)
  "the object of API area AREA, made at its first use -> its address, 0 when the heap is full"
  (declare (type u64 area))
  (when (= (aref *com-objects* area) 0)
    (let ((o (heap-alloc 16)) (vt (heap-alloc (* 8 (com-slots area)))))
      (declare (type u64 o vt))
      (unless (or (= o 0) (= vt 0))
        (com-fill area vt)
        (mem-write 64 o vt :le)
        (mem-write 64 (+ o 8) area :le)
        (setf (aref *com-objects* area) o))))
  (aref *com-objects* area))

(defun guid-word (p k) (declare (type u64 p k)) (mem-read 32 (+ p (* 4 k)) :le))

(defun com-query (group riid out)
  "the object of API GROUP's interface RIID written to OUT -> an HRESULT"
  (declare (type u64 group riid out))
  (mem-write 64 out 0 :le)
  (let ((area (com-interface group (guid-word riid 0) (guid-word riid 1) (guid-word riid 2) (guid-word riid 3))))
    (if (= area 255)
        +e-nointerface+
        (let ((o (com-object area)))
          (if (= o 0) +e-outofmemory+ (progn (mem-write 64 out o :le) 0))))))

(defxhle "xgameruntime.dll" "$com$IUnknown$QueryInterface" :ret :u64 :args ((this :addr) (riid :addr) (out :addr))
  (if (or (= riid 0) (= out 0))
      +e-pointer+
      (com-query (com-group (mem-read 64 (+ this 8) :le)) riid out)))

(defxhle "xgameruntime.dll" "QueryApiImpl"
  (if (or (= api-id 0) (= riid 0) (= out-impl 0))
      +e-pointer+
      (let ((g (com-group-of (guid-word api-id 0) (guid-word api-id 1) (guid-word api-id 2) (guid-word api-id 3))))
        (mem-write 64 out-impl 0 :le)
        (if (= g 255) +e-nointerface+ (com-query g riid out-impl)))))
