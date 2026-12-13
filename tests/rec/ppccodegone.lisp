;; PPU recompiler code-cache invalidation (src/rec/ppc.lisp, src/rec/block.lisp)
;; and lwarx/stwcx./mfocrf/bctrl lock-free queue parity against the interpreter.
;;
;; Lowered to C (lowcmp.cmake) the blocks are real x86-64 code; ECL runs the
;; reference (rec-reference-run), so both agree on:
;;   1. Chained blocks across a reclaimed PRX address: without os-code-gone the
;;      stale block/link still runs; with os-code-gone, sched-step calls
;;      rec-drop-stale and runs the replacement code cleanly.
;;   2. A lock-free lwarx/stwcx./mfocrf/bctrl dequeue loop (including a failed
;;      stwcx. with XER[SO]=1): recompiled matches interpreted bit-for-bit.
;;   3. Unloading one routine at a PRX slot address (os-code-gone) and loading
;;      the lock-free queue routine at the exact same address: sched-step runs
;;      the new routine with zero exceptions and exact state parity.
(in-package :rec)

;; the HLE hooks, stubbed (src/sys/ps3/lv2 defines the real ones)
(defun lv2-syscall (cpu)
  (declare (type ppu cpu))
  (setf (aref (ppu-gpr cpu) 3) (wrap 64 (+ (aref (ppu-gpr cpu) 3) 1000))))
(defun hle-trap (cpu index)
  (declare (type ppu cpu) (ignore index))
  (setf (ppu-npc cpu) (ppu-lr cpu)))

(defconstant +org+ #x10000)
(defconstant +slot+ #x10100)
(defconstant +cb+ #x10200)
(defconstant +stop+ #x10300)
(defconstant +data+ #x40000)

(defmacro define-progs ()
  (let* ((caller (ppu-assemble `((b ,(- +slot+ +org+))) +org+))
         (prx1 (ppu-assemble '((li 3 5) (addi 4 3 10) (li 27 #xBAD) (blr)) +slot+))
         (prx2 (ppu-assemble '((li 3 7) (addi 4 3 20) (li 27 #x123) (blr)) +slot+))
         ;; Callback at +cb+: r20 += r3; r21 += 1; blr
         (cb (ppu-assemble '((add 20 20 3) (addi 21 21 1) (blr)) +cb+))
         ;; Lock-free queue dequeue loop (at +slot+):
         ;;   r31 = queue head pointer address (+data+)
         ;;   r20 = payload sum, r21 = callback count, r22 = last mfocrf CR0
         ;;   First tests an unmatched stwcx. (no reservation) with XER[SO]=1 so
         ;;   CR0 must become {LT=0, GT=0, EQ=0, SO=1} (0x1 in CR0, bit 3 set),
         ;;   leaving the head word intact, then drains the 3-node work queue
         ;;   via lwarx / stwcx. / mfocrf / mtctr / bctrl.
         (lfq (ppu-assemble
               `((mflr 26)
                 ;; unmatched stwcx. (reservation not valid): must NOT store, CR0 = 0x1 (SO=1)
                 (li 8 #xDEAD)
                 (stwcx. 8 0 31)
                 (mfocrf 23 #x80)
                 (beq fail_unmatched)
                 retry
                 (lwarx 9 0 31)
                 (cmpwi 9 0)
                 (beq done)
                 (lwz 10 0 9)
                 (stwcx. 10 0 31)
                 (mfocrf 22 #x80)
                 (bne retry)
                 (lwz 3 8 9)
                 (lwz 12 4 9)
                 (mtctr 12)
                 (bctrl)
                 (b retry)
                 fail_unmatched
                 (li 20 -1)
                 done
                 (mtlr 26)
                 (blr))
               +slot+)))
    `(progn
       (declaim (type (simple-array u32 (,(length caller))) *caller*)
                (type (simple-array u32 (,(length prx1))) *prx1*)
                (type (simple-array u32 (,(length prx2))) *prx2*)
                (type (simple-array u32 (,(length cb))) *cb*)
                (type (simple-array u32 (,(length lfq))) *lfq*))
       (defparameter *caller* (make-array ,(length caller) :element-type '(unsigned-byte 32) :initial-contents ',caller))
       (defparameter *prx1* (make-array ,(length prx1) :element-type '(unsigned-byte 32) :initial-contents ',prx1))
       (defparameter *prx2* (make-array ,(length prx2) :element-type '(unsigned-byte 32) :initial-contents ',prx2))
       (defparameter *cb* (make-array ,(length cb) :element-type '(unsigned-byte 32) :initial-contents ',cb))
       (defparameter *lfq* (make-array ,(length lfq) :element-type '(unsigned-byte 32) :initial-contents ',lfq)))))

(define-progs)

(declaim (type ppu *a* *b*))
(defvar *a* (make-ppu))
(defvar *b* (make-ppu))

(defmacro write-words (addr arr)
  (let ((a (gensym "A")) (i (gensym "I")))
    `(let ((,a ,addr))
       (declare (type u32 ,a))
       (dotimes (,i (length ,arr))
         (mem-write 32 (+ ,a (* 4 ,i)) (aref ,arr ,i))))))

(defun reset-cpu (cpu pc)
  (declare (type ppu cpu) (type u64 pc))
  (dotimes (i 32)
    (setf (aref (ppu-gpr cpu) i) 0
          (aref (ppu-fpr cpu) i) 0
          (aref (ppu-vr cpu) i) 0))
  (setf (ppu-cr cpu) 0
        (ppu-xer cpu) #x80000000          ; SO=1 to verify stwcx. propagates XER[SO] into CR0[SO]
        (ppu-ctr cpu) 0
        (ppu-lr cpu) +stop+
        (ppu-pc cpu) pc
        (ppu-npc cpu) 0
        (ppu-reserve-addr cpu) 0
        (ppu-reserve-valid cpu) 0
        (ppu-reserve-data cpu) 0
        (ppu-exc cpu) 0
        (ppu-fpscr cpu) 0
        (ppu-vscr cpu) 0)
  (setf (aref (ppu-gpr cpu) 31) +data+))

(defun init-queue ()
  "3-node singly-linked work queue at +data+: payloads 11, 22, 33 -> sum 66, count 3"
  (dotimes (i 32) (mem-write 32 (+ +data+ (* 4 i)) 0))
  (let ((n0 (+ +data+ #x20)) (n1 (+ +data+ #x40)) (n2 (+ +data+ #x60)))
    (mem-write 32 +data+ n0)
    (mem-write 32 n0 n1) (mem-write 32 (+ n0 4) +cb+) (mem-write 32 (+ n0 8) 11)
    (mem-write 32 n1 n2) (mem-write 32 (+ n1 4) +cb+) (mem-write 32 (+ n1 8) 22)
    (mem-write 32 n2 0)  (mem-write 32 (+ n2 4) +cb+) (mem-write 32 (+ n2 8) 33)))

(defun same-p (a b)
  (declare (type ppu a b))
  (let ((ok t))
    (dotimes (i 32)
      (unless (= (aref (ppu-gpr a) i) (aref (ppu-gpr b) i))
        (setq ok nil)
        (host-write-string " r") (host-write-dec i) (host-write-string " ")
        (host-write-hex (aref (ppu-gpr a) i) 16) (host-write-string "/")
        (host-write-hex (aref (ppu-gpr b) i) 16)))
    (and ok (= (ppu-cr a) (ppu-cr b)) (= (ppu-xer a) (ppu-xer b))
         (= (ppu-ctr a) (ppu-ctr b)) (= (ppu-lr a) (ppu-lr b))
         (= (ppu-pc a) (ppu-pc b)) (= (ppu-exc a) (ppu-exc b)))))

(defun sched-run-until-stop (cpu)
  "run CPU through LV2's SCHED-STEP until pc reaches +stop+ or an exception fires"
  (declare (type ppu cpu))
  (let ((total 0))
    (declare (type u32 total))
    (loop
      (when (or (= (ppu-pc cpu) +stop+) (/= (ppu-exc cpu) 0) (>= total 10000)) (return total))
      (setq total (+ total (sys.ps3.lv2::sched-step cpu 200))))))

;; 1. Chained blocks across a reclaimed address: +org+ branches to +slot+.
;;    Running twice populates the link cell from +org+ to +slot+.
;;    Then +slot+ is overwritten with PRX 2. With gone=0 the stale block/link
;;    still runs (r3=5, r4=15); with gone=1 os-code-gone drops it (r3=7, r4=27).
(defun code-gone-one (gone)
  (declare (type u8 gone))
  (rec-reset)
  (setq *rec-stale* 0)
  (write-words +org+ *caller*)
  (write-words +slot+ *prx1*)
  (mem-write 32 +stop+ 0)
  (reset-cpu *b* +org+)
  (sched-run-until-stop *b*)
  (reset-cpu *b* +org+)
  (sched-run-until-stop *b*)
  (let ((first-r3 (aref (ppu-gpr *b*) 3)) (first-r4 (aref (ppu-gpr *b*) 4)))
    (declare (type u64 first-r3 first-r4))
    (write-words +slot+ *prx2*)
    (when (= gone 1) (sys.ps3.lv2::os-code-gone +slot+ #x1000))
    (reset-cpu *b* +org+)
    (sched-run-until-stop *b*)
    (host-write-string "reclaimed slot, os-code-gone ") (host-write-dec gone)
    (host-write-string ": r3 ") (host-write-udec first-r3) (host-write-string " then ")
    (host-write-udec (aref (ppu-gpr *b*) 3)) (host-write-string ", r4 ")
    (host-write-udec first-r4) (host-write-string " then ")
    (host-write-udec (aref (ppu-gpr *b*) 4))
    (host-newline)))

;; 2. Lock-free lwarx/stwcx./mfocrf/bctrl queue parity: interpreted vs recompiled.
(defun run-lockfree-parity ()
  (write-words +slot+ *lfq*)
  (write-words +cb+ *cb*)
  (mem-write 32 +stop+ 0)
  (init-queue)
  (reset-cpu *a* +slot+)
  (let ((na (ppu-run *a* +stop+ 10000)) (ha (mem-read 32 +data+)))
    (init-queue)
    (reset-cpu *b* +slot+)
    (rec-reset)
    (let ((nb (rec-run *b* +stop+ 10000)) (hb (mem-read 32 +data+)))
      (host-write-string "lock-free lwarx/stwcx./mfocrf/bctrl: ") (host-write-udec na)
      (host-write-string " steps, sum ") (host-write-udec (aref (ppu-gpr *a*) 20))
      (host-write-string ", count ") (host-write-udec (aref (ppu-gpr *a*) 21))
      (host-write-string ", cr0-fail ") (host-write-hex (aref (ppu-gpr *a*) 23) 8)
      (host-write-string ", cr0-ok ") (host-write-hex (aref (ppu-gpr *a*) 22) 8)
      (host-write-string ", head ") (host-write-udec ha)
      (host-write-string (if (and (= na nb) (= ha hb) (same-p *a* *b*)) " same" " DIFFER"))
      (host-newline))))

;; 3. PRX unload/reload into the exact same reclaimed address (+slot+):
;;    PRX 1 runs first via chained caller -> +slot+; then PRX 1 is unloaded
;;    (os-code-gone) and the lock-free queue routine (PRX 2) loads at +slot+.
;;    sched-step must execute PRX 2 with zero exceptions and match ppu-run.
(defun run-prx-reload-lockfree ()
  (rec-reset)
  (setq *rec-stale* 0)
  (write-words +org+ *caller*)
  (write-words +slot+ *prx1*)
  (write-words +cb+ *cb*)
  (mem-write 32 +stop+ 0)
  ;; warm both blocks and the link cell with PRX 1
  (reset-cpu *b* +org+)
  (sched-run-until-stop *b*)
  (reset-cpu *b* +org+)
  (sched-run-until-stop *b*)
  ;; unload PRX 1, load PRX 2 (lock-free work queue) at the same address
  (sys.ps3.lv2::os-code-gone +slot+ #x1000)
  (write-words +slot+ *lfq*)
  (init-queue)
  (reset-cpu *a* +org+)
  (ppu-run *a* +stop+ 10000)
  (let ((ha (mem-read 32 +data+)))
    (init-queue)
    (reset-cpu *b* +org+)
    ;; sched-step stops on the illegal word 0 at +stop+, setting exc; compare against ppu-run to +stop+
    (let ((nb (sched-run-until-stop *b*)) (hb (mem-read 32 +data+)))
      ;; clear the +stop+ sentinel exception so same-p compares the state reached at +stop+
      (when (and (= (ppu-pc *b*) +stop+) (= (ppu-exc *b*) 1))
        (setf (ppu-exc *b*) 0))
      (host-write-string "prx reload into lock-free queue: ") (host-write-udec nb)
      (host-write-string " steps, sum ") (host-write-udec (aref (ppu-gpr *b*) 20))
      (host-write-string ", count ") (host-write-udec (aref (ppu-gpr *b*) 21))
      (host-write-string ", head ") (host-write-udec hb)
      (host-write-string (if (and (= ha hb) (same-p *a* *b*)) " same" " DIFFER"))
      (host-newline))))

(define-entry main "main" ()
  (code-gone-one 0)
  (code-gone-one 1)
  (run-lockfree-parity)
  (run-prx-reload-lockfree))

#-ctil (main)
