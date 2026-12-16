;;;; vrdefs.lisp - the VR4300's definitions its other files use: Status's bits, the mode, coprocessor usability, physical accesses.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; Translated from [AETHER64] include/aether64/r4300.h (the Status and
;;;; Cause fields) and src/cpu/cpu_internal.h (cpu_kernel_mode,
;;;; cpu_cop_usable), interp.c (allow_64bit); [VR4300UM] ch. 6 "Exception
;;;; Processing" for the fields. Loaded before mips1.lisp when vr4300 is a
;;;; model (files.cmake): the shared bodies expand these macros.
;;;;
;;;; LLE only (src/sys/n64/README.md, "HLE and LLE"; grep ';; LLE:'):
;;;;   - COP0 unusable in user and supervisor mode with Status.CU0 clear
;;;;     (WITH-COP 0): commercial games run in kernel mode. (The 64-bit
;;;;     operations reserved in 32-bit user mode, OP64, are mips3.lisp's.)

(in-package :isa.mips)

;;; ---- Status and Cause ([AETHER64] r4300.h) -----------------------------------------

(defconstant +vr-ie+ #x1)               ; interrupts enabled
(defconstant +vr-exl+ #x2)              ; exception level
(defconstant +vr-erl+ #x4)              ; error level
(defconstant +vr-ksu+ #x18)             ; 0 kernel, 1 supervisor, 2 user
(defconstant +vr-ux+ #x20)              ; 64-bit addressing in user mode
(defconstant +vr-sx+ #x40)              ; in supervisor mode
(defconstant +vr-kx+ #x80)              ; in kernel mode
(defconstant +vr-bev+ #x400000)         ; the bootstrap vectors
(defconstant +vr-re+ #x2000000)         ; reverse endian in user mode
(defconstant +vr-fr+ #x4000000)         ; 32 FPRs of 64 bits
(defconstant +vr-cu0+ #x10000000)       ; COP0 usable (CU1 << 1 ...)
(defconstant +vr-bd+ #x80000000)        ; Cause.BD
(defconstant +vr-ip7+ #x8000)           ; Cause.IP7, the timer

;; the Status register (COP0 12) and Cause (13), 32 bits
(defmacro vr-status () '(aref (mips-cop0 cpu) 12))
(defmacro vr-cause () '(aref (mips-cop0 cpu) 13))

(defun vr4300-mode (status)
  "the privilege mode of STATUS: 0 kernel (KSU 0, or EXL or ERL), 1
   supervisor, 2 user (KSU 3, undefined, is user)"
  (declare (type (unsigned-byte 32) status))
  (cond ((/= (logand status (logior +vr-exl+ +vr-erl+)) 0) 0)
        ((= (logand status +vr-ksu+) 0) 0)
        ((= (logand status +vr-ksu+) 8) 1)
        (t 2)))

(defun vr4300-wide-p (status)
  "is 64-bit addressing on in STATUS's mode (KX, SX or UX)"
  (declare (type (unsigned-byte 32) status))
  (case (vr4300-mode status)
    (0 (/= (logand status +vr-kx+) 0))
    (1 (/= (logand status +vr-sx+) 0))
    (t (/= (logand status +vr-ux+) 0))))

;; (with-cop n body...): BODY when coprocessor N is usable (Status.CUn),
;; else a coprocessor unusable exception with Cause.CE N. COP0 is also
;; usable in kernel mode ([AETHER64] cpu_cop_usable).
(defmacro with-cop (n &body body)
  (let ((body1 (if (cdr body) `(progn ,@body) (car body))))
    (if (= n 0)
        `(build-case (:hle ,body1)
                     ;; LLE: COP0 refused in user or supervisor mode (games run in kernel mode)
                     (t (if (or (/= (logand (vr-status) +vr-cu0+) 0) (= (vr4300-mode (vr-status)) 0))
                            ,body1
                            (raise :cop-unusable :unit 0))))
        `(if (/= (logand (vr-status) ,(ash +vr-cu0+ n)) 0)
             ,body1
             (raise :cop-unusable :unit ,n)))))

;;; ---- gaps: what the description refuses or counts ----------------------------------------
;;;
;;; A thing that the sources do not describe gets a name, a gap. A refused
;;; gap raises :unsupported (+exc-unsupported+, mips-why the gap): no
;;; exception vector takes it, and the machine stops. A counted gap lets the
;;; instruction complete as [AETHER64] does. Each one is counted in
;;; mips-gaps, and the first time it occurs the kit says its name.

(defconstant +vr-gap-pc64+ 0)           ; refused (HLE): a pc that is not a sign-extended 32-bit address
(defconstant +vr-gap-hle-mode+ 1)       ; refused: an HLE build's access outside 32-bit kernel mode
(defconstant +vr-gap-div-sign+ 2)       ; counted: DIV, bits 63 and 31 of the divisor differ
(defconstant +vr-gap-watch+ 3)          ; counted: WatchLo enables a watch, no exception is raised
(defconstant +vr-gap-ksu3+ 4)           ; counted: Status.KSU 3 (undefined) runs as user mode

(defun vr4300-gap-name (n)
  "say the name of gap N"
  (declare (type (unsigned-byte 8) n))
  (case n
    (0 (host-write-string "an HLE build's pc is 32 bits: a jump, a branch, an ERET or a fall-through to an address that is not a sign-extended 32-bit one is refused"))
    (1 (host-write-string "an HLE build describes only 32-bit kernel mode and xkphys: an access in another mode, or with KX at another 64-bit address, is refused"))
    (2 (host-write-string "DIV with bits 63 and 31 of the divisor different: the console's quotient is not known, LO and HI are aether64's"))
    (3 (host-write-string "WatchLo enables a watch: the watch exception is not described, none is raised"))
    (t (host-write-string "Status.KSU is 3 (undefined): the mode is user mode, as aether64's"))))

(defun vr4300-gap (cpu n)
  "count gap N; the first time, say its name"
  (declare (type mips cpu) (type (unsigned-byte 8) n))
  (let ((k (aref (mips-gaps cpu) n)))
    (when (= k 0)
      (host-write-string "vr4300: ") (vr4300-gap-name n) (host-newline))
    (setf (aref (mips-gaps cpu) n) (min (+ k 1) #xFFFFFFFF))
    nil))

(defun vr4300-refuse (cpu n)
  "refuse gap N: count it, and leave +exc-unsupported+ pending with mips-why N"
  (declare (type mips cpu) (type (unsigned-byte 8) n))
  (vr4300-gap cpu n)
  (setf (mips-why cpu) n)
  (with-isa (vr4300) (raise :unsupported))
  nil)

;; is the 64-bit address V a sign-extended 32-bit one
(defmacro vr-addr32-p (v) `(= ,v (wrap 64 (sext 32 ,v))))

;; A jump's target as a call effect (core's DEFCALL, src/core/call.lisp):
;; every place it reads or writes is declared, so that isel and fnprove can
;; take the call as a described effect, its body unread
;; (tests/isa/mips/vrcall.lisp holds the body to the declaration in each
;; build). It reads no memory and no register; in an HLE build a refused
;; target writes the gap's count, why and the pending exception
;; (VR4300-REFUSE: +exc-unsupported+; the gap's name is said once on the
;; kit's output), in an LLE build every target writes nnpcx. It never
;; stalls, halts or yields, and a jump ends its block by its own write of
;; nnpc, not by this call.
(defcall vr4300-pc-target (cpu mips) ((v (unsigned-byte 64))) (unsigned-byte 32)
  (:memory nil
   :channels (:read (gaps) :write (exc why gaps nnpcx))
   :blocking nil
   :registers nil
   :flags nil
   :end-block nil
   :doc "the pc slot's value (32 bits) for the 64-bit target address V, its x
         word to nnpcx (state.lisp VR-PC64); in an HLE build, a V that is not a
         sign-extended 32-bit address is refused (+vr-gap-pc64+)")
  (build-case
    (:hle (unless (vr-addr32-p v) (vr4300-refuse cpu +vr-gap-pc64+)))
    ;; LLE: the 64-bit pc (no game runs from a 64-bit address)
    (t (setf (mips-nnpcx cpu) (vr-x v))))
  (wrap 32 v))

;;; ---- physical memory ------------------------------------------------------------------
;;;
;;; What the VR4300 reads and writes at a physical address outside an
;;; instruction's MEM (its fetch, its cache lines): the machine's bus
;;; (bus.lisp), else the flat memory, big-endian.

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun vr-bus-fn (dir n)
    "the machine's bus function DIR (READ or WRITE) of N bits"
    (intern (format nil "~A-~A~D" (symbol-name *mips-bus*) dir n) (symbol-package *mips-bus*))))

(defmacro vr-phys-read (n a)
  (if *mips-bus*
      `(,(vr-bus-fn "READ" n) (wrap 32 ,a))
      `(mem-read ,n (wrap 32 ,a) :be)))

;; for N 8 and 16, V is the data lines (state.lisp SET-MEM-LANES)
(defmacro vr-phys-write (n a v)
  (cond (*mips-bus* `(,(vr-bus-fn "WRITE" n) (wrap 32 ,a) (wrap ,(if (< n 32) 32 n) ,v)))
        ((< n 32) (let ((g (gensym "A")))
                    `(let ((,g (wrap 32 ,a)))
                       (mem-write ,n ,g (ldb (byte ,n (* 8 (- ,(- 4 (/ n 8)) (logand ,g ,(- 4 (/ n 8)))))) ,v) :be))))
        (t `(mem-write ,n (wrap 32 ,a) ,v :be))))
