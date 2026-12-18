;;;; libultra.lisp - libultra's functions found in a game's code by their words (:via :match), and their HLE.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; An N64 game links libultra (and IDO's libc routines) statically and
;;;; ships no symbols: an HLE of one of its functions finds it by its code.
;;;;
;;;;   (defultra "bzero" :ret :void :args ((dst :addr) (n :u32))
;;;;     :patterns (PATTERN...)            ; or :pattern PATTERN, one schedule
;;;;     [:install :thunk|:inline]         ; default :any
;;;;     [:effects ((:writes dst n))]      ; default :any (src/core/hook.lisp)
;;;;     [:inline (:fill dst n 0)]         ; a call site's specialised form
;;;;     [:clobbers (REG...)|:abi]         ; default v0 (v0, v1 for 64 bits) by :ret
;;;;     body...)
;;;;
;;;; declares the function in the shared grammar of hooks (src/core/hook.lisp;
;;;; the O32 ABI, :abi :mips-o32: the arguments in a0-a3, the result in v0) with
;;;; :via :match, each pattern in the MIPS assembler's syntax (MIPS-SIGPAT,
;;;; src/isa/mips/asm.lisp: `_` any operand, `%name` a captured one, `*` any
;;;; word), one for each instruction schedule seen. The N64 supports :via
;;;; :match only, and takes a site over by :thunk or :inline (default :any,
;;;; which is :inline in a recompiled run).
;;;;
;;;; The body runs with CPU the VR4300's state and each argument bound to its
;;;; register narrowed to its type (an :addr, :u32 or :i32 as 32 bits, the
;;;; O32 ABI's); its value is the result, written to v0 sign-extended (the
;;;; 64-bit register of a 32-bit value). It may decline (ULTRA-DECLINE: an
;;;; address outside KSEG0/KSEG1 RDRAM): the guest's own code runs. It says
;;;; what the call costs in instructions (ULTRA-CHARGE, default 1), the time
;;;; the run loop gives it (Count, the events).
;;;;
;;;; At run time (the machine: src/sys/n64/loop.lisp, src/rec/n64.lisp):
;;;; when the CPU first reaches the cartridge's entry point (*ULTRA-ENTRY*,
;;;; set at boot), ULTRA-STEP scans the megabyte IPL3 loaded there with one
;;;; matcher over every pattern (DEFINE-LIBULTRA-MATCHER, a tree:
;;;; src/core/sigmatch.lisp) and marks each site found. Then:
;;;;   :thunk   the run loop, at a site's address, calls the HLE and returns
;;;;            to the caller (ra), as a trap at the entry would; blocks
;;;;            never run into it (the recompiler's run loop stops there)
;;;;   :inline  the recompiler's block at the site is the HLE's call (its
;;;;            fetch gives +ULTRA-WORD+ there, a word that ends the block and
;;;;            whose step is the HLE), so blocks link into it as into any
;;;;            other; an interpreted run takes it as a thunk
;;;; A call to a site whose arguments a block knows (src/rec/mips.lisp's
;;;; fold of the block's instructions) and whose function has an :inline
;;;; plan is that plan in the block's host code, with no call (ULTRA-CALL-PLAN
;;;; gives it to the recompiler); a call whose sizes are not known stays a
;;;; call (its site's HLE, or the guest's code).
;;;; A site is checked against its pattern again before each use (a thunk's
;;;; call, an inline block's translation): code written over it (an
;;;; overlay) un-marks it. Code loaded later is not scanned yet.
;;;;
;;;; The words: bzero and bcopy as the games of [OPTN64]'s corpus have them
;;;; ([OPTN64-SIGS]: core/hle/oshle.s, hle_sigs: Paper Mario / Mario Party
;;;; 3's schedule and Ocarina of Time / Smash's), here written as the
;;;; instructions they decode to; osGetCount and __osGetSR from
;;;; [ULTRALIB]'s sources (src/os/getcount.s, getsr.s: a leaf of one MFC0
;;;; and its return).

(defpackage :sys.n64.libultra
  (:use :cl :core :isa.mips)
  (:export #:defultra #:*libultra-sigs* #:define-libultra-matcher #:*ultra-entry* #:*ultra-ram* #:+ultra-word+
           #:ultra-step #:ultra-site-pending-p #:ultra-inline-site #:ultra-enter #:ultra-scan #:*ultra-extra*
           #:*ultra-calls* #:*ultra-sites* #:ultra-reset #:ultra-call-plan))

(in-package :sys.n64.libultra)

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defparameter *libultra-sigs* nil "(NAME WORDS FUNCTION) of each pattern, newest first")
  (defparameter *libultra-fns* nil "(NAME INSTALL ARGS RET BODY) of each DEFULTRA, newest first")
  (defparameter *n64-vias* '(:match))
  (defparameter *n64-installs* '(:thunk :inline))

  (defun ultra-arg (type g)
    "the form of argument register G (4-7) narrowed to TYPE, O32's"
    (case type
      ((:addr :u32 :usize) `(wrap 32 (aref (mips-gpr cpu) ,g)))
      ((:i32 :isize) `(wrap 64 (sext 32 (aref (mips-gpr cpu) ,g))))
      (t `(wrap 64 ,(hook-narrow type `(aref (mips-gpr cpu) ,g))))))

  (defun ultra-plan-word (args plan)
    "PLAN (:fill DST N BYTE) or (:move DST SRC N) as one word for the recompiler: the kind (1 fill, 2 move),
     then the registers of DST, SRC and N (a0-a3: 4-7) at bits 8, 16, 24, the fill's byte at 32; 0 no plan"
    (flet ((reg (x) (let ((i (position x args :key #'first)))
                      (unless i (error "the plan ~S: ~S is no argument (a register's)" plan x))
                      (+ 4 i))))
      (cond ((null plan) 0)
            ((eq (first plan) :fill)
             (unless (integerp (fourth plan)) (error "the plan ~S: its byte is a constant" plan))
             (logior 1 (ash (reg (second plan)) 8) (ash (reg (third plan)) 24) (ash (logand (fourth plan) 255) 32)))
            (t (logior 2 (ash (reg (second plan)) 8) (ash (reg (third plan)) 16) (ash (reg (fourth plan)) 24)))))))

(defmacro defultra (name &rest rest)
  "declare the libultra function NAME (a string) found by its :pattern or :patterns (MIPS-SIGPAT's syntax,
   the VR4300's encodings), its HLE the body (the header)"
  (multiple-value-bind (plist body) (hook-split rest)
    (hook-check-proto name plist)
    (when (> (length (getf plist :args)) 4) (error "~A: more than a0-a3's arguments" name))
    (let* ((pats (or (getf plist :patterns) (list (getf plist :pattern))))
           (via (hook-check-via name plist *n64-vias* :match))
           (install (hook-check-install name plist *n64-installs* :any)))
      `(eval-when (:compile-toplevel :load-toplevel :execute)
         (hook-declare ,name '(:abi :mips-o32 :ret ,(getf plist :ret) :args ,(getf plist :args)
                               :effects ,(or (getf plist :effects) :any) :via ,via :install ,install
                               ,@(and (getf plist :inline) (list :inline (getf plist :inline)))
                               ,@(hook-clobbers-given plist)))
         (let ((k (length *libultra-fns*)))
           (push (list ,name ,install ',(getf plist :args) ,(getf plist :ret) ',body ',(getf plist :inline))
                 *libultra-fns*)
           ,@(mapcar (lambda (p) `(push (list ,name ',(mips-sigpat :vr4300 p) k) *libultra-sigs*)) pats))
         ,name))))

(defmacro define-libultra-matcher (name read)
  "the matcher NAME (DEFSIGMATCH) over every DEFULTRA pattern so far, in declaration order"
  `(defsigmatch ,name ,read 4 64 ,@(mapcar #'second (reverse *libultra-sigs*))))

;;; ---- what a body uses -----------------------------------------------------------------------------

(declaim (type u32 *ultra-ram* *ultra-entry* *ultra-charge*) (type u8 *ultra-declined* *ultra-scanned*)
         (type u64 *ultra-extra* *ultra-calls* *ultra-sites*))
(defparameter *ultra-ram* (* 8 1024 1024) "RDRAM's size (the machine's)")
(defparameter *ultra-entry* 0 "the cartridge's entry point (KSEG0), 0: no scan at boot")
(defparameter *ultra-scanned* 0)
(defparameter *ultra-charge* 1)
(defparameter *ultra-declined* 0)
(defparameter *ultra-extra* 0 "instructions an inline call charged beyond its one (the recompiler's run loop adds them)")
(defparameter *ultra-calls* 0 "HLE calls made")
(defparameter *ultra-sites* 0 "sites found")

(defun ultra-phys (va n)
  "the physical address of the N bytes at the KSEG0/KSEG1 address VA when they are all in RDRAM, else #xFFFFFFFF"
  (declare (type u32 va n))
  (let ((p (logand va #x1FFFFFFF)))
    (if (and (>= va #x80000000) (< va #xC0000000) (<= (+ p n) *ultra-ram*)) p #xFFFFFFFF)))

(defun ultra-decline () (setq *ultra-declined* 1) 0)
(defun ultra-charge (n) (declare (type u32 n)) (setq *ultra-charge* (max n 1)) 0)

;;; ---- the functions ---------------------------------------------------------------------------------

;; registers: 0 zero, 1 at, 2 v0, 3 v1, 4-7 a0-a3; a branch offset in bytes from the delay slot

(defultra "bzero" :ret :void :args ((dst :addr) (n :u32))
  :effects ((:writes dst n)) :inline (:fill dst n 0)
  :patterns (((subu 3 0 4) (slti 1 5 12) (bne 1 0 116) (sll 0 0 0) (andi 3 3 3)
              (beq 3 0 12) (subu 5 5 3) (swl 0 0 4) (addu 4 4 3))
             ((slti 1 5 12) (bne 1 0 116) (subu 3 0 4) (andi 3 3 3) (beq 3 0 12)
              (subu 5 5 3) (swl 0 0 4) (addu 4 4 3)))
  ;; n is signed in the guest's loop (blez): a negative one writes nothing
  (let ((p (ultra-phys dst (if (>= n #x80000000) 0 n))))
    (cond ((>= n #x80000000) (ultra-charge 4))
          ((= p #xFFFFFFFF) (ultra-decline))
          (t (dotimes (i n) (isa.mips::mips-store 8 (+ p i) 0))
             (ultra-charge (+ 12 (floor n 4)))))))

(defultra "bcopy" :ret :void :args ((src :addr) (dst :addr) (n :u32)) :install :thunk
  :effects ((:writes dst n) (:reads src n)) :inline (:move dst src n)
  :patterns (((beq 6 0 108) (addu 7 5 0) (beq 4 5 100) (sll 0 0 0) (slt 1 5 4) (bne 1 0 28)
              (sll 0 0 0) (add 2 4 6) (slt 1 5 2) (beq 1 0 12) (sll 0 0 0) (beq 0 0 368))
             ((beq 6 0 104) (or 7 5 0) (beq 4 5 96) (slt 1 5 4) (bnel 1 0 32) (slti 1 6 16)
              (add 2 4 6) (slt 1 5 2) (beql 1 0 16) (slti 1 6 16) (beq 0 0 364)))
  ;; the overlap as the guest's: a forward copy unless dst is inside the source
  (let ((ps (ultra-phys src (if (>= n #x80000000) 0 n))) (pd (ultra-phys dst (if (>= n #x80000000) 0 n))))
    (cond ((or (= n 0) (>= n #x80000000) (= src dst)) (ultra-charge 4))
          ((or (= ps #xFFFFFFFF) (= pd #xFFFFFFFF)) (ultra-decline))
          ((and (> pd ps) (< pd (+ ps n)))
           (dotimes (i n) (let ((k (- n 1 i))) (isa.mips::mips-store 8 (+ pd k) (isa.mips::mips-load 8 (+ ps k)))))
           (ultra-charge (+ 16 (floor n 2))))
          (t (dotimes (i n) (isa.mips::mips-store 8 (+ pd i) (isa.mips::mips-load 8 (+ ps i))))
             (ultra-charge (+ 16 (floor n 2)))))))

;; mfc0 v0, Count (9) / Status (12); jr ra; its delay slot (any word: the assembler's choice)
(defultra "osGetCount" :ret :u32 :args () :install :inline
  :pattern ((mfc0 2 9) (jr 31) *)
  (ultra-charge 3)
  (wrap 32 (vr4300-cop0-read cpu 9)))

(defultra "__osGetSR" :ret :u32 :args () :install :inline
  :pattern ((mfc0 2 12) (jr 31) *)
  (ultra-charge 3)
  (wrap 32 (vr4300-cop0-read cpu 12)))

;;; ---- the sites -------------------------------------------------------------------------------------

(defmacro ultra-rd (a) `(isa.mips::mips-load 32 ,a))
(define-libultra-matcher ultra-tree ultra-rd)

;; each RDRAM word's site: its pattern + 1, 0 none (8 MiB at most)
(declaim (type (simple-array u8 (2097152)) *ultra-at*))
(defparameter *ultra-at* (make-array 2097152 :element-type '(unsigned-byte 8) :initial-element 0))

(defmacro define-ultra-tables ()
  (let ((fns (reverse *libultra-fns*)) (sigs (reverse *libultra-sigs*)))
    `(progn
       (declaim (type (simple-array u8 (,(length sigs))) +ultra-pat-fn+)
                (type (simple-array u8 (,(length fns))) +ultra-fn-install+))
       ;; each pattern's function; each function's install, 1 a thunk, 2 inline (:any inline)
       (defparameter +ultra-pat-fn+ (make-array ,(length sigs) :element-type '(unsigned-byte 8)
                                                :initial-contents ',(mapcar #'third sigs)))
       (defparameter +ultra-fn-install+ (make-array ,(length fns) :element-type '(unsigned-byte 8)
                                                    :initial-contents ',(mapcar (lambda (f) (if (eq (second f) :thunk) 1 2)) fns)))
       ;; each function's call-site plan (ULTRA-CALL-PLAN), 0 none
       (declaim (type (simple-array u64 (,(length fns))) +ultra-fn-plan+))
       (defparameter +ultra-fn-plan+
         (make-array ,(length fns) :element-type '(unsigned-byte 64)
                     :initial-contents ',(mapcar (lambda (f) (ultra-plan-word (third f) (sixth f))) fns)))
       (defun ultra-body (cpu f)
         "function F's HLE on CPU: its result to v0 (the header)"
         (declare (type mips cpu) (type u32 f))
         (case f
           ,@(loop for (name install args ret body nil) in fns for k from 0
                   collect `(,k (let (,@(loop for (a ty) in args for g from 4 collect `(,a ,(ultra-arg ty g))))
                                  (declare (ignorable ,@(mapcar #'first args)))
                                  ,(if (eq ret :void)
                                       `(progn ,@body)
                                       `(let ((r (progn ,@body)))
                                          (when (= *ultra-declined* 0)
                                            (setf (aref (mips-gpr cpu) 2)
                                                  ,(if (member ret '(:u64 :i64)) 'r '(wrap 64 (sext 32 r))))))))))
           (t nil))
         nil))))

(define-ultra-tables)

(defconstant +ultra-word+ #x03FFFFCC "SYSCALL 0xFFFFF: a recompiled block's word at an inline site (the header)")

(defun ultra-scan (base bytes)
  "mark the sites in the BYTES of RDRAM at the physical address BASE -> how many"
  (declare (type u32 base bytes))
  (let ((n (ultra-tree-scan base bytes 0)))
    (declare (type u32 n))
    (dotimes (i n)
      (setf (aref *ultra-at* (ash (aref *ultra-tree-hit-addr* i) -2)) (+ (aref *ultra-tree-hit-pat* i) 1)))
    (setq *ultra-sites* (+ *ultra-sites* n))
    n))

(defun ultra-site (pc)
  "the pattern + 1 of the site at PC (KSEG0/KSEG1), checked again; 0 none"
  (declare (type u32 pc))
  (let ((p (ultra-phys pc 4)))
    (if (= p #xFFFFFFFF)
        0
        (let ((s (aref *ultra-at* (ash p -2))))
          (if (= s 0)
              0
              (if (= (ultra-tree-check (- s 1) p *ultra-ram*) 1)
                  s
                  (progn (setf (aref *ultra-at* (ash p -2)) 0) 0)))))))

(defun ultra-inline-site (pc)
  "1 when PC is a site taken over :inline (the recompiler's block there is the HLE's)"
  (declare (type u32 pc))
  (let ((s (ultra-site pc)))
    (if (and (/= s 0) (= (aref +ultra-fn-install+ (aref +ultra-pat-fn+ (- s 1))) 2)) 1 0)))

(defun ultra-enter (cpu)
  "the HLE of the site at CPU's pc, then back to the caller (ra) -> the instructions charged, 0 when it
   declined or there is no site (the guest's code runs)"
  (declare (type mips cpu))
  (let ((s (ultra-site (mips-pc cpu))))
    (if (= s 0)
        0
        (progn
          (setq *ultra-declined* 0 *ultra-charge* 1)
          (ultra-body cpu (aref +ultra-pat-fn+ (- s 1)))
          (if (= *ultra-declined* 1)
              0
              (let ((ra (wrap 32 (aref (mips-gpr cpu) 31))))
                (setf (mips-pc cpu) ra (mips-npc cpu) (wrap 32 (+ ra 4)) (mips-nnpc cpu) (wrap 32 (+ ra 8))
                      (mips-jmp cpu) 0 (mips-bd cpu) 0)
                (setq *ultra-calls* (+ *ultra-calls* 1))
                *ultra-charge*))))))

(defun ultra-call-plan (target)
  "the call-site plan (ULTRA-PLAN-WORD's) of the function whose site is at TARGET (a JAL's), 0 none"
  (declare (type u32 target))
  (let ((s (ultra-site target)))
    (if (= s 0) 0 (aref +ultra-fn-plan+ (aref +ultra-pat-fn+ (- s 1))))))

(defun ultra-reset (entry ram)
  "at the HLE boot: the scan when the CPU reaches ENTRY (0: none), RAM RDRAM's size; no site"
  (declare (type u32 entry ram))
  (setq *ultra-entry* entry *ultra-ram* ram *ultra-scanned* 0)
  (dotimes (i 2097152) (setf (aref *ultra-at* i) 0))
  nil)

(defun ultra-site-pending-p (cpu)
  "true when CPU's pc is the unscanned entry point or an active libultra HLE site"
  (declare (type mips cpu))
  (let ((pc (mips-pc cpu)))
    (declare (type u32 pc))
    (or (and (= *ultra-scanned* 0) (/= *ultra-entry* 0) (= pc *ultra-entry*))
        (and (= (mips-bd cpu) 0) (/= (aref *ultra-at* (ash (logand pc #x7FFFFF) -2)) 0)))))

(defun ultra-step (cpu inline)
  "the run loop's: at the entry point the first time, the scan (the header); at a site taken over as a thunk
   (any site when INLINE is 0: no recompiled blocks), its HLE -> the instructions charged, 0: none"
  (declare (type mips cpu) (type u32 inline))
  (let ((pc (mips-pc cpu)))
    (when (and (= *ultra-scanned* 0) (/= *ultra-entry* 0) (= pc *ultra-entry*))
      (setq *ultra-scanned* 1)
      (let ((p (ultra-phys pc 4)))
        (unless (= p #xFFFFFFFF)
          (ultra-scan p (min (* 1024 1024) (- *ultra-ram* p))))))
    (if (or (/= (mips-bd cpu) 0) (= (aref *ultra-at* (ash (logand pc #x7FFFFF) -2)) 0))
        0
        (if (or (= inline 0) (= (ultra-inline-site pc) 0))
            (ultra-enter cpu)
            0))))
