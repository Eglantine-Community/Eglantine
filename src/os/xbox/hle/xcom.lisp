;;;; xcom.lisp - QueryApiImpl: the GDK's API areas as COM objects whose vtables hold HLE thunks (xgameruntime.dll).
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Facts from [BLACKWALL2] (xgameruntime_shim.cpp's QueryApiImpl, xgr_api_tables.cpp's tables):
;;;; - Most of the runtime's API is reached by QueryApiImpl(api_id, riid, out): both ids are GUIDs the guest
;;;;   points to; a null one is E_POINTER; *out is set to null first; an area that is not known, or an riid it
;;;;   does not accept, is E_NOINTERFACE (80004002h); else *out is the area's object and the result S_OK.
;;;;   An area accepts its own id, the other ids the table names, and IUnknown. The objects live as long
;;;;   as the process: Release frees nothing.
;;;; - An object is a pointer to a vtable. Slots 0 to 2 are IUnknown (QueryInterface, AddRef, Release); the
;;;;   others are the area's methods, each called with the object first and then the arguments of the flat
;;;;   export of the same name (XUserGetId(user, &id) is slot(this, user, &id)), the win64 ABI.
;;;; - The slot orders are Blackwall's table order. They are the ones its tests call, and the layout is not
;;;;   the console's public one *(unverified: no source of the console's own vtables)*.
;;;;
;;;; Ours: an object is 16 bytes of the title's heap (the vtable's address, the area's number), its vtable
;;;; 8 bytes a slot, made at the first query. A slot that is a flat export is an adapter: it moves the
;;;; arguments one place down (RCX <- RDX, ..., the stack arguments one eightbyte) and runs the flat body.
;;;; A slot with no method is E_NOTIMPL, and the thunk says its name once.
;;;;
;;;;   (defxarea :user ("01ACD177-91F9-4763-A38E-CCBB55CE32E0" "079415E3-...")
;;;;     "XUserAddAsync"                       ; the flat export of that name
;;;;     (:method "GetThing" ((a :u32) (b :addr)) body...)   ; a method with no flat export
;;;;     nil)                                  ; a slot nothing implements

(in-package :os.xbox)

(defconstant +e-nointerface+ #x80004002)
(defconstant +e-notimpl+ #x80004001)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defvar *xareas* nil "((keyword (guid-string ...) (slot ...)) ...), in the order defined")
  (defvar *xcom-adapters* nil "the flat exports that have an adapter thunk")

  (defun guid-words (s)
    "the four little-endian u32 words of the GUID text S (8-4-4-4-12)"
    (let* ((h (remove #\- s))
           (b (loop for i from 0 below 32 by 2 collect (parse-integer h :start i :end (+ i 2) :radix 16)))
           (d1 (+ (ash (nth 0 b) 24) (ash (nth 1 b) 16) (ash (nth 2 b) 8) (nth 3 b)))
           (d2 (+ (ash (nth 4 b) 8) (nth 5 b)))
           (d3 (+ (ash (nth 6 b) 8) (nth 7 b))))
      (list d1 (+ d2 (ash d3 16))
            (+ (nth 8 b) (ash (nth 9 b) 8) (ash (nth 10 b) 16) (ash (nth 11 b) 24))
            (+ (nth 12 b) (ash (nth 13 b) 8) (ash (nth 14 b) 16) (ash (nth 15 b) 24)))))

  (defun xcom-arity (name)
    (length (getf (xdll-proto "xgameruntime.dll" name) :args)))

  (defun xarea-ids (a) (remove-if-not #'stringp (second a)))
  (defun xarea-api (a)
    (let ((o (find-if #'consp (second a)))) (if o (second o) (first (xarea-ids a)))))

  (defun xcom-thunk-name (kind name) (format nil "$com$~A$~A" kind name)))

;; the flat export NAME run as a method: its arguments moved down by the object, then its body
(defmacro defxcom-adapter (name)
  (unless (member name *xcom-adapters* :test #'string=)
    (push name *xcom-adapters*)
    (let* ((n (xcom-arity name)) (sym (intern (format nil "HLE/~A" (string-upcase name)) :os.xbox)))
      (unless (xdll-proto "xgameruntime.dll" name) (error "xcom: ~A has no prototype in the table" name))
      `(defxhle "xgameruntime.dll" ,(xcom-thunk-name "flat" name) :ret :u64 :args ()
         (com-shift ,(+ n 1))
         (,sym)
         (gpr 0)))))

(defun com-shift (nargs)
  "the call's NARGS arguments (the object first) moved down one place, the object dropped"
  (declare (type u32 nargs))
  (setf (gpr 1) (gpr 2) (gpr 2) (gpr 8) (gpr 8) (gpr 9))
  (let ((sp (gpr 4)))
    (declare (type u64 sp))
    (when (>= nargs 5) (setf (gpr 9) (mem-read 64 (+ sp 40) :le)))
    (dotimes (j (if (> nargs 5) (- nargs 5) 0))
      (mem-write 64 (+ sp 40 (* 8 j)) (mem-read 64 (+ sp 40 (* 8 (+ j 1))) :le) :le)))
  nil)

(defmacro defxarea (area ids &rest slots)
  "the API area AREA (a keyword) with its interface GUID texts IDS (the first is the API's id too, unless the list
   ends with (:api \"guid\")) and its slots 3 on"
  (let ((forms nil) (keys nil) (k 3))
    ;; (:repeat N form): the slot FORM N times
    (setq slots (loop for s in slots
                      append (if (and (consp s) (eq (first s) :repeat))
                                 (loop repeat (second s) collect (third s))
                                 (list s))))
    (dolist (s slots)
      (cond ((null s)
             (push (xcom-thunk-name "notimpl" "slot") keys))
            ((stringp s)
             (push `(defxcom-adapter ,s) forms)
             (push (xcom-thunk-name "flat" s) keys))
            ((and (consp s) (eq (first s) :thunk))
             ;; (:thunk "key"): an HLE function of the DLL that has its own name, called as it is
             (push (second s) keys))
            ((and (consp s) (eq (first s) :method))
             (destructuring-bind (name args &rest body) (rest s)
               (let ((tn (xcom-thunk-name (string-downcase (symbol-name area)) name)))
                 (push `(defxhle "xgameruntime.dll" ,tn :ret :u64 :args ((this :addr) ,@args) ,@body) forms)
                 (push tn keys))))
            (t (error "defxarea ~A: bad slot ~S" area s)))
      (incf k))
    `(progn
       ,@(nreverse forms)
       (eval-when (:compile-toplevel :load-toplevel :execute)
         (setf *xareas* (append (remove ,area *xareas* :key #'first)
                                (list (list ,area ',ids ',(nreverse keys)))))))))

;;; ---- IUnknown and the unimplemented slot ----------------------------------------------------

(defxhle "xgameruntime.dll" "$com$IUnknown$AddRef" :ret :u64 :args ((this :addr)) 1)
(defxhle "xgameruntime.dll" "$com$IUnknown$Release" :ret :u64 :args ((this :addr)) 1)
(defxhle "xgameruntime.dll" "$com$notimpl$slot" :ret :u64 :args () +e-notimpl+)
