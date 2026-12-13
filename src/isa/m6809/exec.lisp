;;;; exec.lisp - MC6809 opcode decode (page 1, page 2 10h, page 3 11h), interrupts, reset, step, run.
;;;; SPDX-License-Identifier: GPL-3.0-or-later

(in-package :isa.m6809)

;;; ---- Interrupts & Stack Frame Helpers -----------------------------------------------------------

(defun m6809-push-entire (cpu)
  "set E flag and push entire register state onto hardware stack S"
  (declare (type m6809 cpu))
  (setf (m6809-cc cpu) (logior (m6809-cc cpu) +cc-e+))
  (m6809-pushs16 cpu (m6809-pc cpu))
  (m6809-pushs16 cpu (m6809-u cpu))
  (m6809-pushs16 cpu (m6809-y cpu))
  (m6809-pushs16 cpu (m6809-x cpu))
  (m6809-pushs8  cpu (m6809-dp cpu))
  (m6809-pushs8  cpu (m6809-b cpu))
  (m6809-pushs8  cpu (m6809-a cpu))
  (m6809-pushs8  cpu (m6809-cc cpu))
  nil)

(defun m6809-take-nmi (cpu)
  (declare (type m6809 cpu))
  (if (= (m6809-cwai cpu) 1)
      (setf (m6809-cwai cpu) 0)
      (m6809-push-entire cpu))
  (setf (m6809-sync cpu) 0
        (m6809-cc cpu) (logior (m6809-cc cpu) +cc-i+ +cc-f+)
        (m6809-pc cpu) (m6809-rd16 +vec-nmi+))
  (m6809-add-cycles cpu 19)
  nil)

(defun m6809-take-firq (cpu)
  (declare (type m6809 cpu))
  (if (= (m6809-cwai cpu) 1)
      (setf (m6809-cwai cpu) 0)
      (progn
        (setf (m6809-cc cpu) (logand (m6809-cc cpu) (logxor #xFF +cc-e+)))
        (m6809-pushs16 cpu (m6809-pc cpu))
        (m6809-pushs8  cpu (m6809-cc cpu))))
  (setf (m6809-sync cpu) 0
        (m6809-cc cpu) (logior (m6809-cc cpu) +cc-i+ +cc-f+)
        (m6809-pc cpu) (m6809-rd16 +vec-firq+))
  (m6809-add-cycles cpu 10)
  nil)

(defun m6809-take-irq (cpu)
  (declare (type m6809 cpu))
  (if (= (m6809-cwai cpu) 1)
      (setf (m6809-cwai cpu) 0)
      (m6809-push-entire cpu))
  (setf (m6809-sync cpu) 0
        (m6809-cc cpu) (logior (m6809-cc cpu) +cc-i+)
        (m6809-pc cpu) (m6809-rd16 +vec-irq+))
  (m6809-add-cycles cpu 19)
  nil)

(defun m6809-check-irqs (cpu)
  "service pending NMI/FIRQ/IRQ; returns 1 if an interrupt was taken or CPU stays halted"
  (declare (type m6809 cpu))
  (let* ((nmi-now (m6809-nmi cpu))
         (nmi-edge (if (and (/= nmi-now 0) (= (m6809-nmilast cpu) 0) (= (m6809-nmi-armed cpu) 1)) 1 0))
         (any-int (if (or (= nmi-edge 1) (/= (m6809-firq cpu) 0) (/= (m6809-irq cpu) 0)) 1 0)))
    (declare (type u8 nmi-now nmi-edge any-int))
    (setf (m6809-nmilast cpu) nmi-now)
    (when (and (= (m6809-sync cpu) 1) (= any-int 1))
      (setf (m6809-sync cpu) 0))
    (cond
      ((= nmi-edge 1)
       (m6809-take-nmi cpu)
       1)
      ((and (/= (m6809-firq cpu) 0) (= (logand (m6809-cc cpu) +cc-f+) 0))
       (m6809-take-firq cpu)
       1)
      ((and (/= (m6809-irq cpu) 0) (= (logand (m6809-cc cpu) +cc-i+) 0))
       (m6809-take-irq cpu)
       1)
      ((or (= (m6809-cwai cpu) 1) (= (m6809-sync cpu) 1))
       (m6809-add-cycles cpu 2)
       1)
      (t 0))))

;;; ---- Memory Unary Op Group (0x/6x/7x) -----------------------------------------------------------

(defun m6809-exec-unary-mem (cpu op ea base-cyc)
  (declare (type m6809 cpu) (type u8 op) (type u16 ea) (type u32 base-cyc))
  (let ((lo (logand op #x0F)))
    (declare (type u8 lo))
    (case lo
      (#x0 (m6809-wr8 ea (m6809-neg8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#x3 (m6809-wr8 ea (m6809-com8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#x4 (m6809-wr8 ea (m6809-lsr8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#x6 (m6809-wr8 ea (m6809-ror8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#x7 (m6809-wr8 ea (m6809-asr8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#x8 (m6809-wr8 ea (m6809-asl8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#x9 (m6809-wr8 ea (m6809-rol8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#xA (m6809-wr8 ea (m6809-dec8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#xC (m6809-wr8 ea (m6809-inc8 cpu (m6809-rd8 ea))) (m6809-add-cycles cpu base-cyc))
      (#xD (m6809-tst8 cpu (m6809-rd8 ea))                (m6809-add-cycles cpu base-cyc))
      (#xE (setf (m6809-pc cpu) ea)                       (m6809-add-cycles cpu (- base-cyc 3)))
      (#xF (m6809-wr8 ea (m6809-clr8 cpu))                (m6809-add-cycles cpu base-cyc))
      (t (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op))))
  nil)

(defun m6809-exec-unary-reg (cpu op is-b)
  (declare (type m6809 cpu) (type u8 op is-b))
  (let* ((lo (logand op #x0F))
         (v (if (= is-b 1) (m6809-b cpu) (m6809-a cpu)))
         (r v)
         (store 1))
    (declare (type u8 lo v r store))
    (case lo
      (#x0 (setq r (m6809-neg8 cpu v)))
      (#x3 (setq r (m6809-com8 cpu v)))
      (#x4 (setq r (m6809-lsr8 cpu v)))
      (#x6 (setq r (m6809-ror8 cpu v)))
      (#x7 (setq r (m6809-asr8 cpu v)))
      (#x8 (setq r (m6809-asl8 cpu v)))
      (#x9 (setq r (m6809-rol8 cpu v)))
      (#xA (setq r (m6809-dec8 cpu v)))
      (#xC (setq r (m6809-inc8 cpu v)))
      (#xD (m6809-tst8 cpu v) (setq store 0))
      (#xF (setq r (m6809-clr8 cpu)))
      (t (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op)
         (setq store 0)))
    (when (= store 1)
      (if (= is-b 1) (setf (m6809-b cpu) r) (setf (m6809-a cpu) r)))
    (m6809-add-cycles cpu 2))
  nil)

;;; ---- 8/16-bit ALU/Load/Store Groups (8x..Bx for A/D/X, Cx..Fx for B/D/U) ------------------------

(defun m6809-exec-group-a (cpu op mode)
  "mode: 0=imm, 1=dir, 2=idx, 3=ext"
  (declare (type m6809 cpu) (type u8 op mode))
  (let ((lo (logand op #x0F))
        (c8 (case mode (0 2) (1 4) (2 4) (t 5)))
        (c16 (case mode (0 4) (1 6) (2 6) (t 7))))
    (declare (type u8 lo) (type u32 c8 c16))
    (cond
      ;; 8-bit A operations: 0..B except 3 (SUBD), 7 (STA), C (CMPX), D (BSR/JSR), E (LDX), F (STX)
      ((<= lo #xB)
       (cond
         ((= lo #x3) ; SUBD
          (let ((v (case mode
                     (0 (m6809-fetch16 cpu))
                     (1 (m6809-rd16 (m6809-ea-direct cpu)))
                     (2 (m6809-rd16 (m6809-ea-indexed cpu)))
                     (t (m6809-rd16 (m6809-ea-extended cpu))))))
            (declare (type u16 v))
            (m6809-set-d cpu (m6809-sub16 cpu (m6809-d cpu) v))
            (m6809-add-cycles cpu c16)))
         ((= lo #x7) ; STA (not immediate)
          (if (= mode 0)
              (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op)
              (let ((ea (case mode
                          (1 (m6809-ea-direct cpu))
                          (2 (m6809-ea-indexed cpu))
                          (t (m6809-ea-extended cpu)))))
                (declare (type u16 ea))
                (m6809-wr8 ea (m6809-a cpu))
                (m6809-set-nz8 cpu (m6809-a cpu))
                (m6809-add-cycles cpu c8))))
         (t
          (let ((v (case mode
                     (0 (m6809-fetch8 cpu))
                     (1 (m6809-rd8 (m6809-ea-direct cpu)))
                     (2 (m6809-rd8 (m6809-ea-indexed cpu)))
                     (t (m6809-rd8 (m6809-ea-extended cpu)))))
                (a (m6809-a cpu))
                (cin (logand (m6809-cc cpu) 1)))
            (declare (type u8 v a cin))
            (case lo
              (#x0 (setf (m6809-a cpu) (m6809-sub8 cpu a v 0)))       ; SUBA
              (#x1 (m6809-sub8 cpu a v 0))                             ; CMPA
              (#x2 (setf (m6809-a cpu) (m6809-sub8 cpu a v cin)))      ; SBCA
              (#x4 (setf (m6809-a cpu) (m6809-set-nz8 cpu (logand a v)))) ; ANDA
              (#x5 (m6809-set-nz8 cpu (logand a v)))                   ; BITA
              (#x6 (setf (m6809-a cpu) (m6809-set-nz8 cpu v)))         ; LDA
              (#x8 (setf (m6809-a cpu) (m6809-set-nz8 cpu (logxor a v)))) ; EORA
              (#x9 (setf (m6809-a cpu) (m6809-add8 cpu a v cin)))      ; ADCA
              (#xA (setf (m6809-a cpu) (m6809-set-nz8 cpu (logior a v)))) ; ORA
              (#xB (setf (m6809-a cpu) (m6809-add8 cpu a v 0))))       ; ADDA
            (m6809-add-cycles cpu c8)))))
      ((= lo #xC) ; CMPX
       (let ((v (case mode
                  (0 (m6809-fetch16 cpu))
                  (1 (m6809-rd16 (m6809-ea-direct cpu)))
                  (2 (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (m6809-sub16 cpu (m6809-x cpu) v)
         (m6809-add-cycles cpu c16)))
      ((= lo #xD) ; BSR (mode 0) / JSR (dir/idx/ext)
       (if (= mode 0)
           (let ((rel (m6809-s8 (m6809-fetch8 cpu))))
             (declare (type s32 rel))
             (m6809-pushs16 cpu (m6809-pc cpu))
             (setf (m6809-pc cpu) (wrap 16 (+ (m6809-pc cpu) rel)))
             (m6809-add-cycles cpu 7))
           (let ((ea (case mode
                       (1 (m6809-ea-direct cpu))
                       (2 (m6809-ea-indexed cpu))
                       (t (m6809-ea-extended cpu)))))
             (declare (type u16 ea))
             (m6809-pushs16 cpu (m6809-pc cpu))
             (setf (m6809-pc cpu) ea)
             (m6809-add-cycles cpu (if (= mode 3) 8 7)))))
      ((= lo #xE) ; LDX
       (let ((v (case mode
                  (0 (m6809-fetch16 cpu))
                  (1 (m6809-rd16 (m6809-ea-direct cpu)))
                  (2 (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (setf (m6809-x cpu) (m6809-set-nz16 cpu v))
         (m6809-add-cycles cpu (- c16 1))))
      (t ; lo=#xF: STX (not immediate)
       (if (= mode 0)
           (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op)
           (let ((ea (case mode
                       (1 (m6809-ea-direct cpu))
                       (2 (m6809-ea-indexed cpu))
                       (t (m6809-ea-extended cpu)))))
             (declare (type u16 ea))
             (m6809-wr16 ea (m6809-x cpu))
             (m6809-set-nz16 cpu (m6809-x cpu))
             (m6809-add-cycles cpu (- c16 1)))))))
  nil)

(defun m6809-exec-group-b (cpu op mode)
  "mode: 0=imm, 1=dir, 2=idx, 3=ext"
  (declare (type m6809 cpu) (type u8 op mode))
  (let ((lo (logand op #x0F))
        (c8 (case mode (0 2) (1 4) (2 4) (t 5)))
        (c16 (case mode (0 4) (1 6) (2 6) (t 7))))
    (declare (type u8 lo) (type u32 c8 c16))
    (cond
      ((<= lo #xB)
       (cond
         ((= lo #x3) ; ADDD
          (let ((v (case mode
                     (0 (m6809-fetch16 cpu))
                     (1 (m6809-rd16 (m6809-ea-direct cpu)))
                     (2 (m6809-rd16 (m6809-ea-indexed cpu)))
                     (t (m6809-rd16 (m6809-ea-extended cpu))))))
            (declare (type u16 v))
            (m6809-set-d cpu (m6809-add16 cpu (m6809-d cpu) v))
            (m6809-add-cycles cpu c16)))
         ((= lo #x7) ; STB (not immediate)
          (if (= mode 0)
              (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op)
              (let ((ea (case mode
                          (1 (m6809-ea-direct cpu))
                          (2 (m6809-ea-indexed cpu))
                          (t (m6809-ea-extended cpu)))))
                (declare (type u16 ea))
                (m6809-wr8 ea (m6809-b cpu))
                (m6809-set-nz8 cpu (m6809-b cpu))
                (m6809-add-cycles cpu c8))))
         (t
          (let ((v (case mode
                     (0 (m6809-fetch8 cpu))
                     (1 (m6809-rd8 (m6809-ea-direct cpu)))
                     (2 (m6809-rd8 (m6809-ea-indexed cpu)))
                     (t (m6809-rd8 (m6809-ea-extended cpu)))))
                (b (m6809-b cpu))
                (cin (logand (m6809-cc cpu) 1)))
            (declare (type u8 v b cin))
            (case lo
              (#x0 (setf (m6809-b cpu) (m6809-sub8 cpu b v 0)))       ; SUBB
              (#x1 (m6809-sub8 cpu b v 0))                             ; CMPB
              (#x2 (setf (m6809-b cpu) (m6809-sub8 cpu b v cin)))      ; SBCB
              (#x4 (setf (m6809-b cpu) (m6809-set-nz8 cpu (logand b v)))) ; ANDB
              (#x5 (m6809-set-nz8 cpu (logand b v)))                   ; BITB
              (#x6 (setf (m6809-b cpu) (m6809-set-nz8 cpu v)))         ; LDB
              (#x8 (setf (m6809-b cpu) (m6809-set-nz8 cpu (logxor b v)))) ; EORB
              (#x9 (setf (m6809-b cpu) (m6809-add8 cpu b v cin)))      ; ADCB
              (#xA (setf (m6809-b cpu) (m6809-set-nz8 cpu (logior b v)))) ; ORB
              (#xB (setf (m6809-b cpu) (m6809-add8 cpu b v 0))))       ; ADDB
            (m6809-add-cycles cpu c8)))))
      ((= lo #xC) ; LDD
       (let ((v (case mode
                  (0 (m6809-fetch16 cpu))
                  (1 (m6809-rd16 (m6809-ea-direct cpu)))
                  (2 (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (m6809-set-d cpu (m6809-set-nz16 cpu v))
         (m6809-add-cycles cpu (- c16 1))))
      ((= lo #xD) ; STD (not immediate)
       (if (= mode 0)
           (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op)
           (let ((ea (case mode
                       (1 (m6809-ea-direct cpu))
                       (2 (m6809-ea-indexed cpu))
                       (t (m6809-ea-extended cpu))))
                 (d (m6809-d cpu)))
             (declare (type u16 ea d))
             (m6809-wr16 ea d)
             (m6809-set-nz16 cpu d)
             (m6809-add-cycles cpu (- c16 1)))))
      ((= lo #xE) ; LDU
       (let ((v (case mode
                  (0 (m6809-fetch16 cpu))
                  (1 (m6809-rd16 (m6809-ea-direct cpu)))
                  (2 (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (setf (m6809-u cpu) (m6809-set-nz16 cpu v))
         (m6809-add-cycles cpu (- c16 1))))
      (t ; lo=#xF: STU (not immediate)
       (if (= mode 0)
           (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op)
           (let ((ea (case mode
                       (1 (m6809-ea-direct cpu))
                       (2 (m6809-ea-indexed cpu))
                       (t (m6809-ea-extended cpu)))))
             (declare (type u16 ea))
             (m6809-wr16 ea (m6809-u cpu))
             (m6809-set-nz16 cpu (m6809-u cpu))
             (m6809-add-cycles cpu (- c16 1)))))))
  nil)

;;; ---- Page 2 (10h) and Page 3 (11h) Prefixes -----------------------------------------------------

(defun m6809-exec-page2 (cpu)
  (declare (type m6809 cpu))
  (let ((op (m6809-fetch8 cpu)))
    (declare (type u8 op))
    (cond
      ((and (>= op #x21) (<= op #x2F)) ; LBRN..LBLE
       (let ((rel (m6809-s16 (m6809-fetch16 cpu))))
         (declare (type s32 rel))
         (if (= (m6809-cond (m6809-cc cpu) (logand op #x0F)) 1)
             (progn
               (setf (m6809-pc cpu) (wrap 16 (+ (m6809-pc cpu) rel)))
               (m6809-add-cycles cpu 6))
             (m6809-add-cycles cpu 5))))
      ((= op #x3F) ; SWI2
       (m6809-push-entire cpu)
       (setf (m6809-pc cpu) (m6809-rd16 +vec-swi2+))
       (m6809-add-cycles cpu 20))
      ;; CMPD (83/93/A3/B3)
      ((or (= op #x83) (= op #x93) (= op #xA3) (= op #xB3))
       (let ((v (case op
                  (#x83 (m6809-fetch16 cpu))
                  (#x93 (m6809-rd16 (m6809-ea-direct cpu)))
                  (#xA3 (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t    (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (m6809-sub16 cpu (m6809-d cpu) v)
         (m6809-add-cycles cpu (case op (#x83 5) (#x93 7) (#xA3 7) (t 8)))))
      ;; CMPY (8C/9C/AC/BC)
      ((or (= op #x8C) (= op #x9C) (= op #xAC) (= op #xBC))
       (let ((v (case op
                  (#x8C (m6809-fetch16 cpu))
                  (#x9C (m6809-rd16 (m6809-ea-direct cpu)))
                  (#xAC (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t    (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (m6809-sub16 cpu (m6809-y cpu) v)
         (m6809-add-cycles cpu (case op (#x8C 5) (#x9C 7) (#xAC 7) (t 8)))))
      ;; LDY (8E/9E/AE/BE)
      ((or (= op #x8E) (= op #x9E) (= op #xAE) (= op #xBE))
       (let ((v (case op
                  (#x8E (m6809-fetch16 cpu))
                  (#x9E (m6809-rd16 (m6809-ea-direct cpu)))
                  (#xAE (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t    (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (setf (m6809-y cpu) (m6809-set-nz16 cpu v))
         (m6809-add-cycles cpu (case op (#x8E 4) (#x9E 6) (#xAE 6) (t 7)))))
      ;; STY (9F/AF/BF)
      ((or (= op #x9F) (= op #xAF) (= op #xBF))
       (let ((ea (case op
                   (#x9F (m6809-ea-direct cpu))
                   (#xAF (m6809-ea-indexed cpu))
                   (t    (m6809-ea-extended cpu)))))
         (declare (type u16 ea))
         (m6809-wr16 ea (m6809-y cpu))
         (m6809-set-nz16 cpu (m6809-y cpu))
         (m6809-add-cycles cpu (if (= op #xBF) 7 6))))
      ;; LDS (CE/DE/EE/FE) - arms NMI!
      ((or (= op #xCE) (= op #xDE) (= op #xEE) (= op #xFE))
       (let ((v (case op
                  (#xCE (m6809-fetch16 cpu))
                  (#xDE (m6809-rd16 (m6809-ea-direct cpu)))
                  (#xEE (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t    (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (setf (m6809-s cpu) (m6809-set-nz16 cpu v)
               (m6809-nmi-armed cpu) 1)
         (m6809-add-cycles cpu (case op (#xCE 4) (#xDE 6) (#xEE 6) (t 7)))))
      ;; STS (DF/EF/FF)
      ((or (= op #xDF) (= op #xEF) (= op #xFF))
       (let ((ea (case op
                   (#xDF (m6809-ea-direct cpu))
                   (#xEF (m6809-ea-indexed cpu))
                   (t    (m6809-ea-extended cpu)))))
         (declare (type u16 ea))
         (m6809-wr16 ea (m6809-s cpu))
         (m6809-set-nz16 cpu (m6809-s cpu))
         (m6809-add-cycles cpu (if (= op #xFF) 7 6))))
      (t
       (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op))))
  nil)

(defun m6809-exec-page3 (cpu)
  (declare (type m6809 cpu))
  (let ((op (m6809-fetch8 cpu)))
    (declare (type u8 op))
    (cond
      ((= op #x3F) ; SWI3
       (m6809-push-entire cpu)
       (setf (m6809-pc cpu) (m6809-rd16 +vec-swi3+))
       (m6809-add-cycles cpu 20))
      ;; CMPU (83/93/A3/B3)
      ((or (= op #x83) (= op #x93) (= op #xA3) (= op #xB3))
       (let ((v (case op
                  (#x83 (m6809-fetch16 cpu))
                  (#x93 (m6809-rd16 (m6809-ea-direct cpu)))
                  (#xA3 (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t    (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (m6809-sub16 cpu (m6809-u cpu) v)
         (m6809-add-cycles cpu (case op (#x83 5) (#x93 7) (#xA3 7) (t 8)))))
      ;; CMPS (8C/9C/AC/BC)
      ((or (= op #x8C) (= op #x9C) (= op #xAC) (= op #xBC))
       (let ((v (case op
                  (#x8C (m6809-fetch16 cpu))
                  (#x9C (m6809-rd16 (m6809-ea-direct cpu)))
                  (#xAC (m6809-rd16 (m6809-ea-indexed cpu)))
                  (t    (m6809-rd16 (m6809-ea-extended cpu))))))
         (declare (type u16 v))
         (m6809-sub16 cpu (m6809-s cpu) v)
         (m6809-add-cycles cpu (case op (#x8C 5) (#x9C 7) (#xAC 7) (t 8)))))
      (t
       (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op))))
  nil)

;;; ---- Reset, Step, Run ---------------------------------------------------------------------------

(defun m6809-reset (cpu)
  "reset MC6809 state and load PC from big-endian RESET vector at FFFEh-FFFFh"
  (declare (type m6809 cpu))
  (setf (m6809-a cpu) 0 (m6809-b cpu) 0
        (m6809-x cpu) 0 (m6809-y cpu) 0
        (m6809-u cpu) 0 (m6809-s cpu) 0
        (m6809-dp cpu) 0
        (m6809-cc cpu) (logior +cc-i+ +cc-f+)
        (m6809-irq cpu) 0 (m6809-firq cpu) 0
        (m6809-nmi cpu) 0 (m6809-nmilast cpu) 0 (m6809-nmi-armed cpu) 0
        (m6809-cwai cpu) 0 (m6809-sync cpu) 0
        (m6809-cycles cpu) 0 (m6809-exc cpu) 0 (m6809-refused cpu) 0)
  (let ((vec (m6809-rd16 +vec-reset+)))
    (declare (type u16 vec))
    (setf (m6809-pc cpu) vec (m6809-npc cpu) vec))
  nil)

(defun m6809-step (cpu)
  "execute one MC6809 instruction (or service a pending interrupt)"
  (declare (type m6809 cpu))
  (when (= (m6809-check-irqs cpu) 1)
    (setf (m6809-npc cpu) (m6809-pc cpu))
    (return-from m6809-step nil))
  (let* ((op (m6809-fetch8 cpu))
         (hi (ash op -4)))
    (declare (type u8 op hi))
    (case hi
      (0 (m6809-exec-unary-mem cpu op (m6809-ea-direct cpu) 6))
      (1 (case op
           (#x10 (m6809-exec-page2 cpu))
           (#x11 (m6809-exec-page3 cpu))
           (#x12 (m6809-add-cycles cpu 2)) ; NOP
           (#x13 (setf (m6809-sync cpu) 1) (m6809-add-cycles cpu 4)) ; SYNC
           (#x16 (let ((rel (m6809-s16 (m6809-fetch16 cpu)))) ; LBRA
                   (declare (type s32 rel))
                   (setf (m6809-pc cpu) (wrap 16 (+ (m6809-pc cpu) rel)))
                   (m6809-add-cycles cpu 5)))
           (#x17 (let ((rel (m6809-s16 (m6809-fetch16 cpu)))) ; LBSR
                   (declare (type s32 rel))
                   (m6809-pushs16 cpu (m6809-pc cpu))
                   (setf (m6809-pc cpu) (wrap 16 (+ (m6809-pc cpu) rel)))
                   (m6809-add-cycles cpu 9)))
           (#x19 (m6809-daa cpu) (m6809-add-cycles cpu 2))
           (#x1A (setf (m6809-cc cpu) (logior (m6809-cc cpu) (m6809-fetch8 cpu))) ; ORCC
                 (m6809-add-cycles cpu 3))
           (#x1C (setf (m6809-cc cpu) (logand (m6809-cc cpu) (m6809-fetch8 cpu))) ; ANDCC
                 (m6809-add-cycles cpu 3))
           (#x1D (m6809-sex cpu) (m6809-add-cycles cpu 2))
           (#x1E (m6809-exg cpu (m6809-fetch8 cpu)) (m6809-add-cycles cpu 8))
           (#x1F (m6809-tfr cpu (m6809-fetch8 cpu)) (m6809-add-cycles cpu 6))
           (t (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op))))
      (2 ; Short branches 20h..2Fh
       (let ((rel (m6809-s8 (m6809-fetch8 cpu))))
         (declare (type s32 rel))
         (when (= (m6809-cond (m6809-cc cpu) (logand op #x0F)) 1)
           (setf (m6809-pc cpu) (wrap 16 (+ (m6809-pc cpu) rel))))
         (m6809-add-cycles cpu 3)))
      (3 (case op
           (#x30 (let ((ea (m6809-ea-indexed cpu))) ; LEAX
                   (declare (type u16 ea))
                   (setf (m6809-x cpu) ea
                         (m6809-cc cpu) (if (= ea 0)
                                            (logior (m6809-cc cpu) +cc-z+)
                                            (logand (m6809-cc cpu) (logxor #xFF +cc-z+))))
                   (m6809-add-cycles cpu 4)))
           (#x31 (let ((ea (m6809-ea-indexed cpu))) ; LEAY
                   (declare (type u16 ea))
                   (setf (m6809-y cpu) ea
                         (m6809-cc cpu) (if (= ea 0)
                                            (logior (m6809-cc cpu) +cc-z+)
                                            (logand (m6809-cc cpu) (logxor #xFF +cc-z+))))
                   (m6809-add-cycles cpu 4)))
           (#x32 (setf (m6809-s cpu) (m6809-ea-indexed cpu)) (m6809-add-cycles cpu 4)) ; LEAS
           (#x33 (setf (m6809-u cpu) (m6809-ea-indexed cpu)) (m6809-add-cycles cpu 4)) ; LEAU
           (#x34 (m6809-pshs cpu (m6809-fetch8 cpu)))
           (#x35 (m6809-puls cpu (m6809-fetch8 cpu)))
           (#x36 (m6809-pshu cpu (m6809-fetch8 cpu)))
           (#x37 (m6809-pulu cpu (m6809-fetch8 cpu)))
           (#x39 (setf (m6809-pc cpu) (m6809-pulls16 cpu)) (m6809-add-cycles cpu 5)) ; RTS
           (#x3A (setf (m6809-x cpu) (wrap 16 (+ (m6809-x cpu) (m6809-b cpu)))) ; ABX
                 (m6809-add-cycles cpu 3))
           (#x3B (let ((cc (m6809-pulls8 cpu))) ; RTI
                   (declare (type u8 cc))
                   (setf (m6809-cc cpu) cc)
                   (if (logbitp 7 cc)
                       (progn
                         (setf (m6809-a cpu)  (m6809-pulls8 cpu)
                               (m6809-b cpu)  (m6809-pulls8 cpu)
                               (m6809-dp cpu) (m6809-pulls8 cpu)
                               (m6809-x cpu)  (m6809-pulls16 cpu)
                               (m6809-y cpu)  (m6809-pulls16 cpu)
                               (m6809-u cpu)  (m6809-pulls16 cpu)
                               (m6809-pc cpu) (m6809-pulls16 cpu))
                         (m6809-add-cycles cpu 15))
                       (progn
                         (setf (m6809-pc cpu) (m6809-pulls16 cpu))
                         (m6809-add-cycles cpu 6)))))
           (#x3C (let ((imm (m6809-fetch8 cpu))) ; CWAI
                   (declare (type u8 imm))
                   (setf (m6809-cc cpu) (logand (m6809-cc cpu) imm))
                   (m6809-push-entire cpu)
                   (setf (m6809-cwai cpu) 1)
                   (m6809-add-cycles cpu 20)))
           (#x3D (m6809-mul cpu) (m6809-add-cycles cpu 11))
           (#x3F (m6809-push-entire cpu) ; SWI
                 (setf (m6809-cc cpu) (logior (m6809-cc cpu) +cc-i+ +cc-f+)
                       (m6809-pc cpu) (m6809-rd16 +vec-swi+))
                 (m6809-add-cycles cpu 19))
           (t (setf (m6809-exc cpu) +exc-refused+ (m6809-refused cpu) op))))
      (4 (m6809-exec-unary-reg cpu op 0))
      (5 (m6809-exec-unary-reg cpu op 1))
      (6 (m6809-exec-unary-mem cpu op (m6809-ea-indexed cpu) 6))
      (7 (m6809-exec-unary-mem cpu op (m6809-ea-extended cpu) 7))
      (8  (m6809-exec-group-a cpu op 0))
      (9  (m6809-exec-group-a cpu op 1))
      (10 (m6809-exec-group-a cpu op 2))
      (11 (m6809-exec-group-a cpu op 3))
      (12 (m6809-exec-group-b cpu op 0))
      (13 (m6809-exec-group-b cpu op 1))
      (14 (m6809-exec-group-b cpu op 2))
      (t  (m6809-exec-group-b cpu op 3))))
  (setf (m6809-npc cpu) (m6809-pc cpu))
  nil)

(defun m6809-run (cpu n)
  "execute up to N instructions, stopping early on exception"
  (declare (type m6809 cpu) (type u32 n))
  (let ((i 0))
    (declare (type u32 i))
    (loop while (and (< i n) (= (m6809-exc cpu) 0)) do
      (m6809-step cpu)
      (setq i (+ i 1)))
    i))

(defun m6809-step-dt (cpu)
  "execute one MC6809 step and return elapsed cycles (u32)"
  (declare (type m6809 cpu))
  (let ((before (m6809-cycles cpu)))
    (declare (type u64 before))
    (m6809-step cpu)
    (wrap 32 (- (m6809-cycles cpu) before))))

(defun m6809-report-stop (cpu)
  "log why CPU stopped on a non-zero M6809-EXC"
  (declare (type m6809 cpu))
  (host-write-string "run: the 6809 stopped at $")
  (host-write-hex (m6809-pc cpu) 4)
  (host-write-string ": opcode $")
  (host-write-hex (m6809-refused cpu) 2)
  (host-newline)
  nil)

(defmacro m6809-step-or-fault (cpu step-form stop-var &key (report t))
  "execute STEP-FORM on CPU; if M6809-EXC is non-zero, optionally log why,
   set STOP-VAR to 2, and (return) from the enclosing loop."
  `(progn
     ,step-form
     (when (/= (m6809-exc ,cpu) 0)
       ,@(when report `((m6809-report-stop ,cpu)))
       (setq ,stop-var 2)
       (return))))
