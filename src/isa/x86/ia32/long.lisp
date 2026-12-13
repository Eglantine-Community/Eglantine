;;;; long.lisp - IA-32e mode on the IA-32 system level: 64-bit mode as the x86 guest's, the 64-bit IDT, SYSCALL, SWAPGS.
;;;; SPDX-License-Identifier: GPL-3.0-or-later
;;;;
;;;; One system level for the i386 and x86 guests (a build with the x86-sys
;;;; switch, a model with :lm: src/sys/q35). sys.lisp and paging.lisp keep
;;;; the processor's system state in the i386 guest's (segments and their
;;;; hidden parts, CR0-CR4, CR8, the descriptor-table registers, EFER and the
;;;; MSRs, the TLB); this file adds what IA-32e mode ([SDM3] Vol. 3A, 2.2,
;;;; 5.5, 6.x, 7.14) has beyond it and runs 64-bit mode on the x86 guest's
;;;; forms (src/isa/x86, sysforms.lisp's X86-SYS):
;;;;
;;;; - The general registers, RIP and the status flags are in one guest's
;;;;   state at a time (*I386-LM-CURRENT*): the i386 guest's in the legacy
;;;;   modes and compatibility mode, the x86 guest's in 64-bit mode (CS.L
;;;;   with EFER.LMA, LM-64-P). LM-TO64 and LM-TO32 move them across at a
;;;;   change of mode: EAX..EDI are the low halves of RAX..RDI (the high ones
;;;;   are 0 after compatibility mode: Vol. 1, 3.4.1.1 leaves them undefined),
;;;;   R8-R15 stay in the x86 guest's; XMM0-7, MXCSR and the x87 too. The
;;;;   system flags (IF, IOPL, NT, RF, AC, ID, TF) are the i386 guest's
;;;;   EFLAGS in every mode, the status flags and DF the current guest's.
;;;; - LM-STEP: an instruction of 64-bit mode (fetched through paging and the
;;;;   decode cache by the code's version), its fault, or the system level's
;;;;   (#PF, #GP with its error code), delivered.
;;;; - Interrupts and exceptions in IA-32e mode (7.14): the IDT's 16-byte
;;;;   interrupt and trap gates to a 64-bit code segment, the stack of the TSS
;;;;   (RSP0-RSP2) on a change of privilege or of an IST entry (7.14.5), the
;;;;   stack aligned to 16 bytes, SS:RSP, RFLAGS, CS:RIP and the error code
;;;;   pushed as 8 bytes each (7.14.4); IRET of 64-bit mode (IRETQ, IRETD)
;;;;   back to 64-bit or compatibility mode, to the same or an outer level.
;;;; - SYSCALL and SYSRET with IA32_STAR, IA32_LSTAR, IA32_FMASK ([SDM]
;;;;   SYSCALL, SYSRET; 5.8.8), SWAPGS with IA32_KERNEL_GS_BASE, the 64-bit
;;;;   bases of FS and GS (IA32_FS_BASE, IA32_GS_BASE), LGDT and LIDT of 64-bit
;;;;   bases, the 16-byte LDT and TSS descriptors of LLDT and LTR (8.2.3).
;;;; - The far RET, JMP and CALL of 64-bit mode to a code segment of the same
;;;;   privilege (RET to an outer one too); IA-32e mode's 16-byte call gates
;;;;   are refused.
;;;; - IN, OUT, INS, OUTS at CPL > IOPL: the TSS's I/O permission bit map
;;;;   (sys.lisp's I386-IO-MAP-OK).
;;;;
;;;; Named gaps: no compatibility-mode SYSCALL (CSTAR is kept, not used); an
;;;; SMI in IA-32e mode saves the IA-32 map (sys.lisp) and keeps EFER, the
;;;; 64-bit halves and R8-R15 aside, where the processor has the AMD64 map
;;;; QEMU writes *(this description's)*.

(in-package :isa.i386)

(declaim (type i386 *cpu*) (type isa.x86::x86 *lm-x86*)
         (type (simple-array u64 (18)) *lm-snap*) (type (unsigned-byte 128) *lm-snap-xmm*)
         (type u32 *lm-exceptions* *lm-last-code*) (type u8 *lm-last-vector*) (type u64 *lm-last-rip*))
;; the processor: the system state and the legacy modes' registers (a machine imports it as its CPU),
;; 64-bit mode's registers
(defparameter *cpu* (make-i386))
(defparameter *lm-x86* (isa.x86::make-x86))
;; the registers before an instruction of 64-bit mode (16 GPRs, RFLAGS, EFLAGS) and the xmm register its
;; ModRM.reg names: a fault puts them back
(defparameter *lm-snap* (make-array 18 :element-type 'u64 :initial-element 0))
(defparameter *lm-snap-xmm* 0)
(defparameter *lm-exceptions* 0)
;; the last fault of 64-bit mode (a machine's log): its vector, error code and instruction
(defparameter *lm-last-vector* 0)
(defparameter *lm-last-code* 0)
(defparameter *lm-last-rip* 0)

(defconstant +lm-status+ #xCD5)       ; CF PF AF ZF SF DF OF: the current guest's

(defmacro xg (n) `(aref (isa.x86::x86-gprs *lm-x86*) ,n))

(defun lm-64-p (s)
  "64-bit mode: IA-32e mode and CS.L (Vol. 3A, 5.2.1 *(unverified)*)"
  (declare (type i386 s))
  (and (lma-p s) (logbitp 13 (aref (i386-sattr s) +cs+))))

;;; ---- the registers across the modes --------------------------------------------------------

(defun lm-to64 ()
  "the i386 guest's registers to the x86 guest's (64-bit mode's)"
  (let ((s *cpu*) (x *lm-x86*))
    (dotimes (k 8) (setf (xg k) (aref (i386-gprs s) k)))
    (dotimes (k 8) (setf (aref (isa.x86::x86-xmm x) k) (aref (i386-xmm s) k)))
    (dotimes (k 8) (setf (aref (isa.x86::x86-st x) k) (aref (i386-st s) k)))
    (setf (isa.x86::x86-rip x) (i386-eip s) (isa.x86::x86-rflags x) (logior 2 (i386-eflags s))
          (isa.x86::x86-mxcsr x) (i386-mxcsr s) (isa.x86::x86-fcw x) (i386-fcw s) (isa.x86::x86-fsw x) (i386-fsw s)
          (isa.x86::x86-ftw x) (i386-ftw s))
    (setq *i386-lm-current* 1))
  nil)

(defun lm-to32 ()
  "the x86 guest's registers to the i386 guest's (compatibility or a legacy mode)"
  (let ((s *cpu*) (x *lm-x86*))
    (dotimes (k 8) (setf (aref (i386-gprs s) k) (wrap 32 (xg k))))
    (dotimes (k 8) (setf (aref (i386-xmm s) k) (aref (isa.x86::x86-xmm x) k)))
    (dotimes (k 8) (setf (aref (i386-st s) k) (aref (isa.x86::x86-st x) k)))
    (setf (i386-eip s) (wrap 32 (isa.x86::x86-rip x)) (i386-neip s) (wrap 32 (isa.x86::x86-rip x))
          (i386-eflags s) (logior (logand (i386-eflags s) (wrap 32 (lognot +lm-status+)))
                                  (logand (wrap 32 (isa.x86::x86-rflags x)) +lm-status+))
          (i386-mxcsr s) (isa.x86::x86-mxcsr x) (i386-fcw s) (isa.x86::x86-fcw x) (i386-fsw s) (isa.x86::x86-fsw x)
          (i386-ftw s) (isa.x86::x86-ftw x))
    (setq *i386-lm-current* 0))
  nil)

(defun lm-rflags ()
  "RFLAGS of 64-bit mode: the status flags the x86 guest's, the others EFLAGS's"
  (logior (logand (isa.x86::x86-rflags *lm-x86*) +lm-status+)
          (logand (i386-eflags *cpu*) (wrap 32 (lognot +lm-status+))) 2))

(defun lm-set-rflags (v)
  (declare (type u64 v))
  (setf (isa.x86::x86-rflags *lm-x86*) (logior 2 (logand v #x3F7FD7))
        (i386-eflags *cpu*) (logior 2 (logand (wrap 32 v) #x3F7FD7)))
  nil)

(defun lm-cpl () (i386-pl *cpu*))

(defun lm-gp (code)
  (declare (type u32 code))
  (i386-raise *cpu* +v-gp+ code)
  0)

;;; ---- the stack of 64-bit mode --------------------------------------------------------------

(defun lm-push (v)
  "V pushed as 8 bytes at RSP"
  (declare (type u64 v))
  (let ((sp (wrap 64 (- (xg 4) 8))))
    (declare (type u64 sp))
    (lm-write64 sp v)
    (when (= (i386-fault *cpu*) 0) (setf (xg 4) sp)))
  nil)

(defun lm-read64 (a)
  (declare (type u64 a))
  (logior (i386-lread *cpu* 32 a) (ash (i386-lread *cpu* 32 (wrap 64 (+ a 4))) 32)))

(defun lm-write64 (a v)
  (declare (type u64 a v))
  (i386-lwrite *cpu* 32 a (wrap 32 v))
  (i386-lwrite *cpu* 32 (wrap 64 (+ a 4)) (wrap 32 (ash v -32)))
  nil)

(defun lm-readn (a bytes)
  (declare (type u64 a) (type u8 bytes))
  (case bytes (2 (i386-lread *cpu* 16 a)) (4 (i386-lread *cpu* 32 a)) (otherwise (lm-read64 a))))

;;; ---- segments of IA-32e mode ---------------------------------------------------------------

(defun lm-desc-high (a)
  "bits 63:32 of a 16-byte system descriptor's base: its third dword (Vol. 3A, 8.2.3, Figure 8-4)"
  (declare (type u64 a))
  (setf (i386-sysacc *cpu*) 1)
  (prog1 (i386-lread *cpu* 32 (wrap 64 (+ a 8))) (setf (i386-sysacc *cpu*) 0)))

(defun lm-load-cs (sel a cpl)
  "CS loaded from the code descriptor at A, the selector SEL with RPL CPL (64-bit or compatibility mode by its L
   bit); a 64-bit segment's base 0 and its limit not checked (Vol. 3A, 5.2.1)"
  (declare (type u32 sel cpl) (type u64 a))
  (let* ((s *cpu*) (d (i386-desc-read s a)))
    (declare (type u64 d))
    (i386-desc-touch s a d)
    (i386-seg-set s +cs+ (logior (logand sel #xFFFC) cpl) (desc-base d) (desc-limit d) (desc-attr d)))
  nil)

(defun lm-code-check (sel cpl kind)
  "the descriptor of code segment SEL for a transfer to privilege CPL (KIND 0: the same level, DPL = CPL for a
   non-conforming one; 1: a return, RPL = CPL) -> its address, or 0 with the fault raised; an L and D both set
   is #GP"
  (declare (type u32 sel cpl kind))
  (let ((s *cpu*))
    (if (= (logand sel #xFFFC) 0)
        (lm-gp 0)
        (let ((a (i386-desc-addr s sel)))
          (declare (type u64 a))
          (if (/= (i386-fault s) 0)
              0
              (let* ((d (i386-desc-read s a)) (attr (desc-attr d)) (dpl (attr-dpl attr)))
                (declare (type u64 d) (type u32 attr dpl))
                (cond ((or (not (attr-s-p attr)) (not (attr-code-p attr))
                           (and (logbitp 13 attr) (logbitp 14 attr))
                           (if (logbitp 2 (attr-type attr)) (> dpl cpl) (/= dpl cpl))
                           (and (= kind 1) (/= (logand sel 3) cpl)))
                       (lm-gp (logand sel #xFFFC)))
                      ((not (attr-present-p attr)) (i386-raise s +v-np+ (logand sel #xFFFC)) 0)
                      (t a))))))))

(defun lm-load-ss (sel cpl)
  "SS loaded with SEL for the privilege CPL: a null selector of RPL CPL in 64-bit mode at CPL < 3 (5.2.1's
   'SS may be null'), else a writable data segment of DPL and RPL CPL (#GP(SEL), #SS(SEL) when not present)
   -> 1, or 0 with the fault raised"
  (declare (type u32 sel cpl))
  (let ((s *cpu*))
    (cond ((= (logand sel #xFFFC) 0)
           (if (< cpl 3)
               (progn (i386-seg-set s +ss+ (logior (logand sel #xFFFC) cpl) 0 #xFFFFFFFF #x4093) 1)
               (lm-gp 0)))
          ((/= (logand sel 3) cpl) (lm-gp (logand sel #xFFFC)))
          (t
           (let ((a (i386-desc-addr s sel)))
             (declare (type u64 a))
             (if (/= (i386-fault s) 0)
                 0
                 (let* ((d (i386-desc-read s a)) (attr (desc-attr d)))
                   (declare (type u64 d) (type u32 attr))
                   (cond ((or (not (attr-s-p attr)) (attr-code-p attr) (not (logbitp 1 attr)) (/= (attr-dpl attr) cpl))
                          (lm-gp (logand sel #xFFFC)))
                         ((not (attr-present-p attr)) (i386-raise s +v-ss+ (logand sel #xFFFC)) 0)
                         (t (i386-desc-touch s a d)
                            (i386-seg-set s +ss+ sel (desc-base d) (desc-limit d) attr)
                            1)))))))))

;;; ---- interrupts and exceptions (Vol. 3A, 7.14) -----------------------------------------------

(defun lm-deliver (v ret soft errp code)
  "interrupt or exception V in IA-32e mode, the return address RET, SOFT 1 for INT n, INT3, INT1 (the gate's DPL
   checked), the error code CODE when ERRP is 1; a fault in the delivery is raised"
  (declare (type u8 v soft errp) (type u64 ret) (type u32 code))
  (let ((s *cpu*))
    (when (= *i386-lm-current* 0) (lm-to64))
    (setf (i386-halted s) 0)
    (when (> (+ (* 16 v) 15) (i386-idtl s))
      (return-from lm-deliver (lm-gp (+ (* 8 v) 2))))
    (let* ((ga (wrap 64 (+ (i386-idtb s) (* 16 v)))) (g (i386-desc-read s ga)) (hi (lm-desc-high ga))
           (gtype (ldb (byte 4 40) g)) (gdpl (ldb (byte 2 45) g)) (cpl (lm-cpl))
           (off (logior (ldb (byte 16 0) g) (ash (ldb (byte 16 48) g) 16) (ash hi 32)))
           (sel (ldb (byte 16 16) g)) (ist (ldb (byte 3 32) g)))
      (declare (type u64 ga g off) (type u32 hi gtype gdpl cpl sel ist))
      (unless (= (i386-fault s) 0) (return-from lm-deliver nil))
      (cond
        ;; a 64-bit interrupt (Eh) or trap (Fh) gate; anything else is #GP
        ((not (or (= gtype 14) (= gtype 15))) (lm-gp (+ (* 8 v) 2)))
        ((and (= soft 1) (< gdpl cpl)) (lm-gp (+ (* 8 v) 2)))
        ((not (logbitp 47 g)) (i386-raise s +v-np+ (+ (* 8 v) 2)))
        (t
         (let ((a (if (= (logand sel #xFFFC) 0) 0 (i386-desc-addr s sel))))
           (declare (type u64 a))
           (when (= (logand sel #xFFFC) 0) (return-from lm-deliver (lm-gp 0)))
           (unless (= (i386-fault s) 0) (return-from lm-deliver nil))
           (let* ((d (i386-desc-read s a)) (attr (desc-attr d)) (dpl (attr-dpl attr))
                  (ncpl (if (logbitp 2 (attr-type attr)) cpl dpl)))
             (declare (type u64 d) (type u32 attr dpl ncpl))
             (cond
               ((or (not (attr-s-p attr)) (not (attr-code-p attr)) (> dpl cpl)
                    (not (logbitp 13 attr)) (logbitp 14 attr))
                (lm-gp (logand sel #xFFFC)))
               ((not (attr-present-p attr)) (i386-raise s +v-np+ (logand sel #xFFFC)))
               (t
                (let* ((oss (aref (i386-sel s) +ss+)) (orsp (xg 4)) (fl (lm-rflags))
                       (ocs (aref (i386-sel s) +cs+))
                       ;; the new stack: an IST entry, the TSS's RSPn for an inner level, else the same
                       (nsp (cond ((/= ist 0)
                                   (progn (setf (i386-sysacc s) 1)
                                          (prog1 (lm-read64 (wrap 64 (+ (i386-trb s) #x24 (* 8 (- ist 1)))))
                                            (setf (i386-sysacc s) 0))))
                                  ((< ncpl cpl)
                                   (progn (setf (i386-sysacc s) 1)
                                          (prog1 (lm-read64 (wrap 64 (+ (i386-trb s) 4 (* 8 ncpl))))
                                            (setf (i386-sysacc s) 0))))
                                  (t orsp)))
                       (rip (if (= soft 1) ret (if (= *i386-lm-current* 1) (isa.x86::x86-rip *lm-x86*) ret))))
                  (declare (type u64 orsp fl nsp rip) (type u32 oss ocs))
                  (unless (= (i386-fault s) 0) (return-from lm-deliver nil))
                  (setf (xg 4) (logand nsp (wrap 64 (lognot 15))))
                  (lm-push oss) (lm-push orsp) (lm-push fl) (lm-push ocs) (lm-push rip)
                  (when (= errp 1) (lm-push code))
                  (unless (= (i386-fault s) 0) (setf (xg 4) orsp) (return-from lm-deliver nil))
                  (lm-load-cs sel a ncpl)
                  (when (< ncpl cpl)
                    ;; SS a null selector of the new RPL (7.14.4)
                    (i386-seg-set s +ss+ ncpl 0 #xFFFFFFFF #x4093))
                  ;; TF, NT, RF, VM cleared; IF too through an interrupt gate
                  (lm-set-rflags (logand fl (wrap 64 (lognot (logior +fl-tf+ +fl-nt+ +fl-rf+ +fl-vm+
                                                                     (if (= gtype 14) +fl-if+ 0))))))
                  (setf (isa.x86::x86-rip *lm-x86*) off (isa.x86::x86-nrip *lm-x86*) off)))))))))
    nil))

(defun i386-lm-deliver (cpu v ret soft errp code)
  (declare (type i386 cpu) (type u8 v soft errp) (type u64 ret) (type u32 code) (ignorable cpu))
  (lm-deliver v ret soft errp code))

(defun i386-lm-ip (cpu)
  (declare (type i386 cpu))
  (if (= *i386-lm-current* 1) (isa.x86::x86-rip *lm-x86*) (i386-eip cpu)))

(defun lm-iret (bytes)
  "IRET of 64-bit mode with operand size BYTES (2, 4, 8): RIP, CS, RFLAGS, RSP, SS popped; to the same or an
   outer level, 64-bit or compatibility mode ([SDM] IRET: IA-32e-MODE)"
  (declare (type u8 bytes))
  (let* ((s *cpu*) (sp (xg 4)) (cpl (lm-cpl))
         (rip (lm-readn sp bytes)) (cs (logand (lm-readn (+ sp bytes) bytes) #xFFFF))
         (fl (lm-readn (+ sp (* 2 bytes)) bytes)) (nsp (lm-readn (+ sp (* 3 bytes)) bytes))
         (ss (logand (lm-readn (+ sp (* 4 bytes)) bytes) #xFFFF)) (rpl (logand cs 3)))
    (declare (type u64 sp rip fl nsp) (type u32 cpl cs ss rpl))
    (cond ((/= (i386-fault s) 0) nil)
          ;; NT in IA-32e mode: #GP(0) ([SDM] IRET: "IF EFLAGS.NT = 1 ... IA-32e mode ... #GP(0)")
          ((logbitp 14 (i386-eflags s)) (lm-gp 0))
          ((< rpl cpl) (lm-gp (logand cs #xFFFC)))
          (t
           (let ((a (lm-code-check cs rpl 1)))
             (declare (type u64 a))
             (when (= a 0) (return-from lm-iret nil))
             (let* ((d (i386-desc-read s a)) (l64 (logbitp 53 d)))
               (declare (type u64 d))
               (when (and l64 (not (canonical-p rip))) (return-from lm-iret (lm-gp 0)))
               ;; SS first: its fault leaves CS as it is
               (when (= (if (and l64 (= (logand ss #xFFFC) 0) (< rpl 3))
                            (lm-load-ss ss rpl)
                            (if (/= (logand ss 3) rpl) (lm-gp (logand ss #xFFFC)) (lm-load-ss ss rpl)))
                        0)
                 (return-from lm-iret nil))
               (lm-load-cs cs a rpl)
               ;; the flags as POPF's at the old CPL; VM stays 0 (no virtual-8086 mode in IA-32e mode)
               (i386-set-flags s (wrap 32 (logand fl (wrap 64 (lognot +fl-vm+)))) (if (= bytes 2) 2 4) cpl)
               (setf (isa.x86::x86-rflags *lm-x86*) (logior 2 (logand fl +lm-status+)))
               (when (> rpl cpl)
                 (i386-null-outer s +es+ rpl) (i386-null-outer s +ds+ rpl)
                 (i386-null-outer s +fs+ rpl) (i386-null-outer s +gs+ rpl))
               (setf (xg 4) (if l64 nsp (wrap 32 nsp))
                     (isa.x86::x86-nrip *lm-x86*) (if l64 rip (wrap 32 rip))))))))
  nil)

(defun lm-retf (bytes extra)
  "the far RET of 64-bit mode: RIP and CS popped (BYTES each), EXTRA bytes released; to an outer level RSP and
   SS popped too ([SDM] RET)"
  (declare (type u8 bytes) (type u64 extra))
  (let* ((s *cpu*) (sp (xg 4)) (cpl (lm-cpl))
         (rip (lm-readn sp bytes)) (cs (logand (lm-readn (+ sp bytes) bytes) #xFFFF)) (rpl (logand cs 3)))
    (declare (type u64 sp rip) (type u32 cpl cs rpl))
    (cond ((/= (i386-fault s) 0) nil)
          ((< rpl cpl) (lm-gp (logand cs #xFFFC)))
          (t
           (let ((a (lm-code-check cs rpl 1)))
             (declare (type u64 a))
             (unless (= a 0)
               (let* ((d (i386-desc-read s a)) (l64 (logbitp 53 d)) (top (wrap 64 (+ sp (* 2 bytes) extra))))
                 (declare (type u64 d top))
                 (if (= rpl cpl)
                     (progn (lm-load-cs cs a rpl) (setf (xg 4) top))
                     (let ((nsp (lm-readn top bytes)) (ss (logand (lm-readn (+ top bytes) bytes) #xFFFF)))
                       (declare (type u64 nsp) (type u32 ss))
                       (when (and (= (i386-fault s) 0) (= (lm-load-ss ss rpl) 1))
                         (lm-load-cs cs a rpl)
                         (setf (xg 4) (wrap 64 (+ nsp extra)))
                         (i386-null-outer s +es+ rpl) (i386-null-outer s +ds+ rpl)
                         (i386-null-outer s +fs+ rpl) (i386-null-outer s +gs+ rpl))))
                 (setf (isa.x86::x86-nrip *lm-x86*) (if l64 rip (wrap 32 rip)))))))))
  nil)

(defun lm-far (ea bytes call)
  "the far JMP (CALL 0) or CALL (1) of 64-bit mode through the pointer at EA (an offset of BYTES, then the
   selector): to a code segment of the same privilege; a gate refused"
  (declare (type u64 ea) (type u8 bytes call))
  (let* ((s *cpu*) (off (lm-readn ea bytes)) (sel (logand (i386-lread s 16 (wrap 64 (+ ea bytes))) #xFFFF))
         (cpl (lm-cpl)))
    (declare (type u64 off) (type u32 sel cpl))
    (unless (= (i386-fault s) 0) (return-from lm-far nil))
    (let ((a (if (= (logand sel #xFFFC) 0) 0 (i386-desc-addr s sel))))
      (declare (type u64 a))
      (when (= (logand sel #xFFFC) 0) (return-from lm-far (lm-gp 0)))
      (unless (= (i386-fault s) 0) (return-from lm-far nil))
      (unless (attr-s-p (desc-attr (i386-desc-read s a)))
        (return-from lm-far (i386-refuse +rf-gate+)))
      (let ((c (lm-code-check sel cpl 0)))
        (declare (type u64 c))
        (unless (= c 0)
          (let ((l64 (logbitp 53 (i386-desc-read s c))))
            (when (= call 1)
              (lm-push (aref (i386-sel s) +cs+))
              (lm-push (isa.x86::x86-nrip *lm-x86*)))
            (when (= (i386-fault s) 0)
              (lm-load-cs sel c cpl)
              (setf (isa.x86::x86-nrip *lm-x86*) (if l64 off (wrap 32 off)))))))))
  nil)

;;; ---- SYSCALL, SYSRET, SWAPGS ([SDM] SYSCALL, SYSRET, SWAPGS) --------------------------------

(defun lm-syscall ()
  (let ((s *cpu*) (x *lm-x86*))
    (if (not (logbitp 0 (i386-efer s)))
        (setf (isa.x86::x86-fault x) (+ +v-ud+ 1))
        (let ((sel (logand (ldb (byte 16 32) (i386-star s)) #xFFFC)) (fl (lm-rflags)))
          (declare (type u32 sel) (type u64 fl))
          (setf (xg 1) (isa.x86::x86-nrip x) (xg 11) (logand fl (wrap 64 (lognot +fl-rf+))))
          ;; CS: a flat 64-bit code segment of DPL 0; SS: a flat writable data segment of DPL 0
          (i386-seg-set s +cs+ sel 0 #xFFFFFFFF #xA09B)
          (i386-seg-set s +ss+ (+ sel 8) 0 #xFFFFFFFF #xC093)
          (lm-set-rflags (logand fl (wrap 64 (lognot (logior (i386-fmask s) +fl-rf+)))))
          (setf (isa.x86::x86-nrip x) (i386-lstar s)))))
  nil)

(defun lm-sysret (bytes)
  (declare (type u8 bytes))
  (let ((s *cpu*) (x *lm-x86*))
    (cond ((not (logbitp 0 (i386-efer s))) (setf (isa.x86::x86-fault x) (+ +v-ud+ 1)))
          ((/= (lm-cpl) 0) (lm-gp 0))
          ((and (= bytes 8) (not (canonical-p (xg 1)))) (lm-gp 0))
          (t
           (let ((base (ldb (byte 16 48) (i386-star s))))
             (declare (type u32 base))
             (if (= bytes 8)
                 (progn (i386-seg-set s +cs+ (logior (+ base 16) 3) 0 #xFFFFFFFF #xA0FB)
                        (setf (isa.x86::x86-nrip x) (xg 1)))
                 (progn (i386-seg-set s +cs+ (logior base 3) 0 #xFFFFFFFF #xC0FB)
                        (setf (isa.x86::x86-nrip x) (wrap 32 (xg 1)))))
             (i386-seg-set s +ss+ (logior (+ base 8) 3) 0 #xFFFFFFFF #xC0F3)
             (lm-set-rflags (logior (logand (xg 11) #x3C7FD7) 2))))))
  nil)

;;; ---- 64-bit mode's system instructions (src/isa/x86/sysforms.lisp) ---------------------------

(defun lm-priv-p ()
  (if (= (lm-cpl) 0) t (progn (lm-gp 0) nil)))

(defun lm-iopl-p ()
  (if (<= (lm-cpl) (ldb (byte 2 12) (i386-eflags *cpu*))) t (progn (lm-gp 0) nil)))

(defun lm-io-ok (w port)
  "IN, OUT, INS, OUTS of W bits at PORT in 64-bit mode: CPL <= IOPL, or the TSS's I/O permission bit map
   (I386-IO-MAP-OK); else #GP(0)"
  (declare (type u8 w) (type u32 port))
  (if (or (<= (lm-cpl) (ldb (byte 2 12) (i386-eflags *cpu*))) (i386-io-map-ok *cpu* w port))
      t
      (progn (lm-gp 0) nil)))

(defun lm-sys-table (op a b)
  "LGDT, LIDT (B 0, 1) at A; SGDT, SIDT; LLDT and LTR of 16-byte descriptors"
  (declare (type u8 op) (type u64 a b))
  (let ((s *cpu*))
    (cond
      ((= op isa.x86::+xs-dt-load+)
       (when (lm-priv-p)
         (let ((limit (i386-lread s 16 a)) (base (lm-read64 (wrap 64 (+ a 2)))))
           (declare (type u32 limit) (type u64 base))
           (when (= (i386-fault s) 0)
             (if (= b 0)
                 (setf (i386-gdtb s) base (i386-gdtl s) limit)
                 (setf (i386-idtb s) base (i386-idtl s) limit))))))
      ((= op isa.x86::+xs-dt-store+)
       (i386-lwrite s 16 a (if (= b 0) (i386-gdtl s) (i386-idtl s)))
       (lm-write64 (wrap 64 (+ a 2)) (if (= b 0) (i386-gdtb s) (i386-idtb s))))
      (t
       ;; LLDT (an LDT descriptor, type 2) or LTR (an available 64-bit TSS, type 9, marked busy)
       (when (lm-priv-p)
         (let ((sel (logand a #xFFFF)) (ltr (= op isa.x86::+xs-ltr+)))
           (declare (type u32 sel))
           (cond ((and (not ltr) (= (logand sel #xFFFC) 0))
                  (setf (i386-ldts s) sel (i386-ldtb s) 0 (i386-ldtl s) 0))
                 ;; null, in the LDT, or the 16 bytes past the GDT's limit (Vol. 3A, 8.2.3)
                 ((or (= (logand sel #xFFFC) 0) (logbitp 2 sel) (> (+ (logand sel #xFFF8) 15) (i386-gdtl s)))
                  (lm-gp (logand sel #xFFFC)))
                 (t
                  (let ((da (i386-desc-addr s sel)))
                    (declare (type u64 da))
                    (when (= (i386-fault s) 0)
                      (let* ((d (i386-desc-read s da)) (hi (lm-desc-high da)) (attr (desc-attr d))
                             (base (logior (desc-base d) (ash hi 32))))
                        (declare (type u64 d base) (type u32 hi attr))
                        (cond ((or (attr-s-p attr) (/= (attr-type attr) (if ltr 9 2)))
                               (lm-gp (logand sel #xFFFC)))
                              ((not (attr-present-p attr)) (i386-raise s +v-np+ (logand sel #xFFFC)))
                              (ltr
                               (setf (i386-sysacc s) 1)
                               (i386-lwrite s 8 (wrap 64 (+ da 5)) (logior (ldb (byte 8 40) d) 2))
                               (setf (i386-sysacc s) 0)
                               (setf (i386-trs s) sel (i386-trb s) base (i386-trl s) (desc-limit d)
                                     (i386-tra s) (logior attr 2)))
                              (t (setf (i386-ldts s) sel (i386-ldtb s) base (i386-ldtl s) (desc-limit d)))))))))))))
    0))

(defun lm-lsl (sel)
  "LSL: the limit of SEL's segment when the CPL and RPL may see it (a code, data, LDT or TSS segment), else 2^32"
  (declare (type u64 sel))
  (let ((s *cpu*) (cpl (lm-cpl)))
    (declare (type u32 cpl))
    (if (= (logand sel #xFFFC) 0)
        #x100000000
        (let* ((ldt (logbitp 2 sel)) (off (logand sel #xFFF8)) (limit (if ldt (i386-ldtl s) (i386-gdtl s))))
          (declare (type u32 off limit))
          (if (> (+ off 7) limit)
              #x100000000
              (let* ((d (i386-desc-read s (wrap 64 (+ (if ldt (i386-ldtb s) (i386-gdtb s)) off))))
                     (attr (desc-attr d)) (dpl (attr-dpl attr)))
                (declare (type u64 d) (type u32 attr dpl))
                (if (and (or (attr-s-p attr) (= (attr-type attr) 2) (= (attr-type attr) 9) (= (attr-type attr) 11))
                         (or (and (attr-s-p attr) (attr-code-p attr) (logbitp 2 (attr-type attr)))
                             (and (>= dpl cpl) (>= dpl (logand sel 3)))))
                    (desc-limit d)
                    #x100000000)))))))

(defmacro op-case (key &body clauses)
  "CASE on the value of constant forms: (op-case k (c body...) ((c1 c2) body...) (otherwise body...))"
  (let ((k (gensym "K")))
    `(let ((,k ,key))
       (cond ,@(mapcar (lambda (c)
                         (cond ((eq (car c) 'otherwise) `(t ,@(cdr c)))
                               ((consp (car c)) `((or ,@(mapcar (lambda (o) `(= ,k ,o)) (car c))) ,@(cdr c)))
                               (t `((= ,k ,(car c)) ,@(cdr c)))))
                       clauses)))))

(defun isa.x86::x86-sys (cpu op a b c)
  (declare (type isa.x86::x86 cpu) (type u8 op) (type u64 a b c) (ignorable cpu))
  (let ((s *cpu*))
    (op-case op
      (isa.x86::+xs-hlt+ (when (lm-priv-p) (setf (i386-halted s) 1)) 0)
      (isa.x86::+xs-cli+ (when (lm-iopl-p) (setf (i386-eflags s) (logand (i386-eflags s) (wrap 32 (lognot +fl-if+))))) 0)
      (isa.x86::+xs-sti+
       (when (lm-iopl-p)
         (unless (logbitp 9 (i386-eflags s)) (setf (i386-shadow s) 1))
         (setf (i386-eflags s) (logior (i386-eflags s) +fl-if+)))
       0)
      (isa.x86::+xs-pushf+
       ;; VM and RF are pushed 0
       (let ((v (logand (lm-rflags) (wrap 64 (lognot (logior +fl-vm+ +fl-rf+))))))
         (declare (type u64 v))
         (if (= a 8)
             (lm-push v)
             (let ((sp (wrap 64 (- (xg 4) 2))))
               (declare (type u64 sp))
               (i386-lwrite s 16 sp (logand v #xFFFF))
               (when (= (i386-fault s) 0) (setf (xg 4) sp)))))
       0)
      (isa.x86::+xs-popf+
       (let ((v (lm-readn (xg 4) (wrap 8 a))))
         (declare (type u64 v))
         (when (= (i386-fault s) 0)
           (i386-set-flags s (wrap 32 v) (if (= a 2) 2 4) (lm-cpl))
           (setf (isa.x86::x86-rflags *lm-x86*)
                 (logior 2 (if (= a 2)
                               (logior (logand v (logand +lm-status+ #xFFFF))
                                       (logand (isa.x86::x86-rflags *lm-x86*) (wrap 64 (lognot (logand +lm-status+ #xFFFF)))))
                               (logand v +lm-status+))))
           (setf (xg 4) (wrap 64 (+ (xg 4) a)))))
       0)
      (isa.x86::+xs-in+
       (if (lm-io-ok (wrap 8 b) (wrap 32 a)) (i386-port-in s (wrap 8 b) (wrap 32 a)) 0))
      (isa.x86::+xs-out+
       (when (lm-io-ok (wrap 8 b) (wrap 32 a)) (i386-port-out s (wrap 8 b) (wrap 32 a) (wrap 32 c)))
       0)
      (isa.x86::+xs-int+
       (lm-deliver (wrap 8 a) (isa.x86::x86-nrip *lm-x86*) (if (= b 0) 1 0) 0 0)
       (when (= (i386-fault s) 0) (setf (isa.x86::x86-nrip *lm-x86*) (isa.x86::x86-rip *lm-x86*)))
       0)
      (isa.x86::+xs-iret+ (lm-iret (wrap 8 a)) 0)
      (isa.x86::+xs-syscall+ (lm-syscall) 0)
      (isa.x86::+xs-sysret+ (lm-sysret (wrap 8 a)) 0)
      (isa.x86::+xs-swapgs+
       (when (lm-priv-p)
         (let ((g (i386-gsb64 s)))
           (declare (type u64 g))
           (setf (i386-gsb64 s) (i386-kgsbase s) (i386-kgsbase s) g
                 (aref (i386-sbase s) +gs+) (wrap 32 (i386-gsb64 s)) (i386-gsbase s) (wrap 32 (i386-gsb64 s)))))
       0)
      (isa.x86::+xs-load-sreg+
       (let ((n (wrap 8 a)) (sel (wrap 32 (logand b #xFFFF))))
         (declare (type u8 n) (type u32 sel))
         (cond ((or (= n +cs+) (> n 5)) (setf (isa.x86::x86-fault *lm-x86*) (+ +v-ud+ 1)))
               ((= n +ss+) (when (= (lm-load-ss sel (lm-cpl)) 1) (setf (i386-shadow s) 1)))
               ((and (= (logand sel #xFFFC) 0) (or (= n +fs+) (= n +gs+)))
                ;; a null FS or GS keeps its 64-bit base *(AMD64's; the SDM leaves it to the processor)*
                (setf (aref (i386-sel s) n) sel))
               (t (i386-load-seg s n sel))))
       0)
      (isa.x86::+xs-push-sreg+ (lm-push (aref (i386-sel s) (wrap 8 a))) 0)
      (isa.x86::+xs-pop-sreg+
       (let ((v (lm-read64 (xg 4))))
         (declare (type u64 v))
         (when (= (i386-fault s) 0)
           (isa.x86::x86-sys cpu isa.x86::+xs-load-sreg+ a (logand v #xFFFF) 0)
           (when (= (i386-fault s) 0) (setf (xg 4) (wrap 64 (+ (xg 4) 8))))))
       0)
      ((isa.x86::+xs-dt-load+ isa.x86::+xs-dt-store+ isa.x86::+xs-lldt+ isa.x86::+xs-ltr+)
       (lm-sys-table op a b))
      (isa.x86::+xs-sldt+ (i386-ldts s))
      (isa.x86::+xs-str+ (i386-trs s))
      (isa.x86::+xs-lmsw+
       ;; PE, MP, EM, TS: PE not cleared ([SDM] LMSW)
       (when (lm-priv-p)
         (i386-set-cr s 0 (logior (logand (i386-cr0 s) (wrap 32 (lognot #xE))) (logand (i386-cr0 s) 1) (logand a #xF))))
       0)
      (isa.x86::+xs-smsw+ (i386-cr0 s))
      (isa.x86::+xs-clts+ (when (lm-priv-p) (setf (i386-cr0 s) (logand (i386-cr0 s) (wrap 32 (lognot 8))))) 0)
      (isa.x86::+xs-cr+
       (if (lm-priv-p)
           (if (or (= a 0) (= a 2) (= a 3) (= a 4) (= a 8))
               (i386-cr s (wrap 8 a))
               (progn (setf (isa.x86::x86-fault *lm-x86*) (+ +v-ud+ 1)) 0))
           0))
      (isa.x86::+xs-set-cr+
       (when (lm-priv-p)
         (if (or (= a 0) (= a 2) (= a 3) (= a 4) (= a 8))
             (i386-set-cr s (wrap 8 a) b)
             (setf (isa.x86::x86-fault *lm-x86*) (+ +v-ud+ 1))))
       0)
      (isa.x86::+xs-dr+ (if (and (lm-priv-p) (< a 8)) (aref (i386-dr s) a) 0))
      (isa.x86::+xs-set-dr+ (when (and (lm-priv-p) (< a 8)) (setf (aref (i386-dr s) a) (wrap 32 b))) 0)
      (isa.x86::+xs-invlpg+ (when (lm-priv-p) (i386-tlb-flush-page s a)) 0)
      (isa.x86::+xs-invd+ (lm-priv-p) 0)
      (isa.x86::+xs-rdmsr+
       (when (lm-priv-p)
         (let ((v (i386-rdmsr s (wrap 32 (xg 1)))))
           (declare (type u64 v))
           (when (= (i386-fault s) 0) (setf (xg 0) (wrap 32 v) (xg 2) (ash v -32)))))
       0)
      (isa.x86::+xs-wrmsr+
       (when (lm-priv-p)
         (i386-wrmsr s (wrap 32 (xg 1)) (logior (wrap 32 (xg 0)) (ash (wrap 32 (xg 2)) 32))))
       0)
      (isa.x86::+xs-rdtsc+
       ;; CR4.TSD: CPL 0 only
       (if (and (logbitp 2 (i386-cr4 s)) (/= (lm-cpl) 0))
           (lm-gp 0)
           (let ((t0 (i386-tsc s)))
             (declare (type u64 t0))
             (setf (xg 0) (wrap 32 t0) (xg 2) (ash t0 -32))))
       0)
      (isa.x86::+xs-retf+ (lm-retf (wrap 8 a) b) 0)
      (isa.x86::+xs-jmpf+ (lm-far a (wrap 8 b) 0) 0)
      (isa.x86::+xs-callf+ (lm-far a (wrap 8 b) 1) 0)
      (isa.x86::+xs-lsl+ (lm-lsl a))
      (isa.x86::+xs-ins+
       (when (lm-io-ok (wrap 8 (* 8 a)) (wrap 32 (logand (xg 2) #xFFFF)))
         (let ((v (i386-port-in s (wrap 8 (* 8 a)) (wrap 32 (logand (xg 2) #xFFFF)))))
           (declare (type u32 v))
           (case a (1 (i386-lwrite s 8 (xg 7) v)) (2 (i386-lwrite s 16 (xg 7) v)) (otherwise (i386-lwrite s 32 (xg 7) v)))
           (when (= (i386-fault s) 0)
             (setf (xg 7) (wrap 64 (if (logbitp 10 (isa.x86::x86-rflags *lm-x86*)) (- (xg 7) a) (+ (xg 7) a)))))))
       0)
      (isa.x86::+xs-outs+
       (when (lm-io-ok (wrap 8 (* 8 a)) (wrap 32 (logand (xg 2) #xFFFF)))
         (let ((v (case a (1 (i386-lread s 8 (xg 6))) (2 (i386-lread s 16 (xg 6))) (otherwise (i386-lread s 32 (xg 6))))))
           (declare (type u32 v))
           (when (= (i386-fault s) 0)
             (i386-port-out s (wrap 8 (* 8 a)) (wrap 32 (logand (xg 2) #xFFFF)) v)
             (setf (xg 6) (wrap 64 (if (logbitp 10 (isa.x86::x86-rflags *lm-x86*)) (- (xg 6) a) (+ (xg 6) a)))))))
       0)
      (otherwise (setf (isa.x86::x86-fault *lm-x86*) (+ +v-ud+ 1)) 0))))

;; the x86 guest's hooks (src/isa/x86/state.lisp) on this system level
(defun isa.x86::x86-cpuid (cpu leaf sub reg)
  (declare (type isa.x86::x86 cpu) (type u64 leaf sub reg) (ignorable cpu sub))
  (ldb (byte 32 (* 32 reg)) (i386-cpuid-regs (wrap 32 leaf))))
(defun isa.x86::x86-sreg (cpu n)
  (declare (type isa.x86::x86 cpu) (type u8 n) (ignorable cpu))
  (aref (i386-sel *cpu*) n))
(defun isa.x86::x86-set-sreg (cpu n v)
  (declare (type isa.x86::x86 cpu) (type u8 n) (ignorable cpu))
  (isa.x86::x86-sys cpu isa.x86::+xs-load-sreg+ n (logand v #xFFFF) 0)
  nil)
(defun isa.x86::x86-tsc (cpu)
  (declare (type isa.x86::x86 cpu) (ignorable cpu))
  (i386-tsc *cpu*))

;;; ---- SMM in IA-32e mode (the header's gap) ------------------------------------------------

(declaim (type (simple-array u64 (24)) *lm-smm*) (type u8 *lm-smm-64*))
(defparameter *lm-smm* (make-array 24 :element-type 'u64 :initial-element 0))
(defparameter *lm-smm-64* 0)

(defun i386-lm-smi (cpu)
  (declare (type i386 cpu))
  (setq *lm-smm-64* *i386-lm-current*)
  (when (= *i386-lm-current* 1)
    (dotimes (k 16) (setf (aref *lm-smm* k) (xg k)))
    (setf (aref *lm-smm* 16) (isa.x86::x86-rip *lm-x86*))
    (lm-to32))
  (setf (aref *lm-smm* 17) (i386-efer cpu) (aref *lm-smm* 18) (i386-gdtb cpu) (aref *lm-smm* 19) (i386-idtb cpu)
        (aref *lm-smm* 20) (i386-trb cpu) (aref *lm-smm* 21) (i386-ldtb cpu) (aref *lm-smm* 22) (i386-fsb64 cpu)
        (aref *lm-smm* 23) (i386-gsb64 cpu))
  ;; SMM runs in the legacy modes: EFER's LME and LMA off
  (setf (i386-efer cpu) (logand (i386-efer cpu) (wrap 64 (lognot (logior +efer-lme+ +efer-lma+)))))
  nil)

(defun i386-lm-rsm (cpu)
  (declare (type i386 cpu))
  (setf (i386-efer cpu) (aref *lm-smm* 17) (i386-gdtb cpu) (aref *lm-smm* 18) (i386-idtb cpu) (aref *lm-smm* 19)
        (i386-trb cpu) (aref *lm-smm* 20) (i386-ldtb cpu) (aref *lm-smm* 21) (i386-fsb64 cpu) (aref *lm-smm* 22)
        (i386-gsb64 cpu) (aref *lm-smm* 23))
  (when (= *lm-smm-64* 1)
    (lm-to64)
    (dotimes (k 16) (setf (xg k) (aref *lm-smm* k)))
    (setf (isa.x86::x86-rip *lm-x86*) (aref *lm-smm* 16)))
  nil)

;;; ---- the step of 64-bit mode ---------------------------------------------------------------

(defun lm-snap-take (memp reg)
  (declare (type u8 memp reg))
  (dotimes (k 16) (setf (aref *lm-snap* k) (xg k)))
  (setf (aref *lm-snap* 16) (isa.x86::x86-rflags *lm-x86*) (aref *lm-snap* 17) (i386-eflags *cpu*))
  (when (= memp 1) (setq *lm-snap-xmm* (aref (isa.x86::x86-xmm *lm-x86*) (logand reg 15))))
  nil)

(defun lm-snap-back (memp reg)
  (declare (type u8 memp reg))
  (dotimes (k 16) (setf (xg k) (aref *lm-snap* k)))
  (setf (isa.x86::x86-rflags *lm-x86*) (aref *lm-snap* 16) (i386-eflags *cpu*) (wrap 32 (aref *lm-snap* 17)))
  (when (= memp 1) (setf (aref (isa.x86::x86-xmm *lm-x86*) (logand reg 15)) *lm-snap-xmm*))
  nil)

(defun lm-fault ()
  "the fault the instruction at RIP raised (the x86 guest's kind or the system level's with its error code)
   delivered -> +I386-OK+, +I386-REFUSED+ or +I386-SHUT+"
  (let ((s *cpu*) (x *lm-x86*))
    (setq *lm-exceptions* (+ *lm-exceptions* 1))
    (when (= (i386-fault s) 0)
      (setf (i386-fault s) (isa.x86::x86-fault x) (i386-errcode s) 0))
    (setf (isa.x86::x86-fault x) 0)
    (setq *lm-last-vector* (- (i386-fault s) 1) *lm-last-code* (i386-errcode s) *lm-last-rip* (isa.x86::x86-rip x))
    (if (= (i386-exception s) +i386-delivered+)
        (if (/= *i386-sys-refused* 0) +i386-refused+ +i386-ok+)
        (progn (i386-refuse +rf-shutdown+) +i386-shut+))))

(defun lm-step ()
  "run the instruction of 64-bit mode at RIP -> +I386-OK+ (run, or its fault delivered), or a stop code (RIP
   stays at the instruction)"
  (let* ((s *cpu*) (x *lm-x86*) (pc (isa.x86::x86-rip x)))
    (declare (type u64 pc))
    (setf (i386-fault s) 0 (i386-errcode s) 0 (isa.x86::x86-fault x) 0 (i386-shadow s) 0
          (isa.x86::x86-fsbase x) (i386-fsb64 s) (isa.x86::x86-gsbase x) (i386-gsb64 s))
    (let* ((ver (i386-code-version s pc)) (i (isa.x86::x86-fetch-ver pc ver)) (form (aref isa.x86::*xc-form* i)))
      (declare (type u64 ver) (type u32 i) (type (signed-byte 32) form))
      (setq isa.x86::*x86-last-form* form)
      ;; the fetch faulted: nothing of it is kept
      (unless (= (i386-fault s) 0)
        (setf (aref isa.x86::*xc-pc* i) #xFFFFFFFFFFFFFFFF)
        (return-from lm-step (lm-fault)))
      (when (< form 0) (return-from lm-step +i386-undecoded+))
      (setf (isa.x86::x86-nrip x) (wrap 64 (+ pc (aref isa.x86::*xc-len* i))))
      (let* ((memp (aref isa.x86::*xc-mem* i)) (ea (if (= memp 1) (isa.x86::x86-ea x i) 0))
             (e (aref isa.x86::*x86-enc* form)) (ok t) (hi (aref isa.x86::*xc-hi* i))
             (r0 (aref isa.x86::*xc-reg* i)) (m0 (aref isa.x86::*xc-rm* i))
             (clash (and (/= hi 0) (isa.x86::x86-hi-clash-p hi r0 m0 memp)))
             (r (if (and clash (= hi 1)) 15 r0)) (m (if (and clash (= hi 2)) 15 m0))
             (rs (logand (- r0 4) 15)) (ms (logand (- m0 4) 15))
             (sr (xg r)) (sm (xg m)) (hr (ldb (byte 8 8) (xg rs))) (hm (ldb (byte 8 8) (xg ms))))
        (declare (type u8 memp hi r0 m0 r m rs ms hr hm) (type u64 ea sr sm))
        (lm-snap-take memp r0)
        (when (logbitp 0 hi) (isa.x86::x86-hi-in x r rs))
        (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (isa.x86::x86-hi-in x m ms))
        (if (and (/= (aref isa.x86::*xc-rep* i) 0) (isa.x86::x86-string-opc-p e))
            ;; REP/REPE/REPNE: each repetition done is kept
            (loop while (and ok (/= (xg 1) 0) (= (isa.x86::x86-fault x) 0) (= (i386-fault s) 0))
                  do (lm-snap-take memp r0)
                     (setq ok (isa.x86::x86-execute x form r m (aref isa.x86::*xc-vvvv* i) memp ea (aref isa.x86::*xc-imm* i)))
                     (when (or (/= (isa.x86::x86-fault x) 0) (/= (i386-fault s) 0)) (return))
                     (setf (xg 1) (wrap 64 (- (xg 1) 1)))
                     (when (and (isa.x86::x86-zf-string-p e)
                                (if (= (aref isa.x86::*xc-rep* i) 1)
                                    (= (ldb (byte 1 6) (isa.x86::x86-rflags x)) 0)
                                    (= (ldb (byte 1 6) (isa.x86::x86-rflags x)) 1)))
                       (return)))
            (setq ok (isa.x86::x86-execute x form r m (aref isa.x86::*xc-vvvv* i) memp ea (aref isa.x86::*xc-imm* i))))
        (when (logbitp 0 hi) (isa.x86::x86-hi-out x r rs sr hr))
        (when (and (logbitp 1 hi) (or (not (logbitp 0 hi)) (/= m r))) (isa.x86::x86-hi-out x m ms sm hm))
        (cond ((not ok) (lm-snap-back memp r0) +i386-unread+)
              ((/= *i386-sys-refused* 0) (lm-snap-back memp r0) +i386-refused+)
              ((or (/= (isa.x86::x86-fault x) 0) (/= (i386-fault s) 0))
               (lm-snap-back memp r0)
               (lm-fault))
              ((/= *i386-port-refused* 0) (lm-snap-back memp r0) +i386-port+)
              (t (setf (isa.x86::x86-rip x) (isa.x86::x86-nrip x)) +i386-ok+))))))
