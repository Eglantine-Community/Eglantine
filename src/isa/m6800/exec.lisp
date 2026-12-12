;;;; exec.lisp - MC6800/MC6801/MC6803 opcode decode, interrupts, WAI, SWI, reset, step, run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.m6800)

;;; ---- Interrupts & Stack Frame Helpers ---------------------------------------------------------

(defun m6800-push-frame (cpu)
  "push 7-byte MC6800 interrupt frame: PCL, PCH, XL, XH, A, B, CC"
  (declare (type m6800 cpu))
  (m6800-push16 cpu (m6800-pc cpu))
  (m6800-push16 cpu (m6800-x cpu))
  (m6800-push8  cpu (m6800-a cpu))
  (m6800-push8  cpu (m6800-b cpu))
  (m6800-push8  cpu (logior (m6800-cc cpu) +cc-fixed+))
  nil)

(defun m6800-take-vector (cpu vec cyc)
  (declare (type m6800 cpu) (type u16 vec) (type u32 cyc))
  (if (= (m6800-wai cpu) 1)
      (setf (m6800-wai cpu) 0)
      (m6800-push-frame cpu))
  (setf (m6800-cc cpu) (logior (m6800-cc cpu) +cc-i+ +cc-fixed+)
        (m6800-pc cpu) (m6800-rd16 vec))
  (m6800-add-cycles cpu cyc)
  nil)

(defun m6800-check-irqs (cpu)
  "service pending NMI / IRQ / 6801-6803 internal interrupts; returns 1 if serviced or WAI"
  (declare (type m6800 cpu))
  (let* ((nmi-now (m6800-nmi cpu))
         (nmi-edge (if (and (/= nmi-now 0) (= (m6800-nmilast cpu) 0)) 1 0))
         (i-open (if (= (logand (m6800-cc cpu) +cc-i+) 0) 1 0)))
    (declare (type u8 nmi-now nmi-edge i-open))
    (setf (m6800-nmilast cpu) nmi-now)
    (cond
      ((= nmi-edge 1)
       (m6800-take-vector cpu +vec-nmi+ 12)
       1)
      ((and (= i-open 1) (/= (m6800-irq cpu) 0))
       (m6800-take-vector cpu +vec-irq+ 12)
       1)
      ((and (= i-open 1) (/= (m6800-icf cpu) 0))
       (m6800-take-vector cpu +vec-icf+ 12)
       1)
      ((and (= i-open 1) (/= (m6800-ocf cpu) 0))
       (m6800-take-vector cpu +vec-ocf+ 12)
       1)
      ((and (= i-open 1) (/= (m6800-tof cpu) 0))
       (m6800-take-vector cpu +vec-tof+ 12)
       1)
      ((and (= i-open 1) (/= (m6800-sci cpu) 0))
       (m6800-take-vector cpu +vec-sci+ 12)
       1)
      ((= (m6800-wai cpu) 1)
       (m6800-add-cycles cpu 2)
       1)
      (t 0))))

;;; ---- Unary Operations (4x A, 5x B, 6x IDX, 7x EXT) --------------------------------------------

(defun m6800-exec-unary-reg (cpu op is-b)
  (declare (type m6800 cpu) (type u8 op is-b))
  (let* ((lo (logand op #x0F))
         (v (if (= is-b 1) (m6800-b cpu) (m6800-a cpu)))
         (r v)
         (store 1))
    (declare (type u8 lo v r store))
    (case lo
      (#x0 (setq r (m6800-neg8 cpu v)))
      (#x3 (setq r (m6800-com8 cpu v)))
      (#x4 (setq r (m6800-lsr8 cpu v)))
      (#x6 (setq r (m6800-ror8 cpu v)))
      (#x7 (setq r (m6800-asr8 cpu v)))
      (#x8 (setq r (m6800-asl8 cpu v)))
      (#x9 (setq r (m6800-rol8 cpu v)))
      (#xA (setq r (m6800-dec8 cpu v)))
      (#xC (setq r (m6800-inc8 cpu v)))
      (#xD (m6800-tst8 cpu v) (setq store 0))
      (#xF (setq r (m6800-clr8 cpu)))
      (t (setf (m6800-exc cpu) +exc-refused+ (m6800-refused cpu) op)
         (setq store 0)))
    (when (and (= store 1) (= (m6800-exc cpu) 0))
      (if (= is-b 1) (setf (m6800-b cpu) r) (setf (m6800-a cpu) r)))
    (m6800-add-cycles cpu 2))
  nil)

(defun m6800-exec-unary-mem (cpu op ea rmw-cyc jmp-cyc)
  (declare (type m6800 cpu) (type u8 op) (type u16 ea) (type u32 rmw-cyc jmp-cyc))
  (let ((lo (logand op #x0F)))
    (declare (type u8 lo))
    (case lo
      (#x0 (m6800-wr8 ea (m6800-neg8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#x3 (m6800-wr8 ea (m6800-com8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#x4 (m6800-wr8 ea (m6800-lsr8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#x6 (m6800-wr8 ea (m6800-ror8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#x7 (m6800-wr8 ea (m6800-asr8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#x8 (m6800-wr8 ea (m6800-asl8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#x9 (m6800-wr8 ea (m6800-rol8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#xA (m6800-wr8 ea (m6800-dec8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#xC (m6800-wr8 ea (m6800-inc8 cpu (m6800-rd8 ea))) (m6800-add-cycles cpu rmw-cyc))
      (#xD (m6800-tst8 cpu (m6800-rd8 ea))                (m6800-add-cycles cpu (- rmw-cyc 1)))
      (#xE (setf (m6800-pc cpu) ea)                       (m6800-add-cycles cpu jmp-cyc))
      (#xF (m6800-wr8 ea (m6800-clr8 cpu))                (m6800-add-cycles cpu rmw-cyc))
      (t (setf (m6800-exc cpu) +exc-refused+ (m6800-refused cpu) op))))
  nil)

;;; ---- 8-bit / 16-bit ALU & Load/Store Groups (80h..BFh, C0h..FFh) ------------------------------

(defun m6800-ea (cpu mode)
  "compute effective address for mode: 1=DIR (00xx), 2=IDX (X + unsigned u8), 3=EXT (u16)"
  (declare (type m6800 cpu) (type u8 mode))
  (case mode
    (1 (m6800-fetch8 cpu))
    (2 (wrap 16 (+ (m6800-x cpu) (m6800-fetch8 cpu))))
    (t (m6800-fetch16 cpu))))

(defun m6800-op8-read (cpu mode)
  (declare (type m6800 cpu) (type u8 mode))
  (if (= mode 0)
      (m6800-fetch8 cpu)
      (m6800-rd8 (m6800-ea cpu mode))))

(defun m6800-op16-read (cpu mode)
  (declare (type m6800 cpu) (type u8 mode))
  (if (= mode 0)
      (m6800-fetch16 cpu)
      (m6800-rd16 (m6800-ea cpu mode))))

(defun m6800-mode-cyc (mode imm-c dir-c idx-c ext-c)
  (declare (type u8 mode) (type u32 imm-c dir-c idx-c ext-c))
  (case mode (0 imm-c) (1 dir-c) (2 idx-c) (t ext-c)))

(defun m6800-exec-group-a (cpu op)
  "execute opcodes 80h..BFh (Acc A, SUBD, CPX, BSR/JSR, LDS/STS)"
  (declare (type m6800 cpu) (type u8 op))
  (let ((mode (logand (ash (- op #x80) -4) 3))
        (lo (logand op #x0F)))
    (declare (type u8 mode lo))
    (case lo
      (#x0 ; SUBA
       (setf (m6800-a cpu) (m6800-sub8 cpu (m6800-a cpu) (m6800-op8-read cpu mode) 0))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x1 ; CMPA
       (m6800-sub8 cpu (m6800-a cpu) (m6800-op8-read cpu mode) 0)
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x2 ; SBCA
       (let ((cin (if (/= (logand (m6800-cc cpu) +cc-c+) 0) 1 0)))
         (declare (type u8 cin))
         (setf (m6800-a cpu) (m6800-sub8 cpu (m6800-a cpu) (m6800-op8-read cpu mode) cin)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x3 ; SUBD (MC6801/MC6803)
       (let ((v (m6800-op16-read cpu mode)))
         (declare (type u16 v))
         (m6800-set-d cpu (m6800-sub16 cpu (m6800-d cpu) v)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 4 5 6 6)))
      (#x4 ; ANDA
       (setf (m6800-a cpu) (m6800-nzv0-8 cpu (logand (m6800-a cpu) (m6800-op8-read cpu mode))))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x5 ; BITA
       (m6800-nzv0-8 cpu (logand (m6800-a cpu) (m6800-op8-read cpu mode)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x6 ; LDAA
       (setf (m6800-a cpu) (m6800-nzv0-8 cpu (m6800-op8-read cpu mode)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x7 ; STAA (not IMM)
       (if (= mode 0)
           (setf (m6800-exc cpu) +exc-refused+ (m6800-refused cpu) op)
           (let ((ea (m6800-ea cpu mode)))
             (declare (type u16 ea))
             (m6800-wr8 ea (m6800-nzv0-8 cpu (m6800-a cpu)))
             (m6800-add-cycles cpu (m6800-mode-cyc mode 0 3 4 4)))))
      (#x8 ; EORA
       (setf (m6800-a cpu) (m6800-nzv0-8 cpu (logxor (m6800-a cpu) (m6800-op8-read cpu mode))))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x9 ; ADCA
       (let ((cin (if (/= (logand (m6800-cc cpu) +cc-c+) 0) 1 0)))
         (declare (type u8 cin))
         (setf (m6800-a cpu) (m6800-add8 cpu (m6800-a cpu) (m6800-op8-read cpu mode) cin)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#xA ; ORAA
       (setf (m6800-a cpu) (m6800-nzv0-8 cpu (logior (m6800-a cpu) (m6800-op8-read cpu mode))))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#xB ; ADDA
       (setf (m6800-a cpu) (m6800-add8 cpu (m6800-a cpu) (m6800-op8-read cpu mode) 0))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#xC ; CPX
       (let ((v (m6800-op16-read cpu mode)))
         (declare (type u16 v))
         (m6800-sub16 cpu (m6800-x cpu) v))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 4 5 6 6)))
      (#xD ; BSR (8D) / JSR DIR (9D, 6801/6803) / JSR IDX (AD) / JSR EXT (BD)
       (if (= mode 0)
           (let ((off (m6800-s8 (m6800-fetch8 cpu))))
             (declare (type s32 off))
             (m6800-push16 cpu (m6800-pc cpu))
             (setf (m6800-pc cpu) (wrap 16 (+ (m6800-pc cpu) off)))
             (m6800-add-cycles cpu 6))
           (let ((ea (m6800-ea cpu mode)))
             (declare (type u16 ea))
             (m6800-push16 cpu (m6800-pc cpu))
             (setf (m6800-pc cpu) ea)
             (m6800-add-cycles cpu (m6800-mode-cyc mode 0 5 6 6)))))
      (#xE ; LDS
       (setf (m6800-sp cpu) (m6800-nzv0-16 cpu (m6800-op16-read cpu mode)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 3 4 5 5)))
      (t ; #xF STS (not IMM)
       (if (= mode 0)
           (setf (m6800-exc cpu) +exc-refused+ (m6800-refused cpu) op)
           (let ((ea (m6800-ea cpu mode)))
             (declare (type u16 ea))
             (m6800-wr16 ea (m6800-nzv0-16 cpu (m6800-sp cpu)))
             (m6800-add-cycles cpu (m6800-mode-cyc mode 0 4 5 5)))))))
  nil)

(defun m6800-exec-group-b (cpu op)
  "execute opcodes C0h..FFh (Acc B, ADDD, LDD/STD, LDX/STX)"
  (declare (type m6800 cpu) (type u8 op))
  (let ((mode (logand (ash (- op #xC0) -4) 3))
        (lo (logand op #x0F)))
    (declare (type u8 mode lo))
    (case lo
      (#x0 ; SUBB
       (setf (m6800-b cpu) (m6800-sub8 cpu (m6800-b cpu) (m6800-op8-read cpu mode) 0))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x1 ; CMPB
       (m6800-sub8 cpu (m6800-b cpu) (m6800-op8-read cpu mode) 0)
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x2 ; SBCB
       (let ((cin (if (/= (logand (m6800-cc cpu) +cc-c+) 0) 1 0)))
         (declare (type u8 cin))
         (setf (m6800-b cpu) (m6800-sub8 cpu (m6800-b cpu) (m6800-op8-read cpu mode) cin)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x3 ; ADDD (MC6801/MC6803)
       (let ((v (m6800-op16-read cpu mode)))
         (declare (type u16 v))
         (m6800-set-d cpu (m6800-add16 cpu (m6800-d cpu) v)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 4 5 6 6)))
      (#x4 ; ANDB
       (setf (m6800-b cpu) (m6800-nzv0-8 cpu (logand (m6800-b cpu) (m6800-op8-read cpu mode))))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x5 ; BITB
       (m6800-nzv0-8 cpu (logand (m6800-b cpu) (m6800-op8-read cpu mode)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x6 ; LDAB
       (setf (m6800-b cpu) (m6800-nzv0-8 cpu (m6800-op8-read cpu mode)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x7 ; STAB (not IMM)
       (if (= mode 0)
           (setf (m6800-exc cpu) +exc-refused+ (m6800-refused cpu) op)
           (let ((ea (m6800-ea cpu mode)))
             (declare (type u16 ea))
             (m6800-wr8 ea (m6800-nzv0-8 cpu (m6800-b cpu)))
             (m6800-add-cycles cpu (m6800-mode-cyc mode 0 3 4 4)))))
      (#x8 ; EORB
       (setf (m6800-b cpu) (m6800-nzv0-8 cpu (logxor (m6800-b cpu) (m6800-op8-read cpu mode))))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#x9 ; ADCB
       (let ((cin (if (/= (logand (m6800-cc cpu) +cc-c+) 0) 1 0)))
         (declare (type u8 cin))
         (setf (m6800-b cpu) (m6800-add8 cpu (m6800-b cpu) (m6800-op8-read cpu mode) cin)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#xA ; ORAB
       (setf (m6800-b cpu) (m6800-nzv0-8 cpu (logior (m6800-b cpu) (m6800-op8-read cpu mode))))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#xB ; ADDB
       (setf (m6800-b cpu) (m6800-add8 cpu (m6800-b cpu) (m6800-op8-read cpu mode) 0))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 2 3 4 4)))
      (#xC ; LDD (MC6801/MC6803)
       (m6800-set-d cpu (m6800-nzv0-16 cpu (m6800-op16-read cpu mode)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 3 4 5 5)))
      (#xD ; STD (MC6801/MC6803, not IMM)
       (if (= mode 0)
           (setf (m6800-exc cpu) +exc-refused+ (m6800-refused cpu) op)
           (let ((ea (m6800-ea cpu mode)))
             (declare (type u16 ea))
             (m6800-wr16 ea (m6800-nzv0-16 cpu (m6800-d cpu)))
             (m6800-add-cycles cpu (m6800-mode-cyc mode 0 4 5 5)))))
      (#xE ; LDX
       (setf (m6800-x cpu) (m6800-nzv0-16 cpu (m6800-op16-read cpu mode)))
       (m6800-add-cycles cpu (m6800-mode-cyc mode 3 4 5 5)))
      (t ; #xF STX (not IMM)
       (if (= mode 0)
           (setf (m6800-exc cpu) +exc-refused+ (m6800-refused cpu) op)
           (let ((ea (m6800-ea cpu mode)))
             (declare (type u16 ea))
             (m6800-wr16 ea (m6800-nzv0-16 cpu (m6800-x cpu)))
             (m6800-add-cycles cpu (m6800-mode-cyc mode 0 4 5 5)))))))
  nil)

;;; ---- Reset, Step & Run ------------------------------------------------------------------------

(defun m6800-reset (cpu)
  "assert hardware RESET on MC6800/MC6801/MC6803: mask IRQ, load PC from FFFEh"
  (declare (type m6800 cpu))
  (setf (m6800-a cpu) 0
        (m6800-b cpu) 0
        (m6800-x cpu) 0
        (m6800-sp cpu) #x00FF
        (m6800-cc cpu) (logior +cc-fixed+ +cc-i+)
        (m6800-irq cpu) 0
        (m6800-nmi cpu) 0
        (m6800-nmilast cpu) 0
        (m6800-icf cpu) 0
        (m6800-ocf cpu) 0
        (m6800-tof cpu) 0
        (m6800-sci cpu) 0
        (m6800-wai cpu) 0
        (m6800-cycles cpu) 0
        (m6800-exc cpu) 0
        (m6800-refused cpu) 0
        (m6800-pc cpu) (m6800-rd16 +vec-reset+))
  nil)

(defun m6800-step (cpu)
  "execute one MC6800/MC6801/MC6803 instruction (or service a pending interrupt)"
  (declare (type m6800 cpu))
  (when (/= (m6800-check-irqs cpu) 0)
    (return-from m6800-step nil))
  (let ((op (m6800-fetch8 cpu)))
    (declare (type u8 op))
    (cond
      ((and (>= op #x20) (<= op #x2F))
       (let ((off (m6800-s8 (m6800-fetch8 cpu))))
         (declare (type s32 off))
         (when (= (m6800-branch-cond (m6800-cc cpu) op) 1)
           (setf (m6800-pc cpu) (wrap 16 (+ (m6800-pc cpu) off))))
         (m6800-add-cycles cpu 3)))
      ((and (>= op #x40) (<= op #x4F))
       (m6800-exec-unary-reg cpu op 0))
      ((and (>= op #x50) (<= op #x5F))
       (m6800-exec-unary-reg cpu op 1))
      ((and (>= op #x60) (<= op #x6F))
       (let ((ea (wrap 16 (+ (m6800-x cpu) (m6800-fetch8 cpu)))))
         (declare (type u16 ea))
         (m6800-exec-unary-mem cpu op ea 6 3)))
      ((and (>= op #x70) (<= op #x7F))
       (let ((ea (m6800-fetch16 cpu)))
         (declare (type u16 ea))
         (m6800-exec-unary-mem cpu op ea 6 3)))
      ((and (>= op #x80) (<= op #xBF))
       (m6800-exec-group-a cpu op))
      ((>= op #xC0)
       (m6800-exec-group-b cpu op))
      (t
       (case op
         (#x01 (m6800-add-cycles cpu 2)) ; NOP
         (#x04 (m6800-lsrd cpu) (m6800-add-cycles cpu 3)) ; LSRD (6801/6803)
         (#x05 (m6800-asld cpu) (m6800-add-cycles cpu 3)) ; ASLD (6801/6803)
         (#x06 (setf (m6800-cc cpu) (logior (m6800-a cpu) +cc-fixed+)) (m6800-add-cycles cpu 2)) ; TAP
         (#x07 (setf (m6800-a cpu) (logior (m6800-cc cpu) +cc-fixed+)) (m6800-add-cycles cpu 2)) ; TPA
         (#x08 ; INX
          (let ((nx (wrap 16 (+ (m6800-x cpu) 1))))
            (declare (type u16 nx))
            (setf (m6800-x cpu) nx)
            (m6800-set-cc cpu +cc-z+ (if (= nx 0) +cc-z+ 0))
            (m6800-add-cycles cpu 3)))
         (#x09 ; DEX
          (let ((nx (wrap 16 (- (m6800-x cpu) 1))))
            (declare (type u16 nx))
            (setf (m6800-x cpu) nx)
            (m6800-set-cc cpu +cc-z+ (if (= nx 0) +cc-z+ 0))
            (m6800-add-cycles cpu 3)))
         (#x0A (m6800-set-cc cpu +cc-v+ 0)      (m6800-add-cycles cpu 2)) ; CLV
         (#x0B (m6800-set-cc cpu +cc-v+ +cc-v+) (m6800-add-cycles cpu 2)) ; SEV
         (#x0C (m6800-set-cc cpu +cc-c+ 0)      (m6800-add-cycles cpu 2)) ; CLC
         (#x0D (m6800-set-cc cpu +cc-c+ +cc-c+) (m6800-add-cycles cpu 2)) ; SEC
         (#x0E (m6800-set-cc cpu +cc-i+ 0)      (m6800-add-cycles cpu 2)) ; CLI
         (#x0F (m6800-set-cc cpu +cc-i+ +cc-i+) (m6800-add-cycles cpu 2)) ; SEI
         (#x10 ; SBA
          (setf (m6800-a cpu) (m6800-sub8 cpu (m6800-a cpu) (m6800-b cpu) 0))
          (m6800-add-cycles cpu 2))
         (#x11 ; CBA
          (m6800-sub8 cpu (m6800-a cpu) (m6800-b cpu) 0)
          (m6800-add-cycles cpu 2))
         (#x16 ; TAB
          (setf (m6800-b cpu) (m6800-nzv0-8 cpu (m6800-a cpu)))
          (m6800-add-cycles cpu 2))
         (#x17 ; TBA
          (setf (m6800-a cpu) (m6800-nzv0-8 cpu (m6800-b cpu)))
          (m6800-add-cycles cpu 2))
         (#x19 (m6800-daa cpu) (m6800-add-cycles cpu 2)) ; DAA
         (#x1B ; ABA
          (setf (m6800-a cpu) (m6800-add8 cpu (m6800-a cpu) (m6800-b cpu) 0))
          (m6800-add-cycles cpu 2))
         (#x30 (setf (m6800-x cpu) (wrap 16 (+ (m6800-sp cpu) 1))) (m6800-add-cycles cpu 3)) ; TSX
         (#x31 (setf (m6800-sp cpu) (wrap 16 (+ (m6800-sp cpu) 1))) (m6800-add-cycles cpu 3)) ; INS
         (#x32 (setf (m6800-a cpu) (m6800-pull8 cpu)) (m6800-add-cycles cpu 4)) ; PULA
         (#x33 (setf (m6800-b cpu) (m6800-pull8 cpu)) (m6800-add-cycles cpu 4)) ; PULB
         (#x34 (setf (m6800-sp cpu) (wrap 16 (- (m6800-sp cpu) 1))) (m6800-add-cycles cpu 3)) ; DES
         (#x35 (setf (m6800-sp cpu) (wrap 16 (- (m6800-x cpu) 1))) (m6800-add-cycles cpu 3)) ; TXS
         (#x36 (m6800-push8 cpu (m6800-a cpu)) (m6800-add-cycles cpu 3)) ; PSHA
         (#x37 (m6800-push8 cpu (m6800-b cpu)) (m6800-add-cycles cpu 3)) ; PSHB
         (#x38 (setf (m6800-x cpu) (m6800-pull16 cpu)) (m6800-add-cycles cpu 5)) ; PULX (6801/6803)
         (#x39 (setf (m6800-pc cpu) (m6800-pull16 cpu)) (m6800-add-cycles cpu 5)) ; RTS
         (#x3A (setf (m6800-x cpu) (wrap 16 (+ (m6800-x cpu) (m6800-b cpu)))) (m6800-add-cycles cpu 3)) ; ABX (6801/6803)
         (#x3B ; RTI
          (setf (m6800-cc cpu) (logior (m6800-pull8 cpu) +cc-fixed+)
                (m6800-b cpu)  (m6800-pull8 cpu)
                (m6800-a cpu)  (m6800-pull8 cpu)
                (m6800-x cpu)  (m6800-pull16 cpu)
                (m6800-pc cpu) (m6800-pull16 cpu))
          (m6800-add-cycles cpu 10))
         (#x3C (m6800-push16 cpu (m6800-x cpu)) (m6800-add-cycles cpu 4)) ; PSHX (6801/6803)
         (#x3D (m6800-mul cpu) (m6800-add-cycles cpu 10)) ; MUL (6801/6803)
         (#x3E ; WAI
          (m6800-push-frame cpu)
          (setf (m6800-wai cpu) 1)
          (m6800-add-cycles cpu 9))
         (#x3F ; SWI
          (m6800-push-frame cpu)
          (setf (m6800-cc cpu) (logior (m6800-cc cpu) +cc-i+ +cc-fixed+)
                (m6800-pc cpu) (m6800-rd16 +vec-swi+))
          (m6800-add-cycles cpu 12))
         (t
          (setf (m6800-exc cpu) +exc-refused+
                (m6800-refused cpu) op))))))
  nil)

(defun m6800-run (cpu n)
  "execute up to N instructions or until an exception stops the CPU"
  (declare (type m6800 cpu) (type u32 n))
  (dotimes (i n)
    (when (/= (m6800-exc cpu) 0) (return))
    (m6800-step cpu))
  nil)
