;;;; exec.lisp - Texas Instruments TMS9900 Formats I-IX decoder and executor.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.tms9900)

;;; ---- Workspace Register Helpers ----------------------------------------------------------

(defun tms-reg-addr (cpu r)
  (declare (type tms9900 cpu) (type u32 r))
  (logand (+ (tms9900-wp cpu) (ash (logand r #x0F) 1)) #xFFFE))

(defun tms9900-reg-read (cpu r)
  (declare (type tms9900 cpu) (type u32 r))
  (tms9900-read16 (tms-reg-addr cpu r)))

(defun tms9900-reg-write (cpu r v)
  (declare (type tms9900 cpu) (type u32 r) (type u16 v))
  (tms9900-write16 (tms-reg-addr cpu r) v)
  nil)

(defun tms-fetch16 (cpu)
  (declare (type tms9900 cpu))
  (let* ((pc (logand (tms9900-pc cpu) #xFFFE))
         (w (tms9900-read16 pc)))
    (declare (type u32 pc) (type u16 w))
    (setf (tms9900-pc cpu) (logand (+ pc 2) #xFFFE))
    w))

;;; ---- Status Flag Helpers -----------------------------------------------------------------

(defun tms-odd-parity8 (b)
  (declare (type u8 b))
  (let* ((x (logxor b (ash b -4)))
         (y (logxor x (ash x -2)))
         (z (logxor y (ash y -1))))
    (declare (type u32 x y z))
    (logand z 1)))

(defun tms-set-cmp16 (cpu a b)
  "set L>, A>, EQ from comparing 16-bit A against B"
  (declare (type tms9900 cpu) (type u16 a b))
  (let* ((st (logand (tms9900-st cpu) (logxor (logior +st-lgt+ +st-agt+ +st-eq+) #xFFFF)))
         (sa (logand (ash a -15) 1))
         (sb (logand (ash b -15) 1))
         (lgt (if (> a b) +st-lgt+ 0))
         (agt (if (if (= sa sb) (> a b) (= sa 0)) +st-agt+ 0))
         (eqf (if (= a b) +st-eq+ 0)))
    (declare (type u32 st sa sb lgt agt eqf))
    (setf (tms9900-st cpu) (logior st lgt agt eqf)))
  nil)

(defun tms-set-cmp8 (cpu a b)
  "set L>, A>, EQ from comparing 8-bit A against B"
  (declare (type tms9900 cpu) (type u8 a b))
  (let* ((st (logand (tms9900-st cpu) (logxor (logior +st-lgt+ +st-agt+ +st-eq+) #xFFFF)))
         (sa (logand (ash a -7) 1))
         (sb (logand (ash b -7) 1))
         (lgt (if (> a b) +st-lgt+ 0))
         (agt (if (if (= sa sb) (> a b) (= sa 0)) +st-agt+ 0))
         (eqf (if (= a b) +st-eq+ 0)))
    (declare (type u32 st sa sb lgt agt eqf))
    (setf (tms9900-st cpu) (logior st lgt agt eqf)))
  nil)

(defun tms-set-op (cpu b)
  "set Odd Parity (OP) from byte B"
  (declare (type tms9900 cpu) (type u8 b))
  (let ((st (logand (tms9900-st cpu) (logxor +st-op+ #xFFFF))))
    (declare (type u32 st))
    (setf (tms9900-st cpu) (if (/= (tms-odd-parity8 b) 0) (logior st +st-op+) st)))
  nil)

(defun tms-set-c-ov (cpu carry ovf)
  (declare (type tms9900 cpu) (type u8 carry ovf))
  (let ((st (logand (tms9900-st cpu) (logxor (logior +st-c+ +st-ov+) #xFFFF))))
    (declare (type u32 st))
    (setf (tms9900-st cpu)
          (logior st (if (/= carry 0) +st-c+ 0) (if (/= ovf 0) +st-ov+ 0))))
  nil)

(defun tms-set-eq (cpu bit)
  (declare (type tms9900 cpu) (type u8 bit))
  (let ((st (logand (tms9900-st cpu) (logxor +st-eq+ #xFFFF))))
    (declare (type u32 st))
    (setf (tms9900-st cpu) (if (/= bit 0) (logior st +st-eq+) st)))
  nil)

;;; ---- General Operand Effective Address (Ts=0..3) -----------------------------------------

(defun tms-ea (cpu mode reg inc)
  "resolve TMS9900 addressing mode (0=Rn, 1=*Rn, 2=@sym/@idx(Rn), 3=*Rn+ with INC=1 or 2)"
  (declare (type tms9900 cpu) (type u32 mode reg inc))
  (cond
    ((= mode 0) (tms-reg-addr cpu reg))
    ((= mode 1) (tms9900-reg-read cpu reg))
    ((= mode 2)
     (let ((disp (tms-fetch16 cpu)))
       (declare (type u32 disp))
       (if (= reg 0)
           disp
           (logand (+ disp (tms9900-reg-read cpu reg)) #xFFFF))))
    (t
     (let ((ea (tms9900-reg-read cpu reg)))
       (declare (type u32 ea))
       (tms9900-reg-write cpu reg (logand (+ ea inc) #xFFFF))
       ea))))

;;; ---- Context Switch (BLWP / XOP / IRQ) ---------------------------------------------------

(defun tms-context-switch (cpu new-wp new-pc)
  (declare (type tms9900 cpu) (type u16 new-wp new-pc))
  (let ((old-wp (tms9900-wp cpu))
        (old-pc (tms9900-pc cpu))
        (old-st (tms9900-st cpu))
        (wp (logand new-wp #xFFFE))
        (pc (logand new-pc #xFFFE)))
    (declare (type u16 old-wp old-pc old-st wp pc))
    (setf (tms9900-wp cpu) wp
          (tms9900-pc cpu) pc)
    (tms9900-reg-write cpu 13 old-wp)
    (tms9900-reg-write cpu 14 old-pc)
    (tms9900-reg-write cpu 15 old-st))
  nil)

;;; ---- ALU Helpers -------------------------------------------------------------------------

(defun tms-add16 (cpu dst src)
  (declare (type tms9900 cpu) (type u16 dst src))
  (let* ((sum (+ dst src))
         (res (logand sum #xFFFF))
         (cy (if (>= sum #x10000) 1 0))
         (ov (if (/= (logand (logand (logxor (logxor dst src) #xFFFF)
                                     (logxor dst res))
                             #x8000)
                     0)
                 1 0)))
    (declare (type u32 sum res) (type u8 cy ov))
    (tms-set-cmp16 cpu res 0)
    (tms-set-c-ov cpu cy ov)
    res))

(defun tms-sub16 (cpu dst src)
  "compute DST - SRC = DST + (~SRC & FFFF) + 1 with TMS9900 carry and overflow"
  (declare (type tms9900 cpu) (type u16 dst src))
  (let* ((inv (logxor src #xFFFF))
         (sum (+ dst inv 1))
         (res (logand sum #xFFFF))
         (cy (if (>= sum #x10000) 1 0))
         (ov (if (/= (logand (logand (logxor dst src)
                                     (logxor dst res))
                             #x8000)
                     0)
                 1 0)))
    (declare (type u32 inv sum res) (type u8 cy ov))
    (tms-set-cmp16 cpu res 0)
    (tms-set-c-ov cpu cy ov)
    res))

(defun tms-add8 (cpu dst src)
  (declare (type tms9900 cpu) (type u8 dst src))
  (let* ((sum (+ dst src))
         (res (logand sum #xFF))
         (cy (if (>= sum #x100) 1 0))
         (ov (if (/= (logand (logand (logxor (logxor dst src) #xFF)
                                     (logxor dst res))
                             #x80)
                     0)
                 1 0)))
    (declare (type u32 sum res) (type u8 cy ov))
    (tms-set-cmp8 cpu res 0)
    (tms-set-c-ov cpu cy ov)
    (tms-set-op cpu res)
    res))

(defun tms-sub8 (cpu dst src)
  (declare (type tms9900 cpu) (type u8 dst src))
  (let* ((inv (logxor src #xFF))
         (sum (+ dst inv 1))
         (res (logand sum #xFF))
         (cy (if (>= sum #x100) 1 0))
         (ov (if (/= (logand (logand (logxor dst src)
                                     (logxor dst res))
                             #x80)
                     0)
                 1 0)))
    (declare (type u32 inv sum res) (type u8 cy ov))
    (tms-set-cmp8 cpu res 0)
    (tms-set-c-ov cpu cy ov)
    (tms-set-op cpu res)
    res))

;;; ---- Reset & Interrupts ------------------------------------------------------------------

(defun tms9900-reset (cpu)
  (declare (type tms9900 cpu))
  (setf (tms9900-wp cpu) (logand (tms9900-read16 0) #xFFFE)
        (tms9900-pc cpu) (logand (tms9900-read16 2) #xFFFE)
        (tms9900-npc cpu) (tms9900-pc cpu)
        (tms9900-st cpu) 0
        (tms9900-idle cpu) 0
        (tms9900-irq-pend cpu) 0
        (tms9900-irq-level cpu) 15
        (tms9900-cycles cpu) 0
        (tms9900-exc cpu) 0
        (tms9900-refused cpu) 0)
  nil)

(defun tms9900-irq (cpu level)
  "request hardware interrupt at priority LEVEL (1..15); latched until serviced"
  (declare (type tms9900 cpu) (type u8 level))
  (let ((lv (logand level #x0F)))
    (declare (type u8 lv))
    (when (or (= (tms9900-irq-pend cpu) 0)
              (< lv (tms9900-irq-level cpu)))
      (setf (tms9900-irq-pend cpu) 1
            (tms9900-irq-level cpu) lv)))
  nil)

(defun tms-check-irq (cpu)
  (declare (type tms9900 cpu))
  (if (and (/= (tms9900-irq-pend cpu) 0)
           (<= (tms9900-irq-level cpu) (logand (tms9900-st cpu) +st-im-mask+)))
      (let* ((lv (tms9900-irq-level cpu))
             (vec (ash lv 2))
             (nwp (tms9900-read16 vec))
             (npc (tms9900-read16 (+ vec 2)))
             (nmask (if (> lv 0) (- lv 1) 0)))
        (declare (type u32 lv vec nmask) (type u16 nwp npc))
        (setf (tms9900-irq-pend cpu) 0
              (tms9900-irq-level cpu) 15
              (tms9900-idle cpu) 0)
        (tms-context-switch cpu nwp npc)
        (setf (tms9900-st cpu)
              (logior (logand (tms9900-st cpu) #xFFF0) nmask))
        (setf (tms9900-cycles cpu) (wrap 64 (+ (tms9900-cycles cpu) 22)))
        22)
      0))

;;; ---- Shifts (Format V) -------------------------------------------------------------------

(defun tms-exec-shift (cpu op)
  (declare (type tms9900 cpu) (type u16 op))
  (let* ((kind (logand (ash op -8) #x0F))
         (c0 (logand (ash op -4) #x0F))
         (reg (logand op #x0F))
         (cnt (if (/= c0 0) c0
                  (let ((r0c (logand (tms9900-reg-read cpu 0) #x0F)))
                    (if (/= r0c 0) r0c 16))))
         (val (tms9900-reg-read cpu reg))
         (cy 0)
         (ov 0))
    (declare (type u32 kind c0 reg cnt val) (type u8 cy ov))
    (cond
      ((= kind #x08) ; SRA
       (let ((sgn (logand val #x8000)))
         (declare (type u32 sgn))
         (dotimes (i cnt)
           (setq cy (logand val 1))
           (setq val (logior (ash val -1) sgn)))))
      ((= kind #x09) ; SRL
       (dotimes (i cnt)
         (setq cy (logand val 1))
         (setq val (ash val -1))))
      ((= kind #x0A) ; SLA
       (dotimes (i cnt)
         (let ((old-s (logand val #x8000)))
           (declare (type u32 old-s))
           (setq cy (logand (ash val -15) 1))
           (setq val (logand (ash val 1) #xFFFF))
           (when (/= (logand val #x8000) old-s)
             (setq ov 1)))))
      (t             ; SRC (rotate right)
       (dotimes (i cnt)
         (setq cy (logand val 1))
         (setq val (logior (ash val -1) (if (/= cy 0) #x8000 0))))))
    (tms9900-reg-write cpu reg (logand val #xFFFF))
    (tms-set-cmp16 cpu (logand val #xFFFF) 0)
    (if (= kind #x0A)
        (tms-set-c-ov cpu cy ov)
        (let ((st (logand (tms9900-st cpu) (logxor +st-c+ #xFFFF))))
          (declare (type u32 st))
          (setf (tms9900-st cpu) (if (/= cy 0) (logior st +st-c+) st))))
    (+ 12 (* 2 cnt))))

;;; ---- Single-Operand Instructions (Format VI: 0400h..07FFh) -------------------------------

(defun tms-exec-fmt6 (cpu op)
  (declare (type tms9900 cpu) (type u16 op))
  (let* ((sub (logand (ash op -6) #x0F))
         (ts (logand (ash op -4) 3))
         (s (logand op #x0F))
         (ea (tms-ea cpu ts s 2)))
    (declare (type u32 sub ts s ea))
    (cond
      ((= sub #x00) ; BLWP S
       (let ((nwp (tms9900-read16 ea))
             (npc (tms9900-read16 (logand (+ ea 2) #xFFFE))))
         (declare (type u16 nwp npc))
         (tms-context-switch cpu nwp npc))
       26)
      ((= sub #x01) ; B S
       (setf (tms9900-pc cpu) (logand ea #xFFFE))
       8)
      ((= sub #x02) ; X S (handled specially in tms9900-step)
       8)
      ((= sub #x03) ; CLR S
       (tms9900-write16 ea 0)
       10)
      ((= sub #x04) ; NEG S
       (let* ((v (tms9900-read16 ea))
              (res (logand (- #x10000 v) #xFFFF)))
         (declare (type u32 v res))
         (tms9900-write16 ea res)
         (tms-set-cmp16 cpu res 0)
         (tms-set-c-ov cpu (if (= v 0) 1 0) (if (= v #x8000) 1 0)))
       12)
      ((= sub #x05) ; INV S
       (let ((res (logxor (tms9900-read16 ea) #xFFFF)))
         (declare (type u16 res))
         (tms9900-write16 ea res)
         (tms-set-cmp16 cpu res 0))
       10)
      ((= sub #x06) ; INC S
       (let ((res (tms-add16 cpu (tms9900-read16 ea) 1)))
         (declare (type u16 res))
         (tms9900-write16 ea res))
       10)
      ((= sub #x07) ; INCT S
       (let ((res (tms-add16 cpu (tms9900-read16 ea) 2)))
         (declare (type u16 res))
         (tms9900-write16 ea res))
       10)
      ((= sub #x08) ; DEC S
       (let ((res (tms-sub16 cpu (tms9900-read16 ea) 1)))
         (declare (type u16 res))
         (tms9900-write16 ea res))
       10)
      ((= sub #x09) ; DECT S
       (let ((res (tms-sub16 cpu (tms9900-read16 ea) 2)))
         (declare (type u16 res))
         (tms9900-write16 ea res))
       10)
      ((= sub #x0A) ; BL S
       (tms9900-reg-write cpu 11 (tms9900-pc cpu))
       (setf (tms9900-pc cpu) (logand ea #xFFFE))
       12)
      ((= sub #x0B) ; SWPB S
       (let* ((v (tms9900-read16 ea))
              (res (logior (ash (logand v #xFF) 8) (logand (ash v -8) #xFF))))
         (declare (type u16 v res))
         (tms9900-write16 ea res))
       10)
      ((= sub #x0C) ; SETO S
       (tms9900-write16 ea #xFFFF)
       10)
      ((= sub #x0D) ; ABS S
       (let* ((v (tms9900-read16 ea))
              (neg (/= (logand v #x8000) 0))
              (res (if neg (logand (- #x10000 v) #xFFFF) v)))
         (declare (type u32 v res))
         (tms-set-cmp16 cpu v 0)
         (tms-set-c-ov cpu 0 (if (= v #x8000) 1 0))
         (when neg (tms9900-write16 ea res)))
       14)
      (t
       (setf (tms9900-exc cpu) +exc-refused+
             (tms9900-refused cpu) 1)
       6))))

;;; ---- Immediate & Control Instructions (Formats VII & VIII: 0200h..03FFh) -----------------

(defun tms-exec-fmt78 (cpu op)
  (declare (type tms9900 cpu) (type u16 op))
  (let ((sub (logand (ash op -5) #x0F))
        (reg (logand op #x0F)))
    (declare (type u32 sub reg))
    (cond
      ((= sub #x00) ; LI R, IMM
       (let ((imm (tms-fetch16 cpu)))
         (declare (type u16 imm))
         (tms9900-reg-write cpu reg imm)
         (tms-set-cmp16 cpu imm 0))
       12)
      ((= sub #x01) ; AI R, IMM
       (let* ((imm (tms-fetch16 cpu))
              (res (tms-add16 cpu (tms9900-reg-read cpu reg) imm)))
         (declare (type u16 imm res))
         (tms9900-reg-write cpu reg res))
       14)
      ((= sub #x02) ; ANDI R, IMM
       (let* ((imm (tms-fetch16 cpu))
              (res (logand (tms9900-reg-read cpu reg) imm)))
         (declare (type u16 imm res))
         (tms9900-reg-write cpu reg res)
         (tms-set-cmp16 cpu res 0))
       14)
      ((= sub #x03) ; ORI R, IMM
       (let* ((imm (tms-fetch16 cpu))
              (res (logior (tms9900-reg-read cpu reg) imm)))
         (declare (type u16 imm res))
         (tms9900-reg-write cpu reg res)
         (tms-set-cmp16 cpu res 0))
       14)
      ((= sub #x04) ; CI R, IMM
       (let ((imm (tms-fetch16 cpu)))
         (declare (type u16 imm))
         (tms-set-cmp16 cpu (tms9900-reg-read cpu reg) imm))
       14)
      ((= sub #x05) ; STWP R
       (tms9900-reg-write cpu reg (tms9900-wp cpu))
       8)
      ((= sub #x06) ; STST R
       (tms9900-reg-write cpu reg (tms9900-st cpu))
       8)
      ((= sub #x07) ; LWPI IMM
       (setf (tms9900-wp cpu) (logand (tms-fetch16 cpu) #xFFFE))
       10)
      ((= sub #x08) ; LIMI IMM
       (let ((imm (tms-fetch16 cpu)))
         (declare (type u16 imm))
         (setf (tms9900-st cpu)
               (logior (logand (tms9900-st cpu) #xFFF0) (logand imm #x000F))))
       16)
      ((= sub #x0A) ; IDLE
       (setf (tms9900-idle cpu) 1)
       12)
      ((= sub #x0B) ; RSET
       (setf (tms9900-st cpu) (logand (tms9900-st cpu) #xFFF0))
       12)
      ((= sub #x0C) ; RTWP
       (let ((old-wp (tms9900-reg-read cpu 13))
             (old-pc (tms9900-reg-read cpu 14))
             (old-st (tms9900-reg-read cpu 15)))
         (declare (type u16 old-wp old-pc old-st))
         (setf (tms9900-wp cpu) (logand old-wp #xFFFE)
               (tms9900-pc cpu) (logand old-pc #xFFFE)
               (tms9900-st cpu) old-st))
       14)
      ((or (= sub #x0D) (= sub #x0E) (= sub #x0F)) ; CKON / CKOF / LREX
       12)
      (t
       (setf (tms9900-exc cpu) +exc-refused+
             (tms9900-refused cpu) 1)
       6))))

;;; ---- Jumps & Single-Bit CRU (Format II: 1000h..1FFFh) ------------------------------------

(defun tms-exec-fmt2 (cpu op)
  (declare (type tms9900 cpu) (type u16 op))
  (let* ((sub (logand (ash op -8) #x0F))
         (d8 (logand op #xFF))
         (sdisp (if (>= d8 #x80) (- d8 256) d8))
         (st (tms9900-st cpu)))
    (declare (type u32 sub d8 st) (type s32 sdisp))
    (if (>= sub #x0D)
        ;; CRU single-bit: SBO (1Dh), SBZ (1Eh), TB (1Fh)
        (let* ((base (ash (tms9900-reg-read cpu 12) -1))
               (bit-addr (logand (+ base sdisp) #xFFF)))
          (declare (type u32 base bit-addr))
          (cond
            ((= sub #x0D) (tms9900-cru-write bit-addr 1))
            ((= sub #x0E) (tms9900-cru-write bit-addr 0))
            (t            (tms-set-eq cpu (tms9900-cru-read bit-addr))))
          12)
        ;; Conditional & unconditional jumps (10h..1Ch)
        (let ((take
               (cond
                 ((= sub #x00) 1)                                                       ; JMP
                 ((= sub #x01) (if (and (= (logand st +st-agt+) 0) (= (logand st +st-eq+) 0)) 1 0)) ; JLT
                 ((= sub #x02) (if (or (= (logand st +st-lgt+) 0) (/= (logand st +st-eq+) 0)) 1 0)) ; JLE
                 ((= sub #x03) (if (/= (logand st +st-eq+) 0) 1 0))                     ; JEQ
                 ((= sub #x04) (if (or (/= (logand st +st-lgt+) 0) (/= (logand st +st-eq+) 0)) 1 0)) ; JHE
                 ((= sub #x05) (if (/= (logand st +st-agt+) 0) 1 0))                    ; JGT
                 ((= sub #x06) (if (= (logand st +st-eq+) 0) 1 0))                      ; JNE
                 ((= sub #x07) (if (= (logand st +st-c+) 0) 1 0))                       ; JNC
                 ((= sub #x08) (if (/= (logand st +st-c+) 0) 1 0))                      ; JOC
                 ((= sub #x09) (if (= (logand st +st-ov+) 0) 1 0))                      ; JNO
                 ((= sub #x0A) (if (and (= (logand st +st-lgt+) 0) (= (logand st +st-eq+) 0)) 1 0)) ; JL
                 ((= sub #x0B) (if (and (/= (logand st +st-lgt+) 0) (= (logand st +st-eq+) 0)) 1 0)) ; JH
                 ((= sub #x0C) (if (/= (logand st +st-op+) 0) 1 0))                     ; JOP
                 (t 0))))
          (declare (type u8 take))
          (if (/= take 0)
              (progn
                (setf (tms9900-pc cpu) (logand (+ (tms9900-pc cpu) (* sdisp 2)) #xFFFE))
                10)
              8)))))

;;; ---- Format III, IV, IX (2000h..3FFFh) ---------------------------------------------------

(defun tms-exec-fmt349 (cpu op)
  (declare (type tms9900 cpu) (type u16 op))
  (let ((sub (logand (ash op -10) #x07))
        (d (logand (ash op -6) #x0F))
        (ts (logand (ash op -4) 3))
        (s (logand op #x0F)))
    (declare (type u32 sub d ts s))
    (cond
      ((= sub 0) ; COC S, D
       (let* ((ea (tms-ea cpu ts s 2))
              (sv (tms9900-read16 ea))
              (dv (tms9900-reg-read cpu d)))
         (declare (type u32 ea) (type u16 sv dv))
         (tms-set-eq cpu (if (= (logand sv (logxor dv #xFFFF)) 0) 1 0)))
       14)
      ((= sub 1) ; CZC S, D
       (let* ((ea (tms-ea cpu ts s 2))
              (sv (tms9900-read16 ea))
              (dv (tms9900-reg-read cpu d)))
         (declare (type u32 ea) (type u16 sv dv))
         (tms-set-eq cpu (if (= (logand sv dv) 0) 1 0)))
       14)
      ((= sub 2) ; XOR S, D
       (let* ((ea (tms-ea cpu ts s 2))
              (res (logxor (tms9900-read16 ea) (tms9900-reg-read cpu d))))
         (declare (type u32 ea) (type u16 res))
         (tms9900-reg-write cpu d res)
         (tms-set-cmp16 cpu res 0))
       14)
      ((= sub 3) ; XOP S, D
       (let* ((ea (tms-ea cpu ts s 2))
              (vec (+ #x0040 (ash d 2)))
              (nwp (tms9900-read16 vec))
              (npc (tms9900-read16 (+ vec 2))))
         (declare (type u32 ea vec) (type u16 nwp npc))
         (tms-context-switch cpu nwp npc)
         (tms9900-reg-write cpu 11 (logand ea #xFFFF))
         (setf (tms9900-st cpu) (logior (tms9900-st cpu) +st-x+)))
       36)
      ((= sub 4) ; LDCR S, C
       (let* ((cnt (if (= d 0) 16 d))
              (byte-p (<= cnt 8))
              (ea (tms-ea cpu ts s (if byte-p 1 2)))
              (val (if byte-p (tms9900-read8 ea) (tms9900-read16 ea)))
              (base (ash (tms9900-reg-read cpu 12) -1)))
         (declare (type u32 cnt ea val base))
         (if byte-p
             (progn
               (tms-set-cmp8 cpu (logand val #xFF) 0)
               (tms-set-op cpu (logand val #xFF)))
             (tms-set-cmp16 cpu (logand val #xFFFF) 0))
         (dotimes (i cnt)
           (tms9900-cru-write (logand (+ base i) #xFFF) (logand (ash val (- i)) 1)))
         (+ 20 (* 2 cnt))))
      ((= sub 5) ; STCR S, C
       (let* ((cnt (if (= d 0) 16 d))
              (byte-p (<= cnt 8))
              (ea (tms-ea cpu ts s (if byte-p 1 2)))
              (base (ash (tms9900-reg-read cpu 12) -1))
              (val 0))
         (declare (type u32 cnt ea base val))
         (dotimes (i cnt)
           (when (/= (tms9900-cru-read (logand (+ base i) #xFFF)) 0)
             (setq val (logior val (ash 1 i)))))
         (if byte-p
             (let ((b (logand val #xFF)))
               (declare (type u8 b))
               (tms9900-write8 ea b)
               (tms-set-cmp8 cpu b 0)
               (tms-set-op cpu b))
             (let ((w (logand val #xFFFF)))
               (declare (type u16 w))
               (tms9900-write16 ea w)
               (tms-set-cmp16 cpu w 0)))
         (+ 42 (* 2 cnt))))
      ((= sub 6) ; MPY S, D (unsigned 16x16 -> 32 in Rd:R(d+1))
       (let* ((ea (tms-ea cpu ts s 2))
              (sv (tms9900-read16 ea))
              (dv (tms9900-reg-read cpu d))
              (prod (* (the u32 sv) (the u32 dv))))
         (declare (type u32 ea sv dv prod))
         (tms9900-reg-write cpu d (logand (ash prod -16) #xFFFF))
         (tms9900-reg-write cpu (logand (+ d 1) #x0F) (logand prod #xFFFF)))
       52)
      (t         ; DIV S, D (unsigned 32/16: Rd:R(d+1) / S -> Rd=quot, R(d+1)=rem)
       (let* ((ea (tms-ea cpu ts s 2))
              (sv (tms9900-read16 ea))
              (hi (tms9900-reg-read cpu d))
              (lo (tms9900-reg-read cpu (logand (+ d 1) #x0F))))
         (declare (type u32 ea sv hi lo))
         (if (<= sv hi)
             (setf (tms9900-st cpu) (logior (tms9900-st cpu) +st-ov+))
             (let* ((num (logior (ash hi 16) lo))
                    (q (truncate num sv))
                    (r (- num (* q sv))))
               (declare (type u32 num q r))
               (setf (tms9900-st cpu) (logand (tms9900-st cpu) (logxor +st-ov+ #xFFFF)))
               (tms9900-reg-write cpu d (logand q #xFFFF))
               (tms9900-reg-write cpu (logand (+ d 1) #x0F) (logand r #xFFFF)))))
       92))))

;;; ---- Dual-Operand Instructions (Format I: 4000h..FFFFh) ----------------------------------

(defun tms-exec-fmt1 (cpu op)
  (declare (type tms9900 cpu) (type u16 op))
  (let* ((opc (logand (ash op -12) #x0F))
         (byte-p (/= (logand opc 1) 0))
         (td (logand (ash op -10) 3))
         (d (logand (ash op -6) #x0F))
         (ts (logand (ash op -4) 3))
         (s (logand op #x0F))
         (inc (if byte-p 1 2))
         (sea (tms-ea cpu ts s inc))
         (dea (tms-ea cpu td d inc)))
    (declare (type u32 opc td d ts s inc sea dea))
    (if byte-p
        (let ((sv (tms9900-read8 sea)))
          (declare (type u8 sv))
          (cond
            ((= opc #x05) ; SZCB
             (let ((res (logand (tms9900-read8 dea) (logxor sv #xFF))))
               (declare (type u8 res))
               (tms9900-write8 dea res)
               (tms-set-cmp8 cpu res 0)
               (tms-set-op cpu res)))
            ((= opc #x07) ; SB
             (let ((res (tms-sub8 cpu (tms9900-read8 dea) sv)))
               (declare (type u8 res))
               (tms9900-write8 dea res)))
            ((= opc #x09) ; CB
             (let ((dv (tms9900-read8 dea)))
               (declare (type u8 dv))
               (tms-set-cmp8 cpu sv dv)
               (tms-set-op cpu sv)))
            ((= opc #x0B) ; AB
             (let ((res (tms-add8 cpu (tms9900-read8 dea) sv)))
               (declare (type u8 res))
               (tms9900-write8 dea res)))
            ((= opc #x0D) ; MOVB
             (tms9900-write8 dea sv)
             (tms-set-cmp8 cpu sv 0)
             (tms-set-op cpu sv))
            (t            ; SOCB (0Fh)
             (let ((res (logior (tms9900-read8 dea) sv)))
               (declare (type u8 res))
               (tms9900-write8 dea res)
               (tms-set-cmp8 cpu res 0)
               (tms-set-op cpu res)))))
        (let ((sv (tms9900-read16 sea)))
          (declare (type u16 sv))
          (cond
            ((= opc #x04) ; SZC
             (let ((res (logand (tms9900-read16 dea) (logxor sv #xFFFF))))
               (declare (type u16 res))
               (tms9900-write16 dea res)
               (tms-set-cmp16 cpu res 0)))
            ((= opc #x06) ; S
             (let ((res (tms-sub16 cpu (tms9900-read16 dea) sv)))
               (declare (type u16 res))
               (tms9900-write16 dea res)))
            ((= opc #x08) ; C
             (tms-set-cmp16 cpu sv (tms9900-read16 dea)))
            ((= opc #x0A) ; A
             (let ((res (tms-add16 cpu (tms9900-read16 dea) sv)))
               (declare (type u16 res))
               (tms9900-write16 dea res)))
            ((= opc #x0C) ; MOV
             (tms9900-write16 dea sv)
             (tms-set-cmp16 cpu sv 0))
            (t            ; SOC (0Eh)
             (let ((res (logior (tms9900-read16 dea) sv)))
               (declare (type u16 res))
               (tms9900-write16 dea res)
               (tms-set-cmp16 cpu res 0))))))
    14))

;;; ---- Step & Run --------------------------------------------------------------------------

(defun tms9900-step (cpu)
  "execute one TMS9900 instruction (or service a pending interrupt) and return cycles consumed"
  (declare (type tms9900 cpu))
  (let ((ic (tms-check-irq cpu)))
    (declare (type u32 ic))
    (when (> ic 0)
      (setf (tms9900-npc cpu) (tms9900-pc cpu))
      (return-from tms9900-step ic)))
  (when (/= (tms9900-idle cpu) 0)
    (setf (tms9900-cycles cpu) (wrap 64 (+ (tms9900-cycles cpu) 6)))
    (return-from tms9900-step 6))
  (let ((op (tms-fetch16 cpu))
        (cyc 0)
        (xdepth 0))
    (declare (type u16 op) (type u32 cyc xdepth))
    ;; Resolve X (execute indirect, 0480h..04BFh) without recursion
    (loop while (and (= (logand op #xFFC0) #x0480) (< xdepth 4)) do
      (let* ((ts (logand (ash op -4) 3))
             (s (logand op #x0F))
             (ea (tms-ea cpu ts s 2)))
        (declare (type u32 ts s ea))
        (setq op (tms9900-read16 ea)
              cyc (+ cyc 8)
              xdepth (+ xdepth 1))))
    (let ((hi (logand (ash op -12) #x0F)))
      (declare (type u32 hi))
      (setq cyc (+ cyc
                   (cond
                     ((>= hi #x04) (tms-exec-fmt1 cpu op))
                     ((>= hi #x02) (tms-exec-fmt349 cpu op))
                     ((= hi #x01)  (tms-exec-fmt2 cpu op))
                     ((>= op #x0800) (tms-exec-shift cpu op))
                     ((>= op #x0400) (tms-exec-fmt6 cpu op))
                     ((>= op #x0200) (tms-exec-fmt78 cpu op))
                     (t
                      (setf (tms9900-exc cpu) +exc-refused+
                            (tms9900-refused cpu) 1)
                      6)))))
    (setf (tms9900-npc cpu) (tms9900-pc cpu)
          (tms9900-cycles cpu) (wrap 64 (+ (tms9900-cycles cpu) cyc)))
    cyc))

(defun tms9900-run (cpu max-insns)
  "run up to MAX-INSNS instructions (stopping early on exc or idle)"
  (declare (type tms9900 cpu) (type u32 max-insns))
  (let ((n 0))
    (declare (type u32 n))
    (loop while (and (< n max-insns)
                     (= (tms9900-exc cpu) 0)
                     (= (tms9900-idle cpu) 0)) do
      (tms9900-step cpu)
      (setq n (+ n 1)))
    n))
